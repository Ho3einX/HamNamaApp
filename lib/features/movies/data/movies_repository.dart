import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/encrypted_cache.dart';
import '../../../shared/models/json.dart';
import '../domain/models.dart';

class MoviesRepository {
  MoviesRepository(this._api, this._cache);
  final ApiClient _api;
  final EncryptedCache _cache;

  /// Home feed, falling back to the encrypted offline copy when the network fails.
  Future<HomeFeed> home({bool allowCache = true}) async {
    try {
      final raw = await _api.get<Object?>('/movies');
      final feed = HomeFeed.fromJson(raw);
      await _cache.put('home', feed.toJson(), ttl: const Duration(days: 2));
      return feed;
    } catch (e) {
      if (allowCache) {
        final cached = await _cache.get<Map<String, dynamic>>('home');
        if (cached != null) return HomeFeed.fromJson(cached);
      }
      rethrow;
    }
  }

  Future<({List<CatalogItem> items, bool hasMore})> search(String q, {int page = 1, CancelToken? cancel}) async {
    final j = asJson(await _api.get<Object?>('/movies/search', query: {'q': q, 'page': page}, cancel: cancel));
    final items = asJsonList(j['items']).map(CatalogItem.fromJson).toList();
    return (items: items, hasMore: items.length >= 10);
  }

  Future<({List<String> genres, List<({String key, String title})> sections})> categories() async {
    final j = asJson(await _api.get<Object?>('/movies/categories'));
    return (
      genres: strList(j['genres']),
      sections: asJsonList(j['sections']).map((s) => (key: str(s['key']), title: str(s['title']))).toList(),
    );
  }

  Future<MovieDetails> details(String id) async => MovieDetails.fromJson(asJson(await _api.get<Object?>('/movies/$id')));

  Future<void> setFavorite(String id, bool value) =>
      value ? _api.post<Object?>('/movies/$id/favorite') : _api.delete<Object?>('/movies/$id/favorite');

  Future<Paged<CatalogItem>> favorites({int page = 1}) async => Paged.fromJson(
    await _api.get<Object?>('/movies/favorites/me', query: {'page': page, 'pageSize': 30}),
    (j) => CatalogItem(id: str(j['movieId']), title: str(j['title']), poster: str(j['poster'])),
  );

  Future<void> rate(String id, int score) => _api.post<Object?>('/movies/$id/rating', body: {'score': score});

  Future<Paged<MovieComment>> comments(String id, {int page = 1}) async =>
      Paged.fromJson(await _api.get<Object?>('/movies/$id/comments', query: {'page': page, 'pageSize': 20}), MovieComment.fromJson);

  Future<MovieComment> addComment(String id, String body, {String? parentId}) async => MovieComment.fromJson(
    asJson(await _api.post<Object?>('/movies/$id/comments', body: {'body': body, if (parentId != null) 'parentId': parentId})),
  );

  Future<void> deleteComment(String commentId) => _api.delete<Object?>('/movies/comments/$commentId');
}

class MediaRepository {
  MediaRepository(this._api);
  final ApiClient _api;
  final Map<String, MediaSource> _sources = {};
  final Map<String, MediaInfo> _infos = {};

  /// Short-lived CDN URL for direct playback. Kept only in memory, never persisted or logged.
  Future<MediaSource> source(String mediaId, {bool force = false}) async {
    final hit = _sources[mediaId];
    if (!force && hit != null && hit.isFresh) return hit;
    final s = MediaSource.fromJson(asJson(await _api.get<Object?>('/media/$mediaId/source')));
    final u = Uri.tryParse(s.url);
    if (u == null || !(u.scheme == 'http' || u.scheme == 'https') || u.host.isEmpty) {
      throw const FormatException('invalid media url');
    }
    return _sources[mediaId] = s;
  }

  Future<MediaInfo> info(String mediaId) async {
    final hit = _infos[mediaId];
    if (hit != null && hit.probed) return hit;
    return _infos[mediaId] = MediaInfo.fromJson(asJson(await _api.get<Object?>('/media/$mediaId/info')));
  }

  void clear() {
    _sources.clear();
    _infos.clear();
  }
}
