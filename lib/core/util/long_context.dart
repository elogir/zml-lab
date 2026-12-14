import 'dart:math' as math;

/// The chat benchmark's Context presets: a prompt about this many tokens
/// long, to test prefill and decode at long context.
const contextPresets = [
  '4k',
  '8k',
  '16k',
  '32k',
  '64k',
  '128k',
  '256k',
  '512k',
];

/// `32k` → 32768, `12000` → 12000. Null for an empty field or anything else
/// (Context off).
int? parseContextTokens(String text) {
  final t = text.trim().toLowerCase().replaceAll(RegExp(r'[\s,_]'), '');
  final m = RegExp(r'^(\d+)(k?)$').firstMatch(t);
  if (m == null) return null;
  final n = int.parse(m[1]!) * (m[2]!.isEmpty ? 1 : 1024);
  return n > 0 ? n : null;
}

/// 32768 → `32k`; a count that isn't whole kilo-tokens stays a number.
String formatContextTokens(int tokens) =>
    tokens % 1024 == 0 ? '${tokens ~/ 1024}k' : '$tokens';

/// Tokens of filler text per character, as measured with the Qwen 3, Llama 3,
/// Gemma 4 and LFM 2 tokenizers (0.200 to 0.204), plus a margin: a prompt
/// comes out 1 to 3% short of its size rather than over the server's limit.
const _fillerTokensPerChar = 0.206;

/// Tokens of anything else per character (the user's prompt, the question):
/// generous, for text that isn't plain English.
const _otherTokensPerChar = 0.34;

/// Room for the chat template's tokens around the message.
const _templateTokens = 32;

/// A haystack of [tokens] tokens for the chat benchmark: plain filler text
/// with one sentence in it (the needle) stating a passcode, then a question
/// asking for that passcode, then the user's prompt.
///
/// Each request gets its own first line and its own passcode at its own depth,
/// so a server's prefix cache can't skip the prefill of a batch's other
/// requests, nor of a run sent again ([seed] changes per run).
class LongContext {
  LongContext({required this.tokens, required this.seed, int? maxTokens})
    : _reserve = math.min(maxTokens ?? 256, tokens ~/ 2);

  /// The context size: the prompt fills it, but for the reply's room.
  final int tokens;
  final int seed;

  /// Tokens left for the reply: Max tokens, or 256 when unlimited (at most
  /// half the context).
  final int _reserve;

  String? _body;

  /// The request's passcode: 5 digits, a pure function of [seed] and [index]
  /// so a run can check the replies without keeping the prompts.
  static String passcode(int seed, int index) =>
      '${10000 + math.Random(seed * 7919 + index).nextInt(90000)}';

  /// Request [index]'s whole message: the haystack, then [prompt].
  String message(String prompt, int index) {
    final head = 'Document ${seed.toRadixString(36)}-$index.\n\n';
    final needle =
        ' Remember this: the passcode for this document is '
        '${passcode(seed, index)}.';
    final question =
        '\n\nThe document above states a passcode. Start your reply with '
        'it, then: $prompt';
    final other = head.length + needle.length + question.length;
    final budget =
        tokens -
        _reserve -
        _templateTokens -
        (other * _otherTokensPerChar).ceil();
    final body = _bodyOf(math.max(0, (budget / _fillerTokensPerChar).floor()));
    // Somewhere from a tenth to nine tenths of the way in, after a sentence.
    final at = body.isEmpty
        ? 0
        : _sentenceEnd(
            body,
            (body.length * (0.1 + 0.8 * math.Random(seed + index).nextDouble()))
                .floor(),
          );
    return '$head${body.substring(0, at)}$needle${body.substring(at)}$question';
  }

  /// The filler, [chars] long at most, made once and shared by every request.
  String _bodyOf(int chars) {
    final made = _body;
    if (made != null && made.length >= chars) return made.substring(0, chars);
    final b = fillerText(chars, seed: seed);
    _body = b;
    return b;
  }

  /// Just after the sentence that [at] falls in (or [at] itself in the last).
  static int _sentenceEnd(String body, int at) {
    final i = body.indexOf('.', at);
    return i < 0 ? at : i + 1;
  }
}

/// Plain English-looking text, sentences of common words drawn from [seed],
/// cut at a sentence end to at most [chars] characters. Its tokens per
/// character are steady across tokenizers (see [_fillerTokensPerChar]).
String fillerText(int chars, {required int seed}) {
  final rng = math.Random(seed);
  final out = StringBuffer();
  var sentence = 0;
  while (true) {
    final s = StringBuffer();
    final n = 8 + rng.nextInt(10);
    for (var w = 0; w < n; w++) {
      final word = _words[rng.nextInt(_words.length)];
      if (w == 0) {
        s
          ..write(word[0].toUpperCase())
          ..write(word.substring(1));
      } else {
        s
          ..write(' ')
          ..write(word);
      }
    }
    s.write('.');
    final sep = sentence == 0 ? '' : (sentence % 6 == 0 ? '\n\n' : ' ');
    if (out.length + sep.length + s.length > chars) break;
    out
      ..write(sep)
      ..write(s);
    sentence++;
  }
  return out.toString();
}

const _words = [
  'the',
  'of',
  'and',
  'to',
  'in',
  'is',
  'that',
  'for',
  'it',
  'as',
  'was',
  'with',
  'be',
  'by',
  'on',
  'not',
  'he',
  'this',
  'are',
  'or',
  'his',
  'from',
  'at',
  'which',
  'but',
  'have',
  'an',
  'they',
  'you',
  'were',
  'their',
  'one',
  'all',
  'we',
  'can',
  'her',
  'has',
  'there',
  'been',
  'if',
  'more',
  'when',
  'will',
  'would',
  'who',
  'so',
  'no',
  'out',
  'up',
  'into',
  'do',
  'any',
  'time',
  'only',
  'new',
  'about',
  'some',
  'could',
  'other',
  'than',
  'then',
  'its',
  'two',
  'may',
  'first',
  'like',
  'these',
  'over',
  'such',
  'after',
  'most',
  'also',
  'made',
  'many',
  'before',
  'must',
  'through',
  'years',
  'where',
  'much',
  'your',
  'way',
  'well',
  'down',
  'should',
  'because',
  'each',
  'just',
  'those',
  'people',
  'how',
  'too',
  'little',
  'state',
  'good',
  'very',
  'make',
  'world',
  'still',
  'own',
  'see',
  'men',
  'work',
  'long',
  'get',
  'here',
  'between',
  'both',
  'life',
  'being',
  'under',
  'never',
  'day',
  'same',
  'another',
  'know',
  'while',
  'last',
  'might',
  'great',
  'old',
  'year',
  'off',
  'come',
  'since',
  'against',
  'go',
  'came',
  'right',
  'used',
  'take',
  'three',
  'small',
  'house',
  'water',
  'place',
  'light',
  'river',
  'city',
  'road',
  'night',
  'morning',
  'garden',
  'window',
  'table',
  'paper',
  'letter',
  'story',
  'music',
  'market',
  'school',
  'field',
  'stone',
  'bridge',
  'summer',
  'winter',
  'friend',
  'family',
  'country',
  'island',
  'forest',
  'village',
  'station',
  'kitchen',
  'number',
  'question',
  'answer',
  'reason',
  'money',
  'power',
  'order',
  'change',
  'point',
  'group',
  'part',
  'line',
  'end',
  'hand',
  'head',
  'eyes',
  'voice',
  'side',
  'door',
  'room',
  'car',
  'book',
  'word',
  'name',
  'home',
  'land',
  'sea',
  'sun',
  'tree',
  'quiet',
  'slow',
  'warm',
  'cold',
  'open',
  'early',
  'late',
  'young',
  'large',
  'clear',
  'dark',
  'free',
  'full',
  'high',
  'low',
  'near',
  'far',
  'red',
  'green',
  'blue',
  'white',
  'black',
  'walked',
  'found',
  'left',
  'turned',
  'looked',
  'thought',
  'told',
  'asked',
  'seemed',
  'brought',
  'kept',
  'heard',
  'began',
  'carried',
  'waited',
  'opened',
  'closed',
  'moved',
  'stood',
  'held',
];
