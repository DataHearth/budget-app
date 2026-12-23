import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/data/hlc.dart';

void main() {
  test('packed form round-trips and sorts like the clock', () {
    const early = Hlc(1000, 2, 'a');
    const late = Hlc(1000, 10, 'a');
    expect(Hlc.parse(late.pack()).pack(), late.pack());
    expect(early.pack().compareTo(late.pack()), lessThan(0));
    expect(const Hlc(999, 99, 'z').compareTo(early), lessThan(0));
  });

  test('send never goes backwards when the wall clock does', () {
    const clock = Hlc(5000, 0, 'a');
    final next = clock.send(4000);
    expect((next.millis, next.counter), (5000, 1));
    expect(clock.send(6000).millis, 6000);
  });

  test('a full counter rolls into the milliseconds', () {
    const full = Hlc(5000, 0xffff, 'a');
    final next = full.send(4000);
    expect((next.millis, next.counter), (5001, 0));
    expect(next.pack().compareTo(full.pack()), greaterThan(0));
    expect(Hlc.parse(next.pack()).pack(), next.pack());
  });

  test('what is not a packed clock is refused', () {
    for (final text in ['', 'abc', '0000000003e8-0002-', '${'z' * 17}-a']) {
      expect(() => Hlc.parse(text), throwsFormatException, reason: text);
    }
  });
}
