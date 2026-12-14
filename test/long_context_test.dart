import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/util/long_context.dart';

void main() {
  test('sizes parse from the field and format back', () {
    expect(parseContextTokens('32k'), 32768);
    expect(parseContextTokens(' 512K '), 524288);
    expect(parseContextTokens('12000'), 12000);
    expect(parseContextTokens('12,000'), 12000);
    expect(parseContextTokens(''), isNull);
    expect(parseContextTokens('0'), isNull);
    expect(parseContextTokens('lots'), isNull);
    expect(formatContextTokens(32768), '32k');
    expect(formatContextTokens(12000), '12000');
    for (final p in contextPresets) {
      expect(formatContextTokens(parseContextTokens(p)!), p);
    }
  });

  test('each request hides its own passcode somewhere inside', () {
    final c = LongContext(tokens: 16384, seed: 99, maxTokens: 512);
    final depths = <double>{};
    for (var i = 1; i <= 8; i++) {
      final m = c.message('What now?', i);
      final code = LongContext.passcode(99, i);
      expect(code, hasLength(5));
      expect(m, startsWith('Document '));
      expect(m, endsWith('What now?'));
      final at = m.indexOf('passcode for this document is $code.');
      expect(at, greaterThan(0));
      final depth = at / m.length;
      expect(depth, inInclusiveRange(0.05, 0.95));
      depths.add((depth * 100).roundToDouble());
    }
    // Not all at one depth, and not all one passcode.
    expect(depths.length, greaterThan(1));
    expect(
      {for (var i = 1; i <= 8; i++) LongContext.passcode(99, i)}.length,
      greaterThan(1),
    );
  });

  test('the prompt fills the context but for the reply', () {
    // ~4.9 characters a token for the filler (see _fillerTokensPerChar).
    int chars(int tokens, int? maxTokens) => LongContext(
      tokens: tokens,
      seed: 1,
      maxTokens: maxTokens,
    ).message('Go.', 1).length;
    expect(chars(32768, 1024), closeTo((32768 - 1024 - 60) * 4.85, 1500));
    // Unlimited replies keep 256 tokens of room.
    expect(chars(32768, null), greaterThan(chars(32768, 1024)));
    // A cap past half the context keeps half of it.
    expect(chars(4096, 100000), closeTo(2048 * 4.85, 600));
  });

  test('the filler is the same for a seed, and ends at a sentence', () {
    final a = fillerText(5000, seed: 3);
    expect(a, fillerText(5000, seed: 3));
    expect(a, isNot(fillerText(5000, seed: 4)));
    expect(a.length, lessThanOrEqualTo(5000));
    expect(a.length, greaterThan(4800));
    expect(a, endsWith('.'));
  });
}
