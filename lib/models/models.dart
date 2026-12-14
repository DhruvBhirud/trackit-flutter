int? _asInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}'));
double _asDouble(dynamic v) => v is double ? v : (v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0.0);
bool _asBool(dynamic v, {bool fallback = false}) => v is bool ? v : fallback;
String _asString(dynamic v, {String fallback = ''}) => v?.toString() ?? fallback;
String? _asNullableString(dynamic v) => v?.toString();

class User {
  final int id;
  final String username;
  final String email;
  final String displayName;
  final String timezone;
  final String dateFormat;
  final bool isPrivate;
  final bool notifyNewEpisodes;
  final bool notifyMovieReleases;
  final String watchRegion;
  final List<WatchProviderItem> streamingSubscriptions;
  final bool hasCustomTmdbApiKey;
  final String? tmdbApiKeyMasked;
  final String createdAt;

  const User({
    required this.id,
    required this.username,
    required this.email,
    required this.displayName,
    required this.timezone,
    required this.dateFormat,
    required this.isPrivate,
    this.notifyNewEpisodes = true,
    this.notifyMovieReleases = true,
    this.watchRegion = 'US',
    this.streamingSubscriptions = const [],
    required this.hasCustomTmdbApiKey,
    this.tmdbApiKeyMasked,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: _asInt(j['id']) ?? 0,
        username: _asString(j['username']),
        email: _asString(j['email']),
        displayName: _asString(j['display_name']),
        timezone: _asString(j['timezone'], fallback: 'UTC'),
        dateFormat: _asString(j['date_format'], fallback: 'mdy'),
        isPrivate: _asBool(j['is_private']),
        notifyNewEpisodes: _asBool(j['notify_new_episodes'], fallback: true),
        notifyMovieReleases: _asBool(j['notify_movie_releases'], fallback: true),
        watchRegion: _asString(j['watch_region'], fallback: 'US'),
        streamingSubscriptions: ((j['streaming_subscriptions'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(WatchProviderItem.fromJson)
            .toList(),
        hasCustomTmdbApiKey: _asBool(j['has_custom_tmdb_api_key']),
        tmdbApiKeyMasked: _asNullableString(j['tmdb_api_key_masked']),
        createdAt: _asString(j['created_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'display_name': displayName,
        'timezone': timezone,
        'date_format': dateFormat,
        'is_private': isPrivate,
        'notify_new_episodes': notifyNewEpisodes,
        'notify_movie_releases': notifyMovieReleases,
        'watch_region': watchRegion,
        'streaming_subscriptions': streamingSubscriptions
            .map((s) => {
                  'provider_id': s.providerId,
                  'provider_name': s.providerName,
                  'logo_path': s.logoPath,
                })
            .toList(),
        'has_custom_tmdb_api_key': hasCustomTmdbApiKey,
        'tmdb_api_key_masked': tmdbApiKeyMasked,
        'created_at': createdAt,
      };
}

class PaginatedResponse<T> {
  final List<T> items;
  final int total;
  final int page;
  final int limit;
  final int pages;
  final bool hasNext;
  final bool hasPrev;

  const PaginatedResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.pages,
    required this.hasNext,
    required this.hasPrev,
  });

  factory PaginatedResponse.empty({int limit = 12}) => PaginatedResponse<T>(
        items: const [],
        total: 0,
        page: 1,
        limit: limit,
        pages: 0,
        hasNext: false,
        hasPrev: false,
      );

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> j,
    T Function(Map<String, dynamic>) fromItem,
  ) {
    final rawItems = (j['items'] as List?) ?? const [];
    return PaginatedResponse<T>(
      items: rawItems.whereType<Map<String, dynamic>>().map(fromItem).toList(),
      total: _asInt(j['total']) ?? 0,
      page: _asInt(j['page']) ?? 1,
      limit: _asInt(j['limit']) ?? 18,
      pages: _asInt(j['pages']) ?? 0,
      hasNext: _asBool(j['has_next']),
      hasPrev: _asBool(j['has_prev']),
    );
  }
}

class CastMember {
  final int id;
  final String name;
  final String character;
  final String profilePath;

  const CastMember({
    required this.id,
    required this.name,
    this.character = '',
    this.profilePath = '',
  });

  factory CastMember.fromJson(Map<String, dynamic> j) => CastMember(
        id: _asInt(j['id']) ?? 0,
        name: _asString(j['name']),
        character: _asString(j['character']),
        profilePath: _asString(j['profile_path']),
      );
}

class CrewMember {
  final int id;
  final String name;
  final String job;
  final String department;
  final String profilePath;

  const CrewMember({
    required this.id,
    required this.name,
    this.job = '',
    this.department = '',
    this.profilePath = '',
  });

  factory CrewMember.fromJson(Map<String, dynamic> j) => CrewMember(
        id: _asInt(j['id']) ?? 0,
        name: _asString(j['name']),
        job: _asString(j['job']),
        department: _asString(j['department']),
        profilePath: _asString(j['profile_path']),
      );
}

class TrailerVideo {
  final String id;
  final String name;
  final String site;
  final String key;
  final String type;
  final bool official;
  final String url;

  const TrailerVideo({
    required this.id,
    required this.name,
    required this.site,
    required this.key,
    this.type = '',
    this.official = false,
    required this.url,
  });

  factory TrailerVideo.fromJson(Map<String, dynamic> j) => TrailerVideo(
        id: _asString(j['id']),
        name: _asString(j['name']),
        site: _asString(j['site']),
        key: _asString(j['key']),
        type: _asString(j['type']),
        official: _asBool(j['official']),
        url: _asString(j['url']),
      );
}

class Movie {
  final int id;
  final int tmdbId;
  final String? imdbId;
  final int? tvdbId;
  final String slug;
  final String title;
  final int? year;
  final String overview;
  final String posterPath;
  final String backdropPath;
  final int? runtime;
  final String? releaseDate;
  final List<CastMember> cast;
  final List<CrewMember> crew;
  final List<TrailerVideo> trailers;
  final List<SearchResult> similar;

  const Movie({
    required this.id,
    required this.tmdbId,
    this.imdbId,
    this.tvdbId,
    required this.slug,
    required this.title,
    this.year,
    required this.overview,
    required this.posterPath,
    required this.backdropPath,
    this.runtime,
    this.releaseDate,
    this.cast = const [],
    this.crew = const [],
    this.trailers = const [],
    this.similar = const [],
  });

  factory Movie.fromJson(Map<String, dynamic> j) => Movie(
        id: _asInt(j['id']) ?? 0,
        tmdbId: _asInt(j['tmdb_id']) ?? 0,
        imdbId: _asNullableString(j['imdb_id']),
        tvdbId: _asInt(j['tvdb_id']),
        slug: _asString(j['slug']),
        title: _asString(j['title']),
        year: _asInt(j['year']),
        overview: _asString(j['overview']),
        posterPath: _asString(j['poster_path']),
        backdropPath: _asString(j['backdrop_path']),
        runtime: _asInt(j['runtime']),
        releaseDate: _asNullableString(j['release_date']),
        cast: ((j['cast'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CastMember.fromJson)
            .toList(),
        crew: ((j['crew'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CrewMember.fromJson)
            .toList(),
        trailers: ((j['trailers'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(TrailerVideo.fromJson)
            .toList(),
        similar: ((j['similar'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SearchResult.fromJson)
            .toList(),
      );
}

class Episode {
  final int id;
  final int? tmdbEpisodeId;
  final String? imdbId;
  final int? tvdbId;
  final int seasonNumber;
  final int episodeNumber;
  final String name;
  final String overview;
  final String? airDate;
  final int? runtime;
  final String stillPath;

  const Episode({
    required this.id,
    this.tmdbEpisodeId,
    this.imdbId,
    this.tvdbId,
    required this.seasonNumber,
    required this.episodeNumber,
    required this.name,
    required this.overview,
    this.airDate,
    this.runtime,
    required this.stillPath,
  });

  factory Episode.fromJson(Map<String, dynamic> j) => Episode(
        id: _asInt(j['id']) ?? 0,
        tmdbEpisodeId: _asInt(j['tmdb_episode_id']),
        imdbId: _asNullableString(j['imdb_id']),
        tvdbId: _asInt(j['tvdb_id']),
        seasonNumber: _asInt(j['season_number']) ?? 0,
        episodeNumber: _asInt(j['episode_number']) ?? 0,
        name: _asString(j['name']),
        overview: _asString(j['overview']),
        airDate: _asNullableString(j['air_date']),
        runtime: _asInt(j['runtime']),
        stillPath: _asString(j['still_path']),
      );
}

class Season {
  final int id;
  final int tmdbSeasonNumber;
  final String name;
  final String overview;
  final String posterPath;
  final int episodeCount;
  final String? airDate;
  final List<Episode> episodes;

  const Season({
    required this.id,
    required this.tmdbSeasonNumber,
    required this.name,
    required this.overview,
    required this.posterPath,
    required this.episodeCount,
    this.airDate,
    required this.episodes,
  });

  factory Season.fromJson(Map<String, dynamic> j) => Season(
        id: _asInt(j['id']) ?? 0,
        tmdbSeasonNumber: _asInt(j['tmdb_season_number']) ?? 0,
        name: _asString(j['name']),
        overview: _asString(j['overview']),
        posterPath: _asString(j['poster_path']),
        episodeCount: _asInt(j['episode_count']) ?? 0,
        airDate: _asNullableString(j['air_date']),
        episodes: ((j['episodes'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(Episode.fromJson)
            .toList(),
      );
}

class ShowModel {
  final int id;
  final int tmdbId;
  final String? imdbId;
  final int? tvdbId;
  final String slug;
  final String name;
  final int? year;
  final String overview;
  final String posterPath;
  final String backdropPath;
  final String status;
  final int totalEpisodes;
  final int? runtime;
  final String? firstAirDate;

  const ShowModel({
    required this.id,
    required this.tmdbId,
    this.imdbId,
    this.tvdbId,
    required this.slug,
    required this.name,
    this.year,
    required this.overview,
    required this.posterPath,
    required this.backdropPath,
    required this.status,
    required this.totalEpisodes,
    this.runtime,
    this.firstAirDate,
  });

  factory ShowModel.fromJson(Map<String, dynamic> j) => ShowModel(
        id: _asInt(j['id']) ?? 0,
        tmdbId: _asInt(j['tmdb_id']) ?? 0,
        imdbId: _asNullableString(j['imdb_id']),
        tvdbId: _asInt(j['tvdb_id']),
        slug: _asString(j['slug']),
        name: _asString(j['name']),
        year: _asInt(j['year']),
        overview: _asString(j['overview']),
        posterPath: _asString(j['poster_path']),
        backdropPath: _asString(j['backdrop_path']),
        status: _asString(j['status']),
        totalEpisodes: _asInt(j['total_episodes']) ?? 0,
        runtime: _asInt(j['runtime']),
        firstAirDate: _asNullableString(j['first_air_date']),
      );
}

class ShowDetail extends ShowModel {
  final List<Season> seasons;
  final List<CastMember> cast;
  final List<CrewMember> crew;
  final List<TrailerVideo> trailers;
  final List<SearchResult> similar;

  const ShowDetail({
    required super.id,
    required super.tmdbId,
    super.imdbId,
    super.tvdbId,
    required super.slug,
    required super.name,
    super.year,
    required super.overview,
    required super.posterPath,
    required super.backdropPath,
    required super.status,
    required super.totalEpisodes,
    super.runtime,
    super.firstAirDate,
    required this.seasons,
    this.cast = const [],
    this.crew = const [],
    this.trailers = const [],
    this.similar = const [],
  });

  factory ShowDetail.fromJson(Map<String, dynamic> j) {
    final base = ShowModel.fromJson(j);
    return ShowDetail(
      id: base.id,
      tmdbId: base.tmdbId,
      imdbId: base.imdbId,
      tvdbId: base.tvdbId,
      slug: base.slug,
      name: base.name,
      year: base.year,
      overview: base.overview,
      posterPath: base.posterPath,
      backdropPath: base.backdropPath,
      status: base.status,
      totalEpisodes: base.totalEpisodes,
      runtime: base.runtime,
      firstAirDate: base.firstAirDate,
      seasons: ((j['seasons'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Season.fromJson)
          .toList(),
      cast: ((j['cast'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CastMember.fromJson)
          .toList(),
      crew: ((j['crew'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CrewMember.fromJson)
          .toList(),
      trailers: ((j['trailers'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TrailerVideo.fromJson)
          .toList(),
      similar: ((j['similar'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SearchResult.fromJson)
          .toList(),
    );
  }
}

class ShowProgress {
  final int showId;
  final int episodesWatched;
  final int airedEpisodes;
  final int totalEpisodes;
  final double progressPercent;
  final String status;
  final bool hidden;
  final String? lastWatchedAt;
  final Episode? nextEpisode;
  final List<int> watchedEpisodeIds;
  final Map<int, int> episodePlays;
  final int? watchlistId;
  final int? rating;

  const ShowProgress({
    required this.showId,
    required this.episodesWatched,
    required this.airedEpisodes,
    required this.totalEpisodes,
    required this.progressPercent,
    required this.status,
    this.hidden = false,
    this.lastWatchedAt,
    this.nextEpisode,
    required this.watchedEpisodeIds,
    required this.episodePlays,
    this.watchlistId,
    this.rating,
  });

  ShowProgress copyWith({
    bool? hidden,
    int? watchlistId,
    bool clearWatchlist = false,
    int? rating,
    bool clearRating = false,
  }) =>
      ShowProgress(
        showId: showId,
        episodesWatched: episodesWatched,
        airedEpisodes: airedEpisodes,
        totalEpisodes: totalEpisodes,
        progressPercent: progressPercent,
        status: status,
        hidden: hidden ?? this.hidden,
        lastWatchedAt: lastWatchedAt,
        nextEpisode: nextEpisode,
        watchedEpisodeIds: watchedEpisodeIds,
        episodePlays: episodePlays,
        watchlistId: clearWatchlist ? null : (watchlistId ?? this.watchlistId),
        rating: clearRating ? null : (rating ?? this.rating),
      );

  factory ShowProgress.fromJson(Map<String, dynamic> j) {
    final playsRaw = (j['episode_plays'] as Map?) ?? const {};
    final plays = <int, int>{};
    for (final entry in playsRaw.entries) {
      final k = _asInt(entry.key);
      final v = _asInt(entry.value);
      if (k != null && v != null) plays[k] = v;
    }
    return ShowProgress(
      showId: _asInt(j['show_id']) ?? 0,
      episodesWatched: _asInt(j['episodes_watched']) ?? 0,
      airedEpisodes: _asInt(j['aired_episodes']) ?? 0,
      totalEpisodes: _asInt(j['total_episodes']) ?? 0,
      progressPercent: _asDouble(j['progress_percent']),
      status: _asString(j['status']),
      hidden: _asBool(j['hidden']),
      lastWatchedAt: _asNullableString(j['last_watched_at']),
      nextEpisode: j['next_episode'] is Map<String, dynamic>
          ? Episode.fromJson(j['next_episode'] as Map<String, dynamic>)
          : null,
      watchedEpisodeIds: ((j['watched_episode_ids'] as List?) ?? const [])
          .map(_asInt)
          .whereType<int>()
          .toList(),
      episodePlays: plays,
      watchlistId: _asInt(j['watchlist_id']),
      rating: _asInt(j['rating']),
    );
  }
}

class MyShowItem {
  final ShowModel show;
  final ShowProgress progress;

  const MyShowItem({required this.show, required this.progress});

  factory MyShowItem.fromJson(Map<String, dynamic> j) => MyShowItem(
        show: ShowModel.fromJson(j['show'] as Map<String, dynamic>),
        progress: ShowProgress.fromJson(j['progress'] as Map<String, dynamic>),
      );
}

class MyMovieItem {
  final Movie movie;
  final int plays;
  final String lastWatchedAt;
  final int? rating;
  final int? watchlistId;

  const MyMovieItem({
    required this.movie,
    required this.plays,
    required this.lastWatchedAt,
    this.rating,
    this.watchlistId,
  });

  MyMovieItem copyWith({int? watchlistId, bool clearWatchlist = false}) => MyMovieItem(
        movie: movie,
        plays: plays,
        lastWatchedAt: lastWatchedAt,
        rating: rating,
        watchlistId: clearWatchlist ? null : (watchlistId ?? this.watchlistId),
      );

  factory MyMovieItem.fromJson(Map<String, dynamic> j) => MyMovieItem(
        movie: Movie.fromJson(j['movie'] as Map<String, dynamic>),
        plays: _asInt(j['plays']) ?? 1,
        lastWatchedAt: _asString(j['last_watched_at']),
        rating: _asInt(j['rating']),
        watchlistId: _asInt(j['watchlist_id']),
      );
}

class WatchlistItem {
  final int id;
  final String itemType;
  final int rank;
  final String listedAt;
  final String? notes;
  final Movie? movie;
  final ShowModel? show;

  const WatchlistItem({
    required this.id,
    required this.itemType,
    required this.rank,
    required this.listedAt,
    this.notes,
    this.movie,
    this.show,
  });

  factory WatchlistItem.fromJson(Map<String, dynamic> j) => WatchlistItem(
        id: _asInt(j['id']) ?? 0,
        itemType: _asString(j['item_type']),
        rank: _asInt(j['rank']) ?? 1,
        listedAt: _asString(j['listed_at']),
        notes: _asNullableString(j['notes']),
        movie: j['movie'] is Map<String, dynamic>
            ? Movie.fromJson(j['movie'] as Map<String, dynamic>)
            : null,
        show: j['show'] is Map<String, dynamic>
            ? ShowModel.fromJson(j['show'] as Map<String, dynamic>)
            : null,
      );
}

class SuitabilityWarning {
  final String category;
  final String label;
  final String severity; // mild | moderate | severe
  final String source; // dtdd | tmdb
  final int yesVotes;
  final int noVotes;

  const SuitabilityWarning({
    required this.category,
    required this.label,
    required this.severity,
    required this.source,
    this.yesVotes = 0,
    this.noVotes = 0,
  });

  factory SuitabilityWarning.fromJson(Map<String, dynamic> j) => SuitabilityWarning(
        category: _asString(j['category']),
        label: _asString(j['label']),
        severity: _asString(j['severity'], fallback: 'moderate'),
        source: _asString(j['source'], fallback: 'tmdb'),
        yesVotes: _asInt(j['yes_votes']) ?? 0,
        noVotes: _asInt(j['no_votes']) ?? 0,
      );
}

class ContentSuitability {
  final String verdict; // safe | caution | unsafe | unknown
  final String verdictLabel;
  final String? certification;
  final String certificationCountry;
  final bool? safeWithParents;
  final List<SuitabilityWarning> warnings;
  final List<String> sources;

  const ContentSuitability({
    required this.verdict,
    required this.verdictLabel,
    this.certification,
    this.certificationCountry = 'US',
    this.safeWithParents,
    this.warnings = const [],
    this.sources = const [],
  });

  factory ContentSuitability.fromJson(Map<String, dynamic> j) => ContentSuitability(
        verdict: _asString(j['verdict'], fallback: 'unknown'),
        verdictLabel: _asString(j['verdict_label'], fallback: 'Not Rated Yet'),
        certification: _asNullableString(j['certification']),
        certificationCountry: _asString(j['certification_country'], fallback: 'US'),
        safeWithParents: j['safe_with_parents'] is bool ? j['safe_with_parents'] as bool : null,
        warnings: ((j['warnings'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SuitabilityWarning.fromJson)
            .toList(),
        sources: ((j['sources'] as List?) ?? const []).map((e) => e.toString()).toList(),
      );
}

class SearchResult {
  final String mediaType; // "movie" | "tv"
  final int tmdbId;
  final String title;
  final int? year;
  final String? releaseDate;
  final String overview;
  final String posterPath;
  final int? localId;
  final int? watchlistId;
  final bool watched;
  final int plays;
  final int episodesWatched;
  final int airedEpisodes;
  final double progressPercent;
  final String? watchStatus;

  const SearchResult({
    required this.mediaType,
    required this.tmdbId,
    required this.title,
    this.year,
    this.releaseDate,
    required this.overview,
    required this.posterPath,
    this.localId,
    this.watchlistId,
    this.watched = false,
    this.plays = 0,
    this.episodesWatched = 0,
    this.airedEpisodes = 0,
    this.progressPercent = 0.0,
    this.watchStatus,
  });

  bool get isCompleted =>
      watched ||
      (mediaType == 'movie'
          ? plays > 0
          : (watchStatus == 'completed' || progressPercent >= 100.0));

  SearchResult markWatchedLocally(int resolvedLocalId) => copyWith(
        localId: resolvedLocalId,
        clearWatchlist: true,
        watched: true,
        plays: mediaType == 'movie' ? plays + 1 : plays,
        episodesWatched: mediaType == 'tv'
            ? (airedEpisodes > 0 ? airedEpisodes : (episodesWatched > 0 ? episodesWatched : 1))
            : episodesWatched,
        progressPercent: 100.0,
        watchStatus: 'completed',
      );

  SearchResult copyWith({
    int? localId,
    int? watchlistId,
    bool clearWatchlist = false,
    bool? watched,
    int? plays,
    int? episodesWatched,
    int? airedEpisodes,
    double? progressPercent,
    String? watchStatus,
  }) =>
      SearchResult(
        mediaType: mediaType,
        tmdbId: tmdbId,
        title: title,
        year: year,
        releaseDate: releaseDate,
        overview: overview,
        posterPath: posterPath,
        localId: localId ?? this.localId,
        watchlistId: clearWatchlist ? null : (watchlistId ?? this.watchlistId),
        watched: watched ?? this.watched,
        plays: plays ?? this.plays,
        episodesWatched: episodesWatched ?? this.episodesWatched,
        airedEpisodes: airedEpisodes ?? this.airedEpisodes,
        progressPercent: progressPercent ?? this.progressPercent,
        watchStatus: watchStatus ?? this.watchStatus,
      );

  factory SearchResult.fromJson(Map<String, dynamic> j) => SearchResult(
        mediaType: _asString(j['media_type']),
        tmdbId: _asInt(j['tmdb_id']) ?? 0,
        title: _asString(j['title']),
        year: _asInt(j['year']),
        releaseDate: _asNullableString(j['release_date']),
        overview: _asString(j['overview']),
        posterPath: _asString(j['poster_path']),
        localId: _asInt(j['local_id']),
        watchlistId: _asInt(j['watchlist_id']),
        watched: _asBool(j['watched']),
        plays: _asInt(j['plays']) ?? 0,
        episodesWatched: _asInt(j['episodes_watched']) ?? 0,
        airedEpisodes: _asInt(j['aired_episodes']) ?? 0,
        progressPercent: _asDouble(j['progress_percent']),
        watchStatus: _asNullableString(j['watch_status']),
      );
}

class CatalogGenre {
  final int id;
  final String name;
  const CatalogGenre({required this.id, required this.name});

  factory CatalogGenre.fromJson(Map<String, dynamic> j) =>
      CatalogGenre(id: _asInt(j['id']) ?? 0, name: _asString(j['name']));
}

class CatalogGenres {
  final List<CatalogGenre> movie;
  final List<CatalogGenre> tv;
  const CatalogGenres({required this.movie, required this.tv});

  factory CatalogGenres.fromJson(Map<String, dynamic> j) => CatalogGenres(
        movie: ((j['movie'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CatalogGenre.fromJson)
            .toList(),
        tv: ((j['tv'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CatalogGenre.fromJson)
            .toList(),
      );
}

class WatchProviderItem {
  final int providerId;
  final String providerName;
  final String logoPath;
  final int displayPriority;

  const WatchProviderItem({
    required this.providerId,
    required this.providerName,
    required this.logoPath,
    required this.displayPriority,
  });

  factory WatchProviderItem.fromJson(Map<String, dynamic> j) => WatchProviderItem(
        providerId: _asInt(j['provider_id']) ?? 0,
        providerName: _asString(j['provider_name']),
        logoPath: _asString(j['logo_path']),
        displayPriority: _asInt(j['display_priority']) ?? 0,
      );
}

class WatchProviders {
  final int tmdbId;
  final String mediaType;
  final String region;
  final String? link;
  final List<String> availableRegions;
  final List<WatchProviderItem> flatrate;
  final List<WatchProviderItem> free;
  final List<WatchProviderItem> ads;
  final List<WatchProviderItem> rent;
  final List<WatchProviderItem> buy;

  const WatchProviders({
    required this.tmdbId,
    required this.mediaType,
    required this.region,
    this.link,
    required this.availableRegions,
    required this.flatrate,
    required this.free,
    required this.ads,
    required this.rent,
    required this.buy,
  });

  factory WatchProviders.fromJson(Map<String, dynamic> j) {
    List<WatchProviderItem> parseBucket(dynamic list) => ((list as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(WatchProviderItem.fromJson)
        .toList();
    return WatchProviders(
      tmdbId: _asInt(j['tmdb_id']) ?? 0,
      mediaType: _asString(j['media_type']),
      region: _asString(j['region'], fallback: 'US'),
      link: _asNullableString(j['link']),
      availableRegions:
          ((j['available_regions'] as List?) ?? const []).map((e) => e.toString()).toList(),
      flatrate: parseBucket(j['flatrate']),
      free: parseBucket(j['free']),
      ads: parseBucket(j['ads']),
      rent: parseBucket(j['rent']),
      buy: parseBucket(j['buy']),
    );
  }
}

class MovieUserStatus {
  final bool watched;
  final int plays;
  final int? watchlistId;
  final int? rating;

  const MovieUserStatus({
    required this.watched,
    required this.plays,
    this.watchlistId,
    this.rating,
  });

  MovieUserStatus copyWith({
    int? rating,
    bool clearRating = false,
  }) =>
      MovieUserStatus(
        watched: watched,
        plays: plays,
        watchlistId: watchlistId,
        rating: clearRating ? null : (rating ?? this.rating),
      );

  factory MovieUserStatus.fromJson(Map<String, dynamic> j) => MovieUserStatus(
        watched: _asBool(j['watched']),
        plays: _asInt(j['plays']) ?? 0,
        watchlistId: _asInt(j['watchlist_id']),
        rating: _asInt(j['rating']),
      );
}

class MonthlyWatchStat {
  final String month;
  final String label;
  final int watchMinutes;
  final int moviesCount;
  final int episodesCount;

  const MonthlyWatchStat({
    required this.month,
    required this.label,
    this.watchMinutes = 0,
    this.moviesCount = 0,
    this.episodesCount = 0,
  });

  factory MonthlyWatchStat.fromJson(Map<String, dynamic> j) => MonthlyWatchStat(
        month: _asString(j['month']),
        label: _asString(j['label']),
        watchMinutes: _asInt(j['watch_minutes']) ?? 0,
        moviesCount: _asInt(j['movies_count']) ?? 0,
        episodesCount: _asInt(j['episodes_count']) ?? 0,
      );
}

class NamedStatBucket {
  final String name;
  final int count;
  final int watchMinutes;

  const NamedStatBucket({
    required this.name,
    this.count = 0,
    this.watchMinutes = 0,
  });

  factory NamedStatBucket.fromJson(Map<String, dynamic> j) => NamedStatBucket(
        name: _asString(j['name']),
        count: _asInt(j['count']) ?? 0,
        watchMinutes: _asInt(j['watch_minutes']) ?? 0,
      );
}

class YearInReviewTopItem {
  final String itemType;
  final String title;
  final String posterPath;
  final int plays;
  final int watchMinutes;
  final int localId;

  const YearInReviewTopItem({
    required this.itemType,
    required this.title,
    this.posterPath = '',
    this.plays = 0,
    this.watchMinutes = 0,
    required this.localId,
  });

  factory YearInReviewTopItem.fromJson(Map<String, dynamic> j) => YearInReviewTopItem(
        itemType: _asString(j['item_type']),
        title: _asString(j['title']),
        posterPath: _asString(j['poster_path']),
        plays: _asInt(j['plays']) ?? 0,
        watchMinutes: _asInt(j['watch_minutes']) ?? 0,
        localId: _asInt(j['local_id']) ?? 0,
      );
}

class UserStats {
  final int moviesWatched;
  final int episodesWatched;
  final int showsWatching;
  final int showsCompleted;
  final int totalWatchMinutes;
  final int ratingsCount;
  final int watchlistCount;
  final List<int> availableYears;
  final List<MonthlyWatchStat> monthlyWatchTime;
  final List<NamedStatBucket> topGenres;
  final List<NamedStatBucket> releaseDecades;

  const UserStats({
    required this.moviesWatched,
    required this.episodesWatched,
    required this.showsWatching,
    required this.showsCompleted,
    required this.totalWatchMinutes,
    required this.ratingsCount,
    required this.watchlistCount,
    this.availableYears = const [],
    this.monthlyWatchTime = const [],
    this.topGenres = const [],
    this.releaseDecades = const [],
  });

  factory UserStats.fromJson(Map<String, dynamic> j) => UserStats(
        moviesWatched: _asInt(j['movies_watched']) ?? 0,
        episodesWatched: _asInt(j['episodes_watched']) ?? 0,
        showsWatching: _asInt(j['shows_watching']) ?? 0,
        showsCompleted: _asInt(j['shows_completed']) ?? 0,
        totalWatchMinutes: _asInt(j['total_watch_minutes']) ?? 0,
        ratingsCount: _asInt(j['ratings_count']) ?? 0,
        watchlistCount: _asInt(j['watchlist_count']) ?? 0,
        availableYears: ((j['available_years'] as List?) ?? const [])
            .map(_asInt)
            .whereType<int>()
            .toList(),
        monthlyWatchTime: ((j['monthly_watch_time'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(MonthlyWatchStat.fromJson)
            .toList(),
        topGenres: ((j['top_genres'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(NamedStatBucket.fromJson)
            .toList(),
        releaseDecades: ((j['release_decades'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(NamedStatBucket.fromJson)
            .toList(),
      );
}

class YearlyStats {
  final int year;
  final List<int> availableYears;
  final int totalWatchMinutes;
  final int moviesWatched;
  final int episodesWatched;
  final int uniqueShowsWatched;
  final int activeDays;
  final int longestStreakDays;
  final MonthlyWatchStat? topMonth;
  final List<MonthlyWatchStat> monthlyWatchTime;
  final List<NamedStatBucket> topGenres;
  final List<NamedStatBucket> releaseDecades;
  final List<YearInReviewTopItem> topMovies;
  final List<YearInReviewTopItem> topShows;

  const YearlyStats({
    required this.year,
    this.availableYears = const [],
    this.totalWatchMinutes = 0,
    this.moviesWatched = 0,
    this.episodesWatched = 0,
    this.uniqueShowsWatched = 0,
    this.activeDays = 0,
    this.longestStreakDays = 0,
    this.topMonth,
    this.monthlyWatchTime = const [],
    this.topGenres = const [],
    this.releaseDecades = const [],
    this.topMovies = const [],
    this.topShows = const [],
  });

  factory YearlyStats.fromJson(Map<String, dynamic> j) => YearlyStats(
        year: _asInt(j['year']) ?? DateTime.now().year,
        availableYears: ((j['available_years'] as List?) ?? const [])
            .map(_asInt)
            .whereType<int>()
            .toList(),
        totalWatchMinutes: _asInt(j['total_watch_minutes']) ?? 0,
        moviesWatched: _asInt(j['movies_watched']) ?? 0,
        episodesWatched: _asInt(j['episodes_watched']) ?? 0,
        uniqueShowsWatched: _asInt(j['unique_shows_watched']) ?? 0,
        activeDays: _asInt(j['active_days']) ?? 0,
        longestStreakDays: _asInt(j['longest_streak_days']) ?? 0,
        topMonth: j['top_month'] is Map<String, dynamic>
            ? MonthlyWatchStat.fromJson(j['top_month'] as Map<String, dynamic>)
            : null,
        monthlyWatchTime: ((j['monthly_watch_time'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(MonthlyWatchStat.fromJson)
            .toList(),
        topGenres: ((j['top_genres'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(NamedStatBucket.fromJson)
            .toList(),
        releaseDecades: ((j['release_decades'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(NamedStatBucket.fromJson)
            .toList(),
        topMovies: ((j['top_movies'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(YearInReviewTopItem.fromJson)
            .toList(),
        topShows: ((j['top_shows'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(YearInReviewTopItem.fromJson)
            .toList(),
      );
}

class CommunityUserSummary {
  final int id;
  final String username;
  final String displayName;
  final String createdAt;
  final bool isPrivate;
  final bool canViewLibrary;
  final int followersCount;
  final int followingCount;
  final bool isFollowing;
  final bool followRequested;
  final bool followsYou;
  final bool incomingRequestPending;
  final int moviesWatched;
  final int episodesWatched;
  final int showsWatching;
  final int showsCompleted;
  final int watchlistCount;

  const CommunityUserSummary({
    required this.id,
    required this.username,
    required this.displayName,
    required this.createdAt,
    required this.isPrivate,
    required this.canViewLibrary,
    required this.followersCount,
    required this.followingCount,
    required this.isFollowing,
    required this.followRequested,
    required this.followsYou,
    required this.incomingRequestPending,
    required this.moviesWatched,
    required this.episodesWatched,
    required this.showsWatching,
    required this.showsCompleted,
    required this.watchlistCount,
  });

  CommunityUserSummary copyWithFollow(FollowStatus st) => CommunityUserSummary(
        id: id,
        username: username,
        displayName: displayName,
        createdAt: createdAt,
        isPrivate: isPrivate,
        canViewLibrary: canViewLibrary,
        followersCount: st.followersCount,
        followingCount: st.followingCount,
        isFollowing: st.following,
        followRequested: st.requested,
        followsYou: followsYou,
        incomingRequestPending: incomingRequestPending,
        moviesWatched: moviesWatched,
        episodesWatched: episodesWatched,
        showsWatching: showsWatching,
        showsCompleted: showsCompleted,
        watchlistCount: watchlistCount,
      );

  factory CommunityUserSummary.fromJson(Map<String, dynamic> j) => CommunityUserSummary(
        id: _asInt(j['id']) ?? 0,
        username: _asString(j['username']),
        displayName: _asString(j['display_name']),
        createdAt: _asString(j['created_at']),
        isPrivate: _asBool(j['is_private']),
        canViewLibrary: _asBool(j['can_view_library'], fallback: true),
        followersCount: _asInt(j['followers_count']) ?? 0,
        followingCount: _asInt(j['following_count']) ?? 0,
        isFollowing: _asBool(j['is_following']),
        followRequested: _asBool(j['follow_requested']),
        followsYou: _asBool(j['follows_you']),
        incomingRequestPending: _asBool(j['incoming_request_pending']),
        moviesWatched: _asInt(j['movies_watched']) ?? 0,
        episodesWatched: _asInt(j['episodes_watched']) ?? 0,
        showsWatching: _asInt(j['shows_watching']) ?? 0,
        showsCompleted: _asInt(j['shows_completed']) ?? 0,
        watchlistCount: _asInt(j['watchlist_count']) ?? 0,
      );
}

class FollowStatus {
  final String username;
  final String status;
  final bool following;
  final bool requested;
  final int followersCount;
  final int followingCount;

  const FollowStatus({
    required this.username,
    required this.status,
    required this.following,
    required this.requested,
    required this.followersCount,
    required this.followingCount,
  });

  factory FollowStatus.fromJson(Map<String, dynamic> j) => FollowStatus(
        username: _asString(j['username']),
        status: _asString(j['status']),
        following: _asBool(j['following']),
        requested: _asBool(j['requested']),
        followersCount: _asInt(j['followers_count']) ?? 0,
        followingCount: _asInt(j['following_count']) ?? 0,
      );
}

class CommunityNotification {
  final int id;
  final String type;
  final bool isRead;
  final String createdAt;
  final CommunityUserSummary? actor;
  final ShowModel? show;
  final Episode? episode;
  final Movie? movie;
  final String? releaseDate;

  const CommunityNotification({
    required this.id,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.actor,
    this.show,
    this.episode,
    this.movie,
    this.releaseDate,
  });

  CommunityNotification copyWith({bool? isRead, CommunityUserSummary? actor}) =>
      CommunityNotification(
        id: id,
        type: type,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
        actor: actor ?? this.actor,
        show: show,
        episode: episode,
        movie: movie,
        releaseDate: releaseDate,
      );

  factory CommunityNotification.fromJson(Map<String, dynamic> j) => CommunityNotification(
        id: _asInt(j['id']) ?? 0,
        type: _asString(j['type']),
        isRead: _asBool(j['is_read']),
        createdAt: _asString(j['created_at']),
        actor: j['actor'] is Map<String, dynamic>
            ? CommunityUserSummary.fromJson(j['actor'] as Map<String, dynamic>)
            : null,
        show: j['show'] is Map<String, dynamic>
            ? ShowModel.fromJson(j['show'] as Map<String, dynamic>)
            : null,
        episode: j['episode'] is Map<String, dynamic>
            ? Episode.fromJson(j['episode'] as Map<String, dynamic>)
            : null,
        movie: j['movie'] is Map<String, dynamic>
            ? Movie.fromJson(j['movie'] as Map<String, dynamic>)
            : null,
        releaseDate: _asNullableString(j['release_date']),
      );
}

class NotificationPage extends PaginatedResponse<CommunityNotification> {
  final int unreadCount;
  final int pendingRequestsCount;

  const NotificationPage({
    required super.items,
    required super.total,
    required super.page,
    required super.limit,
    required super.pages,
    required super.hasNext,
    required super.hasPrev,
    required this.unreadCount,
    required this.pendingRequestsCount,
  });

  factory NotificationPage.fromJson(Map<String, dynamic> j) {
    final base = PaginatedResponse.fromJson(j, CommunityNotification.fromJson);
    return NotificationPage(
      items: base.items,
      total: base.total,
      page: base.page,
      limit: base.limit,
      pages: base.pages,
      hasNext: base.hasNext,
      hasPrev: base.hasPrev,
      unreadCount: _asInt(j['unread_count']) ?? 0,
      pendingRequestsCount: _asInt(j['pending_requests_count']) ?? 0,
    );
  }
}

class UnreadCounts {
  final int unreadCount;
  final int pendingRequestsCount;
  const UnreadCounts({required this.unreadCount, required this.pendingRequestsCount});

  factory UnreadCounts.fromJson(Map<String, dynamic> j) => UnreadCounts(
        unreadCount: _asInt(j['unread_count']) ?? 0,
        pendingRequestsCount: _asInt(j['pending_requests_count']) ?? 0,
      );
}

class PublicUserShow {
  final ShowModel show;
  final int episodesWatched;
  final int airedEpisodes;
  final double progressPercent;
  final String status;
  final String? lastWatchedAt;
  final int? rating;

  const PublicUserShow({
    required this.show,
    required this.episodesWatched,
    required this.airedEpisodes,
    required this.progressPercent,
    required this.status,
    this.lastWatchedAt,
    this.rating,
  });

  factory PublicUserShow.fromJson(Map<String, dynamic> j) => PublicUserShow(
        show: ShowModel.fromJson(j['show'] as Map<String, dynamic>),
        episodesWatched: _asInt(j['episodes_watched']) ?? 0,
        airedEpisodes: _asInt(j['aired_episodes']) ?? 0,
        progressPercent: _asDouble(j['progress_percent']),
        status: _asString(j['status']),
        lastWatchedAt: _asNullableString(j['last_watched_at']),
        rating: _asInt(j['rating']),
      );
}

class PublicUserMovie {
  final Movie movie;
  final int plays;
  final String lastWatchedAt;
  final int? rating;

  const PublicUserMovie({
    required this.movie,
    required this.plays,
    required this.lastWatchedAt,
    this.rating,
  });

  factory PublicUserMovie.fromJson(Map<String, dynamic> j) => PublicUserMovie(
        movie: Movie.fromJson(j['movie'] as Map<String, dynamic>),
        plays: _asInt(j['plays']) ?? 1,
        lastWatchedAt: _asString(j['last_watched_at']),
        rating: _asInt(j['rating']),
      );
}

class CommunityActor {
  final int id;
  final String username;
  final String displayName;
  const CommunityActor({required this.id, required this.username, required this.displayName});

  factory CommunityActor.fromJson(Map<String, dynamic> j) => CommunityActor(
        id: _asInt(j['id']) ?? 0,
        username: _asString(j['username']),
        displayName: _asString(j['display_name']),
      );
}

class CommunityFeedItem {
  final String activityType;
  final String timestamp;
  final CommunityActor user;
  final Movie? movie;
  final ShowModel? show;
  final Episode? episode;

  const CommunityFeedItem({
    required this.activityType,
    required this.timestamp,
    required this.user,
    this.movie,
    this.show,
    this.episode,
  });

  factory CommunityFeedItem.fromJson(Map<String, dynamic> j) => CommunityFeedItem(
        activityType: _asString(j['activity_type']),
        timestamp: _asString(j['timestamp']),
        user: CommunityActor.fromJson(j['user'] as Map<String, dynamic>),
        movie: j['movie'] is Map<String, dynamic>
            ? Movie.fromJson(j['movie'] as Map<String, dynamic>)
            : null,
        show: j['show'] is Map<String, dynamic>
            ? ShowModel.fromJson(j['show'] as Map<String, dynamic>)
            : null,
        episode: j['episode'] is Map<String, dynamic>
            ? Episode.fromJson(j['episode'] as Map<String, dynamic>)
            : null,
      );
}

class BackupJob {
  final String jobId;
  final String kind;
  final String status;
  final double percent;
  final int totalMovies;
  final int processedMovies;
  final int importedMovies;
  final int watchlistedMovies;
  final int totalShows;
  final int processedShows;
  final int totalEpisodes;
  final int importedEpisodes;
  final int watchlistedShows;
  final int skippedDuplicates;
  final List<String> notFound;
  final int notFoundCount;
  final String? error;
  final String createdAt;
  final String? finishedAt;

  const BackupJob({
    required this.jobId,
    required this.kind,
    required this.status,
    required this.percent,
    required this.totalMovies,
    required this.processedMovies,
    required this.importedMovies,
    required this.watchlistedMovies,
    required this.totalShows,
    required this.processedShows,
    required this.totalEpisodes,
    required this.importedEpisodes,
    required this.watchlistedShows,
    required this.skippedDuplicates,
    required this.notFound,
    required this.notFoundCount,
    this.error,
    required this.createdAt,
    this.finishedAt,
  });

  bool get isActive => status == 'queued' || status == 'running';

  factory BackupJob.fromJson(Map<String, dynamic> j) => BackupJob(
        jobId: _asString(j['job_id']),
        kind: _asString(j['kind']),
        status: _asString(j['status']),
        percent: _asDouble(j['percent']),
        totalMovies: _asInt(j['total_movies']) ?? 0,
        processedMovies: _asInt(j['processed_movies']) ?? 0,
        importedMovies: _asInt(j['imported_movies']) ?? 0,
        watchlistedMovies: _asInt(j['watchlisted_movies']) ?? 0,
        totalShows: _asInt(j['total_shows']) ?? 0,
        processedShows: _asInt(j['processed_shows']) ?? 0,
        totalEpisodes: _asInt(j['total_episodes']) ?? 0,
        importedEpisodes: _asInt(j['imported_episodes']) ?? 0,
        watchlistedShows: _asInt(j['watchlisted_shows']) ?? 0,
        skippedDuplicates: _asInt(j['skipped_duplicates']) ?? 0,
        notFound: ((j['not_found'] as List?) ?? const []).map((e) => e.toString()).toList(),
        notFoundCount: _asInt(j['not_found_count']) ?? 0,
        error: _asNullableString(j['error']),
        createdAt: _asString(j['created_at']),
        finishedAt: _asNullableString(j['finished_at']),
      );
}

class OAuthClientModel {
  final int id;
  final String clientId;
  final String name;
  final String description;
  final List<String> redirectUris;
  final String createdAt;
  final String? clientSecret;

  const OAuthClientModel({
    required this.id,
    required this.clientId,
    required this.name,
    required this.description,
    required this.redirectUris,
    required this.createdAt,
    this.clientSecret,
  });

  factory OAuthClientModel.fromJson(Map<String, dynamic> j) => OAuthClientModel(
        id: _asInt(j['id']) ?? 0,
        clientId: _asString(j['client_id']),
        name: _asString(j['name']),
        description: _asString(j['description']),
        redirectUris:
            ((j['redirect_uris'] as List?) ?? const []).map((e) => e.toString()).toList(),
        createdAt: _asString(j['created_at']),
        clientSecret: _asNullableString(j['client_secret']),
      );
}

class TMDBKeyTestResult {
  final bool valid;
  final String detail;
  const TMDBKeyTestResult({required this.valid, required this.detail});

  factory TMDBKeyTestResult.fromJson(Map<String, dynamic> j) => TMDBKeyTestResult(
        valid: _asBool(j['valid']),
        detail: _asString(j['detail']),
      );
}

class CalendarEpisodeItem {
  final String airDate;
  final bool watched;
  final ShowModel show;
  final Episode episode;

  const CalendarEpisodeItem({
    required this.airDate,
    required this.watched,
    required this.show,
    required this.episode,
  });

  factory CalendarEpisodeItem.fromJson(Map<String, dynamic> j) => CalendarEpisodeItem(
        airDate: _asString(j['air_date']),
        watched: _asBool(j['watched']),
        show: ShowModel.fromJson((j['show'] as Map<String, dynamic>?) ?? const {}),
        episode: Episode.fromJson((j['episode'] as Map<String, dynamic>?) ?? const {}),
      );
}

class CalendarMovieItem {
  final String releaseDate;
  final bool watched;
  final Movie movie;

  const CalendarMovieItem({
    required this.releaseDate,
    required this.watched,
    required this.movie,
  });

  factory CalendarMovieItem.fromJson(Map<String, dynamic> j) => CalendarMovieItem(
        releaseDate: _asString(j['release_date']),
        watched: _asBool(j['watched']),
        movie: Movie.fromJson((j['movie'] as Map<String, dynamic>?) ?? const {}),
      );
}

class CalendarDayGroup {
  final String date;
  final List<CalendarEpisodeItem> episodes;
  final List<CalendarMovieItem> movies;

  const CalendarDayGroup({
    required this.date,
    required this.episodes,
    required this.movies,
  });

  factory CalendarDayGroup.fromJson(Map<String, dynamic> j) => CalendarDayGroup(
        date: _asString(j['date']),
        episodes: ((j['episodes'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CalendarEpisodeItem.fromJson)
            .toList(),
        movies: ((j['movies'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CalendarMovieItem.fromJson)
            .toList(),
      );
}

class CalendarResponse {
  final String startDate;
  final String endDate;
  final int days;
  final int totalEpisodes;
  final int totalMovies;
  final String feedPath;
  final List<CalendarDayGroup> dates;

  const CalendarResponse({
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.totalEpisodes,
    required this.totalMovies,
    required this.feedPath,
    required this.dates,
  });

  factory CalendarResponse.fromJson(Map<String, dynamic> j) => CalendarResponse(
        startDate: _asString(j['start_date']),
        endDate: _asString(j['end_date']),
        days: _asInt(j['days']) ?? 14,
        totalEpisodes: _asInt(j['total_episodes']) ?? 0,
        totalMovies: _asInt(j['total_movies']) ?? 0,
        feedPath: _asString(j['feed_path']),
        dates: ((j['dates'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CalendarDayGroup.fromJson)
            .toList(),
      );
}

class WatchHistoryItem {
  final int id;
  final String itemType; // 'movie' | 'episode'
  final String watchedAt;
  final String action;
  final Movie? movie;
  final ShowModel? show;
  final Episode? episode;

  const WatchHistoryItem({
    required this.id,
    required this.itemType,
    required this.watchedAt,
    required this.action,
    this.movie,
    this.show,
    this.episode,
  });

  factory WatchHistoryItem.fromJson(Map<String, dynamic> j) => WatchHistoryItem(
        id: _asInt(j['id']) ?? 0,
        itemType: _asString(j['item_type']),
        watchedAt: _asString(j['watched_at']),
        action: _asString(j['action']),
        movie: j['movie'] is Map<String, dynamic>
            ? Movie.fromJson(j['movie'] as Map<String, dynamic>)
            : null,
        show: j['show'] is Map<String, dynamic>
            ? ShowModel.fromJson(j['show'] as Map<String, dynamic>)
            : null,
        episode: j['episode'] is Map<String, dynamic>
            ? Episode.fromJson(j['episode'] as Map<String, dynamic>)
            : null,
      );
}

class CustomListItem {
  final int id;
  final int listId;
  final String itemType; // 'movie' | 'show'
  final int position;
  final String? notes;
  final String addedAt;
  final Movie? movie;
  final ShowModel? show;

  const CustomListItem({
    required this.id,
    required this.listId,
    required this.itemType,
    required this.position,
    this.notes,
    required this.addedAt,
    this.movie,
    this.show,
  });

  factory CustomListItem.fromJson(Map<String, dynamic> j) => CustomListItem(
        id: _asInt(j['id']) ?? 0,
        listId: _asInt(j['list_id']) ?? 0,
        itemType: _asString(j['item_type']),
        position: _asInt(j['position']) ?? 0,
        notes: _asNullableString(j['notes']),
        addedAt: _asString(j['added_at']),
        movie: j['movie'] is Map<String, dynamic>
            ? Movie.fromJson(j['movie'] as Map<String, dynamic>)
            : null,
        show: j['show'] is Map<String, dynamic>
            ? ShowModel.fromJson(j['show'] as Map<String, dynamic>)
            : null,
      );
}

class CustomListSummary {
  final int id;
  final int userId;
  final String ownerUsername;
  final String name;
  final String? description;
  final bool isPublic;
  final int itemsCount;
  final String createdAt;
  final String updatedAt;
  final bool containsItem;
  final List<String> previewPosters;

  const CustomListSummary({
    required this.id,
    required this.userId,
    required this.ownerUsername,
    required this.name,
    this.description,
    required this.isPublic,
    required this.itemsCount,
    required this.createdAt,
    required this.updatedAt,
    this.containsItem = false,
    this.previewPosters = const [],
  });

  CustomListSummary copyWith({
    String? name,
    String? description,
    bool clearDescription = false,
    bool? isPublic,
    int? itemsCount,
    bool? containsItem,
    List<String>? previewPosters,
  }) =>
      CustomListSummary(
        id: id,
        userId: userId,
        ownerUsername: ownerUsername,
        name: name ?? this.name,
        description: clearDescription ? null : (description ?? this.description),
        isPublic: isPublic ?? this.isPublic,
        itemsCount: itemsCount ?? this.itemsCount,
        createdAt: createdAt,
        updatedAt: updatedAt,
        containsItem: containsItem ?? this.containsItem,
        previewPosters: previewPosters ?? this.previewPosters,
      );

  factory CustomListSummary.fromJson(Map<String, dynamic> j) => CustomListSummary(
        id: _asInt(j['id']) ?? 0,
        userId: _asInt(j['user_id']) ?? 0,
        ownerUsername: _asString(j['owner_username']),
        name: _asString(j['name']),
        description: _asNullableString(j['description']),
        isPublic: _asBool(j['is_public'], fallback: true),
        itemsCount: _asInt(j['items_count']) ?? 0,
        createdAt: _asString(j['created_at']),
        updatedAt: _asString(j['updated_at']),
        containsItem: _asBool(j['contains_item']),
        previewPosters: ((j['preview_posters'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class CustomListDetail extends CustomListSummary {
  final List<CustomListItem> items;

  const CustomListDetail({
    required super.id,
    required super.userId,
    required super.ownerUsername,
    required super.name,
    super.description,
    required super.isPublic,
    required super.itemsCount,
    required super.createdAt,
    required super.updatedAt,
    super.containsItem,
    super.previewPosters,
    required this.items,
  });

  CustomListDetail copyWithItems(List<CustomListItem> nextItems) => CustomListDetail(
        id: id,
        userId: userId,
        ownerUsername: ownerUsername,
        name: name,
        description: description,
        isPublic: isPublic,
        itemsCount: nextItems.length,
        createdAt: createdAt,
        updatedAt: updatedAt,
        containsItem: containsItem,
        previewPosters: previewPosters,
        items: nextItems,
      );

  factory CustomListDetail.fromJson(Map<String, dynamic> j) => CustomListDetail(
        id: _asInt(j['id']) ?? 0,
        userId: _asInt(j['user_id']) ?? 0,
        ownerUsername: _asString(j['owner_username']),
        name: _asString(j['name']),
        description: _asNullableString(j['description']),
        isPublic: _asBool(j['is_public'], fallback: true),
        itemsCount: _asInt(j['items_count']) ?? 0,
        createdAt: _asString(j['created_at']),
        updatedAt: _asString(j['updated_at']),
        containsItem: _asBool(j['contains_item']),
        previewPosters: ((j['preview_posters'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        items: ((j['items'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CustomListItem.fromJson)
            .toList(),
      );
}
