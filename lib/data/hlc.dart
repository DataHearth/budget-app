/// Hybrid logical clock: orders operations across devices whose wall clocks
/// disagree. Its packed form sorts lexicographically in the same order as
/// [compareTo], so it doubles as the primary key of the journal.
class Hlc implements Comparable<Hlc> {
  const Hlc(this.millis, this.counter, this.node);

  factory Hlc.parse(String packed) {
    return Hlc(
      int.parse(packed.substring(0, 12), radix: 16),
      int.parse(packed.substring(13, 17), radix: 16),
      packed.substring(18),
    );
  }

  final int millis;
  final int counter;

  /// Identifies the device, and breaks ties between simultaneous operations.
  final String node;

  /// The timestamp for a new local operation.
  Hlc send(int now) {
    return now > millis ? Hlc(now, 0, node) : Hlc(millis, counter + 1, node);
  }

  /// Moves this clock past [remote] so later local operations sort after it.
  Hlc receive(Hlc remote, int now) {
    if (now > millis && now > remote.millis) return Hlc(now, 0, node);
    if (millis == remote.millis) {
      final top = counter > remote.counter ? counter : remote.counter;
      return Hlc(millis, top + 1, node);
    }
    if (millis > remote.millis) return Hlc(millis, counter + 1, node);
    return Hlc(remote.millis, remote.counter + 1, node);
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
