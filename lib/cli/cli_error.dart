/// Why a command can't do what it was asked, said as it is.
class CliError implements Exception {
  const CliError(this.message);

  final String message;

  @override
  String toString() => message;
}
