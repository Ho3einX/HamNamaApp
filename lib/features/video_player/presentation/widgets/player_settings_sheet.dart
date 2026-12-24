import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../movies/domain/models.dart';
import '../../../rooms/presentation/room_controller.dart';
import '../../domain/subtitle_style.dart';
import '../player_controller.dart';
import '../player_providers.dart';

Future<void> showPlayerSettings(BuildContext context, {required PlayerController pc, required MovieDetails? details, required bool isOwner, required String? currentMediaId}) =>
    showAppSheet<void>(
      context,
      title: 'تنظیمات پخش',
      builder: (_) => _PlayerSettings(pc: pc, details: details, isOwner: isOwner, currentMediaId: currentMediaId),
    );

class _PlayerSettings extends ConsumerStatefulWidget {
  const _PlayerSettings({required this.pc, required this.details, required this.isOwner, required this.currentMediaId});
  final PlayerController pc;
  final MovieDetails? details;
  final bool isOwner;
  final String? currentMediaId;

  @override
  ConsumerState<_PlayerSettings> createState() => _PlayerSettingsState();
}

class _PlayerSettingsState extends ConsumerState<_PlayerSettings> {
  double _volume = 1;

  @override
  void initState() {
    super.initState();
    _volume = widget.pc.player.state.volume / 100;
  }

  String _trackLabel(String? title, String? lang, String id) {
    final parts = [if (title != null && title.isNotEmpty) title, if (lang != null && lang.isNotEmpty) lang.toUpperCase()];
    return parts.isEmpty ? 'ترک ${Fa.digits(id)}' : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final sub = ref.watch(subtitleStyleProvider);
    final subCtrl = ref.read(subtitleStyleProvider.notifier);
    final tracks = widget.pc.player.state.tracks;
    final cur = widget.pc.player.state.track;
    final audio = tracks.audio.where((t) => t.id != 'auto' && t.id != 'no').toList();
    final subs = tracks.subtitle.where((t) => t.id != 'auto' && t.id != 'no').toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.isOwner && widget.details != null) ...[
            _Title('کیفیت و نسخه (برای همه)'),
            _QualityPicker(details: widget.details!, current: widget.currentMediaId),
            const SizedBox(height: Space.md),
          ],
          if (widget.isOwner) ...[
            _Title('سرعت پخش (برای همه)'),
            Wrap(
              spacing: Space.xs,
              children: [
                for (final r in const [0.75, 1.0, 1.25, 1.5])
                  ChoiceChip(
                    label: Text('${Fa.digits(r)}×'),
                    selected: (ref.watch(roomControllerProvider.select((s) => s.playback?.rate)) ?? 1) == r,
                    onSelected: (_) async {
                      try {
                        await ref.read(roomControllerProvider.notifier).setRate(r);
                      } on AppFailure catch (f) {
                        if (context.mounted) showFailure(context, f);
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: Space.md),
          ],
          _Title('صدا'),
          if (audio.isEmpty)
            Text('ترک صوتی دیگری در این فایل نیست.', style: context.text.bodySmall)
          else
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final t in audio)
                  ChoiceChip(
                    label: Text(_trackLabel(t.title, t.language, t.id)),
                    selected: cur.audio.id == t.id,
                    onSelected: (_) async {
                      await widget.pc.selectAudio(t);
                      setState(() {});
                    },
                  ),
              ],
            ),
          Row(
            children: [
              Icon(_volume == 0 ? FLucideIcons.volumeX : FLucideIcons.volume2, color: p.textSecondary),
              Expanded(
                child: Slider(
                  value: _volume,
                  label: 'صدا',
                  onChanged: (v) {
                    setState(() => _volume = v);
                    widget.pc.setVolume(v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          _Title('زیرنویس (فقط برای شما)'),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              ChoiceChip(
                label: const Text('خاموش'),
                selected: !sub.visible || cur.subtitle.id == 'no',
                onSelected: (_) async {
                  await widget.pc.selectSubtitle(SubtitleTrack.no());
                  await subCtrl.update(sub.copyWith(visible: false));
                  setState(() {});
                },
              ),
              for (final t in subs)
                ChoiceChip(
                  label: Text(_trackLabel(t.title, t.language, t.id)),
                  selected: sub.visible && cur.subtitle.id == t.id,
                  onSelected: (_) async {
                    await widget.pc.selectSubtitle(t);
                    await subCtrl.update(sub.copyWith(visible: true));
                    setState(() {});
                  },
                ),
            ],
          ),
          if (subs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Space.xs),
              child: Text(
                widget.details?.hasSub == true ? 'زیرنویس این نسخه چسبیده (سخت) است یا هنوز شناسایی نشده.' : 'این فایل زیرنویس داخلی ندارد.',
                style: context.text.bodySmall,
              ),
            ),
          const SizedBox(height: Space.sm),
          _SubtitleStyleEditor(style: sub, onChanged: subCtrl.update),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: Space.xs, top: Space.xs), child: Text(text, style: context.text.titleSmall));
}

class _QualityPicker extends ConsumerWidget {
  const _QualityPicker({required this.details, required this.current});
  final MovieDetails details;
  final String? current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final variants = details.allVariants.toList();
    // Keep the list short: same episode as the current one (quality/version switch) first.
    (MediaVariant, Season?, Episode?)? curHit;
    for (final v in variants) {
      if (v.$1.mediaId == current) curHit = v;
    }
    final sameEpisode = curHit == null
        ? variants.take(12).toList()
        : variants.where((v) => v.$2?.season == curHit!.$2?.season && v.$3?.number == curHit.$3?.number).toList();
    return Wrap(
      spacing: Space.xs,
      runSpacing: Space.xs,
      children: [
        for (final (v, _, _) in sameEpisode)
          ChoiceChip(
            label: Text([v.qualityLabel, if (v.modeLabel.isNotEmpty) v.modeLabel, if (v.size.isNotEmpty) Fa.digits(v.size)].join(' · ')),
            selected: v.mediaId == current,
            onSelected: (_) async {
              try {
                await ref.read(roomControllerProvider.notifier).changeMedia(v.mediaId);
                if (context.mounted) Navigator.of(context).pop();
              } on AppFailure catch (f) {
                if (context.mounted) showFailure(context, f);
              }
            },
          ),
      ],
    );
  }
}

class _SubtitleStyleEditor extends StatelessWidget {
  const _SubtitleStyleEditor({required this.style, required this.onChanged});
  final SubtitleStyle style;
  final ValueChanged<SubtitleStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.black, borderRadius: Radii.card),
          child: Text(
            'نمونهٔ زیرنویس',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: style.fontSize * .8,
              color: Color(style.color),
              backgroundColor: Colors.black.withValues(alpha: style.backgroundOpacity),
              shadows: style.outline ? const [Shadow(blurRadius: 3, color: Colors.black)] : null,
            ),
          ),
        ),
        _row(context, 'اندازه', Slider(value: style.fontSize, min: 14, max: 40, divisions: 13, onChanged: (v) => onChanged(style.copyWith(fontSize: v)))),
        _row(
          context,
          'رنگ',
          Wrap(
            spacing: Space.xs,
            children: [
              for (final c in SubtitleStyle.colors)
                Semantics(
                  button: true,
                  selected: style.color == c,
                  label: 'رنگ زیرنویس',
                  child: GestureDetector(
                    onTap: () => onChanged(style.copyWith(color: c)),
                    // selection shown by a check mark and size, not a ring
                    child: AnimatedContainer(
                      duration: Motion.fast,
                      width: style.color == c ? 34 : 28,
                      height: style.color == c ? 34 : 28,
                      decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle, boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6)]),
                      child: style.color == c ? Icon(FLucideIcons.check, size: 16, color: Color(c).computeLuminance() > .5 ? Colors.black : Colors.white) : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
        _row(context, 'پس‌زمینه', Slider(value: style.backgroundOpacity, onChanged: (v) => onChanged(style.copyWith(backgroundOpacity: v)))),
        _row(context, 'فاصله از پایین', Slider(value: style.bottomOffset, min: 0, max: 160, onChanged: (v) => onChanged(style.copyWith(bottomOffset: v)))),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text('حاشیهٔ دور متن', style: context.text.bodyMedium),
          value: style.outline,
          onChanged: (v) => onChanged(style.copyWith(outline: v)),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, Widget child) => Row(
    children: [
      SizedBox(width: 92, child: Text(label, style: context.text.bodyMedium)),
      Expanded(child: child),
    ],
  );
}
