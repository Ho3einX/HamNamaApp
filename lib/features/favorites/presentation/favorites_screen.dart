import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/services/providers.dart';
import '../../../core/widgets/feedback.dart';
import '../../movies/presentation/widgets/movie_banner_card.dart';

final favoritesProvider = FutureProvider.autoDispose((ref) => ref.watch(moviesRepositoryProvider).favorites());

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(favoritesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('علاقه‌مندی‌ها')),
      body: favs.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(favoritesProvider)),
        data: (page) => page.items.isEmpty
            ? const StateView(illustration: Illustrations.favorites, title: 'فهرست علاقه‌مندی خالی است', message: 'روی قلبِ صفحهٔ هر فیلم بزن تا اینجا ذخیره شود.')
            : RefreshIndicator(
                onRefresh: () => ref.refresh(favoritesProvider.future),
                child: LayoutBuilder(
                  builder: (context, c) => GridView.builder(
                    padding: const EdgeInsets.all(Space.md),
                    gridDelegate: bannerGridDelegate(c.maxWidth),
                    itemCount: page.items.length,
                    itemBuilder: (_, i) => MovieBannerCard(item: page.items[i], heroScope: 'fav', dense: true),
                  ),
                ),
              ),
      ),
    );
  }
}
