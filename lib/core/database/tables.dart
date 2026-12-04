import 'package:drift/drift.dart';

/// The local box plus remote hosts benchmarks target.
@DataClassName('MachineRow')
class Machines extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get address => text()();

  /// [Vendor.name], or null if unknown.
  TextColumn get vendor => text().nullable()();
  TextColumn get gpus => text().nullable()();
  TextColumn get memory => text().nullable()();
  BoolColumn get online => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Named snapshots of completed benchmark runs.
@DataClassName('SavedBenchmarkRow')
class SavedBenchmarks extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get endpoint => text()();

  /// The machine it ran on, for display. Nullable: rows saved before this
  /// column existed fall back to the endpoint's host part.
  TextColumn get machineName => text().nullable()();
  TextColumn get prompt => text()();

  /// The run's request settings. Nullable: rows saved before they were
  /// tracked (and, for the last two, runs that left them to the server).
  TextColumn get model => text().nullable()();

  /// Edited afterwards, as a perf run's meta.json: a name shown instead of
  /// [model], the hardware, the server's version and commit, tags (a JSON
  /// list) and notes.
  TextColumn get modelAlias => text().nullable()();
  TextColumn get hardware => text().nullable()();
  TextColumn get serverVersion => text().nullable()();
  TextColumn get serverCommit => text().nullable()();
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  IntColumn get maxTokens => integer().nullable()();
  RealColumn get temperature => real().nullable()();
  BoolColumn get ignoreEos => boolean().withDefault(const Constant(false))();

  /// The `reasoning_effort` sent; empty = none.
  TextColumn get reasoningEffort => text().withDefault(const Constant(''))();
  IntColumn get batchSize => integer()();
  RealColumn get aggregateTokensPerSecond => real()();
  IntColumn get completed => integer()();
  IntColumn get medianTtftMs => integer()();
  IntColumn get elapsedMs => integer()();
  DateTimeColumn get createdAt => dateTime()();

  /// JSON-encoded `List<BenchmarkRequest>` — the saved per-request responses.
  TextColumn get requestsJson => text().withDefault(const Constant('[]'))();

  /// JSON-encoded `List<BenchmarkSample>` — the throughput time-series.
  TextColumn get samplesJson => text().withDefault(const Constant('[]'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Saved perf benchmark reports (runs of the bundled load generator).
/// Scalar columns cover what the list cards show; the full report
/// (stats table, time series, per-request data) lives in [reportJson].
@DataClassName('PerfReportRow')
class PerfReports extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get machineName => text()();
  TextColumn get endpoint => text()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get totalRequests => integer()();
  RealColumn get tokensPerSecond => real()();
  RealColumn get requestsPerSecond => real()();

  /// JSON-encoded remainder of the [PerfReport].
  TextColumn get reportJson => text().withDefault(const Constant('{}'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Saved OpenAI-compatible endpoints (hosted APIs, servers by URL). API keys
/// are in a private file (`ApiKeyStore`), keyed by [id]; [hasApiKey] only
/// records one is there.
@DataClassName('ApiEndpointRow')
class ApiEndpoints extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get baseUrl => text()();
  BoolColumn get hasApiKey => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// App-wide preferences as a key/value store (values stringified). One row
/// per setting; absent keys mean "use the built-in default".
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Visited URLs for the web-tab address bar history/autocomplete.
@DataClassName('BrowserHistoryRow')
class BrowserHistoryEntries extends Table {
  TextColumn get url => text()();
  DateTimeColumn get visitedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {url};
}
