import '../../../shared/models/json.dart';

class CatalogItem {
  const CatalogItem({required this.id, required this.title, required this.poster, this.year = '', this.imdb = '', this.backdrop = ''});
  final String id;
  final String title;
  final String poster;
  final String year;
  final String imdb;

  /// Wide artwork (backdrop / fanart) when the catalog provides one; empty otherwise.
  final String backdrop;

  bool get hasBackdrop => backdrop.isNotEmpty;

  /// Image for landscape banner cards: the backdrop, or the poster (cropped to cover) as a fallback.
  String get banner => hasBackdrop ? backdrop : poster;

  factory CatalogItem.fromJson(Json j) => CatalogItem(
    id: str(j['id'] ?? j['movieId']),
    title: str(j['title']),
    poster: str(j['poster']),
    year: str(j['year']),
    imdb: str(j['imdb']),
    backdrop: str(j['backdrop'] ?? j['fanart'] ?? j['thumbnail']),
  );

  Json toJson() => {'id': id, 'title': title, 'poster': poster, 'year': year, 'imdb': imdb, if (hasBackdrop) 'backdrop': backdrop};
}

class HomeSection {
  const HomeSection({required this.key, required this.title, required this.items});
  final String key;
  final String title;
  final List<CatalogItem> items;
}

class HomeFeed {
  const HomeFeed({required this.sections, required this.genres});
  final List<HomeSection> sections;
  final List<String> genres;

  factory HomeFeed.fromJson(Object? raw) {
    final j = asJson(raw);
    return HomeFeed(
      sections: asJsonList(j['sections'])
          .map((s) => HomeSection(key: str(s['key']), title: str(s['title']), items: asJsonList(s['items']).map(CatalogItem.fromJson).toList()))
          .where((s) => s.items.isNotEmpty)
          .toList(),
      genres: strList(j['genres']),
    );
  }

  Json toJson() => {
    'sections': [
      for (final s in sections) {'key': s.key, 'title': s.title, 'items': s.items.map((e) => e.toJson()).toList()},
    ],
    'genres': genres,
  };
}

/// One playable file. Clients only ever see the signed [mediaId]; the CDN URL is requested on demand.
class MediaVariant {
  const MediaVariant({
    required this.mediaId,
    required this.name,
    required this.quality,
    required this.size,
    required this.container,
    required this.mode,
    required this.modeLabel,
    required this.subtitle,
    required this.audio,
  });
  final String mediaId;
  final String name;
  final String quality;
  final String size;
  final String container;

  /// dub | soft | hard | raw
  final String mode;
  final String modeLabel;

  /// burned | embedded | unknown
  final String subtitle;

  /// dubbed | original
  final String audio;

  String get qualityLabel => quality.isEmpty ? 'نامشخص' : '${quality}p';

  factory MediaVariant.fromJson(Json j) => MediaVariant(
    mediaId: str(j['mediaId']),
    name: str(j['name']),
    quality: str(j['quality']),
    size: str(j['size']),
    container: str(j['container']),
    mode: str(j['mode']),
    modeLabel: str(j['modeLabel']),
    subtitle: str(j['subtitle'], 'unknown'),
    audio: str(j['audio'], 'original'),
  );
}

class Episode {
  const Episode({required this.number, required this.label, required this.variants, required this.qualities});
  final int number;
  final String label;
  final List<MediaVariant> variants;
  final List<String> qualities;

  factory Episode.fromJson(Json j) => Episode(
    number: integer(j['number']),
    label: str(j['label']),
    variants: asJsonList(j['variants']).map(MediaVariant.fromJson).toList(),
    qualities: strList(j['qualities']),
  );
}

class Season {
  const Season({required this.season, required this.mode, required this.modeLabel, required this.episodes, required this.qualities});
  final int season;
  final String mode;
  final String modeLabel;
  final List<Episode> episodes;
  final List<String> qualities;

  factory Season.fromJson(Json j) => Season(
    season: integer(j['season']),
    mode: str(j['mode']),
    modeLabel: str(j['modeLabel']),
    episodes: asJsonList(j['episodes']).map(Episode.fromJson).toList(),
    qualities: strList(j['qualities']),
  );
}

class MovieDetails {
  const MovieDetails({
    required this.id,
    required this.title,
    required this.originalTitle,
    required this.description,
    required this.year,
    required this.imdb,
    required this.age,
    required this.genres,
    required this.country,
    required this.director,
    required this.cast,
    required this.poster,
    required this.thumbnail,
    required this.isSeries,
    required this.seasons,
    required this.movieLinks,
    required this.hasDub,
    required this.hasSub,
    required this.favorite,
    required this.myRating,
    required this.ratingAvg,
    required this.ratingCount,
    required this.commentCount,
    required this.notes,
  });

  final String id;
  final String title;
  final String originalTitle;
  final String description;
  final String year;
  final String imdb;
  final String age;
  final List<String> genres;
  final String country;
  final String director;
  final String cast;
  final String poster;
  final String thumbnail;
  final bool isSeries;
  final List<Season> seasons;
  final List<MediaVariant> movieLinks;
  final bool hasDub;
  final bool hasSub;
  final bool favorite;
  final int? myRating;
  final double? ratingAvg;
  final int ratingCount;
  final int commentCount;
  final List<String> notes;

  String get backdrop => thumbnail.isNotEmpty ? thumbnail : poster;

  /// All playable variants (movie links, or every episode variant), used to resolve a mediaId to a label.
  Iterable<(MediaVariant, Season?, Episode?)> get allVariants sync* {
    for (final v in movieLinks) {
      yield (v, null, null);
    }
    for (final s in seasons) {
      for (final e in s.episodes) {
        for (final v in e.variants) {
          yield (v, s, e);
        }
      }
    }
  }

  String labelFor(String mediaId) {
    for (final (v, s, e) in allVariants) {
      if (v.mediaId == mediaId) {
        final ep = s != null && e != null ? 'فصل ${s.season} · قسمت ${e.number} · ' : '';
        return '$ep${v.qualityLabel}${v.modeLabel.isNotEmpty ? ' · ${v.modeLabel}' : ''}';
      }
    }
    return title;
  }

  MovieDetails copyWith({bool? favorite, int? myRating}) => MovieDetails(
    id: id,
    title: title,
    originalTitle: originalTitle,
    description: description,
    year: year,
    imdb: imdb,
    age: age,
    genres: genres,
    country: country,
    director: director,
    cast: cast,
    poster: poster,
    thumbnail: thumbnail,
    isSeries: isSeries,
    seasons: seasons,
    movieLinks: movieLinks,
    hasDub: hasDub,
    hasSub: hasSub,
    favorite: favorite ?? this.favorite,
    myRating: myRating ?? this.myRating,
    ratingAvg: ratingAvg,
    ratingCount: ratingCount,
    commentCount: commentCount,
    notes: notes,
  );

  factory MovieDetails.fromJson(Json j) {
    final user = asJson(j['user']);
    final community = asJson(j['community']);
    return MovieDetails(
      id: str(j['id']),
      title: str(j['title']),
      originalTitle: str(j['originalTitle']),
      description: str(j['description']),
      year: str(j['year']),
      imdb: str(j['imdb']),
      age: str(j['age']),
      genres: strList(j['genres']),
      country: str(j['country']),
      director: str(j['director']),
      cast: str(j['cast']),
      poster: str(j['poster']),
      thumbnail: str(j['thumbnail']),
      isSeries: j['type'] == 'series',
      seasons: asJsonList(j['seasons']).map(Season.fromJson).toList(),
      movieLinks: asJsonList(j['movieLinks']).map(MediaVariant.fromJson).toList(),
      hasDub: boolean(j['hasDub']),
      hasSub: boolean(j['hasSub']),
      favorite: boolean(user['favorite']),
      myRating: intOrNull(user['rating']),
      ratingAvg: community['ratingAvg'] is num ? (community['ratingAvg'] as num).toDouble() : null,
      ratingCount: integer(community['ratingCount']),
      commentCount: integer(community['commentCount']),
      notes: strList(j['notes']),
    );
  }
}

class MovieComment {
  const MovieComment({required this.id, required this.body, this.parentId, this.createdAt, this.authorId, this.authorName});
  final String id;
  final String body;
  final String? parentId;
  final DateTime? createdAt;
  final String? authorId;
  final String? authorName;

  factory MovieComment.fromJson(Json j) {
    final a = asJson(j['author']);
    return MovieComment(
      id: str(j['id']),
      body: str(j['body']),
      parentId: strOrNull(j['parentId']),
      createdAt: date(j['createdAt']),
      authorId: strOrNull(a['id']),
      authorName: a.isEmpty ? null : [str(a['firstName']), str(a['lastName'])].where((e) => e.isNotEmpty).join(' '),
    );
  }
}

/// `/media/:id/source` — a short-lived signed CDN URL; the app plays it directly (no server relay).
class MediaSource {
  const MediaSource({required this.mediaId, required this.url, required this.container, required this.quality, this.expiresAt, this.title = ''});
  final String mediaId;
  final String url;
  final String container;
  final String quality;
  final DateTime? expiresAt;
  final String title;

  bool get isFresh => expiresAt == null || expiresAt!.isAfter(DateTime.now().add(const Duration(minutes: 30)));

  factory MediaSource.fromJson(Json j) => MediaSource(
    mediaId: str(j['mediaId']),
    url: str(j['url']),
    container: str(j['container']),
    quality: str(j['quality']),
    expiresAt: date(j['expiresAt']),
    title: str(j['title']),
  );
}

class MediaTrackInfo {
  const MediaTrackInfo({required this.index, required this.language, required this.title, required this.codec, this.isImage = false});
  final int index;
  final String language;
  final String title;
  final String codec;
  final bool isImage;

  factory MediaTrackInfo.fromJson(Json j) =>
      MediaTrackInfo(index: integer(j['index']), language: str(j['language']), title: str(j['title']), codec: str(j['codec']), isImage: j['kind'] == 'image');
}

/// `/media/:id/info` — real tracks discovered by ffprobe on the server (may be empty when not probed yet).
class MediaInfo {
  const MediaInfo({required this.probed, required this.durationSec, required this.video, required this.audioTracks, required this.subtitles});
  final bool probed;
  final double durationSec;
  final String video;
  final List<MediaTrackInfo> audioTracks;
  final List<MediaTrackInfo> subtitles;

  factory MediaInfo.fromJson(Json j) => MediaInfo(
    probed: boolean(j['probed']),
    durationSec: dbl(j['duration']),
    video: str(j['video']),
    audioTracks: asJsonList(j['audioTracks']).map(MediaTrackInfo.fromJson).toList(),
    subtitles: asJsonList(j['subtitles']).map(MediaTrackInfo.fromJson).toList(),
  );
}
