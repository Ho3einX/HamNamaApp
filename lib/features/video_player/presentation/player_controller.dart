import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../core/errors/app_failure.dart';
import '../../movies/data/movies_repository.dart';
import '../domain/sync_engine.dart';

enum PlayerPhase { idle, loading, ready, error }

/// Wraps one native player instance (media_kit → libmpv with hardware decoding on Android & iOS).
///
/// Why media_kit: RubyBox files are mostly MKV (H.264/HEVC, AAC/AC3/DTS, embedded SRT/ASS subtitles). libmpv plays
/// them directly from the CDN with HTTP range requests, exposes every embedded audio/subtitle track and decodes in
/// hardware, so no server-side remux or transcoding session is needed for anyone.
class PlayerController {
  PlayerController(this._media) {
    _subs.addAll([
      player.stream.error.listen(_onError),
      player.stream.completed.listen((c) {
        if (c) onCompleted?.call();
      }),
    ]);
  }

  final MediaRepository _media;
  final Player player = Player(
    configuration: const PlayerConfiguration(title: 'هم‌پرده', bufferSize: 48 * 1024 * 1024, logLevel: MPVLogLevel.warn),
  );
  late final VideoController video = VideoController(
    player,
    configuration: const VideoControllerConfiguration(enableHardwareAcceleration: true),
  );

  final phase = ValueNotifier<PlayerPhase>(PlayerPhase.idle);
  final errorText = ValueNotifier<String?>(null);
  final List<StreamSubscription<dynamic>> _subs = [];

  VoidCallback? onCompleted;
  String? _mediaId;
  int _retries = 0;
  int _lastSyncSeek = 0;
  bool _disposed = false;

  String? get mediaId => _mediaId;
  int get positionMs => player.state.position.inMilliseconds;
  bool get isPlaying => player.state.playing;
  bool get isBuffering => player.state.buffering;

  /// Opens [mediaId] (no-op if already open). Starts paused at [startMs]; the sync loop decides when to play.
  Future<void> open(String mediaId, {int startMs = 0, bool force = false}) async {
    if (!force && _mediaId == mediaId && phase.value != PlayerPhase.error) return;
    _mediaId = mediaId;
    phase.value = PlayerPhase.loading;
    errorText.value = null;
    try {
      final src = await _media.source(mediaId, force: force);
      if (_disposed || _mediaId != mediaId) return;
      await player.open(
        Media(src.url, httpHeaders: const {'User-Agent': 'Hampardeh/1.0'}, start: Duration(milliseconds: startMs)),
        play: false,
      );
      phase.value = PlayerPhase.ready;
      _retries = 0;
    } on AppFailure catch (f) {
      _fail(f.message);
    } catch (_) {
      _fail('پخش این فایل ممکن نشد.');
    }
  }

  void _onError(String e) {
    if (_disposed || _mediaId == null) return;
    if (kDebugMode) debugPrint('player error');
    // Signed CDN links expire and networks drop: refresh the link and resume, with a bounded number of retries.
    if (_retries < 3) {
      _retries++;
      final at = positionMs;
      final delay = Duration(milliseconds: 800 * pow(2, _retries - 1).toInt());
      Future<void>.delayed(delay, () {
        if (!_disposed && _mediaId != null) unawaited(open(_mediaId!, startMs: at, force: true));
      });
    } else {
      _fail('پخش با خطا مواجه شد. اتصال را بررسی کنید و دوباره تلاش کنید.');
    }
  }

  void _fail(String msg) {
    phase.value = PlayerPhase.error;
    errorText.value = msg;
  }

  Future<void> retry() async {
    _retries = 0;
    if (_mediaId != null) await open(_mediaId!, startMs: positionMs, force: true);
  }

  /// Applies a decision from [SyncEngine]. Seeks are rate-limited so a flaky network cannot cause seek storms.
  Future<void> apply(SyncAction a) async {
    if (phase.value != PlayerPhase.ready) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (a.seekToMs != null && now - _lastSyncSeek > 1200) {
      _lastSyncSeek = now;
      await player.seek(Duration(milliseconds: a.seekToMs!));
    }
    if ((player.state.rate - a.rate).abs() > .001) await player.setRate(a.rate);
    if (a.play == true && !player.state.playing) await player.play();
    if (a.play == false && player.state.playing) await player.pause();
  }

  Future<void> setVolume(double v) => player.setVolume((v * 100).clamp(0, 100));

  Future<void> selectAudio(AudioTrack t) => player.setAudioTrack(t);
  Future<void> selectSubtitle(SubtitleTrack t) => player.setSubtitleTrack(t);

  Future<void> dispose() async {
    _disposed = true;
    for (final s in _subs) {
      await s.cancel();
    }
    phase.dispose();
    errorText.dispose();
    await player.dispose();
  }
}
