import '../../rooms/domain/models.dart';

/// What the local player should do to follow the authoritative room state.
class SyncAction {
  const SyncAction({this.seekToMs, this.play, this.rate = 1.0, this.reason = ''});

  /// Seek before anything else (null = keep position).
  final int? seekToMs;

  /// true = play, false = pause, null = leave as is.
  final bool? play;

  /// Playback rate to apply (drift correction nudges it slightly around the room rate).
  final double rate;
  final String reason;

  static const none = SyncAction(reason: 'in-sync');

  @override
  String toString() => 'SyncAction(seek: $seekToMs, play: $play, rate: $rate, $reason)';
}

/// Pure drift-correction policy (unit-tested). Mirrors the backend algorithm in docs/API.md:
///  * |drift| < [tolerance]: nothing to do (keep the room rate)
///  * |drift| < [seekThreshold]: nudge the playback rate by up to ±[maxNudge] until aligned (smooth, no visible jump)
///  * otherwise: seek to the expected position
class SyncEngine {
  const SyncEngine({this.tolerance = 150, this.seekThreshold = 1500, this.maxNudge = .05});

  final int tolerance;
  final int seekThreshold;
  final double maxNudge;

  int expectedPosition(PlaybackSnapshot s, int serverNow) => s.positionAt(serverNow);

  SyncAction decide({required PlaybackSnapshot snapshot, required int localPositionMs, required bool localPlaying, required int serverNow, bool buffering = false}) {
    final expected = expectedPosition(snapshot, serverNow);
    final shouldPlay = snapshot.status == PlaybackStatus.playing && serverNow >= snapshot.anchorAt;

    if (!shouldPlay) {
      // paused / idle / scheduled start not reached yet: hold exactly at the expected frame
      final off = (localPositionMs - expected).abs();
      return SyncAction(seekToMs: off > tolerance ? expected : null, play: localPlaying ? false : null, rate: snapshot.rate, reason: 'hold');
    }

    final drift = localPositionMs - expected; // > 0: we are ahead
    if (!localPlaying) {
      return SyncAction(seekToMs: drift.abs() > tolerance ? expected : null, play: true, rate: snapshot.rate, reason: 'start');
    }
    if (buffering) return SyncAction(rate: snapshot.rate, reason: 'buffering');
    if (drift.abs() <= tolerance) return SyncAction(rate: snapshot.rate, reason: 'in-sync');
    if (drift.abs() < seekThreshold) {
      // proportional nudge, capped: ahead -> slow down, behind -> speed up
      final k = (drift.abs() / seekThreshold).clamp(.2, 1.0) * maxNudge;
      final rate = snapshot.rate * (drift > 0 ? 1 - k : 1 + k);
      return SyncAction(rate: double.parse(rate.toStringAsFixed(3)), reason: 'nudge');
    }
    return SyncAction(seekToMs: expected, rate: snapshot.rate, reason: 'seek');
  }

  /// Version gate: an update is applied only if it is not older than what we already have.
  static bool accept(PlaybackSnapshot? current, PlaybackSnapshot next) {
    if (current == null) return true;
    if (next.version > current.version) return true;
    if (next.version == current.version) return next.serverTime >= current.serverTime; // periodic refresh
    return false;
  }
}
