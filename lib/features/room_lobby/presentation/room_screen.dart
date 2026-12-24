import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/realtime/socket_client.dart';
import '../../../core/security/device_security.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../chat/presentation/chat_controller.dart';
import '../../chat/presentation/chat_panel.dart';
import '../../playlist/presentation/playlist_panel.dart';
import '../../rooms/presentation/room_controller.dart';
import '../../video_player/presentation/player_providers.dart';
import 'widgets/members_panel.dart';
import 'widgets/room_info_panel.dart';

/// Room: synchronized player + chat, members, playlist and room info.
///
/// The player lives under a [GlobalKey] so switching portrait ⇄ fullscreen re-parents it without recreating the
/// native player, and the chat input/keyboard never rebuilds it.
class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({super.key});

  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> with SingleTickerProviderStateMixin {
  final _playerKey = GlobalKey();
  late final TabController _tabs = TabController(length: 4, vsync: this);
  bool _fullscreen = false;
  bool _sideChat = false;
  bool _captured = false;
  StreamSubscription<bool>? _captureSub;
  // kept for dispose(), where ref may no longer be used
  late final DeviceSecurity _security = ref.read(deviceSecurityProvider);

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      final chat = ref.read(chatControllerProvider.notifier);
      chat.visible = _tabs.index == 0;
      if (chat.visible) chat.markRead();
    });
    ref.read(chatControllerProvider.notifier).visible = true;
    _security; // resolve while ref is usable
    unawaited(_applyCaptureProtection());
  }

  Future<void> _applyCaptureProtection() async {
    final sec = _security;
    final on = ref.read(captureProtectionProvider);
    await sec.setSecure(on);
    if (on) {
      _captured = await sec.isCaptured();
      _captureSub = sec.captureState().listen((c) {
        if (mounted) setState(() => _captured = c);
      });
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _captureSub?.cancel();
    unawaited(_security.setSecure(false));
    _exitFullscreen(updateState: false);
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _enterFullscreen() async {
    setState(() => _fullscreen = true);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }

  Future<void> _exitFullscreen({bool updateState = true}) async {
    if (updateState && mounted) setState(() => _fullscreen = false);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }

  void _toggleFullscreen() => _fullscreen ? _exitFullscreen() : _enterFullscreen();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final state = ref.watch(roomControllerProvider);
    final risk = ref.watch(deviceRiskProvider).value;

    ref.listen(roomControllerProvider.select((s) => s.ended), (_, ended) {
      if (ended != null) unawaited(_exitFullscreen());
    });

    if (state.ended != null) return _Ended(reason: state.ended!);
    final room = state.room;
    if (room == null) {
      return Scaffold(
        appBar: AppBar(),
        body: StateView(
          illustration: Illustrations.emptyRooms,
          title: 'در اتاقی نیستی',
          action: AppButton.soft(label: 'بازگشت', expand: false, onPressed: () => context.go(Routes.home)),
        ),
      );
    }

    Widget player = KeyedSubtree(
      key: _playerKey,
      child: risk != null && risk.isCritical
          ? const _Blocked()
          : ref.watch(roomPlayerBuilderProvider)(_fullscreen, _toggleFullscreen),
    );
    if (_captured) {
      player = Stack(
        fit: StackFit.expand,
        children: [
          player,
          ColoredBox(
            color: Colors.black,
            child: Center(child: Text('ضبط یا نمایش صفحه فعال است؛ تصویر پنهان شد.', style: context.text.bodyMedium?.copyWith(color: Colors.white70))),
          ),
        ],
      );
    }

    return PopScope(
      canPop: !_fullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _fullscreen) _exitFullscreen();
      },
      child: OrientationBuilder(
        builder: (context, orientation) {
          final landscape = orientation == Orientation.landscape || _fullscreen;
          if (landscape) {
            return Scaffold(
              backgroundColor: Colors.black,
              resizeToAvoidBottomInset: false,
              body: LayoutBuilder(
                builder: (context, c) {
                  final panelW = (c.maxWidth * .38).clamp(280.0, 380.0);
                  return Stack(
                    children: [
                      Positioned.fill(child: player),
                      AnimatedPositionedDirectional(
                        duration: Motion.normal,
                        curve: Motion.curve,
                        top: 0,
                        bottom: 0,
                        end: _sideChat ? 0 : -panelW,
                        width: panelW,
                        child: Material(
                          color: p.surface.withValues(alpha: .96),
                          child: SafeArea(left: false, right: false, child: const ChatPanel(compact: true)),
                        ),
                      ),
                      PositionedDirectional(
                        top: MediaQuery.paddingOf(context).top + Space.xs,
                        start: Space.xs,
                        child: _ChatToggle(open: _sideChat, onTap: () => setState(() => _sideChat = !_sideChat)),
                      ),
                    ],
                  );
                },
              ),
            );
          }
          return Scaffold(
            resizeToAvoidBottomInset: true,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _TopBar(name: room.name, socket: state.socket),
                  AspectRatio(aspectRatio: 16 / 9, child: player),
                  // borderless pill tabs on the page background (no underline, no divider)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Space.sm, Space.sm, Space.sm, Space.xxs),
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.all(Space.xxs),
                      decoration: BoxDecoration(color: p.surface, borderRadius: Radii.pill),
                      child: TabBar(
                        controller: _tabs,
                        labelStyle: context.text.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                        unselectedLabelStyle: context.text.labelMedium,
                        labelPadding: EdgeInsets.zero,
                        tabs: [
                          Tab(child: _TabLabel(label: 'گفتگو', count: ref.watch(chatControllerProvider.select((c) => c.unread)))),
                          Tab(child: _TabLabel(label: 'اعضا', count: state.requests.length, highlight: true)),
                          const Tab(text: 'صف پخش'),
                          const Tab(text: 'اتاق'),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabs,
                      children: const [ChatPanel(), MembersPanel(), PlaylistPanel(), RoomInfoPanel()],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.name, required this.socket});
  final String name;
  final SocketStatus socket;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (label, color) = switch (socket) {
      SocketStatus.connected => ('متصل', p.success),
      SocketStatus.connecting || SocketStatus.reconnecting => ('در حال اتصال…', p.warning),
      _ => ('قطع', p.danger),
    };
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          const BackButton(),
          Expanded(child: Text(name, style: context.text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Semantics(
            liveRegion: true,
            label: 'وضعیت اتصال: $label',
            child: Container(
              margin: const EdgeInsetsDirectional.only(end: Space.md),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: Radii.pill),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                  const SizedBox(width: 5),
                  Text(label, style: context.text.labelSmall?.copyWith(color: color)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({required this.label, required this.count, this.highlight = false});
  final String label;
  final int count;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // count sits inline after the label (a corner badge would cover the text inside the compact pill tabs)
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
        if (count > 0) ...[
          const SizedBox(width: 4),
          Container(
            constraints: const BoxConstraints(minWidth: 18),
            height: 18,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: highlight ? p.primary : p.surfaceHighest, borderRadius: Radii.pill),
            child: Text(Fa.digits(count), style: context.text.labelSmall?.copyWith(color: highlight ? p.onPrimary : p.textPrimary, height: 1)),
          ),
        ],
      ],
    );
  }
}

class _ChatToggle extends ConsumerWidget {
  const _ChatToggle({required this.open, required this.onTap});
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(chatControllerProvider.select((c) => c.unread));
    return Badge(
      isLabelVisible: !open && unread > 0,
      label: Text('$unread'),
      child: CircleIconButton(icon: open ? FLucideIcons.x : FLucideIcons.messageCircle, tooltip: open ? 'بستن گفتگو' : 'گفتگو', color: Colors.white, onPressed: onTap),
    );
  }
}

class _Ended extends ConsumerWidget {
  const _Ended({required this.reason});
  final RoomEndReason reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (title, msg) = switch (reason) {
      RoomEndReason.kicked => ('از اتاق خارج شدید', 'سازنده اتاق شما را خارج کرد.'),
      RoomEndReason.left => ('از اتاق خارج شدید', null),
      RoomEndReason.ownerLeft => ('اتاق بسته شد', 'سازنده اتاق را ترک کرد.'),
      RoomEndReason.closed => ('اتاق بسته شد', 'اتاق به‌طور کامل حذف شد.'),
      RoomEndReason.admin => ('اتاق بسته شد', 'این اتاق توسط مدیریت بسته شد.'),
      RoomEndReason.expired => ('زمان اتاق به پایان رسید', 'اتاق به‌دلیل عدم فعالیت حذف شد.'),
    };
    return Scaffold(
      body: SafeArea(
        child: StateView(
          illustration: Illustrations.expired,
          title: title,
          message: msg,
          action: AppButton(
            label: 'بازگشت به خانه',
            expand: false,
            onPressed: () {
              ref.read(roomControllerProvider.notifier).acknowledgeEnd();
              context.go(Routes.home);
            },
          ),
        ),
      ),
    );
  }
}

class _Blocked extends StatelessWidget {
  const _Blocked();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Text(
          'به‌دلیل نشانه‌های دست‌کاری یا ابزارهای تزریق روی این دستگاه، پخش غیرفعال شد.',
          style: context.text.bodyMedium?.copyWith(color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}
