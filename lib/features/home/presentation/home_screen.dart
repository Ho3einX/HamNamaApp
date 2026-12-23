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
import '../../authentication/presentation/session_controller.dart';
import '../../movies/presentation/providers.dart';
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
        color: p.gold,
        onRefresh: () => ref.refresh(homeFeedProvider.future),
        child: CustomScrollView(
          slivers: [
            SliverSafeArea(
              bottom: false,
              sliver: SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, Space.sm),
                  child: Row(
                    children: [
                      GestureDetector(onTap: () => context.go(Routes.profile), child: UserAvatar(user: me?.profile, size: 44, ring: true)),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_greeting(), style: context.text.labelMedium),
                            Text(me?.profile?.firstName ?? 'هم‌پرده', style: context.text.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      CircleIconButton(icon: FLucideIcons.heart, tooltip: 'علاقه‌مندی‌ها', onPressed: () => context.push(Routes.favorites)),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.md),
                child: Semantics(
                  button: true,
                  label: 'جستجوی فیلم و سریال',
                  child: GestureDetector(
                    onTap: () => context.go(Routes.search),
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: Space.md),
                      decoration: BoxDecoration(color: p.surfaceHigh, borderRadius: Radii.pill, border: Border.all(color: p.divider)),
                      child: Row(
                        children: [
                          Icon(FLucideIcons.search, color: p.textMuted, size: 20),
                          const SizedBox(width: Space.sm),
                          Expanded(child: Text('فیلم، سریال یا بازیگر…', style: context.text.bodyMedium?.copyWith(color: p.textMuted))),
                          Icon(FLucideIcons.slidersHorizontal, color: p.gold, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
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
                  SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.only(top: Space.md), child: FeaturedCarousel(items: featured))),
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
                            side: BorderSide(color: p.divider),
                            backgroundColor: p.surfaceHigh,
                          ),
                        ),
                      ),
                    ),
                  ],
                  for (final s in f.sections.skip(1)) ...[
                    SliverToBoxAdapter(child: SectionHeader(title: s.title)),
                    SliverToBoxAdapter(child: PosterRail(items: s.items, scope: s.key)),
                  ],
                  if (f.sections.length == 1) ...[
                    SliverToBoxAdapter(child: SectionHeader(title: f.sections.first.title)),
                    SliverToBoxAdapter(child: PosterRail(items: f.sections.first.items.skip(6).toList(), scope: 'more')),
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
            SkeletonBox(height: (w * 1.05).clamp(320, 520), radius: Radii.lg),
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
