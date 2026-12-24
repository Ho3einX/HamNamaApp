import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/surfaces.dart';
import '../../movies/presentation/providers.dart';
import '../../movies/presentation/widgets/movie_banner_card.dart';

/// The backend exposes home sections and a genre list (no per-genre listing endpoint), so a genre opens a search.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final feed = ref.watch(homeFeedProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('دسته‌بندی‌ها')),
      body: feed.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(homeFeedProvider)),
        data: (f) => CustomScrollView(
          slivers: [
            if (f.genres.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SectionHeader(title: 'ژانرها')),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.md),
                sliver: SliverToBoxAdapter(
                  child: Wrap(
                    spacing: Space.xs,
                    runSpacing: Space.xs,
                    children: [
                      for (final g in f.genres)
                        ActionChip(
                          avatar: Icon(FLucideIcons.tag, size: 14, color: p.textMuted),
                          label: Text(g),
                          onPressed: () => context.go(Uri(path: Routes.search, queryParameters: {'q': g}).toString()),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            for (final s in f.sections) ...[
              SliverToBoxAdapter(child: SectionHeader(title: s.title)),
              SliverToBoxAdapter(child: BannerRail(items: s.items, scope: 'cat-${s.key}')),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
          ],
        ),
      ),
    );
  }
}
