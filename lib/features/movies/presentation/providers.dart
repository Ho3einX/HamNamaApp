import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/providers.dart';
import '../domain/models.dart';

final homeFeedProvider = FutureProvider<HomeFeed>((ref) => ref.watch(moviesRepositoryProvider).home());

final movieDetailsProvider = FutureProvider.autoDispose.family<MovieDetails, String>((ref, id) async {
  final link = ref.keepAlive();
  // keep recently viewed details for a minute to make back/forward navigation instant
  final timer = Future<void>.delayed(const Duration(minutes: 1), link.close);
  ref.onDispose(() => timer.ignore());
  return ref.watch(moviesRepositoryProvider).details(id);
});

final categoriesProvider = FutureProvider((ref) => ref.watch(moviesRepositoryProvider).categories());
