import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:http/http.dart' as http;

import 'benchmark_audio.dart';
import 'chat_endpoint.dart';

export 'benchmark_audio.dart';
export 'chat_endpoint.dart';

/// One streamed chunk from a chat completion: a text [content] delta, a
/// [reasoning] (thinking) delta for reasoning models — llmd routes `<think>`
/// output to `delta.reasoning_content`, separate from content — the server's
/// running [completionTokens] count (sent each chunk when
/// `continuous_usage_stats` is on, and already inclusive of reasoning tokens),
/// and/or the choice's [finishReason] (`stop`, `length`, …) once it ends.
typedef ChatToken = ({
  String? content,
  String? reasoning,
  int? completionTokens,
  int? serverDecodeUs,
  String? finishReason,
});

/// Streams a chat completion from [endpoint]'s `/chat/completions`
/// (OpenAI-compatible SSE, http or https, with its bearer key if any) for the given [messages] (`[{role, content}, …]`).
/// Yields a [ChatToken] per `data:` event until `[DONE]`; cancel the
/// subscription to abort (closes the socket). Throws on a failed connection —
/// the caller marks that request failed.
///
/// A null [maxTokens] sends no cap — the server generates until EOS or its max
/// sequence length. A null [temperature] leaves sampling at the server default.
/// An empty [model] sends `zml_model` (llmd ignores the name; vLLM rejects a
/// request whose model it doesn't serve, so it must be set for those).
/// [ignoreEos] sends `ignore_eos` — generate past EOS up to [maxTokens]; an
/// OpenAI-spec extension (llmd, vLLM, SGLang) hosted APIs reject.
Stream<ChatToken> streamChat(
  ChatEndpoint endpoint,
  List<Map<String, String>> messages, {
  int? maxTokens,
  double? temperature,
  String model = '',
  bool ignoreEos = false,
}) => _streamCompletion(
  endpoint,
  chatBody: _encodeChatBody(
    endpoint,
    messages,
    maxTokens: maxTokens,
    temperature: temperature,
    model: model,
    ignoreEos: ignoreEos,
  ),
);

List<int> _encodeChatBody(
  ChatEndpoint endpoint,
  List<Map<String, Object>> messages, {
  int? maxTokens,
  double? temperature,
  required String model,
  required bool ignoreEos,
  bool audioChat = false,
}) => utf8.encode(
  jsonEncode({
    'model': model.isEmpty ? 'zml_model' : model,
    'messages': messages,
    'max_tokens': ?maxTokens,
    'temperature': ?temperature,
    if (ignoreEos) 'ignore_eos': true,
    'stream': true,
    'stream_options': {
      'include_usage': true,
      // Hosted chat APIs generally reject this vLLM/llmd extension.
      if (endpoint.selfHosted) 'continuous_usage_stats': true,
    },
    if (audioChat) ...{
      'chat_template_kwargs': {'enable_thinking': false},
      'skip_special_tokens': false,
    },
  }),
);

Stream<ChatToken> _streamCompletion(
  ChatEndpoint endpoint, {
  List<int>? chatBody,
  http.MultipartRequest? transcription,
}) {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  StreamSubscription<ChatToken>? sub;
  late final StreamController<ChatToken> controller;
  controller = StreamController(
    onListen: () => sub =
        _completionEvents(client, endpoint, chatBody, transcription).listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        ),
    // Closed here, not in the generator's `finally`: a cancelled generator
    // only gets there at its next event, and a server that queues the request
    // (llmd at batch size 1) sends none until the reply before it ends — so
    // the abandoned request held the server until then. Not awaited, for the
    // same reason.
    onCancel: () {
      client.close(force: true);
      unawaited(sub?.cancel());
    },
  );
  return controller.stream;
}

Stream<ChatToken> _completionEvents(
  HttpClient client,
  ChatEndpoint endpoint,
  List<int>? chatBody,
  http.MultipartRequest? transcription,
) async* {
  try {
    final request = await client.postUrl(
      transcription?.url ?? endpoint.chatCompletions,
    );
    final key = endpoint.apiKey;
    if (key != null && key.isNotEmpty) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $key');
    }
    if (transcription == null) {
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
      request.contentLength = chatBody!.length;
      request.add(chatBody);
    } else {
      final body = transcription.finalize();
      transcription.headers.forEach(request.headers.set);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.contentLength = transcription.contentLength;
      await request.addStream(body);
    }
    final response = await request.close();
    if (response.statusCode >= 400) {
      // The body isn't SSE — it's the server's error (usually an OpenAI-shape
      // JSON). Surface it so the request card can show why it failed instead
      // of a bare "failed".
      final body = await response.transform(utf8.decoder).join();
      throw Exception('HTTP ${response.statusCode}: ${_errorSnippet(body)}');
    }
    if (transcription != null) {
      final body = await response.transform(utf8.decoder).join();
      final result = jsonDecode(body);
      if (result is! Map || result['text'] is! String) {
        throw Exception(
          'Expected a transcript in the response: ${_errorSnippet(body)}',
        );
      }
      final timings = result['timings'];
      final decodeUs = timings is Map ? timings['decode_us'] : null;
      yield (
        content: result['text'] as String,
        reasoning: null,
        completionTokens: _outputTokenCount(result['usage']),
        serverDecodeUs: decodeUs is int && decodeUs > 0 ? decodeUs : null,
        finishReason: null,
      );
      return;
    }
    final lines = response
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      final trimmed = line.trim();
      if (!trimmed.startsWith('data:')) continue;
      final payload = trimmed.substring(5).trim();
      if (payload.isEmpty) continue;
      if (payload == '[DONE]') break;
      Map<String, dynamic> json;
      try {
        json = jsonDecode(payload) as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      if (json['error'] != null) throw Exception(_errorSnippet(payload));
      String? content;
      String? reasoning;
      String? finishReason;
      final choices = json['choices'];
      if (choices is List && choices.isNotEmpty && choices.first is Map) {
        final choice = choices.first as Map;
        final delta = choice['delta'];
        if (delta is Map) {
          content = delta['content'] as String?;
          reasoning = delta['reasoning_content'] as String?;
        }
        if (choice['finish_reason'] is String) {
          finishReason = choice['finish_reason'] as String;
        }
      }
      yield (
        content: content,
        reasoning: reasoning,
        completionTokens: _outputTokenCount(json['usage']),
        serverDecodeUs: null,
        finishReason: finishReason,
      );
    }
  } on Object catch (e) {
    // Rethrow with a clean, human message (the raw SocketException/HttpException
    // toString is noisy). The benchmark controller shows this on the card.
    throw Exception(describeIoError(e));
  } finally {
    client.close(force: true);
  }
}

int? _outputTokenCount(Object? usage) {
  if (usage is! Map) return null;
  final count = usage['output_tokens'] ?? usage['completion_tokens'];
  return count is num && count >= 0 && count % 1 == 0 ? count.toInt() : null;
}

/// A short, human-readable message for a network error thrown while talking to
/// a server — used on the benchmark request cards. Strips the noisy wrapper
/// text off the common dart:io exceptions.
String describeIoError(Object e) {
  if (e is SocketException) {
    final os = e.osError?.message.trim();
    if (os != null && os.isNotEmpty) return os; // e.g. "Connection refused"
    return e.message.isEmpty ? 'connection failed' : e.message;
  }
  if (e is HttpException) return e.message;
  if (e is TimeoutException) return 'timed out';
  final s = e.toString();
  return s.startsWith('Exception: ') ? s.substring('Exception: '.length) : s;
}

/// How much of an unstructured error body to keep. Generous on purpose: the
/// expanded request card shows this in full (it scrolls), and a server error
/// is only useful if it isn't cut off mid-sentence. Still bounded so a stray
/// HTML page can't be carried around whole.
const _maxErrorBodyChars = 4000;

/// Pulls a message out of an error response body — OpenAI's `{"error":{...}}`
/// shape when present, else a trimmed snippet of the raw body.
String _errorSnippet(String body) {
  try {
    final json = jsonDecode(body);
    if (json is Map) {
      final err = json['error'];
      if (err is Map && err['message'] is String) {
        return err['message'] as String;
      }
      if (err is String && err.isNotEmpty) return err;
      if (json['message'] is String) return json['message'] as String;
    }
  } catch (_) {}
  final t = body.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (t.isEmpty) return 'no response body';
  return t.length > _maxErrorBodyChars
      ? '${t.substring(0, _maxErrorBodyChars)}…'
      : t;
}

/// What one request of a [streamChatBatch] did since the previous update.
/// Times are wall-clock microseconds taken where the bytes arrived, so ttft
/// and latency are exact however the updates are batched.
typedef ChatBatchDelta = ({
  int index,
  int? startUs,
  int? firstTokenUs,
  int? serverDecodeUs,
  String content,
  String reasoning,
  int chunks,
  int? completionTokens,
  String? finishReason,
  bool done,
  int? endUs,
  String? error,
});

/// Fires [count] identical streaming chat requests (indices 1..count) from a
/// background isolate and emits their progress merged into one list per
/// [interval]. Receiving and parsing hundreds of SSE streams is tens of
/// thousands of events a second; on the UI isolate that alone starved
/// rendering. Cancelling the subscription tells the worker to abort every
/// request (closing their sockets, so the server stops generating them) and
/// exit. The stream closes once every request has finished.
Stream<List<ChatBatchDelta>> streamChatBatch(
  ChatEndpoint endpoint,
  List<Map<String, String>> messages, {
  required int count,
  int? maxTokens,
  double? temperature,
  String model = '',
  bool ignoreEos = false,
  BenchmarkMode mode = BenchmarkMode.text,
  BenchmarkAudioInput? audio,
  Duration interval = const Duration(milliseconds: 50),
}) {
  final fromWorker = ReceivePort();
  Isolate? worker;
  SendPort? toWorker;
  var cancelled = false;
  var stopSent = false;
  Timer? kill;
  // Called once the worker and its control port exist, whichever is last.
  void stop() {
    final port = toWorker;
    if (port != null && !stopSent) {
      stopSent = true;
      port.send(null);
    }
    // Only if it hangs: killing an isolate leaves its sockets open (for
    // seconds, or until the reply ends), and the server generating replies.
    final w = worker;
    if (w != null) {
      kill ??= Timer(
        const Duration(seconds: 2),
        () => w.kill(priority: Isolate.immediate),
      );
    }
  }

  late final StreamController<List<ChatBatchDelta>> controller;
  controller = StreamController(
    onListen: () async {
      fromWorker.listen((msg) {
        if (msg == null) {
          // The worker exited (done, stopped or killed).
          kill?.cancel();
          fromWorker.close();
          if (!cancelled) controller.close();
        } else if (msg is SendPort) {
          toWorker = msg;
          if (cancelled) stop();
        } else if (!cancelled) {
          controller.add((msg as List).cast<ChatBatchDelta>());
        }
      });
      try {
        worker = await Isolate.spawn(
          _chatBatchWorker,
          (
            fromWorker.sendPort,
            endpoint,
            messages,
            count,
            maxTokens,
            temperature,
            model,
            ignoreEos,
            interval.inMicroseconds,
            mode,
            audio,
          ),
          onExit: fromWorker.sendPort,
          debugName: 'benchmark batch',
        );
      } catch (e) {
        controller.addError(e);
        fromWorker.close();
        await controller.close();
        return;
      }
      if (cancelled) stop();
    },
    // The port stays open for the worker's control port (when cancelled
    // before it arrived) and its exit.
    onCancel: () {
      cancelled = true;
      stop();
    },
  );
  return controller.stream;
}

/// Mutable per-request accumulator inside the batch worker.
class _BatchProgress {
  _BatchProgress(this.index);
  final int index;
  int? startUs;
  int? firstTokenUs;
  int? serverDecodeUs;
  bool sentFirst = false;
  final content = StringBuffer();
  final reasoning = StringBuffer();
  int chunks = 0;
  int? completionTokens;
  String? finishReason;
  bool done = false;
  int? endUs;
  String? error;
  bool dirty = false;

  ChatBatchDelta take() {
    final delta = (
      index: index,
      startUs: startUs,
      firstTokenUs: sentFirst ? null : firstTokenUs,
      serverDecodeUs: serverDecodeUs,
      content: content.toString(),
      reasoning: reasoning.toString(),
      chunks: chunks,
      completionTokens: completionTokens,
      finishReason: finishReason,
      done: done,
      endUs: endUs,
      error: error,
    );
    if (firstTokenUs != null) sentFirst = true;
    startUs = null;
    content.clear();
    reasoning.clear();
    chunks = 0;
    dirty = false;
    return delta;
  }
}

Future<void> _chatBatchWorker(
  (
    SendPort,
    ChatEndpoint,
    List<Map<String, String>>,
    int,
    int?,
    double?,
    String,
    bool,
    int,
    BenchmarkMode,
    BenchmarkAudioInput?,
  )
  args,
) async {
  final (
    out,
    endpoint,
    messages,
    count,
    maxTokens,
    temperature,
    model,
    ignoreEos,
    us,
    mode,
    audio,
  ) = args;
  final progress = [for (var i = 1; i <= count; i++) _BatchProgress(i)];
  var remaining = count;
  int now() => DateTime.now().microsecondsSinceEpoch;

  void send() {
    final deltas = [
      for (final p in progress)
        if (p.dirty) p.take(),
    ];
    if (deltas.isNotEmpty) out.send(deltas);
  }

  Timer? ticker;

  void finish(_BatchProgress p, {String? error}) {
    if (p.done) return;
    p
      ..done = true
      ..endUs = now()
      ..error = error
      ..dirty = true;
    remaining--;
    // The first completion freezes the aggregate; show it without waiting.
    if (remaining == count - 1) send();
    if (remaining == 0) {
      ticker?.cancel();
      send();
      Isolate.exit(out, null);
    }
  }

  // The caller's stop: abort every request (closing its socket) and exit.
  final subs = <StreamSubscription<ChatToken>>[];
  final control = RawReceivePort();
  control.handler = (_) {
    ticker?.cancel();
    for (final s in subs) {
      unawaited(s.cancel());
    }
    Isolate.exit(out, null);
  };
  out.send(control.sendPort);

  List<int>? audioBytes;
  List<int>? chatBody;
  final mime = audio?.mimeType;
  try {
    if (mode.usesAudio) {
      if (audio == null || mime == null) {
        throw Exception('Choose a supported audio file.');
      }
      audioBytes = await File(audio.path).readAsBytes();
      if (audioBytes.isEmpty) throw Exception('The audio file is empty.');
    }
    if (mode.streamsText) {
      // Prepare once, before timing any request. Large recordings would
      // otherwise be base64-encoded and JSON-serialized for every request.
      chatBody = _encodeChatBody(
        endpoint,
        mode == BenchmarkMode.audioChat
            ? [
                {
                  'role': 'user',
                  'content': [
                    {'type': 'text', 'text': messages.single['content']!},
                    {
                      'type': 'audio_url',
                      'audio_url': {
                        'url': 'data:$mime;base64,${base64Encode(audioBytes!)}',
                      },
                    },
                  ],
                },
              ]
            : messages,
        maxTokens: maxTokens,
        temperature: temperature,
        model: model,
        ignoreEos: ignoreEos,
        audioChat: mode == BenchmarkMode.audioChat,
      );
    }
  } on Object catch (e) {
    final error = e is FileSystemException
        ? 'Could not read ${audio!.name}. ${e.osError?.message ?? e.message}'
        : describeIoError(e);
    for (final p in progress) {
      finish(p, error: error);
    }
    return;
  }

  ticker = Timer.periodic(Duration(microseconds: us), (_) => send());
  for (final p in progress) {
    http.MultipartRequest? transcription;
    if (mode == BenchmarkMode.transcriptions) {
      final prompt = messages.single['content']!;
      transcription =
          http.MultipartRequest('POST', endpoint.audioTranscriptions)
            ..fields.addAll({
              'model': model.isEmpty ? 'zml_model' : model,
              'response_format': 'json',
              if (prompt.trim().isNotEmpty) 'prompt': prompt,
              if (temperature != null) 'temperature': '$temperature',
            })
            ..files.add(
              http.MultipartFile.fromBytes(
                'file',
                audioBytes!,
                filename: audio!.name,
                contentType: http.MediaType.parse(mime!),
              ),
            );
    }
    p
      ..startUs = now()
      ..dirty = true;
    subs.add(
      _streamCompletion(
        endpoint,
        chatBody: chatBody,
        transcription: transcription,
      ).listen(
        (tok) {
          final content = tok.content;
          final reasoning = tok.reasoning;
          final hasContent = content != null && content.isNotEmpty;
          final hasReasoning = reasoning != null && reasoning.isNotEmpty;
          if (mode.streamsText && (hasContent || hasReasoning)) {
            p.firstTokenUs ??= now();
          }
          if (hasReasoning) {
            p.reasoning.write(reasoning);
            p.chunks++;
          }
          if (hasContent) {
            p.content.write(content);
            if (mode.streamsText) p.chunks++;
          }
          if (tok.completionTokens != null) {
            p.completionTokens = tok.completionTokens;
          }
          if (tok.serverDecodeUs != null) p.serverDecodeUs = tok.serverDecodeUs;
          if (tok.finishReason != null) p.finishReason = tok.finishReason;
          p.dirty = true;
        },
        onError: (Object e) {
          final s = e.toString();
          finish(
            p,
            error: s.startsWith('Exception: ')
                ? s.substring('Exception: '.length)
                : s,
          );
        },
        onDone: () => finish(p),
        cancelOnError: true,
      ),
    );
  }
}

/// The model ids [endpoint] serves (`GET …/models`, with its bearer key if
/// any) — for the Model fields' ▾ and an empty Model at run start. Empty on
/// any failure.
Future<List<String>> listModels(
  ChatEndpoint endpoint, {
  Duration timeout = const Duration(seconds: 4),
}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.getUrl(endpoint.models).timeout(timeout);
    final key = endpoint.apiKey;
    if (key != null && key.isNotEmpty) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $key');
    }
    final response = await request.close().timeout(timeout);
    final body = await response.transform(utf8.decoder).join().timeout(timeout);
    final decoded = jsonDecode(body);
    if (decoded is! Map) return const [];
    final data = decoded['data'];
    if (data is! List) return const [];
    return [
      for (final m in data)
        if (m is Map && m['id'] is String) m['id'] as String,
    ];
  } catch (_) {
    return const [];
  } finally {
    client.close(force: true);
  }
}

/// Whether [host] answers a ping (one echo request, given [timeout] to
/// reply) — the machines' reachability dot. Needs nothing from the host but
/// ICMP: no ssh, no open port. A host whose firewall drops pings reads as
/// unreachable.
Future<bool> pingHost(
  String host, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  final h = host.trim();
  if (h.isEmpty) return false;
  try {
    final ping = await Process.start(h.contains(':') ? 'ping6' : 'ping', [
      '-c',
      '1',
      '-q',
      h,
    ]);
    unawaited(ping.stdout.drain<void>());
    unawaited(ping.stderr.drain<void>());
    final code = await ping.exitCode.timeout(
      timeout,
      onTimeout: () {
        ping.kill();
        return -1;
      },
    );
    return code == 0;
  } catch (_) {
    return false;
  }
}
