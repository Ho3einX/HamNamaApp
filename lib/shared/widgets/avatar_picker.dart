import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forui/forui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/services/providers.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/feedback.dart';

/// Presets come from the server; the same 16 artworks ship with the app, so the picker still works if the list
/// cannot be fetched (e.g. an older backend that requires a completed profile for this route).
final avatarPresetsProvider = FutureProvider<List<String>>((ref) async {
  try {
    final list = await ref.watch(authRepositoryProvider).avatarPresets();
    if (list.isNotEmpty) return list;
  } on Object catch (_) {}
  return [for (var i = 1; i <= 16; i++) 'preset-${i.toString().padLeft(2, '0')}'];
});

/// Selected avatar: a server preset id, or a custom image (sent to the server, which re-encodes and encrypts it).
class AvatarChoice {
  const AvatarChoice.preset(this.presetId) : bytes = null;
  const AvatarChoice.custom(this.bytes) : presetId = null;
  final String? presetId;
  final Uint8List? bytes;
  String? get base64 => bytes == null ? null : base64Encode(bytes!);
}

class AvatarPicker extends ConsumerWidget {
  const AvatarPicker({super.key, required this.value, required this.onChanged});
  final AvatarChoice? value;
  final ValueChanged<AvatarChoice> onChanged;

  Future<void> _pick(BuildContext context) async {
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, imageQuality: 85, requestFullMetadata: false);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (bytes.length > 3 * 1024 * 1024) {
        if (context.mounted) showAppToast(context, 'حجم تصویر باید کمتر از ۳ مگابایت باشد.', error: true);
        return;
      }
      onChanged(AvatarChoice.custom(bytes));
    } catch (_) {
      if (context.mounted) showAppToast(context, 'دسترسی به گالری ممکن نشد.', error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final presets = ref.watch(avatarPresetsProvider);
    return presets.when(
      loading: () => const SizedBox(height: 120, child: LoadingView()),
      error: (e, _) => ErrorView(error: e, compact: true, onRetry: () => ref.invalidate(avatarPresetsProvider)),
      data: (ids) => LayoutBuilder(
        builder: (context, c) {
          final cols = (c.maxWidth / 72).floor().clamp(4, 8);
          final items = <Widget>[
            _Tile(
              selected: value?.bytes != null,
              onTap: () => _pick(context),
              label: 'بارگذاری تصویر',
              child: value?.bytes != null
                  ? Image.memory(value!.bytes!, fit: BoxFit.cover)
                  : DecoratedBox(
                      decoration: BoxDecoration(color: p.surfaceHigh),
                      child: Icon(FLucideIcons.imagePlus, color: p.gold),
                    ),
            ),
            for (final id in ids.where((e) => RegExp(r'^preset-\d{2}$').hasMatch(e)))
              _Tile(
                selected: value?.presetId == id,
                onTap: () => onChanged(AvatarChoice.preset(id)),
                label: 'آواتار ${id.substring(7)}',
                child: SvgPicture.asset(presetAsset(id), fit: BoxFit.cover),
              ),
          ];
          return GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: Space.sm,
            crossAxisSpacing: Space.sm,
            children: items,
          );
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.selected, required this.onTap, required this.child, required this.label});
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.fast,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: selected ? p.brandGradient : null, color: selected ? null : p.divider),
          child: AnimatedScale(scale: selected ? 1 : .94, duration: Motion.fast, child: ClipOval(child: child)),
        ),
      ),
    );
  }
}
