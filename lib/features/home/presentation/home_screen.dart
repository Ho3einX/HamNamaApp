import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/shimmer.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../core/widgets/motion.dart';
import '../../authentication/presentation/session_controller.dart';
import '../../movies/presentation/providers.dart';
import '../../movies/presentation/widgets/movie_banner.dart';
import '../../movies/presentation/widgets/poster_card.dart';
import '../../rooms/presentation/widgets/active_room_card.dart';
import 'widgets/featured_carousel.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 5) return 'شب بخیر';
    if (h < 12) return 'صبح بخیر';
    if (h < 17) return 'روز بخیر';
    return 'عصر بخیر';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final feed = ref.watch(homeFeedProvider);
    final session = ref.watch(sessionProvider);
    final me = session is SignedIn ? session.me : null;
    return Scaffold(
      body: RefreshIndicator(
        color: p.link,
        onRefresh: () => ref.refresh(homeFeedProvider.future),
        child: CustomScrollView(
          slivers: [
            // Telegram-style header: solid surface bar, brand title, round icon actions. No search pill, no outlines.
            SliverAppBar(
              pinned: true,
              titleSpacing: Space.md,
              title: Row(
                children: [
                  GestureDetector(onTap: () => context.go(Routes.profile), child: UserAvatar(user: me?.profile, size: 36)),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('هم‌نما', style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        Text('${_greeting()}${me?.profile?.firstName == null ? '' : '، ${me!.profile!.firstName}'}', style: context.text.labelSmall?.copyWith(color: p.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                CircleIconButton(icon: FLucideIcons.search, tooltip: 'جستجوی فیلم و سریال', filled: false, onPressed: () => context.go(Routes.search)),
                CircleIconButton(icon: FLucideIcons.heart, tooltip: 'علاقه‌مندی‌ها', filled: false, onPressed: () => context.push(Routes.favorites)),
                const SizedBox(width: Space.xxs),
              ],
            ),
            const SliverToBoxAdapter(child: ActiveRoomCard()),
            ...feed.when(
              loading: () => [const SliverToBoxAdapter(child: _HomeSkeleton())],
              error: (e, _) => [SliverFillRemaining(hasScrollBody: false, child: ErrorView(error: e, onRetry: () => ref.invalidate(homeFeedProvider)))],
              data: (f) {
                if (f.sections.isEmpty) {
                  return [const SliverFillRemaining(hasScrollBody: false, child: StateView(illustration: Illustrations.noResults, title: 'فعلاً چیزی برای نمایش نیست'))];
                }
                final featured = f.sections.first.items.take(6).toList();
                return [
                  SliverToBoxAdapter(child: FadeSlideIn(child: Padding(padding: const EdgeInsets.only(top: Space.sm), child: FeaturedCarousel(items: featured)))),
                  if (f.genres.isNotEmpty) ...[
                    SliverToBoxAdapter(child: SectionHeader(title: 'دسته‌بندی‌ها', actionLabel: 'همه', onAction: () => context.push(Routes.categories))),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: Space.md),
                          itemCount: f.genres.length,
                          separatorBuilder: (_, _) => const SizedBox(width: Space.xs),
                          itemBuilder: (_, i) => ActionChip(
                            label: Text(f.genres[i]),
                            onPressed: () => context.go(Uri(path: Routes.search, queryParameters: {'q': f.genres[i]}).toString()),
                            shape: const StadiumBorder(),
                            side: BorderSide.none,
                            backgroundColor: p.surfaceHigh,
                          ),
                        ),
                      ),
                    ),
                  ],
                  // Rows alternate: the first after the hero is wide movie banners, the rest poster rails.
                  for (final (i, s) in f.sections.skip(1).indexed) ...[
                    SliverToBoxAdapter(
                      child: FadeSlideIn(
                        index: i + 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SectionHeader(title: s.title),
                            RepaintBoundary(child: i == 0 ? BannerRail(items: s.items, scope: s.key) : PosterRail(items: s.items, scope: s.key)),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (f.sections.length == 1) ...[
                    SliverToBoxAdapter(child: SectionHeader(title: f.sections.first.title)),
                    SliverToBoxAdapter(child: BannerRail(items: f.sections.first.items.skip(6).toList(), scope: 'more')),
                  ],
                  const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
                ];
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Shimmer(
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: (w * .6).clamp(200, 340), radius: Radii.md),
            const SizedBox(height: Space.xl),
            const SkeletonBox(width: 140, height: 18),
            const SizedBox(height: Space.sm),
            Row(children: [for (var i = 0; i < 3; i++) ...[if (i > 0) const SizedBox(width: Space.sm), Expanded(child: SkeletonBox(height: w / 3.2 * 1.5))]]),
          ],
        ),
      ),
    );
  }
}
