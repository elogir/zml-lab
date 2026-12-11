// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'undo_queue.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The deletes that can still be undone, oldest first: each is offered for
/// [undoWindow], shown as a toast by the shell.
///
/// The delete itself has already happened when it's offered here, so quitting
/// inside the window loses nothing but the offer.

@ProviderFor(UndoQueue)
final undoQueueProvider = UndoQueueProvider._();

/// The deletes that can still be undone, oldest first: each is offered for
/// [undoWindow], shown as a toast by the shell.
///
/// The delete itself has already happened when it's offered here, so quitting
/// inside the window loses nothing but the offer.
final class UndoQueueProvider
    extends $NotifierProvider<UndoQueue, List<PendingUndo>> {
  /// The deletes that can still be undone, oldest first: each is offered for
  /// [undoWindow], shown as a toast by the shell.
  ///
  /// The delete itself has already happened when it's offered here, so quitting
  /// inside the window loses nothing but the offer.
  UndoQueueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'undoQueueProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$undoQueueHash();

  @$internal
  @override
  UndoQueue create() => UndoQueue();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<PendingUndo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<PendingUndo>>(value),
    );
  }
}

String _$undoQueueHash() => r'4185443976c07b527debfe4a3609a0f870aeab4c';

/// The deletes that can still be undone, oldest first: each is offered for
/// [undoWindow], shown as a toast by the shell.
///
/// The delete itself has already happened when it's offered here, so quitting
/// inside the window loses nothing but the offer.

abstract class _$UndoQueue extends $Notifier<List<PendingUndo>> {
  List<PendingUndo> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<PendingUndo>, List<PendingUndo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<PendingUndo>, List<PendingUndo>>,
              List<PendingUndo>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
