import 'package:budget_app/data/hlc.dart';
import 'package:flutter_test/flutter_test.dart';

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

  test('receive moves past a remote clock ahead of ours', () {
    const clock = Hlc(1000, 0, 'a');
    final merged = clock.receive(const Hlc(9000, 4, 'b'), 2000);
    expect((merged.millis, merged.counter, merged.node), (9000, 5, 'a'));
  });
}
