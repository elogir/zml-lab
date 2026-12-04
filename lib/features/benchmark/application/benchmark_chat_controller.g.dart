// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'benchmark_chat_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Drives a real chat with a job's endpoint inside the benchmark focus popup.
/// Seeded (per job + request) from the clicked benchmark request; each [send]
/// appends the user's prompt and streams a single reply from
/// `/v1/chat/completions`, sending the whole conversation as context. Replies
/// use the benchmark run's max-tokens/temperature/reasoning-effort settings.
///
/// Keep-alive so the conversation (and an in-flight reply) survives closing
/// and reopening the popup; it resets itself when a new benchmark run
/// replaces the request it was seeded from.

@ProviderFor(BenchmarkChatController)
final benchmarkChatControllerProvider = BenchmarkChatControllerFamily._();

/// Drives a real chat with a job's endpoint inside the benchmark focus popup.
/// Seeded (per job + request) from the clicked benchmark request; each [send]
/// appends the user's prompt and streams a single reply from
/// `/v1/chat/completions`, sending the whole conversation as context. Replies
/// use the benchmark run's max-tokens/temperature/reasoning-effort settings.
///
/// Keep-alive so the conversation (and an in-flight reply) survives closing
/// and reopening the popup; it resets itself when a new benchmark run
/// replaces the request it was seeded from.
final class BenchmarkChatControllerProvider
    extends $NotifierProvider<BenchmarkChatController, BenchmarkChat> {
  /// Drives a real chat with a job's endpoint inside the benchmark focus popup.
  /// Seeded (per job + request) from the clicked benchmark request; each [send]
  /// appends the user's prompt and streams a single reply from
  /// `/v1/chat/completions`, sending the whole conversation as context. Replies
  /// use the benchmark run's max-tokens/temperature/reasoning-effort settings.
  ///
  /// Keep-alive so the conversation (and an in-flight reply) survives closing
  /// and reopening the popup; it resets itself when a new benchmark run
  /// replaces the request it was seeded from.
  BenchmarkChatControllerProvider._({
    required BenchmarkChatControllerFamily super.from,
    required (String, int, ChatEndpoint) super.argument,
  }) : super(
         retry: null,
         name: r'benchmarkChatControllerProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$benchmarkChatControllerHash();

  @override
  String toString() {
    return r'benchmarkChatControllerProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  BenchmarkChatController create() => BenchmarkChatController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BenchmarkChat value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BenchmarkChat>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is BenchmarkChatControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$benchmarkChatControllerHash() =>
    r'5c3460aec0bb8232c09c50b58bd98b7968483b28';

/// Drives a real chat with a job's endpoint inside the benchmark focus popup.
/// Seeded (per job + request) from the clicked benchmark request; each [send]
/// appends the user's prompt and streams a single reply from
/// `/v1/chat/completions`, sending the whole conversation as context. Replies
/// use the benchmark run's max-tokens/temperature/reasoning-effort settings.
///
/// Keep-alive so the conversation (and an in-flight reply) survives closing
/// and reopening the popup; it resets itself when a new benchmark run
/// replaces the request it was seeded from.

final class BenchmarkChatControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          BenchmarkChatController,
          BenchmarkChat,
          BenchmarkChat,
          BenchmarkChat,
          (String, int, ChatEndpoint)
        > {
  BenchmarkChatControllerFamily._()
    : super(
        retry: null,
        name: r'benchmarkChatControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Drives a real chat with a job's endpoint inside the benchmark focus popup.
  /// Seeded (per job + request) from the clicked benchmark request; each [send]
  /// appends the user's prompt and streams a single reply from
  /// `/v1/chat/completions`, sending the whole conversation as context. Replies
  /// use the benchmark run's max-tokens/temperature/reasoning-effort settings.
  ///
  /// Keep-alive so the conversation (and an in-flight reply) survives closing
  /// and reopening the popup; it resets itself when a new benchmark run
  /// replaces the request it was seeded from.

  BenchmarkChatControllerProvider call(
    String jobId,
    int index,
    ChatEndpoint endpoint,
  ) => BenchmarkChatControllerProvider._(
    argument: (jobId, index, endpoint),
    from: this,
  );

  @override
  String toString() => r'benchmarkChatControllerProvider';
}

/// Drives a real chat with a job's endpoint inside the benchmark focus popup.
/// Seeded (per job + request) from the clicked benchmark request; each [send]
/// appends the user's prompt and streams a single reply from
/// `/v1/chat/completions`, sending the whole conversation as context. Replies
/// use the benchmark run's max-tokens/temperature/reasoning-effort settings.
///
/// Keep-alive so the conversation (and an in-flight reply) survives closing
/// and reopening the popup; it resets itself when a new benchmark run
/// replaces the request it was seeded from.

abstract class _$BenchmarkChatController extends $Notifier<BenchmarkChat> {
  late final _$args = ref.$arg as (String, int, ChatEndpoint);
  String get jobId => _$args.$1;
  int get index => _$args.$2;
  ChatEndpoint get endpoint => _$args.$3;

  BenchmarkChat build(String jobId, int index, ChatEndpoint endpoint);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BenchmarkChat, BenchmarkChat>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BenchmarkChat, BenchmarkChat>,
              BenchmarkChat,
              Object?,
              Object?
            >;
    return element.handleCreate(
      ref,
      () => build(_$args.$1, _$args.$2, _$args.$3),
    );
  }
}
