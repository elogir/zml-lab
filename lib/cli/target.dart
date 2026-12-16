import '../models/machine.dart';
import 'cli_error.dart';

/// What a benchmark runs against: a host and port, and the saved machine it
/// is, if it's one.
class CliTarget {
  const CliTarget({required this.host, required this.port, this.machine});

  /// Reads `gpu-box`, `gpu-box:8001` or `http://10.0.0.5:8000/v1`, where the
  /// host may be one of [machines], by name or address.
  factory CliTarget.parse(String text, List<Machine> machines) {
    // A machine's name can be anything, so it's looked for before the text is
    // read as a host.
    final named = RegExp(r'^(.+?)(?::(\d{1,5}))?$').firstMatch(text.trim());
    if (named != null) {
      final name = named[1]!.toLowerCase();
      for (final m in machines) {
        if (m.name.toLowerCase() == name) {
          return CliTarget._of(m, int.parse(named[2] ?? '$defaultPort'));
        }
      }
    }

    final bad = CliError(
      'can\'t run against "$text": give a saved machine or a host, and its '
      'port, like gpu-box:8000',
    );
    final hasScheme = text.contains('://');
    final uri = Uri.tryParse(hasScheme ? text : 'http://$text');
    // Uri escapes what can't be in a host rather than refuse it.
    if (uri == null || !RegExp(r'^[\w.:-]+$').hasMatch(uri.host)) throw bad;
    if (uri.scheme != 'http') {
      throw CliError(
        'can\'t run against "$text": the benchmarker takes plain http servers',
      );
    }
    if (!const ['', '/', '/v1', '/v1/'].contains(uri.path)) throw bad;
    // A URL without a port means port 80, a bare host the servers' own.
    final port = uri.hasPort ? uri.port : (hasScheme ? 80 : defaultPort);
    for (final m in machines) {
      if (m.address.toLowerCase() == uri.host ||
          m.isLocal && _isLocal(uri.host)) {
        return CliTarget._of(m, port);
      }
    }
    return CliTarget(
      host: _isLocal(uri.host) ? localHost : uri.host,
      port: port,
    );
  }

  CliTarget._of(Machine m, int port)
    : this(host: m.isLocal ? localHost : m.address, port: port, machine: m);

  static const localHost = '127.0.0.1';
  static const defaultPort = 8000;

  final String host;
  final int port;
  final Machine? machine;

  /// What saved runs call it: the machine's name, else the host.
  String get label => machine?.name ?? host;

  static bool _isLocal(String host) =>
      const ['localhost', localHost, '::1', '0.0.0.0'].contains(host);
}
