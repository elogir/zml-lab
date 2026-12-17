import 'package:zml_lab/repositories/settings_repository.dart';

/// Settings in memory, for tests of what changes them.
class MemorySettings implements SettingsRepository {
  final rows = <String, String>{};

  @override
  Future<Map<String, String>> all() async => {...rows};

  @override
  Future<void> put(String key, String value) async => rows[key] = value;

  @override
  Future<void> remove(String key) async => rows.remove(key);

  @override
  Future<void> clear() async => rows.clear();
}
