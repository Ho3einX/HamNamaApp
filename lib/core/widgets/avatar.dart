import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../features/authentication/domain/user.dart';
import '../services/providers.dart';

/// Decrypted custom avatar bytes, cached in memory per (user, version). Never written to disk in plain form.
final customAvatarProvider = FutureProvider.family<Uint8List?, (String, int)>((ref, key) async {
  ref.keepAlive();
  final b64 = await ref.watch(authRepositoryProvider).avatarData(key.$1);
  return b64 == null ? null : base64Decode(b64);
});

String presetAsset(String id) => 'assets/avatars/$id.svg';

class UserAvatar extends ConsumerWidget {
  const UserAvatar({super.key, required this.user, this.size = 40, this.ring = false, this.online});
  final PublicUser? user;
  final double size;
  final bool ring;
  final bool? online;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final a = user?.avatar;
    Widget img;
    if (a != null && a.custom && user != null) {
      final bytes = ref.watch(customAvatarProvider((user!.id, a.version)));
      img = bytes.maybeWhen(
        data: (b) => b == null ? _initial(p) : Image.memory(b, fit: BoxFit.cover, width: size, height: size, cacheWidth: (size * 3).round(), gaplessPlayback: true),
        orElse: () => _initial(p),
      );
    } else if (a?.presetId != null && RegExp(r'^preset-\d{2}$').hasMatch(a!.presetId!)) {
      img = SvgPicture.asset(presetAsset(a.presetId!), width: size, height: size, fit: BoxFit.cover);
    } else {
      img = _initial(p);
    }
    final circle = SizedBox(
      width: size,
      height: size,
      // [ring] is kept for API compatibility; the flat design draws no outline around avatars.
      child: ClipOval(child: ColoredBox(color: p.surfaceHighest, child: img)),
    );
    return Semantics(
      label: user?.displayName ?? 'کاربر',
      image: true,
      child: online == null
          ? circle
          : Stack(
              clipBehavior: Clip.none,
              children: [
                circle,
                PositionedDirectional(
                  end: 0,
                  bottom: 0,
                  child: Container(
                    width: size * .28,
                    height: size * .28,
                    decoration: BoxDecoration(
                      color: online! ? p.success : p.textMuted,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.surface, width: 2),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _initial(AppPalette p) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _peerColors[(user?.id.hashCode ?? 0).abs() % _peerColors.length]),
    ),
    child: Text(user?.initial ?? '؟', style: TextStyle(color: p.onPrimary, fontWeight: FontWeight.w700, fontSize: size * .4)),
  );

  /// Telegram's peer gradients for letter avatars.
  static const _peerColors = [
    [Color(0xFFFF885E), Color(0xFFFF516A)],
    [Color(0xFFFFCD6A), Color(0xFFFFA85C)],
    [Color(0xFF82B1FF), Color(0xFF665FFF)],
    [Color(0xFFA0DE7E), Color(0xFF54CB68)],
    [Color(0xFF53EDD6), Color(0xFF28C9B7)],
    [Color(0xFF72D5FD), Color(0xFF2A9EF1)],
    [Color(0xFFE0A2F3), Color(0xFFD669ED)],
  ];
}
