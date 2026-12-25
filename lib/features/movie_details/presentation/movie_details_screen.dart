import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/offline_queue.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/media_image.dart';
import '../../../core/widgets/surfaces.dart';
import '../../movies/domain/models.dart';
import '../../movies/presentation/providers.dart';
import '../../rooms/presentation/room_controller.dart';
import 'widgets/rating_sheet.dart';
import 'widgets/variant_list.dart';

class MovieDetailsScreen extends ConsumerWidget {
  const MovieDetailsScreen({super.key, required this.movieId, this.heroTag});
  final String movieId;
  final String? heroTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(movieDetailsProvider(movieId));
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(leading: const BackButton()),
      body: details.when(
        loading: () => _Loading(heroTag: heroTag),
        error: (e, _) => SafeArea(child: ErrorView(error: e, onRetry: () => ref.invalidate(movieDetailsProvider(movieId)))),
        data: (d) => _Body(d: d, heroTag: heroTag),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({this.heroTag});
  final String? heroTag;

  @override
  Widget build(BuildContext context) => const Center(child: BrandSpinner(size: 44));
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.d, this.heroTag});
  final MovieDetails d;
  final String? heroTag;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  late bool _fav = widget.d.favorite;
  late int? _rating = widget.d.myRating;
  bool _expanded = false;

  Future<void> _toggleFav() async {
    final next = !_fav;
    setState(() => _fav = next);
    try {
      final done = await ref.read(offlineQueueProvider).runOrQueue(
        QueuedOp(key: 'fav:${widget.d.id}', method: next ? 'POST' : 'DELETE', path: '/movies/${widget.d.id}/favorite', createdAt: DateTime.now()),
      );
      if (mounted) showAppToast(context, done ? (next ? 'به علاقه‌مندی‌ها اضافه شد.' : 'از علاقه‌مندی‌ها حذف شد.') : 'پس از اتصال ذخیره می‌شود.', success: done);
    } on AppFailure catch (f) {
      setState(() => _fav = !next);
      if (mounted) showFailure(context, f);
    }
  }

  Future<void> _rate() async {
    final score = await showRatingSheet(context, initial: _rating);
    if (score == null) return;
    final prev = _rating;
    setState(() => _rating = score);
    try {
      await ref.read(offlineQueueProvider).runOrQueue(
        QueuedOp(key: 'rate:${widget.d.id}', method: 'POST', path: '/movies/${widget.d.id}/rating', body: {'score': score}, createdAt: DateTime.now()),
      );
    } on AppFailure catch (f) {
      setState(() => _rating = prev);
      if (mounted) showFailure(context, f);
    }
  }

  void _createRoom({String? mediaId}) {
    final inRoom = ref.read(roomControllerProvider).room != null;
    if (inRoom) {
      showAppToast(context, 'شما هم‌اکنون در یک اتاق هستید. ابتدا از آن خارج شوید.');
      context.go(Routes.rooms);
      return;
    }
    context.push(Routes.createRoom(widget.d.id, mediaId: mediaId));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final d = widget.d;
    final size = MediaQuery.sizeOf(context);
    final backdropH = (size.height * .52).clamp(320.0, 560.0);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SizedBox(
            height: backdropH,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(tag: widget.heroTag ?? 'poster-detail-${d.id}', child: MediaImage(url: d.backdrop.isEmpty ? d.poster : d.backdrop, radius: BorderRadius.zero)),
                DecoratedBox(decoration: BoxDecoration(gradient: p.isDark ? p.posterScrim : p.cinemaScrim)),
                if (!p.isDark)
                  // soft hand-off from the dark hero into the light page
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -1,
                    height: 18,
                    child: DecoratedBox(
                      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.background.withValues(alpha: 0), p.background])),
                    ),
                  ),
                PositionedDirectional(
                  start: Space.md,
                  end: Space.md,
                  bottom: p.isDark ? Space.md : Space.lg,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.title, style: context.text.displayMedium?.copyWith(color: Colors.white), maxLines: 3, overflow: TextOverflow.ellipsis),
                      if (d.originalTitle.isNotEmpty && d.originalTitle != d.title)
                        Text(d.originalTitle, style: context.text.bodyMedium?.copyWith(color: Colors.white70), textDirection: TextDirection.ltr),
                      const SizedBox(height: Space.xs),
                      // One quiet meta line instead of a row of chips.
                      Text.rich(
                        TextSpan(
                          style: context.text.labelLarge?.copyWith(color: Colors.white70, fontWeight: FontWeight.w500),
                          children: [
                            if (d.imdb.isNotEmpty && d.imdb != '0') ...[
                              WidgetSpan(alignment: PlaceholderAlignment.middle, child: Icon(FLucideIcons.star, size: 14, color: p.gold)),
                              TextSpan(text: ' ${Fa.digits(d.imdb)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ],
                            TextSpan(
                              text: [
                                if (d.imdb.isNotEmpty && d.imdb != '0') '',
                                if (d.year.isNotEmpty) Fa.digits(d.year),
                                if (d.age.isNotEmpty) d.age,
                                if (d.isSeries) '${Fa.digits(d.seasons.length)} فصل',
                                if (d.hasDub) 'دوبله',
                                if (d.hasSub) 'زیرنویس',
                                if (d.ratingAvg != null) 'کاربران ${Fa.digits(d.ratingAvg)}',
                              ].join('  ·  '),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverReadableWidth(
          maxWidth: 900,
          sliver: SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.md),
          sliver: SliverList.list(
            children: [
              Row(
                children: [
                  Expanded(child: AppButton(label: 'ساخت اتاق و تماشا', icon: FLucideIcons.users, onPressed: _createRoom)),
                  const SizedBox(width: Space.xs),
                  CircleIconButton(icon: _fav ? FLucideIcons.heartOff : FLucideIcons.heart, color: _fav ? p.primary : null, tooltip: _fav ? 'حذف از علاقه‌مندی‌ها' : 'افزودن به علاقه‌مندی‌ها', onPressed: _toggleFav),
                  CircleIconButton(icon: FLucideIcons.star, color: _rating != null ? p.gold : null, tooltip: 'امتیاز دادن', onPressed: _rate),
                ],
              ),
              if (_rating != null) Padding(padding: const EdgeInsets.only(top: Space.xs), child: Text('امتیاز شما: ${Fa.digits(_rating)} از ۱۰', style: context.text.labelMedium?.copyWith(color: p.gold))),
              if (d.genres.isNotEmpty) ...[
                const SizedBox(height: Space.md),
                Wrap(spacing: 6, runSpacing: 6, children: [for (final g in d.genres) Pill(label: g, color: p.link, background: p.primary.withValues(alpha: p.isDark ? .18 : .1))]),
              ],
              if (d.description.isNotEmpty) ...[
                const SectionHeader(title: 'خلاصه داستان', padding: EdgeInsets.only(top: Space.lg, bottom: Space.xs)),
                AnimatedSize(
                  duration: Motion.normal,
                  alignment: Alignment.topCenter,
                  child: Text(d.description, style: context.text.bodyLarge, maxLines: _expanded ? null : 4, overflow: _expanded ? null : TextOverflow.ellipsis),
                ),
                if (d.description.length > 180)
                  Align(alignment: AlignmentDirectional.centerStart, child: AppButton.ghost(label: _expanded ? 'بستن' : 'ادامه', onPressed: () => setState(() => _expanded = !_expanded))),
              ],
              const SizedBox(height: Space.sm),
              _Meta(d: d),
              SectionHeader(title: d.isSeries ? 'فصل‌ها و قسمت‌ها' : 'نسخه‌ها و کیفیت‌ها', padding: const EdgeInsets.only(top: Space.lg, bottom: Space.xs)),
              VariantList(details: d, actionLabel: 'ساخت اتاق با این نسخه', onSelect: (v) => _createRoom(mediaId: v.mediaId)),
              SectionHeader(
                title: 'نظرات (${Fa.digits(d.commentCount)})',
                actionLabel: 'مشاهده و نوشتن',
                onAction: () => context.push(Routes.comments(d.id)),
                padding: const EdgeInsets.only(top: Space.lg, bottom: Space.xs),
              ),
              SizedBox(height: MediaQuery.paddingOf(context).bottom + Space.xxl),
            ],
          ),
        ),
        ),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.d});
  final MovieDetails d;

  @override
  Widget build(BuildContext context) {
    final rows = [
      if (d.director.isNotEmpty) ('کارگردان', d.director),
      if (d.cast.isNotEmpty) ('بازیگران', d.cast),
      if (d.country.isNotEmpty) ('کشور', d.country),
      for (final n in d.notes) ('', n),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    final p = context.palette;
    // Telegram "info" rows: value on top, muted label under it, no card chrome.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (k, v) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v, style: context.text.bodyMedium?.copyWith(color: p.textPrimary)),
                if (k.isNotEmpty) Text(k, style: context.text.labelSmall?.copyWith(color: p.textMuted)),
              ],
            ),
          ),
      ],
    );
  }
}
