/// The Reasoning field's ▾: the names servers take for `reasoning_effort`.
/// Any other value can be typed (llmd also takes a 0–100 budget).
const reasoningEffortPresets = [
  'none',
  'minimal',
  'low',
  'medium',
  'high',
  'xhigh',
  'max',
];

/// A reasoning effort as requests send it (and perf runs record it): null
/// when empty (not sent: the server's default), a number when it's a whole
/// number (llmd's budget, which it rejects as a string), else the name.
Object? reasoningEffortJson(String effort) {
  final e = effort.trim();
  if (e.isEmpty) return null;
  return int.tryParse(e, radix: 10) ?? e;
}
