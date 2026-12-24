import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/surfaces.dart';
import '../../../movies/domain/models.dart';

/// Movie versions or series seasons/episodes with their qualities. Subtitle/audio badges are honest:
/// "زیرنویس چسبیده" (burned-in), "زیرنویس داخلی" (selectable track), "دوبله"; the real tracks are listed by
/// the player after the server probes the file.
class VariantList extends StatefulWidget {
  const VariantList({super.key, required this.details, required this.onSelect, this.actionLabel = 'انتخاب', this.selectedMediaId});
  final MovieDetails details;
  final ValueChanged<MediaVariant> onSelect;
  final String actionLabel;
  final String? selectedMediaId;

  @override
  State<VariantList> createState() => _VariantListState();
}

class _VariantListState extends State<VariantList> {
  int _season = 0;

  @override
  Widget build(BuildContext context) {
    final d = widget.details;
    if (!d.isSeries) {
      if (d.movieLinks.isEmpty) return Text('فعلاً نسخه‌ای برای پخش موجود نیست.', style: context.text.bodyMedium);
      return Column(children: [for (final v in d.movieLinks) _VariantTile(v: v, onTap: () => widget.onSelect(v), selected: v.mediaId == widget.selectedMediaId)]);
    }
    if (d.seasons.isEmpty) return Text('فعلاً قسمتی برای پخش موجود نیست.', style: context.text.bodyMedium);
    final s = d.seasons[_season.clamp(0, d.seasons.length - 1)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: d.seasons.length,
            separatorBuilder: (_, _) => const SizedBox(width: Space.xs),
            itemBuilder: (_, i) {
              final ss = d.seasons[i];
              return ChoiceChip(
                label: Text('فصل ${Fa.digits(ss.season)}${ss.modeLabel.isNotEmpty ? ' · ${ss.modeLabel}' : ''}'),
                selected: i == _season,
                onSelected: (_) => setState(() => _season = i),
              );
            },
          ),
        ),
        const SizedBox(height: Space.sm),
        for (final e in s.episodes)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.label.isNotEmpty ? Fa.digits(e.label.replaceAll(RegExp(r'\s+'), ' ')) : 'قسمت ${Fa.digits(e.number)}', style: context.text.titleSmall),
                  const SizedBox(height: Space.xs),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final v in e.variants)
                        ActionChip(
                          avatar: Icon(FLucideIcons.play, size: 14, color: v.mediaId == widget.selectedMediaId ? context.palette.primary : context.palette.textSecondary),
                          label: Text(v.qualityLabel + (v.size.isNotEmpty ? ' · ${Fa.digits(v.size)}' : '')),
                          onPressed: () => widget.onSelect(v),
                          backgroundColor: v.mediaId == widget.selectedMediaId ? context.palette.primary.withValues(alpha: context.palette.isDark ? .22 : .14) : context.palette.surfaceHighest,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _VariantTile extends StatelessWidget {
  const _VariantTile({required this.v, required this.onTap, required this.selected});
  final MediaVariant v;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final subtitle = switch (v.subtitle) {
      'burned' => 'زیرنویس چسبیده',
      'embedded' => 'زیرنویس داخلی',
      _ => v.audio == 'dubbed' ? 'دوبله فارسی' : 'زبان اصلی',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: SurfaceCard(
        onTap: onTap,
        color: selected ? p.primary.withValues(alpha: p.isDark ? .18 : .10) : null,
        child: Row(
          children: [
            Container(
              width: 52,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: selected ? p.primary : p.surfaceHighest, borderRadius: const BorderRadius.all(Radius.circular(Radii.sm))),
              child: Text(Fa.digits(v.quality.isEmpty ? '؟' : v.quality), style: context.text.titleSmall?.copyWith(color: selected ? p.onPrimary : p.textPrimary)),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text([v.modeLabel, subtitle].where((e) => e.isNotEmpty).toSet().join(' · '), style: context.text.titleSmall),
                  Text([if (v.size.isNotEmpty) Fa.digits(v.size), v.container.toUpperCase()].join(' · '), style: context.text.labelSmall),
                ],
              ),
            ),
            Icon(FLucideIcons.chevronLeft, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}
