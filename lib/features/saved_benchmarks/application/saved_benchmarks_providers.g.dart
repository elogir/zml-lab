// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_benchmarks_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(savedBenchmarksStream)
final savedBenchmarksStreamProvider = SavedBenchmarksStreamProvider._();

final class SavedBenchmarksStreamProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SavedBenchmark>>,
          List<SavedBenchmark>,
          Stream<List<SavedBenchmark>>
        >
    with
        $FutureModifier<List<SavedBenchmark>>,
        $StreamProvider<List<SavedBenchmark>> {
  SavedBenchmarksStreamProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedBenchmarksStreamProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedBenchmarksStreamHash();

  @$internal
  @override
  $StreamProviderElement<List<SavedBenchmark>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<SavedBenchmark>> create(Ref ref) {
    return savedBenchmarksStream(ref);
  }
}

String _$savedBenchmarksStreamHash() =>
    r'b666bb2c5498473c0c7b41bd20f8c703c33356b4';

@ProviderFor(perfReportsStream)
final perfReportsStreamProvider = PerfReportsStreamProvider._();

final class PerfReportsStreamProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PerfReport>>,
          List<PerfReport>,
          Stream<List<PerfReport>>
        >
    with $FutureModifier<List<PerfReport>>, $StreamProvider<List<PerfReport>> {
  PerfReportsStreamProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'perfReportsStreamProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$perfReportsStreamHash();

  @$internal
  @override
  $StreamProviderElement<List<PerfReport>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PerfReport>> create(Ref ref) {
    return perfReportsStream(ref);
  }
}

String _$perfReportsStreamHash() => r'1333aae8bd43c4eb8b106936065c9857685ba744';

/// Every saved run, perf reports first, each kind newest first.

@ProviderFor(savedEntries)
final savedEntriesProvider = SavedEntriesProvider._();

/// Every saved run, perf reports first, each kind newest first.

final class SavedEntriesProvider
    extends
        $FunctionalProvider<
          List<SavedEntry>,
          List<SavedEntry>,
          List<SavedEntry>
        >
    with $Provider<List<SavedEntry>> {
  /// Every saved run, perf reports first, each kind newest first.
  SavedEntriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedEntriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedEntriesHash();

  @$internal
  @override
  $ProviderElement<List<SavedEntry>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<SavedEntry> create(Ref ref) {
    return savedEntries(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<SavedEntry> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<SavedEntry>>(value),
    );
  }
}

String _$savedEntriesHash() => r'a240a6180ff71fd27cc72333f3da7d5bcdf03aff';

/// The unsaved runs' recordings, newest first, looked up every second: the
/// Perf tab adds to them, and so does `zml-lab perf`.

@ProviderFor(UnsavedFiles)
final unsavedFilesProvider = UnsavedFilesProvider._();

/// The unsaved runs' recordings, newest first, looked up every second: the
/// Perf tab adds to them, and so does `zml-lab perf`.
final class UnsavedFilesProvider
    extends $NotifierProvider<UnsavedFiles, List<UnsavedRunFile>> {
  /// The unsaved runs' recordings, newest first, looked up every second: the
  /// Perf tab adds to them, and so does `zml-lab perf`.
  UnsavedFilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unsavedFilesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unsavedFilesHash();

  @$internal
  @override
  UnsavedFiles create() => UnsavedFiles();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<UnsavedRunFile> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<UnsavedRunFile>>(value),
    );
  }
}

String _$unsavedFilesHash() => r'727c53497f421df222d08119604a39a36c208bfe';

/// The unsaved runs' recordings, newest first, looked up every second: the
/// Perf tab adds to them, and so does `zml-lab perf`.

abstract class _$UnsavedFiles extends $Notifier<List<UnsavedRunFile>> {
  List<UnsavedRunFile> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<UnsavedRunFile>, List<UnsavedRunFile>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<UnsavedRunFile>, List<UnsavedRunFile>>,
              List<UnsavedRunFile>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The report of the unsaved run recorded in [file]. Kept, as it's worked out
/// from everything the run streamed; a file written again is another [file].
/// Null if it can't be read.

@ProviderFor(unsavedReport)
final unsavedReportProvider = UnsavedReportFamily._();

/// The report of the unsaved run recorded in [file]. Kept, as it's worked out
/// from everything the run streamed; a file written again is another [file].
/// Null if it can't be read.

final class UnsavedReportProvider
    extends
        $FunctionalProvider<
          AsyncValue<PerfReport?>,
          PerfReport?,
          FutureOr<PerfReport?>
        >
    with $FutureModifier<PerfReport?>, $FutureProvider<PerfReport?> {
  /// The report of the unsaved run recorded in [file]. Kept, as it's worked out
  /// from everything the run streamed; a file written again is another [file].
  /// Null if it can't be read.
  UnsavedReportProvider._({
    required UnsavedReportFamily super.from,
    required UnsavedRunFile super.argument,
  }) : super(
         retry: null,
         name: r'unsavedReportProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$unsavedReportHash();

  @override
  String toString() {
    return r'unsavedReportProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PerfReport?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PerfReport?> create(Ref ref) {
    final argument = this.argument as UnsavedRunFile;
    return unsavedReport(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is UnsavedReportProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$unsavedReportHash() => r'bd5f45234378399ece8acccabdeb9f28e364ef7b';

/// The report of the unsaved run recorded in [file]. Kept, as it's worked out
/// from everything the run streamed; a file written again is another [file].
/// Null if it can't be read.

final class UnsavedReportFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PerfReport?>, UnsavedRunFile> {
  UnsavedReportFamily._()
    : super(
        retry: null,
        name: r'unsavedReportProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The report of the unsaved run recorded in [file]. Kept, as it's worked out
  /// from everything the run streamed; a file written again is another [file].
  /// Null if it can't be read.

  UnsavedReportProvider call(UnsavedRunFile file) =>
      UnsavedReportProvider._(argument: file, from: this);

  @override
  String toString() => r'unsavedReportProvider';
}

/// The perf runs that weren't saved, newest first, as they're read.

@ProviderFor(unsavedEntries)
final unsavedEntriesProvider = UnsavedEntriesProvider._();

/// The perf runs that weren't saved, newest first, as they're read.

final class UnsavedEntriesProvider
    extends
        $FunctionalProvider<
          List<SavedEntry>,
          List<SavedEntry>,
          List<SavedEntry>
        >
    with $Provider<List<SavedEntry>> {
  /// The perf runs that weren't saved, newest first, as they're read.
  UnsavedEntriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unsavedEntriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unsavedEntriesHash();

  @$internal
  @override
  $ProviderElement<List<SavedEntry>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<SavedEntry> create(Ref ref) {
    return unsavedEntries(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<SavedEntry> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<SavedEntry>>(value),
    );
  }
}

String _$unsavedEntriesHash() => r'bd0da8eb8fbc2a911dde9cee261bdd7818475960';

/// What the Saved benchmarks tab shows, before its filters.

@ProviderFor(browsedEntries)
final browsedEntriesProvider = BrowsedEntriesProvider._();

/// What the Saved benchmarks tab shows, before its filters.

final class BrowsedEntriesProvider
    extends
        $FunctionalProvider<
          List<SavedEntry>,
          List<SavedEntry>,
          List<SavedEntry>
        >
    with $Provider<List<SavedEntry>> {
  /// What the Saved benchmarks tab shows, before its filters.
  BrowsedEntriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'browsedEntriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$browsedEntriesHash();

  @$internal
  @override
  $ProviderElement<List<SavedEntry>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<SavedEntry> create(Ref ref) {
    return browsedEntries(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<SavedEntry> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<SavedEntry>>(value),
    );
  }
}

String _$browsedEntriesHash() => r'b03f68593d52a3da81d851b72c040db6015c7fdc';

/// The Saved benchmarks tab's filters, sort, view and selection — kept
/// while you're on other tabs, and the view across launches.

@ProviderFor(SavedBrowser)
final savedBrowserProvider = SavedBrowserProvider._();

/// The Saved benchmarks tab's filters, sort, view and selection — kept
/// while you're on other tabs, and the view across launches.
final class SavedBrowserProvider
    extends $NotifierProvider<SavedBrowser, SavedBrowse> {
  /// The Saved benchmarks tab's filters, sort, view and selection — kept
  /// while you're on other tabs, and the view across launches.
  SavedBrowserProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedBrowserProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedBrowserHash();

  @$internal
  @override
  SavedBrowser create() => SavedBrowser();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SavedBrowse value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SavedBrowse>(value),
    );
  }
}

String _$savedBrowserHash() => r'cd205f6b1380d538cb5dbe52d90ffbc48866030d';

/// The Saved benchmarks tab's filters, sort, view and selection — kept
/// while you're on other tabs, and the view across launches.

abstract class _$SavedBrowser extends $Notifier<SavedBrowse> {
  SavedBrowse build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SavedBrowse, SavedBrowse>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SavedBrowse, SavedBrowse>,
              SavedBrowse,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
