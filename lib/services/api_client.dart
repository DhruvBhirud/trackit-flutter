import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;

  const ApiException(this.message, this.statusCode);

  /// Extracts a user-readable error string without '[object Object]' noise.
  static String readable(Object error) {
    if (error is ApiException) return error.message;
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) return raw.substring('Exception: '.length).trim();
    return raw.isEmpty ? 'Request failed' : raw;
  }

  @override
  String toString() => message;
}

String formatApiErrorDetail(dynamic detail, int status) {
  if (detail is String && detail.trim().isNotEmpty) {
    return detail.trim();
  }
  if (detail is List && detail.isNotEmpty) {
    final messages = <String>[];
    for (final item in detail) {
      if (item is String && item.trim().isNotEmpty) {
        messages.add(item.trim());
      } else if (item is Map) {
        final rawMsg = (item['msg']?.toString() ?? '')
            .replaceFirst(RegExp(r'^Value error,\s*', caseSensitive: false), '');
        final loc = item['loc'];
        String? field;
        if (loc is List && loc.isNotEmpty) {
          final last = loc.last;
          if (last is String && last != 'body') {
            field = last.replaceAll('_', ' ');
          }
        }
        if (rawMsg.isNotEmpty && field != null && field.isNotEmpty) {
          if (rawMsg.toLowerCase().contains(field.toLowerCase())) {
            messages.add(rawMsg);
          } else {
            messages.add('${field[0].toUpperCase()}${field.substring(1)}: $rawMsg');
          }
        } else if (rawMsg.isNotEmpty) {
          messages.add(rawMsg);
        }
      }
    }
    if (messages.isNotEmpty) return messages.join(' ');
  }
  if (detail is Map) {
    final msg = detail['message'] ?? detail['msg'];
    if (msg is String && msg.trim().isNotEmpty) return msg.trim();
  }
  return 'Request failed ($status)';
}

class _CachedEntry {
  final DateTime expiresAt;
  final dynamic data;
  const _CachedEntry(this.expiresAt, this.data);
}

class TrackItApiClient {
  TrackItApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  String _baseUrl = AppConfig.defaultApiBaseUrl;
  String? _token;
  final http.Client _http;
  final Map<String, Future<dynamic>> _inflightGets = {};
  final Map<String, _CachedEntry> _cache = {};

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void configure({String? baseUrl, String? token, bool clearToken = false}) {
    if (baseUrl != null) {
      final norm = AppConfig.normalizeBaseUrl(baseUrl);
      if (norm != _baseUrl) {
        _baseUrl = norm;
        _cache.clear();
        _inflightGets.clear();
      }
    }
    if (clearToken) {
      _token = null;
      _cache.clear();
      _inflightGets.clear();
    } else if (token != null) {
      _token = token;
      _cache.clear();
      _inflightGets.clear();
    }
  }

  void clearCache() => _cache.clear();

  void invalidateUserCache() {
    _cache.removeWhere(
      (key, _) =>
          !key.contains('/catalog/genres') && !key.contains('/catalog/providers'),
    );
  }

  Uri _uri(String apiPath, [Map<String, String?>? query]) {
    final normalizedPath = apiPath.startsWith('/') ? apiPath : '/$apiPath';
    final uri = Uri.parse('$_baseUrl/api/v1$normalizedPath');
    if (query == null || query.isEmpty) return uri;
    final clean = <String, String>{};
    for (final entry in query.entries) {
      if (entry.value != null && entry.value!.isNotEmpty) {
        clean[entry.key] = entry.value!;
      }
    }
    return uri.replace(queryParameters: clean.isEmpty ? null : clean);
  }

  Map<String, String> _headers({bool jsonBody = false}) {
    final h = <String, String>{'Accept': 'application/json'};
    if (jsonBody) h['Content-Type'] = 'application/json';
    if (_token != null && _token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $_token';
    }
    return h;
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, String?>? query,
    Object? body,
    Duration? cacheTtl,
    bool forceRefresh = false,
    Duration timeout = const Duration(seconds: 25),
  }) async {
    final uri = _uri(path, query);
    final urlKey = '$method:$uri';

    if (!forceRefresh && method == 'GET' && cacheTtl != null) {
      final cached = _cache[urlKey];
      if (cached != null && DateTime.now().isBefore(cached.expiresAt)) {
        return cached.data;
      }
      _cache.remove(urlKey);
    }

    if (!forceRefresh && method == 'GET') {
      final existing = _inflightGets[urlKey];
      if (existing != null) return existing;
    }

    Future<http.Response> sendOnce() {
      final headers = _headers(jsonBody: body != null);
      final encoded = body != null ? jsonEncode(body) : null;
      switch (method) {
        case 'GET':
          return _http.get(uri, headers: headers).timeout(timeout);
        case 'POST':
          return _http
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 30));
        case 'PATCH':
          return _http.patch(uri, headers: headers, body: encoded).timeout(timeout);
        case 'PUT':
          return _http.put(uri, headers: headers, body: encoded).timeout(timeout);
        case 'DELETE':
          return _http.delete(uri, headers: headers).timeout(timeout);
        default:
          throw ArgumentError('Unsupported HTTP method: $method');
      }
    }

    bool isRetryableStatus(int code) =>
        code == 500 || code == 502 || code == 503 || code == 504;

    Future<dynamic> run() async {
      late http.Response resp;
      final maxAttempts = method == 'GET' ? 2 : 1;
      for (var attempt = 0; attempt < maxAttempts; attempt++) {
        try {
          resp = await sendOnce();
        } catch (e) {
          if (e is ApiException) rethrow;
          if (attempt + 1 < maxAttempts) {
            await Future<void>.delayed(const Duration(milliseconds: 400));
            continue;
          }
          throw ApiException('Network error: $e', 0);
        }

        if (isRetryableStatus(resp.statusCode) && attempt + 1 < maxAttempts) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          continue;
        }
        break;
      }

      if (resp.statusCode == 204) return null;

      dynamic decoded;
      if (resp.bodyBytes.isNotEmpty) {
        try {
          decoded = jsonDecode(utf8.decode(resp.bodyBytes));
        } catch (_) {
          decoded = null;
        }
      }

      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        final detail = decoded is Map ? decoded['detail'] : null;
        throw ApiException(formatApiErrorDetail(detail, resp.statusCode), resp.statusCode);
      }

      if (method != 'GET') {
        invalidateUserCache();
      } else if (cacheTtl != null) {
        if (_cache.length >= 200) {
          _cache.remove(_cache.keys.first);
        }
        _cache[urlKey] = _CachedEntry(DateTime.now().add(cacheTtl), decoded);
      }
      return decoded;
    }

    if (method == 'GET') {
      final fut = run().whenComplete(() {
        _inflightGets.remove(urlKey);
      });
      _inflightGets[urlKey] = fut;
      return fut;
    }
    return run();
  }

  // ---- Auth & User Settings ----

  Future<({String accessToken, User user})> login(String identifier, String password) async {
    final data = await _request('POST', '/auth/login', body: {
      'identifier': identifier.trim(),
      'password': password,
    }) as Map<String, dynamic>;
    return (
      accessToken: data['access_token'] as String,
      user: User.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<({String accessToken, User user})> register({
    required String username,
    required String email,
    required String password,
    String displayName = '',
  }) async {
    final data = await _request('POST', '/auth/register', body: {
      'username': username.trim(),
      'email': email.trim(),
      'display_name': displayName.trim(),
      'password': password,
    }) as Map<String, dynamic>;
    return (
      accessToken: data['access_token'] as String,
      user: User.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<User> me({Duration timeout = const Duration(seconds: 20)}) async {
    final data = await _request('GET', '/auth/me', timeout: timeout) as Map<String, dynamic>;
    return User.fromJson(data);
  }

  Future<User> updateMe({
    String? displayName,
    bool? isPrivate,
    bool? notifyNewEpisodes,
    bool? notifyMovieReleases,
    String? watchRegion,
    List<WatchProviderItem>? streamingSubscriptions,
    String? tmdbApiKey,
    bool setTmdbApiKey = false,
  }) async {
    final body = <String, dynamic>{};
    if (displayName != null) body['display_name'] = displayName;
    if (isPrivate != null) body['is_private'] = isPrivate;
    if (notifyNewEpisodes != null) body['notify_new_episodes'] = notifyNewEpisodes;
    if (notifyMovieReleases != null) body['notify_movie_releases'] = notifyMovieReleases;
    if (watchRegion != null) body['watch_region'] = watchRegion;
    if (streamingSubscriptions != null) {
      body['streaming_subscriptions'] = streamingSubscriptions
          .map((s) => {
                'provider_id': s.providerId,
                'provider_name': s.providerName,
                'logo_path': s.logoPath,
              })
          .toList();
    }
    if (setTmdbApiKey) body['tmdb_api_key'] = tmdbApiKey;
    final data = await _request('PATCH', '/auth/me', body: body) as Map<String, dynamic>;
    return User.fromJson(data);
  }

  Future<TMDBKeyTestResult> testTmdbKey({String? apiKey}) async {
    final data = await _request('POST', '/auth/me/tmdb-test', body: {
      'api_key': apiKey,
    }) as Map<String, dynamic>;
    return TMDBKeyTestResult.fromJson(data);
  }

  Future<PaginatedResponse<OAuthClientModel>> getOAuthApps({int page = 1, int limit = 20}) async {
    final data = await _request('GET', '/auth/oauth-apps', query: {
      'page': '$page',
      'limit': '$limit',
    }) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, OAuthClientModel.fromJson);
  }

  Future<OAuthClientModel> createOAuthApp({
    required String name,
    String description = '',
    required List<String> redirectUris,
  }) async {
    final data = await _request('POST', '/auth/oauth-apps', body: {
      'name': name,
      'description': description,
      'redirect_uris': redirectUris,
    }) as Map<String, dynamic>;
    return OAuthClientModel.fromJson(data);
  }

  Future<void> deleteOAuthApp(String clientId) async {
    await _request('DELETE', '/auth/oauth-apps/$clientId');
  }

  Future<String> activateDevice({required String userCode, required bool approved}) async {
    final data = await _request('POST', '/auth/device-activate', body: {
      'user_code': userCode,
      'approved': approved,
    }) as Map<String, dynamic>;
    return data['status']?.toString() ?? 'unknown';
  }

  // ---- Catalog & Search ----

  Future<CatalogGenres> getCatalogGenres() async {
    final data = await _request(
      'GET',
      '/catalog/genres',
      cacheTtl: const Duration(minutes: 10),
    ) as Map<String, dynamic>;
    return CatalogGenres.fromJson(data);
  }

  Future<PaginatedResponse<SearchResult>> searchCatalog({
    required String q,
    String mediaType = 'multi',
    int page = 1,
    int limit = 18,
    bool forceRefresh = false,
  }) async {
    final data = await _request(
      'GET',
      '/catalog/search',
      query: {
        'q': q,
        'media_type': mediaType,
        'page': '$page',
        'limit': '$limit',
      },
      cacheTtl: const Duration(minutes: 2),
      forceRefresh: forceRefresh,
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, SearchResult.fromJson);
  }

  Future<PaginatedResponse<SearchResult>> discoverCatalog({
    String mediaType = 'all',
    String category = 'trending',
    String? genre,
    String? country,
    String? theme,
    String? sort,
    bool parentSafe = false,
    String certCountry = 'US',
    bool mySubscriptions = false,
    int page = 1,
    int limit = 12,
    bool forceRefresh = false,
  }) async {
    final data = await _request(
      'GET',
      '/catalog/discover',
      query: {
        'media_type': mediaType,
        'category': category,
        'genre': genre,
        'country': country,
        'theme': theme,
        'sort': sort,
        if (parentSafe) 'parent_safe': 'true',
        if (parentSafe) 'cert_country': certCountry,
        if (mySubscriptions) 'my_subscriptions': 'true',
        'page': '$page',
        'limit': '$limit',
      },
      cacheTtl: const Duration(minutes: 2),
      forceRefresh: forceRefresh,
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, SearchResult.fromJson);
  }

  Future<Movie> importMovie(int tmdbId) async {
    final data = await _request('POST', '/catalog/movies/$tmdbId/import') as Map<String, dynamic>;
    return Movie.fromJson(data);
  }

  Future<ShowDetail> importShow(int tmdbId) async {
    final data = await _request('POST', '/catalog/shows/$tmdbId/import') as Map<String, dynamic>;
    return ShowDetail.fromJson(data);
  }

  Future<Movie> getMovie(int movieId) async {
    final data = await _request(
      'GET',
      '/catalog/movies/$movieId',
      cacheTtl: const Duration(minutes: 2),
    ) as Map<String, dynamic>;
    return Movie.fromJson(data);
  }

  Future<Movie> getMovieByTmdb(int tmdbId) async {
    final data = await _request(
      'GET',
      '/catalog/tmdb/movies/$tmdbId',
      cacheTtl: const Duration(minutes: 2),
    ) as Map<String, dynamic>;
    return Movie.fromJson(data);
  }

  Future<ShowDetail> getShow(int showId) async {
    final data = await _request(
      'GET',
      '/catalog/shows/$showId',
      cacheTtl: const Duration(minutes: 2),
    ) as Map<String, dynamic>;
    return ShowDetail.fromJson(data);
  }

  Future<ShowDetail> getShowByTmdb(int tmdbId) async {
    final data = await _request(
      'GET',
      '/catalog/tmdb/shows/$tmdbId',
      cacheTtl: const Duration(minutes: 2),
    ) as Map<String, dynamic>;
    return ShowDetail.fromJson(data);
  }

  Future<ContentSuitability> getMovieSuitability(
    int movieId, {
    String region = 'US',
  }) async {
    final data = await _request(
      'GET',
      '/catalog/movies/$movieId/suitability',
      query: {'region': region},
    ) as Map<String, dynamic>;
    return ContentSuitability.fromJson(data);
  }

  Future<ContentSuitability> getShowSuitability(
    int showId, {
    String region = 'US',
    int? season,
    int? episode,
  }) async {
    final data = await _request(
      'GET',
      '/catalog/shows/$showId/suitability',
      query: {
        'region': region,
        'season': ?season?.toString(),
        'episode': ?episode?.toString(),
      },
    ) as Map<String, dynamic>;
    return ContentSuitability.fromJson(data);
  }

  Future<WatchProviders> getWatchProviders({
    required String mediaType,
    required int localId,
    required String region,
  }) async {
    final seg = mediaType == 'movie' ? 'movies' : 'shows';
    final data = await _request(
      'GET',
      '/catalog/$seg/$localId/watch-providers',
      query: {'region': region},
      cacheTtl: const Duration(minutes: 5),
    ) as Map<String, dynamic>;
    return WatchProviders.fromJson(data);
  }

  Future<List<WatchProviderItem>> getWatchProviderCatalog({String region = 'US'}) async {
    final data = await _request(
      'GET',
      '/catalog/providers',
      query: {'region': region},
      cacheTtl: const Duration(minutes: 15),
    ) as List<dynamic>;
    return data.whereType<Map<String, dynamic>>().map(WatchProviderItem.fromJson).toList();
  }

  // ---- Tracking, Watchlist, Ratings ----

  Future<PaginatedResponse<MyShowItem>> getUpNext({
    int page = 1,
    int limit = 12,
    String sort = 'last_watched',
    String? q,
    bool forceRefresh = false,
  }) async {
    final data = await _request(
      'GET',
      '/tracking/up-next',
      query: {
        'page': '$page',
        'limit': '$limit',
        'sort': sort,
        'q': q,
      },
      cacheTtl: const Duration(seconds: 45),
      forceRefresh: forceRefresh,
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, MyShowItem.fromJson);
  }

  Future<void> hideShow(int showId) async {
    await _request('POST', '/tracking/shows/$showId/hide');
  }

  Future<void> unhideShow(int showId) async {
    await _request('DELETE', '/tracking/shows/$showId/hide');
  }

  Future<PaginatedResponse<MyShowItem>> getMyShows({
    int page = 1,
    int limit = 12,
    String? status,
    String? q,
    bool forceRefresh = false,
  }) async {
    final data = await _request(
      'GET',
      '/tracking/my-shows',
      query: {
        'page': '$page',
        'limit': '$limit',
        'status': status,
        'q': q,
      },
      cacheTtl: const Duration(seconds: 45),
      forceRefresh: forceRefresh,
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, MyShowItem.fromJson);
  }

  Future<PaginatedResponse<MyMovieItem>> getMyMovies({
    int page = 1,
    int limit = 12,
    String? q,
    bool forceRefresh = false,
  }) async {
    final data = await _request(
      'GET',
      '/tracking/my-movies',
      query: {
        'page': '$page',
        'limit': '$limit',
        'q': q,
      },
      cacheTtl: const Duration(seconds: 45),
      forceRefresh: forceRefresh,
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, MyMovieItem.fromJson);
  }

  Future<PaginatedResponse<WatchlistItem>> getWatchlist({
    int page = 1,
    int limit = 12,
    String? itemType,
    bool forceRefresh = false,
  }) async {
    final data = await _request(
      'GET',
      '/tracking/watchlist',
      query: {
        'page': '$page',
        'limit': '$limit',
        'item_type': itemType,
      },
      cacheTtl: const Duration(seconds: 45),
      forceRefresh: forceRefresh,
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, WatchlistItem.fromJson);
  }

  Future<int> addToWatchlist({required String itemType, required int itemId}) async {
    final data = await _request('POST', '/tracking/watchlist', body: {
      'item_type': itemType,
      'item_id': itemId,
    }) as Map<String, dynamic>;
    return (data['id'] as num).toInt();
  }

  Future<void> removeFromWatchlist(int watchlistId) async {
    await _request('DELETE', '/tracking/watchlist/$watchlistId');
  }

  Future<({int localId, int? watchlistId})> toggleDiscoverWatchlist(SearchResult item) async {
    if (item.watchlistId != null) {
      await removeFromWatchlist(item.watchlistId!);
      return (localId: item.localId ?? 0, watchlistId: null);
    }
    var localId = item.localId;
    if (localId == null) {
      if (item.mediaType == 'movie') {
        localId = (await importMovie(item.tmdbId)).id;
      } else {
        localId = (await importShow(item.tmdbId)).id;
      }
    }
    final wlId = await addToWatchlist(
      itemType: item.mediaType == 'movie' ? 'movie' : 'show',
      itemId: localId,
    );
    return (localId: localId, watchlistId: wlId);
  }

  Future<MovieUserStatus> getMovieStatus(int movieId) async {
    final data = await _request('GET', '/tracking/movies/$movieId/status') as Map<String, dynamic>;
    return MovieUserStatus.fromJson(data);
  }

  Future<void> watchMovie(int movieId, {DateTime? watchedAt}) async {
    await _request(
      'POST',
      '/tracking/movies/$movieId/watch',
      body: watchedAt != null ? {'watched_at': watchedAt.toUtc().toIso8601String()} : null,
    );
  }

  Future<ShowProgress> getShowProgress(int showId) async {
    final data = await _request('GET', '/tracking/shows/$showId/progress') as Map<String, dynamic>;
    return ShowProgress.fromJson(data);
  }

  Future<void> watchShow(
    int showId, {
    DateTime? watchedAt,
    bool rewatch = false,
  }) async {
    final Map<String, dynamic> payload = {
      if (rewatch) 'rewatch': true,
      if (watchedAt != null) 'watched_at': watchedAt.toUtc().toIso8601String(),
    };
    await _request(
      'POST',
      '/tracking/shows/$showId/watch',
      body: payload.isNotEmpty ? payload : null,
    );
  }

  Future<void> unwatchShow(int showId) async {
    await _request('DELETE', '/tracking/shows/$showId/watch');
  }

  Future<void> watchEpisode(
    int episodeId, {
    bool markPreviousInSeason = false,
    bool markPreviousSeasons = false,
    DateTime? watchedAt,
  }) async {
    await _request('POST', '/tracking/episodes/$episodeId/watch', body: {
      'mark_previous_in_season': markPreviousInSeason,
      'mark_previous_seasons': markPreviousSeasons,
      if (watchedAt != null) 'watched_at': watchedAt.toUtc().toIso8601String(),
    });
  }

  Future<void> unwatchEpisode(int episodeId) async {
    await _request('DELETE', '/tracking/episodes/$episodeId/watch');
  }

  Future<void> watchSeason(int seasonId, {bool rewatch = false, DateTime? watchedAt}) async {
    await _request('POST', '/tracking/seasons/$seasonId/watch', body: {
      'rewatch': rewatch,
      if (watchedAt != null) 'watched_at': watchedAt.toUtc().toIso8601String(),
    });
  }

  Future<PaginatedResponse<WatchHistoryItem>> getHistory({
    int page = 1,
    int limit = 24,
    String? itemType,
    String? q,
  }) async {
    final data = await _request('GET', '/tracking/history', query: {
      'page': '$page',
      'limit': '$limit',
      'item_type': itemType,
      'q': q,
    }) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, WatchHistoryItem.fromJson);
  }

  Future<WatchHistoryItem> updateHistoryEntry(int historyId, DateTime watchedAt) async {
    final data = await _request(
      'PATCH',
      '/tracking/history/$historyId',
      body: {'watched_at': watchedAt.toUtc().toIso8601String()},
    ) as Map<String, dynamic>;
    return WatchHistoryItem.fromJson(data);
  }

  Future<void> deleteHistoryEntry(int historyId) async {
    await _request('DELETE', '/tracking/history/$historyId');
  }

  Future<void> unwatchSeason(int seasonId) async {
    await _request('DELETE', '/tracking/seasons/$seasonId/watch');
  }

  Future<void> upsertRating({
    required String itemType,
    required int itemId,
    required int rating,
  }) async {
    await _request('POST', '/tracking/ratings', body: {
      'item_type': itemType,
      'item_id': itemId,
      'rating': rating,
    });
  }

  Future<void> deleteRating({required String itemType, required int itemId}) async {
    await _request('DELETE', '/tracking/ratings', query: {
      'item_type': itemType,
      'item_id': '$itemId',
    });
  }

  // ---- Stats & Calendar ----

  Future<UserStats> getStats() async {
    final data = await _request('GET', '/stats/me') as Map<String, dynamic>;
    return UserStats.fromJson(data);
  }

  Future<YearlyStats> getYearlyStats(int year) async {
    final data = await _request('GET', '/stats/me/year/$year') as Map<String, dynamic>;
    return YearlyStats.fromJson(data);
  }

  Future<CalendarResponse> getCalendar({String? startDate, int days = 14}) async {
    final data = await _request('GET', '/calendar', query: {
      'start_date': startDate,
      'days': '$days',
    }) as Map<String, dynamic>;
    return CalendarResponse.fromJson(data);
  }

  // ---- Community & Profiles ----

  Future<UnreadCounts> getUnreadCounts() async {
    final data = await _request('GET', '/community/notifications/unread-count')
        as Map<String, dynamic>;
    return UnreadCounts.fromJson(data);
  }

  Future<NotificationPage> getNotifications({int page = 1, int limit = 15}) async {
    final data = await _request('GET', '/community/notifications', query: {
      'page': '$page',
      'limit': '$limit',
    }) as Map<String, dynamic>;
    return NotificationPage.fromJson(data);
  }

  Future<UnreadCounts> markNotificationsRead() async {
    final data = await _request('POST', '/community/notifications/read') as Map<String, dynamic>;
    return UnreadCounts.fromJson(data);
  }

  Future<UnreadCounts> syncReleaseNotifications() async {
    final data = await _request('POST', '/community/notifications/sync-releases')
        as Map<String, dynamic>;
    return UnreadCounts.fromJson(data);
  }

  Future<PaginatedResponse<CommunityFeedItem>> getFeed({int page = 1, int limit = 18}) async {
    final data = await _request('GET', '/community/feed', query: {
      'page': '$page',
      'limit': '$limit',
    }) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, CommunityFeedItem.fromJson);
  }

  Future<PaginatedResponse<CommunityUserSummary>> getCommunityUsers({
    String filter = 'all',
    String? q,
    int page = 1,
    int limit = 18,
  }) async {
    final data = await _request('GET', '/community/users', query: {
      'filter': filter,
      'q': q,
      'page': '$page',
      'limit': '$limit',
    }) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, CommunityUserSummary.fromJson);
  }

  Future<CommunityUserSummary> getCommunityUser(String username) async {
    final data = await _request('GET', '/community/users/${Uri.encodeComponent(username)}')
        as Map<String, dynamic>;
    return CommunityUserSummary.fromJson(data);
  }

  Future<FollowStatus> followUser(String username) async {
    final data = await _request('POST', '/community/users/${Uri.encodeComponent(username)}/follow')
        as Map<String, dynamic>;
    return FollowStatus.fromJson(data);
  }

  Future<FollowStatus> unfollowUser(String username) async {
    final data = await _request(
      'DELETE',
      '/community/users/${Uri.encodeComponent(username)}/follow',
    ) as Map<String, dynamic>;
    return FollowStatus.fromJson(data);
  }

  Future<({int followersCount, int followingCount})> removeFollower(String username) async {
    final data = await _request(
      'DELETE',
      '/community/followers/${Uri.encodeComponent(username)}',
    ) as Map<String, dynamic>;
    return (
      followersCount: (data['followers_count'] as num).toInt(),
      followingCount: (data['following_count'] as num).toInt(),
    );
  }

  Future<PaginatedResponse<CommunityUserSummary>> getFollowRequests({
    int page = 1,
    int limit = 20,
  }) async {
    final data = await _request('GET', '/community/follow-requests', query: {
      'page': '$page',
      'limit': '$limit',
    }) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, CommunityUserSummary.fromJson);
  }

  Future<FollowStatus> acceptFollowRequest(String username) async {
    final data = await _request(
      'POST',
      '/community/follow-requests/${Uri.encodeComponent(username)}/accept',
    ) as Map<String, dynamic>;
    return FollowStatus.fromJson(data);
  }

  Future<void> declineFollowRequest(String username) async {
    await _request('POST', '/community/follow-requests/${Uri.encodeComponent(username)}/decline');
  }

  Future<PaginatedResponse<PublicUserShow>> getUserShows(
    String username, {
    String? status,
    String? q,
    int page = 1,
    int limit = 12,
  }) async {
    final data = await _request(
      'GET',
      '/community/users/${Uri.encodeComponent(username)}/shows',
      query: {'status': status, 'q': q, 'page': '$page', 'limit': '$limit'},
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, PublicUserShow.fromJson);
  }

  Future<PaginatedResponse<PublicUserMovie>> getUserMovies(
    String username, {
    String? q,
    int page = 1,
    int limit = 12,
  }) async {
    final data = await _request(
      'GET',
      '/community/users/${Uri.encodeComponent(username)}/movies',
      query: {'q': q, 'page': '$page', 'limit': '$limit'},
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, PublicUserMovie.fromJson);
  }

  Future<PaginatedResponse<WatchlistItem>> getUserWatchlist(
    String username, {
    String? itemType,
    int page = 1,
    int limit = 12,
  }) async {
    final data = await _request(
      'GET',
      '/community/users/${Uri.encodeComponent(username)}/watchlist',
      query: {'item_type': itemType, 'page': '$page', 'limit': '$limit'},
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, WatchlistItem.fromJson);
  }

  Future<PaginatedResponse<CommunityUserSummary>> getUserFollowers(
    String username, {
    int page = 1,
    int limit = 12,
  }) async {
    final data = await _request(
      'GET',
      '/community/users/${Uri.encodeComponent(username)}/followers',
      query: {'page': '$page', 'limit': '$limit'},
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, CommunityUserSummary.fromJson);
  }

  Future<PaginatedResponse<CommunityUserSummary>> getUserFollowing(
    String username, {
    int page = 1,
    int limit = 12,
  }) async {
    final data = await _request(
      'GET',
      '/community/users/${Uri.encodeComponent(username)}/following',
      query: {'page': '$page', 'limit': '$limit'},
    ) as Map<String, dynamic>;
    return PaginatedResponse.fromJson(data, CommunityUserSummary.fromJson);
  }

  // ---- Custom Lists ----

  Future<List<CustomListSummary>> getLists({String? itemType, int? itemId}) async {
    final data = await _request(
      'GET',
      '/lists',
      query: {
        'item_type': ?itemType,
        'item_id': ?itemId?.toString(),
      },
    ) as List<dynamic>;
    return data.whereType<Map<String, dynamic>>().map(CustomListSummary.fromJson).toList();
  }

  Future<List<CustomListSummary>> getUserLists(String username) async {
    final data = await _request(
      'GET',
      '/lists/users/${Uri.encodeComponent(username)}',
    ) as List<dynamic>;
    return data.whereType<Map<String, dynamic>>().map(CustomListSummary.fromJson).toList();
  }

  Future<CustomListSummary> createList({
    required String name,
    String? description,
    bool isPublic = true,
  }) async {
    final data = await _request(
      'POST',
      '/lists',
      body: {
        'name': name,
        'description': ?description,
        'is_public': isPublic,
      },
    ) as Map<String, dynamic>;
    return CustomListSummary.fromJson(data);
  }

  Future<CustomListDetail> getListDetail(int listId) async {
    final data = await _request('GET', '/lists/$listId') as Map<String, dynamic>;
    return CustomListDetail.fromJson(data);
  }

  Future<CustomListSummary> updateList(
    int listId, {
    String? name,
    String? description,
    bool clearDescription = false,
    bool? isPublic,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (clearDescription) {
      body['description'] = null;
    } else if (description != null) {
      body['description'] = description;
    }
    if (isPublic != null) body['is_public'] = isPublic;
    final data = await _request('PATCH', '/lists/$listId', body: body) as Map<String, dynamic>;
    return CustomListSummary.fromJson(data);
  }

  Future<void> deleteList(int listId) async {
    await _request('DELETE', '/lists/$listId');
  }

  Future<CustomListItem> addItemToList(
    int listId, {
    required String itemType,
    required int itemId,
    String? notes,
  }) async {
    final data = await _request(
      'POST',
      '/lists/$listId/items',
      body: {
        'item_type': itemType,
        'item_id': itemId,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    ) as Map<String, dynamic>;
    return CustomListItem.fromJson(data);
  }

  Future<void> removeMediaFromList(
    int listId, {
    required String itemType,
    required int itemId,
  }) async {
    await _request(
      'DELETE',
      '/lists/$listId/items/by-media',
      query: {'item_type': itemType, 'item_id': '$itemId'},
    );
  }

  Future<void> removeItemFromList(int listId, int listItemId) async {
    await _request('DELETE', '/lists/$listId/items/$listItemId');
  }

  Future<CustomListDetail> reorderList(int listId, List<int> itemIds) async {
    final data = await _request(
      'PUT',
      '/lists/$listId/reorder',
      body: {'item_ids': itemIds},
    ) as Map<String, dynamic>;
    return CustomListDetail.fromJson(data);
  }

  // ---- Backup & Restore ----

  Future<List<BackupJob>> getBackupJobs() async {
    final data = await _request('GET', '/backup/jobs') as List<dynamic>;
    return data.whereType<Map<String, dynamic>>().map(BackupJob.fromJson).toList();
  }

  Future<BackupJob> getBackupJob(String jobId) async {
    final data = await _request('GET', '/backup/jobs/$jobId') as Map<String, dynamic>;
    return BackupJob.fromJson(data);
  }

  Future<Uint8List> exportJsonBackupBytes() async {
    final uri = _uri('/backup/export/json');
    final resp = await _http.get(uri, headers: _headers()).timeout(const Duration(seconds: 45));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw ApiException('Failed to export backup (${resp.statusCode})', resp.statusCode);
    }
    return resp.bodyBytes;
  }

  Future<BackupJob> importTvTimeFiles(
    List<({String name, Uint8List bytes})> files, {
    required bool skipDuplicates,
  }) async {
    final uri = _uri('/backup/import/tvtime');
    final req = http.MultipartRequest('POST', uri);
    if (_token != null && _token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $_token';
    }
    req.fields['skip_duplicates'] = skipDuplicates ? 'true' : 'false';
    for (final f in files) {
      req.files.add(http.MultipartFile.fromBytes('files', f.bytes, filename: f.name));
    }
    final streamed = await _http.send(req).timeout(const Duration(seconds: 60));
    final resp = await http.Response.fromStream(streamed);
    final decoded = resp.bodyBytes.isNotEmpty ? jsonDecode(utf8.decode(resp.bodyBytes)) : null;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw ApiException(
        formatApiErrorDetail(decoded is Map ? decoded['detail'] : null, resp.statusCode),
        resp.statusCode,
      );
    }
    return BackupJob.fromJson(decoded as Map<String, dynamic>);
  }

  Future<Map<String, int>> importJsonBackup(String name, Uint8List bytes) async {
    final uri = _uri('/backup/import/json');
    final req = http.MultipartRequest('POST', uri);
    if (_token != null && _token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $_token';
    }
    req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: name));
    final streamed = await _http.send(req).timeout(const Duration(seconds: 60));
    final resp = await http.Response.fromStream(streamed);
    final decoded = resp.bodyBytes.isNotEmpty ? jsonDecode(utf8.decode(resp.bodyBytes)) : null;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw ApiException(
        formatApiErrorDetail(decoded is Map ? decoded['detail'] : null, resp.statusCode),
        resp.statusCode,
      );
    }
    final map = <String, int>{};
    if (decoded is Map) {
      for (final e in decoded.entries) {
        if (e.value is num) map[e.key.toString()] = (e.value as num).toInt();
      }
    }
    return map;
  }
}
