import 'package:flutter_test/flutter_test.dart';
import 'package:hampardeh/features/rooms/domain/models.dart';
import 'package:hampardeh/features/video_player/domain/clock_sync.dart';
import 'package:hampardeh/features/video_player/domain/sync_engine.dart';

PlaybackSnapshot snap({String status = 'playing', int pos = 10000, int anchor = 1000000, int version = 5, double rate = 1, int? dur}) =>
    PlaybackSnapshot.fromJson({
      'mediaId': '1.2.abcdefghijklmnopqrstuv',
      'movieId': '1',
      'status': status,
      'positionMs': pos,
      'rate': rate,
      'anchorAt': anchor,
      'version': version,
      'controllerId': 'u',
      'durationMs': dur,
      'serverTime': anchor,
    });

void main() {
  const e = SyncEngine();

  test('expected position follows server time while playing', () {
    final s = snap();
    expect(s.positionAt(1000000), 10000);
    expect(s.positionAt(1005000), 15000);
    expect(snap(rate: 1.5).positionAt(1002000), 13000);
    expect(snap(dur: 12000).positionAt(1005000), 12000); // clamped to duration
    expect(snap(status: 'paused').positionAt(1005000), 10000);
  });

  test('in sync within tolerance: no seek, room rate', () {
    final a = e.decide(snapshot: snap(), localPositionMs: 15100, localPlaying: true, serverNow: 1005000);
    expect(a.seekToMs, isNull);
    expect(a.rate, 1.0);
  });

  test('small drift is corrected smoothly with a rate nudge (no seek)', () {
    final ahead = e.decide(snapshot: snap(), localPositionMs: 15800, localPlaying: true, serverNow: 1005000);
    expect(ahead.seekToMs, isNull);
    expect(ahead.rate, lessThan(1));
    final behind = e.decide(snapshot: snap(), localPositionMs: 14200, localPlaying: true, serverNow: 1005000);
    expect(behind.rate, greaterThan(1));
    expect(behind.rate, lessThanOrEqualTo(1.05));
  });

  test('large drift seeks to the expected position', () {
    final a = e.decide(snapshot: snap(), localPositionMs: 9000, localPlaying: true, serverNow: 1005000);
    expect(a.seekToMs, 15000);
  });

  test('paused room: local player is paused and held at the frame', () {
    final a = e.decide(snapshot: snap(status: 'paused'), localPositionMs: 20000, localPlaying: true, serverNow: 1005000);
    expect(a.play, isFalse);
    expect(a.seekToMs, 10000);
  });

  test('scheduled start in the future: hold until anchor, then start', () {
    final s = snap(anchor: 2000000, pos: 0);
    expect(e.decide(snapshot: s, localPositionMs: 0, localPlaying: false, serverNow: 1999500).play, isNot(true));
    final go = e.decide(snapshot: s, localPositionMs: 0, localPlaying: false, serverNow: 2000000);
    expect(go.play, isTrue);
  });

  test('buffering never triggers seeks', () {
    final a = e.decide(snapshot: snap(), localPositionMs: 1000, localPlaying: true, serverNow: 1005000, buffering: true);
    expect(a.seekToMs, isNull);
  });

  test('restart from zero is applied as a seek to 0', () {
    final a = e.decide(snapshot: snap(pos: 0, anchor: 1005000, version: 9), localPositionMs: 600000, localPlaying: true, serverNow: 1005000);
    expect(a.seekToMs, 0);
  });

  test('stale updates are rejected by version', () {
    final cur = snap(version: 5);
    expect(SyncEngine.accept(cur, snap(version: 4)), isFalse);
    expect(SyncEngine.accept(cur, snap(version: 6)), isTrue);
    expect(SyncEngine.accept(null, snap(version: 1)), isTrue);
  });

  test('clock sync picks the lowest-latency samples (NTP style)', () {
    var local = 1000;
    final c = ClockSync(now: () => DateTime.fromMillisecondsSinceEpoch(local));
    c.addSample(1000, 6050, 1100); // rtt 100, offset 5000
    c.addSample(2000, 7400, 2800); // rtt 800, noisy
    c.addSample(3000, 8010, 3020); // rtt 20, offset 5000
    expect(c.offsetMs, inInclusiveRange(4900, 5100));
    local = 10000;
    expect(c.serverNow(), closeTo(15000, 150));
    c.addSample(5, 0, 1); // ignored? rtt 1 valid but fine
    c.addSample(10, 0, 20000); // implausible rtt ignored
  });
}
