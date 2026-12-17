import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';

part 'machine.freezed.dart';
part 'machine.g.dart';

/// A host inference servers run on: the benchmark target's address, its
/// hardware (for recordings), and a reachability dot.
@freezed
abstract class Machine with _$Machine {
  const Machine._();

  const factory Machine({
    required String id,
    required String name,
    required String address,
    Vendor? vendor,
    String? gpus,
    String? memory,
    @Default(true) bool online,
  }) = _Machine;

  factory Machine.fromJson(Map<String, dynamic> json) =>
      _$MachineFromJson(json);

  /// Its hardware as runs record it: `4x TPU v7x, 4x 192 GB`; empty when
  /// nothing was said.
  String get hardware => [
    gpus,
    memory,
  ].nonNulls.map((s) => s.trim()).where((s) => s.isNotEmpty).join(', ');

  /// Whether this is the machine the app itself runs on, inferred from the
  /// address.
  bool get isLocal => isLocalHost(address);

  /// Whether [host] is this machine's address. All the names this computer has
  /// for itself are one address: a server on it answers at any of them.
  bool isAt(String host) =>
      address.trim().toLowerCase() == host.trim().toLowerCase() ||
      isLocal && isLocalHost(host);

  static bool isLocalHost(String host) => const {
    'localhost',
    '127.0.0.1',
    '::1',
    '0.0.0.0',
  }.contains(host.trim().toLowerCase());
}
