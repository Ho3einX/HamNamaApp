/// Estimates the offset between the server clock and the local clock from `time:ping` round trips
/// (NTP-style: offset = serverTime - (t0 + rtt/2)), keeping the lowest-latency samples which are the most accurate.
class ClockSync {
  ClockSync({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final List<({int offset, int rtt})> _samples = [];
  static const _maxSamples = 12;

  int get _local => _now().millisecondsSinceEpoch;
  bool get isCalibrated => _samples.isNotEmpty;

  /// Best estimate in ms (server - local).
  int get offsetMs {
    if (_samples.isEmpty) return 0;
    final sorted = [..._samples]..sort((a, b) => a.rtt.compareTo(b.rtt));
    final best = sorted.take(3).toList();
    return (best.map((s) => s.offset).reduce((a, b) => a + b) / best.length).round();
  }

  int? get bestRttMs {
    if (_samples.isEmpty) return null;
    return _samples.map((s) => s.rtt).reduce((a, b) => a < b ? a : b);
  }

  /// [t0] local send time, [serverTime] from the ack, [t1] local receive time.
  void addSample(int t0, int serverTime, int t1) {
    final rtt = t1 - t0;
    if (rtt < 0 || rtt > 10000) return; // implausible sample
    _samples.add((offset: serverTime - (t0 + rtt ~/ 2), rtt: rtt));
    if (_samples.length > _maxSamples) _samples.removeAt(0);
  }

  /// Coarse fallback from a snapshot's serverTime when no ping has completed yet.
  void seedFromSnapshot(int serverTime) {
    if (_samples.isEmpty && serverTime > 0) _samples.add((offset: serverTime - _local, rtt: 9999));
  }

  int serverNow() => _local + offsetMs;

  void reset() => _samples.clear();
}
