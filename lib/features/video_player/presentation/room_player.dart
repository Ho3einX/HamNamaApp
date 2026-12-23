import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../authentication/presentation/session_controller.dart';
import '../../movies/presentation/providers.dart';
import '../../rooms/domain/models.dart';
import '../../rooms/presentation/room_controller.dart';
import '../domain/subtitle_style.dart';
import '../domain/sync_engine.dart';
import 'player_controller.dart';
import 'player_providers.dart';
import 'widgets/player_settings_sheet.dart';
import 'widgets/seek_bar.dart';

/// The synchronized room player. It never decides the room's state: it follows the server snapshot through the
/// [SyncEngine] and sends owner commands to the server. Built once per room; chat typing never rebuilds it.
class RoomPlayer extends ConsumerStatefulWidget {
  const RoomPlayer({super.key, required this.fullscreen, required this.onToggleFullscreen});
  final bool fullscreen;
  final VoidCallback onToggleFullscreen;

  @override
  ConsumerState<RoomPlayer> createState() => _RoomPlayerState();
}

class _RoomPlayerState extends ConsumerState<RoomPlayer> {
  late final PlayerController _pc = PlayerController(ref.read(mediaRepositoryProvider));
  final _engine = const SyncEngine();
  Timer? _syncTimer;
  Timer? _statusTimer;
  Timer? _hideTimer;
  bool _controlsVisible = true;
  int? _dragPreviewMs;
  bool _busy = false;

  RoomController get _room => ref.read(roomControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _pc.onCompleted = () {
      if (_room.isOwner) unawaited(_room.mediaEnded());
    };
    _syncTimer = Timer.periodic(const Duration(milliseconds: 400), (_) => _syncTick());
    _statusTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_pc.mediaId != null) unawaited(_room.reportStatus(buffering: _pc.isBuffering, positionMs: _pc.positionMs));
    });
    _scheduleHide();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onSnapshot(ref.read(roomControllerProvider).playback));
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _statusTimer?.cancel();
    _hideTimer?.cancel();
    unawaited(_pc.dispose());
    super.dispose();
  }

  void _onSnapshot(PlaybackSnapshot? s) {
    if (s == null || s.mediaId == null) return;
    if (_pc.mediaId != s.mediaId) {
      final serverNow = _room.clock.serverNow();
      unawaited(_pc.open(s.mediaId!, startMs: s.positionAt(serverNow)));
    }
    _syncTick();
  }

  void _syncTick() {
    final s = ref.read(roomControllerProvider).playback;
    if (s == null || s.mediaId == null || _pc.mediaId != s.mediaId || _dragPreviewMs != null) return;
    final action = _engine.decide(
      snapshot: s,
      localPositionMs: _pc.positionMs,
      localPlaying: _pc.isPlaying,
      serverNow: _room.clock.serverNow(),
      buffering: _pc.isBuffering,
    );
    unawaited(_pc.apply(action));
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 3500), () {
      if (mounted && _dragPreviewMs == null) setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  Future<void> _run(Future<void> Function() action) async {
    _scheduleHide();
    if (!_room.isOwner) {
      showAppToast(context, 'کنترل پخش فقط در اختیار سازنده اتاق است.');
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on AppFailure catch (f) {
      if (mounted) showAppToast(context, f.code == 'STALE_STATE' ? 'وضعیت پخش تغییر کرده بود؛ به‌روز شد.' : f.message, error: f.code != 'STALE_STATE');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(roomControllerProvider.select((s) => s.playback), (_, next) => _onSnapshot(next));
    final p = context.palette;
    final snap = ref.watch(roomControllerProvider.select((s) => s.playback));
    final me = ref.watch(currentUserIdProvider);
    final isOwner = me != null && ref.watch(roomControllerProvider.select((s) => s.room?.ownerId)) == me;
    final sub = ref.watch(subtitleStyleProvider);
    final movieId = snap?.movieId;
    final details = movieId == null || movieId.isEmpty ? null : ref.watch(movieDetailsProvider(movieId)).value;

    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (snap?.mediaId != null)
            Video(
              controller: _pc.video,
              controls: NoVideoControls,
              fit: BoxFit.contain,
              pauseUponEnteringBackgroundMode: true,
              subtitleViewConfiguration: _subtitleConfig(sub),
            ),
          // tap area
          Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _toggleControls, onDoubleTap: widget.onToggleFullscreen)),
          if (snap?.mediaId == null) _Waiting(isOwner: isOwner),
          ValueListenableBuilder<PlayerPhase>(
            valueListenable: _pc.phase,
            builder: (context, phase, _) {
              if (phase == PlayerPhase.error) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(FLucideIcons.circleAlert, color: p.danger, size: 36),
                      const SizedBox(height: Space.xs),
                      ValueListenableBuilder<String?>(
                        valueListenable: _pc.errorText,
                        builder: (_, t, _) => Text(t ?? '', style: context.text.bodyMedium?.copyWith(color: Colors.white), textAlign: TextAlign.center),
                      ),
                      const SizedBox(height: Space.sm),
                      AppButton.secondary(label: 'تلاش دوباره', expand: false, height: 42, onPressed: _pc.retry),
                    ],
                  ),
                );
              }
              return StreamBuilder<bool>(
                stream: _pc.player.stream.buffering,
                initialData: false,
                builder: (_, b) => (phase == PlayerPhase.loading || b.data == true) ? const Center(child: BrandSpinner(size: 44)) : const SizedBox.shrink(),
              );
            },
          ),
          if (snap != null && snap.isPlaying) _ScheduledStart(anchorAt: snap.anchorAt, clockNow: _room.clock.serverNow),
          AnimatedOpacity(
            opacity: _controlsVisible ? 1 : 0,
            duration: Motion.normal,
            child: IgnorePointer(
              ignoring: !_controlsVisible,
              child: _Controls(
                pc: _pc,
                snapshot: snap,
                isOwner: isOwner,
                busy: _busy,
                title: details == null || snap?.mediaId == null ? (details?.title ?? '') : '${details.title} · ${details.labelFor(snap!.mediaId!)}',
                fullscreen: widget.fullscreen,
                onToggleFullscreen: widget.onToggleFullscreen,
                onPlayPause: () => _run(() => snap?.isPlaying == true ? _room.pause() : _room.play()),
                onSkip: (s) => _run(() => _room.skip(s)),
                onRestart: () => _run(_room.restart),
                onDragging: (ms) {
                  setState(() => _dragPreviewMs = ms);
                  _scheduleHide();
                },
                onSeek: (ms) {
                  setState(() => _dragPreviewMs = null);
                  _run(() => _room.seek(ms));
                },
                dragPreviewMs: _dragPreviewMs,
                onSettings: () => showPlayerSettings(context, pc: _pc, details: details, isOwner: isOwner, currentMediaId: snap?.mediaId),
                serverNow: _room.clock.serverNow,
              ),
            ),
          ),
        ],
      ),
    );
  }

  SubtitleViewConfiguration _subtitleConfig(SubtitleStyle s) {
    final color = Color(s.color);
    return SubtitleViewConfiguration(
      visible: s.visible,
      textAlign: TextAlign.center,
      padding: EdgeInsets.fromLTRB(16, 0, 16, s.bottomOffset),
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: s.fontSize,
        height: 1.5,
        fontWeight: FontWeight.w600,
        color: color,
        backgroundColor: Colors.black.withValues(alpha: s.backgroundOpacity),
        shadows: s.outline
            ? const [
                Shadow(blurRadius: 3, color: Colors.black),
                Shadow(offset: Offset(1, 1), blurRadius: 2, color: Colors.black),
                Shadow(offset: Offset(-1, -1), blurRadius: 2, color: Colors.black),
              ]
            : null,
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.isOwner});
  final bool isOwner;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(FLucideIcons.clapperboard, color: Colors.white54, size: 40),
          const SizedBox(height: Space.xs),
          Text(
            isOwner ? 'کیفیت یا قسمت را از تنظیمات پخش انتخاب کن.' : 'منتظر انتخاب فیلم توسط سازنده اتاق…',
            style: context.text.bodyMedium?.copyWith(color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

/// Shows "starting together in 0.4s" while a scheduled start is pending.
class _ScheduledStart extends StatefulWidget {
  const _ScheduledStart({required this.anchorAt, required this.clockNow});
  final int anchorAt;
  final int Function() clockNow;

  @override
  State<_ScheduledStart> createState() => _ScheduledStartState();
}

class _ScheduledStartState extends State<_ScheduledStart> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      if (widget.anchorAt <= widget.clockNow()) {
        _t?.cancel();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.anchorAt - widget.clockNow();
    if (left <= 0) return const SizedBox.shrink();
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: Colors.black54, borderRadius: Radii.pill),
        child: Text('شروع هم‌زمان…', style: context.text.labelLarge?.copyWith(color: Colors.white)),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.pc,
    required this.snapshot,
    required this.isOwner,
    required this.busy,
    required this.title,
    required this.fullscreen,
    required this.onToggleFullscreen,
    required this.onPlayPause,
    required this.onSkip,
    required this.onRestart,
    required this.onDragging,
    required this.onSeek,
    required this.dragPreviewMs,
    required this.onSettings,
    required this.serverNow,
  });

  final PlayerController pc;
  final PlaybackSnapshot? snapshot;
  final bool isOwner;
  final bool busy;
  final String title;
  final bool fullscreen;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onPlayPause;
  final ValueChanged<int> onSkip;
  final VoidCallback onRestart;
  final ValueChanged<int> onDragging;
  final ValueChanged<int> onSeek;
  final int? dragPreviewMs;
  final VoidCallback onSettings;
  final int Function() serverNow;

  @override
  Widget build(BuildContext context) {
    final playing = snapshot?.isPlaying ?? false;
    final hasMedia = snapshot?.mediaId != null;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xAA000000), Colors.transparent, Colors.transparent, Color(0xCC000000)],
          stops: [0, .3, .6, 1],
        ),
      ),
      child: SafeArea(
        left: fullscreen,
        right: fullscreen,
        top: fullscreen,
        bottom: fullscreen,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                      child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleSmall?.copyWith(color: Colors.white)),
                    ),
                  ),
                  if (!isOwner) const _Badge(label: 'تماشاگر', icon: FLucideIcons.eye),
                  CircleIconButton(icon: FLucideIcons.settings2, tooltip: 'تنظیمات پخش', filled: false, color: Colors.white, onPressed: onSettings),
                  CircleIconButton(
                    icon: fullscreen ? FLucideIcons.minimize : FLucideIcons.maximize,
                    tooltip: fullscreen ? 'خروج از تمام‌صفحه' : 'تمام‌صفحه',
                    filled: false,
                    color: Colors.white,
                    onPressed: onToggleFullscreen,
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (hasMedia)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleIconButton(icon: FLucideIcons.rotateCcw, tooltip: 'شروع از ابتدا', color: Colors.white, onPressed: isOwner ? onRestart : null, size: 40),
                  const SizedBox(width: Space.sm),
                  CircleIconButton(icon: FLucideIcons.rewind, tooltip: '۱۰ ثانیه عقب', color: Colors.white, onPressed: () => onSkip(-10), size: 46),
                  const SizedBox(width: Space.sm),
                  _PlayButton(playing: playing, busy: busy, enabled: isOwner, onPressed: onPlayPause),
                  const SizedBox(width: Space.sm),
                  CircleIconButton(icon: FLucideIcons.fastForward, tooltip: '۱۰ ثانیه جلو', color: Colors.white, onPressed: () => onSkip(10), size: 46),
                  const SizedBox(width: Space.sm + 40),
                ],
              ),
              ),
            const Spacer(),
            if (hasMedia)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.xs),
                child: StreamBuilder<Duration>(
                  stream: pc.player.stream.position,
                  builder: (context, pos) {
                    final durMs = pc.player.state.duration.inMilliseconds > 0 ? pc.player.state.duration.inMilliseconds : (snapshot?.durationMs ?? 0);
                    final cur = dragPreviewMs ?? (snapshot == null ? 0 : snapshot!.positionAt(serverNow()));
                    return Column(
                      children: [
                        SeekBar(
                          positionMs: cur,
                          durationMs: durMs,
                          bufferedMs: pc.player.state.buffer.inMilliseconds,
                          enabled: isOwner,
                          onChanged: onDragging,
                          onChangeEnd: onSeek,
                        ),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(
                            children: [
                              Text(Fa.duration(Duration(milliseconds: cur)), style: context.text.labelSmall?.copyWith(color: Colors.white)),
                              const Spacer(),
                              Text(Fa.duration(Duration(milliseconds: durMs)), style: context.text.labelSmall?.copyWith(color: Colors.white70)),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.playing, required this.busy, required this.enabled, required this.onPressed});
  final bool playing;
  final bool busy;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: playing ? 'توقف برای همه' : 'پخش برای همه',
      child: GestureDetector(
        onTap: onPressed,
        child: AnimatedContainer(
          duration: Motion.fast,
          width: 66,
          height: 66,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: enabled ? p.brandGradient : null, color: enabled ? null : Colors.white24),
          child: busy
              ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : AnimatedSwitcher(
                  duration: Motion.fast,
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: Icon(playing ? FLucideIcons.pause : FLucideIcons.play, key: ValueKey(playing), color: Colors.white, size: 30),
                ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 4),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: Colors.white12, borderRadius: Radii.pill),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.white70),
        const SizedBox(width: 4),
        Text(label, style: context.text.labelSmall?.copyWith(color: Colors.white70)),
      ],
    ),
  );
}
