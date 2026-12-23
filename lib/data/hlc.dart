/// Hybrid logical clock: orders operations across devices whose wall clocks
/// disagree. Its packed form sorts lexicographically in the same order as
/// [compareTo], so it doubles as the primary key of the journal.
class Hlc implements Comparable<Hlc> {
  const Hlc(this.millis, this.counter, this.node);

  factory Hlc.parse(String packed) {
    if (!_packed.hasMatch(packed)) {
      throw FormatException('not a packed clock', packed);
    }
    return Hlc(
      int.parse(packed.substring(0, 12), radix: 16),
      int.parse(packed.substring(13, 17), radix: 16),
      packed.substring(nodeOffset),
    );
  }

  static final _packed = RegExp(r'^[0-9a-f]{12}-[0-9a-f]{4}-.');

  /// Where [node] starts in the packed form.
  static const nodeOffset = 18;

  /// The most the four digits of the packed form hold: one more, and it would
  /// neither sort nor parse.
  static const _lastCounter = 0xffff;

  final int millis;
  final int counter;

  /// Identifies the device, and breaks ties between simultaneous operations.
  final String node;

  /// The timestamp of a new operation, after this one whatever [now] says.
  Hlc send(int now) {
    if (now > millis) return Hlc(now, 0, node);
    return counter < _lastCounter
        ? Hlc(millis, counter + 1, node)
        : Hlc(millis + 1, 0, node);
  }

  String pack() {
    final time = millis.toRadixString(16).padLeft(12, '0');
    final count = counter.toRadixString(16).padLeft(4, '0');
    return '$time-$count-$node';
  }

  @override
  int compareTo(Hlc other) => pack().compareTo(other.pack());

  @override
  String toString() => pack();
}
