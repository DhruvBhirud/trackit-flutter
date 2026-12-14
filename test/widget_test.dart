import 'dart:convert';

import 'package:flutter/foundation.dart' show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart'
    show GlassTabBar, IndicatorLensOptics;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trackit_flutter/config/app_config.dart';
import 'package:trackit_flutter/main.dart';
import 'package:trackit_flutter/models/models.dart';
import 'package:trackit_flutter/screens/auth_screens.dart';
import 'package:trackit_flutter/screens/main_shell.dart';
import 'package:trackit_flutter/services/api_client.dart';
import 'package:trackit_flutter/state/app_state.dart';
import 'package:trackit_flutter/theme/app_theme.dart';
import 'package:trackit_flutter/widgets/discover_card.dart';
import 'package:trackit_flutter/widgets/liquid_glass.dart';
import 'package:trackit_flutter/widgets/shimmer.dart';
import 'package:trackit_flutter/widgets/suitability_card.dart';
import 'package:trackit_flutter/widgets/title_extras_section.dart';

void main() {
  group('AppConfig & formatting', () {
    test('defaultApiBaseUrl points to production backend by default', () {
      expect(AppConfig.defaultApiBaseUrl, 'https://trackit-backend-v2.vercel.app');
    });

    test('normalizeBaseUrl strips trailing slashes', () {
      expect(
        AppConfig.normalizeBaseUrl('https://api.trackit.example/// '),
        'https://api.trackit.example',
      );
    });

    test('formatReleaseDate parses ISO date safely', () {
      expect(AppConfig.formatReleaseDate('2027-07-21'), 'Jul 21, 2027');
      expect(AppConfig.formatReleaseDate(null), isNull);
    });

    test('tmdbImageUrl builds TMDB image paths cleanly', () {
      expect(
        AppConfig.tmdbImageUrl('/abc.jpg', size: 'w342'),
        'https://image.tmdb.org/t/p/w342/abc.jpg',
      );
      expect(AppConfig.tmdbImageUrl(''), isNull);
    });
  });

  group('API error formatting & models', () {
    test('formatApiErrorDetail flattens FastAPI Pydantic lists without [object Object]', () {
      final msg = formatApiErrorDetail([
        {
          'loc': ['body', 'username'],
          'msg': 'Value error, Username cannot contain leading or trailing spaces',
        },
        {
          'loc': ['body', 'password'],
          'msg': 'String should have at least 6 characters',
        },
      ], 422);

      expect(msg, contains('Username cannot contain leading or trailing spaces'));
      expect(msg, contains('Password: String should have at least 6 characters'));
      expect(msg, isNot(contains('[object Object]')));
    });

    test('ApiException.readable formats ApiException and generic exceptions', () {
      expect(ApiException.readable(const ApiException('Invalid credentials', 401)), 'Invalid credentials');
      expect(ApiException.readable(Exception('Timeout occurred')), 'Timeout occurred');
    });

    test('SearchResult.fromJson preserves releaseDate and copyWith', () {
      final item = SearchResult.fromJson({
        'media_type': 'movie',
        'tmdb_id': 999,
        'title': 'Future Sci-Fi',
        'year': 2099,
        'release_date': '2099-11-12',
        'overview': 'Upcoming release.',
        'poster_path': '/poster.jpg',
        'local_id': null,
        'watchlist_id': null,
      });

      expect(item.releaseDate, '2099-11-12');
      final updated = item.copyWith(localId: 12, watchlistId: 55);
      expect(updated.localId, 12);
      expect(updated.watchlistId, 55);
      expect(updated.copyWith(clearWatchlist: true).watchlistId, isNull);
    });
  });

  group('Concurrency BusyTracker', () {
    test('tracks concurrent keys independently without dropping siblings', () {
      final tracker = BusyTracker<int>();
      tracker.add(101);
      tracker.add(202);
      expect(tracker.has(101), isTrue);
      expect(tracker.has(202), isTrue);

      tracker.remove(101);
      expect(tracker.has(101), isFalse);
      expect(tracker.has(202), isTrue);
    });
  });

  group('Widget tests', () {
    testWidgets('DiscoverCard displays upcoming release date and hides mark watched on future title',
        (WidgetTester tester) async {
      const futureItem = SearchResult(
        mediaType: 'movie',
        tmdbId: 777,
        title: 'Future Odyssey',
        year: 2099,
        releaseDate: '2099-08-15',
        overview: 'An unreleased movie.',
        posterPath: '',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: DiscoverCard(
              item: futureItem,
              showTypeBadge: true,
              showReleaseDate: true,
              onViewDetail: () {},
              onMarkShortcut: () {},
              onToggleWatchlist: () {},
            ),
          ),
        ),
      );

      expect(find.text('Future Odyssey'), findsOneWidget);
      expect(find.text('Aug 15, 2099'), findsOneWidget);
      expect(find.text('View'), findsOneWidget);
      expect(find.text('Import & Track'), findsNothing);
      expect(find.text('Mark Watched'), findsNothing);
    });

    testWidgets('LoginScreen trims whitespace validation cleanly', (WidgetTester tester) async {
      final appState = AppState();
      await tester.pumpWidget(
        AppStateScope(
          appState: appState,
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const LoginScreen(),
          ),
        ),
      );

      expect(find.text('Server: https://trackit-backend-v2.vercel.app'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pump();
      expect(find.text('Please enter your username or email.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'demo');
      await tester.enterText(find.byType(TextField).at(1), ' secret ');
      expect(find.text('Server: https://trackit-backend-v2.vercel.app'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pump();
      expect(find.text('Password cannot start or end with spaces.'), findsOneWidget);
    });

    testWidgets('TrackItApp gates MainShell behind Sign In and redirects home after auth',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final appState = AppState();
      await tester.runAsync(() => appState.init());

      await tester.pumpWidget(
        AppStateScope(
          appState: appState,
          child: MaterialApp(
            theme: buildAppTheme(),
            home: ListenableBuilder(
              listenable: appState,
              builder: (_, _) =>
                  appState.isLoggedIn ? const MainShell() : const LoginScreen(),
            ),
          ),
        ),
      );

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);

      const user = User(
        id: 1,
        username: 'demo',
        email: 'demo@example.com',
        displayName: 'Demo User',
        timezone: 'UTC',
        dateFormat: 'mdy',
        isPrivate: false,
        hasCustomTmdbApiKey: false,
        createdAt: '2026-01-01T00:00:00Z',
      );
      await tester.runAsync(() => appState.setAuthSession('test-jwt', user));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.text('My Shows'), findsOneWidget);

      await tester.runAsync(() => appState.logout());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);
    });

    testWidgets('TrackItApp boots to LoginScreen by default', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const TrackItApp());
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);
    });

    testWidgets(
        'Sign In transitions to MainShell and Dashboard immediately fetches shows & discover with valid params',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final recordedRequests = <String>[];
      final authHeaders = <String, String?>{};

      final mockClient = MockClient((http.Request req) async {
        recordedRequests.add('${req.method} ${req.url.path}?${req.url.query}');
        authHeaders[req.url.path] = req.headers['Authorization'];

        if (req.url.path == '/api/v1/auth/login') {
          return http.Response(
            jsonEncode({
              'access_token': 'jwt-demo-token',
              'token_type': 'bearer',
              'user': {
                'id': 7,
                'username': 'demo',
                'email': 'demo@example.com',
                'display_name': 'Demo User',
                'timezone': 'UTC',
                'date_format': 'mdy',
                'is_private': false,
                'has_custom_tmdb_api_key': false,
                'created_at': '2026-01-01T00:00:00Z',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path == '/api/v1/tracking/my-shows') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'show': {
                    'id': 42,
                    'tmdb_id': 1396,
                    'slug': 'breaking-bad',
                    'name': 'Breaking Bad',
                    'year': 2008,
                    'overview': 'Chemistry teacher.',
                    'poster_path': '',
                    'backdrop_path': '',
                    'status': 'Ended',
                    'total_episodes': 62,
                  },
                  'progress': {
                    'show_id': 42,
                    'episodes_watched': 10,
                    'aired_episodes': 62,
                    'total_episodes': 62,
                    'progress_percent': 16.1,
                    'status': 'watching',
                    'watched_episode_ids': [1, 2],
                    'episode_plays': {'1': 1},
                  },
                },
              ],
              'total': 1,
              'page': 1,
              'limit': 12,
              'pages': 1,
              'has_next': false,
              'has_prev': false,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path == '/api/v1/catalog/discover') {
          expect(req.url.queryParameters['sort'], 'popular');
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'media_type': 'tv',
                  'tmdb_id': 1399,
                  'title': 'Trending Show Demo',
                  'year': 2026,
                  'overview': 'Popular series.',
                  'poster_path': '',
                  'local_id': null,
                  'watchlist_id': null,
                },
              ],
              'total': 1,
              'page': 1,
              'limit': 12,
              'pages': 1,
              'has_next': false,
              'has_prev': false,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path == '/api/v1/community/notifications/unread-count') {
          return http.Response(
            jsonEncode({'unread_count': 2, 'pending_requests_count': 1}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{"detail":"Unexpected path"}', 404);
      });

      await tester.pumpWidget(TrackItApp(httpClient: mockClient));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();

      expect(find.byType(LoginScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'demo');
      await tester.enterText(find.byType(TextField).at(1), 'password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.text('Breaking Bad'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Trending Show Demo'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Trending Show Demo'), findsOneWidget);
      expect(
        recordedRequests,
        containsAll([
          'POST /api/v1/auth/login?',
          'GET /api/v1/tracking/my-shows?page=1&limit=12',
          'GET /api/v1/catalog/discover?media_type=tv&category=trending&sort=popular&page=1&limit=12',
          'GET /api/v1/community/notifications/unread-count?',
        ]),
      );
      expect(authHeaders['/api/v1/tracking/my-shows'], 'Bearer jwt-demo-token');
    });
  });

  group('Liquid Glass & iOS gestures', () {
    test('buildAppTheme enables LiquidSwipeBack edge transitions across platforms', () {
      final theme = buildAppTheme();
      expect(
        theme.pageTransitionsTheme.builders[TargetPlatform.android],
        isA<LiquidSwipeBackPageTransitionsBuilder>(),
      );
      expect(
        theme.pageTransitionsTheme.builders[TargetPlatform.iOS],
        isA<LiquidSwipeBackPageTransitionsBuilder>(),
      );
    });

    testWidgets('LiquidSwipeBackPageTransitionsBuilder supports Instagram-style swipe-back anywhere',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        body: ListView.builder(
                          itemCount: 30,
                          itemBuilder: (_, idx) => ListTile(title: Text('Row $idx')),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Open Detail'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Detail'));
      await tester.pumpAndSettle();
      expect(find.text('Row 0'), findsOneWidget);

      // Leftward drag in center should NOT pop.
      await tester.dragFrom(const Offset(300, 300), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(find.text('Row 0'), findsOneWidget);

      // Vertical scroll on ListView should scroll cleanly and NOT pop.
      await tester.dragFrom(const Offset(250, 400), const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(find.text('Open Detail'), findsNothing);

      // Instagram-style rightward swipe anywhere on screen (e.g. x=250) pops back cleanly.
      await tester.dragFrom(const Offset(250, 300), const Offset(350, 0));
      await tester.pumpAndSettle();
      expect(find.text('Open Detail'), findsOneWidget);
    });

    testWidgets('LiquidGlassDock switches tabs on tap & horizontal bubble swipe with GlassTabBar',
        (WidgetTester tester) async {
      int selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          scrollBehavior: const LiquidScrollBehavior(),
          home: Scaffold(
            extendBody: true,
            body: const LiquidGlassBackground(
              child: Center(
                child: GlassCard(child: Text('Glass Body')),
              ),
            ),
            bottomNavigationBar: StatefulBuilder(
              builder: (context, setState) => LiquidGlassDock(
                selectedIndex: selected,
                onDestinationSelected: (i) => setState(() => selected = i),
                items: const [
                  LiquidDockItem(icon: Icons.tv_outlined, selectedIcon: Icons.tv, label: 'Shows'),
                  LiquidDockItem(icon: Icons.movie_outlined, selectedIcon: Icons.movie, label: 'Movies'),
                  LiquidDockItem(icon: Icons.explore_outlined, selectedIcon: Icons.explore, label: 'Discover'),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byType(GlassTabBar), findsOneWidget);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        await tester.pump();
        final bar = tester.widget<GlassTabBar>(find.byType(GlassTabBar));
        expect(bar.indicatorLens, IndicatorLensOptics.disabled);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
      expect(find.text('Glass Body'), findsOneWidget);

      await tester.tap(find.text('Movies').first);
      await tester.pumpAndSettle();
      expect(selected, 1);

      // Swiping horizontally across the dock shifts the liquid bubble right toward 'Discover'.
      await tester.drag(find.byType(LiquidGlassDock), const Offset(180, 0));
      await tester.pumpAndSettle();
      expect(selected, 2);
    });

    testWidgets('Shimmer skeletons render smoothly without animation leaks on dispose',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  ShimmerMediaCardList(itemCount: 2),
                  ShimmerListSkeleton(itemCount: 2),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.byType(ShimmerEffect), findsWidgets);
      expect(find.byType(GlassCard), findsNWidgets(4));

      await tester.pump(const Duration(milliseconds: 300));
      // Unmount cleanly without lingering ticker assertions.
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pumpAndSettle();
    });
  });

  group('Indefinite session persistence', () {
    const sampleUserJson = {
      'id': 42,
      'username': 'indefinite_user',
      'email': 'indefinite@example.com',
      'display_name': 'Indefinite User',
      'timezone': 'UTC',
      'date_format': 'mdy',
      'is_private': false,
      'has_custom_tmdb_api_key': false,
      'tmdb_api_key_masked': null,
      'created_at': '2026-01-01T00:00:00Z',
    };

    test('init restores cached user immediately and keeps token on transient 503', () async {
      SharedPreferences.setMockInitialValues({
        'trackit_token': 'persisted-jwt',
        'trackit_user_json': jsonEncode(sampleUserJson),
      });

      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/me') {
          return http.Response('{"detail":"Upstream busy"}', 503);
        }
        return http.Response('{"unread_count":0,"pending_requests_count":0}', 200);
      });

      final state = AppState(httpClient: client);
      await state.init();
      // Let background _syncSessionUser complete.
      await Future<void>.delayed(Duration.zero);

      expect(state.isLoggedIn, isTrue);
      expect(state.user?.username, 'indefinite_user');
      expect(state.api.token, 'persisted-jwt');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('trackit_token'), 'persisted-jwt');
    });

    test('init clears persisted session only when /auth/me returns 401', () async {
      SharedPreferences.setMockInitialValues({
        'trackit_token': 'revoked-jwt',
        'trackit_user_json': jsonEncode(sampleUserJson),
      });

      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/me') {
          return http.Response('{"detail":"Invalid token"}', 401);
        }
        return http.Response('{"unread_count":0,"pending_requests_count":0}', 200);
      });

      final state = AppState(httpClient: client);
      await state.init();
      await Future<void>.delayed(Duration.zero);

      expect(state.isLoggedIn, isFalse);
      expect(state.user, isNull);
      expect(state.api.token, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('trackit_token'), isNull);
      expect(prefs.getString('trackit_user_json'), isNull);
    });

    test('init preserves token without cached user when /auth/me returns 503', () async {
      SharedPreferences.setMockInitialValues({
        'trackit_token': 'cold-start-jwt',
      });

      final client = MockClient((request) async {
        return http.Response('{"detail":"Service unavailable"}', 503);
      });

      final state = AppState(httpClient: client);
      await state.init();

      expect(state.api.token, 'cold-start-jwt');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('trackit_token'), 'cold-start-jwt');
    });
  });

  group('Up Next & Drop/Hide API & Models', () {
    test('ShowProgress parses hidden flag and ApiClient hits up-next and hide endpoints', () async {
      final seenRequests = <String>[];
      final client = MockClient((request) async {
        seenRequests.add('${request.method} ${request.url.path}${request.url.hasQuery ? '?${request.url.query}' : ''}');
        if (request.url.path == '/api/v1/tracking/up-next') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'show': {
                    'id': 42,
                    'tmdb_id': 1399,
                    'slug': 'game-of-thrones',
                    'name': 'Game of Thrones',
                    'overview': 'Westeros',
                    'poster_path': '/got.jpg',
                    'backdrop_path': '',
                    'status': 'Ended',
                    'total_episodes': 73,
                  },
                  'progress': {
                    'show_id': 42,
                    'episodes_watched': 1,
                    'aired_episodes': 10,
                    'total_episodes': 73,
                    'progress_percent': 10.0,
                    'status': 'watching',
                    'hidden': false,
                    'next_episode': {
                      'id': 501,
                      'season_number': 1,
                      'episode_number': 2,
                      'name': 'The Kingsroad',
                      'overview': '',
                      'air_date': '2011-04-24',
                      'still_path': '',
                    },
                  },
                },
              ],
              'total': 1,
              'page': 1,
              'limit': 12,
              'pages': 1,
              'has_next': false,
              'has_prev': false,
            }),
            200,
          );
        }
        return http.Response('{"show_id":42,"hidden":true,"status":"watching"}', 200);
      });

      final api = TrackItApiClient(httpClient: client)
        ..configure(baseUrl: 'https://api.example.com');
      final page = await api.getUpNext(sort: 'air_date');
      expect(page.total, 1);
      expect(page.items.first.progress.hidden, isFalse);
      expect(page.items.first.progress.nextEpisode?.episodeNumber, 2);
      expect(page.items.first.progress.copyWith(hidden: true).hidden, isTrue);

      await api.hideShow(42);
      await api.unhideShow(42);

      expect(seenRequests, [
        'GET /api/v1/tracking/up-next?page=1&limit=12&sort=air_date',
        'POST /api/v1/tracking/shows/42/hide',
        'DELETE /api/v1/tracking/shows/42/hide',
      ]);
    });
  });

  group('Personal Airing Calendar API & Models', () {
    test('CalendarResponse parses date groups and ApiClient queries /calendar', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/calendar');
        expect(request.url.queryParameters['start_date'], '2026-12-13');
        expect(request.url.queryParameters['days'], '14');
        return http.Response(
          jsonEncode({
            'start_date': '2026-12-13',
            'end_date': '2026-12-26',
            'days': 14,
            'total_episodes': 1,
            'total_movies': 1,
            'feed_path': '/api/v1/calendar/feed.ics?token=cal-jwt',
            'dates': [
              {
                'date': '2026-12-14',
                'episodes': [
                  {
                    'item_type': 'episode',
                    'air_date': '2026-12-14',
                    'watched': false,
                    'show': {
                      'id': 42,
                      'tmdb_id': 1399,
                      'slug': 'game-of-thrones',
                      'name': 'Game of Thrones',
                      'overview': '',
                      'poster_path': '/got.jpg',
                      'backdrop_path': '',
                      'status': 'Ended',
                      'total_episodes': 73,
                    },
                    'episode': {
                      'id': 501,
                      'season_number': 1,
                      'episode_number': 2,
                      'name': 'The Kingsroad',
                      'overview': '',
                      'air_date': '2026-12-14',
                      'still_path': '',
                    },
                  },
                ],
                'movies': [
                  {
                    'item_type': 'movie',
                    'release_date': '2026-12-14',
                    'watched': false,
                    'movie': {
                      'id': 77,
                      'tmdb_id': 278,
                      'slug': 'shawshank',
                      'title': 'The Shawshank Redemption',
                      'overview': '',
                      'poster_path': '/shawshank.jpg',
                      'backdrop_path': '',
                    },
                  },
                ],
              },
            ],
          }),
          200,
        );
      });

      final api = TrackItApiClient(httpClient: client)
        ..configure(baseUrl: 'https://api.example.com');
      final cal = await api.getCalendar(startDate: '2026-12-13', days: 14);
      expect(cal.totalEpisodes, 1);
      expect(cal.totalMovies, 1);
      expect(cal.feedPath, '/api/v1/calendar/feed.ics?token=cal-jwt');
      expect(cal.dates.single.episodes.single.episode.name, 'The Kingsroad');
      expect(cal.dates.single.movies.single.movie.title, 'The Shawshank Redemption');
    });
  });

  group('Richer Title Details & Extras', () {
    testWidgets('Movie parses cast, crew, trailers, similar and TitleExtrasSection renders them',
        (WidgetTester tester) async {
      final movie = Movie.fromJson({
        'id': 10,
        'tmdb_id': 278,
        'slug': 'shawshank',
        'title': 'The Shawshank Redemption',
        'overview': 'Hope.',
        'poster_path': '',
        'backdrop_path': '',
        'cast': [
          {'id': 504, 'name': 'Tim Robbins', 'character': 'Andy Dufresne', 'profile_path': ''},
        ],
        'crew': [
          {'id': 4027, 'name': 'Frank Darabont', 'job': 'Director', 'department': 'Directing', 'profile_path': ''},
        ],
        'trailers': [
          {
            'id': 'v1',
            'name': 'Official Trailer',
            'site': 'YouTube',
            'key': 'PLl99DlL6b4',
            'type': 'Trailer',
            'official': true,
            'url': 'https://www.youtube.com/watch?v=PLl99DlL6b4',
          },
        ],
        'similar': [
          {
            'media_type': 'movie',
            'tmdb_id': 766,
            'title': 'Evil Dead II',
            'year': 1987,
            'overview': '',
            'poster_path': '',
            'local_id': 99,
          },
        ],
      });

      expect(movie.cast.single.name, 'Tim Robbins');
      expect(movie.crew.single.job, 'Director');
      expect(movie.trailers.single.key, 'PLl99DlL6b4');
      expect(movie.similar.single.title, 'Evil Dead II');

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: TitleExtrasSection(
                mediaType: 'movie',
                cast: movie.cast,
                crew: movie.crew,
                trailers: movie.trailers,
                similar: movie.similar,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Trailers & Videos'), findsOneWidget);
      expect(find.text('Cast & Crew'), findsOneWidget);
      expect(find.text('Tim Robbins'), findsOneWidget);
      expect(find.text('Frank Darabont · Director'), findsOneWidget);
      expect(find.text('More Like This'), findsOneWidget);
      expect(find.text('Evil Dead II'), findsOneWidget);
    });
  });

  group('Watch History & Backdating API & Models', () {
    test('ApiClient queries history, updates watched_at, and deletes play', () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/v1/tracking/history' && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 88,
                  'item_type': 'movie',
                  'watched_at': '2025-11-01T20:00:00Z',
                  'action': 'watch',
                  'movie': {
                    'id': 10,
                    'tmdb_id': 278,
                    'slug': 'shawshank',
                    'title': 'The Shawshank Redemption',
                    'overview': '',
                    'poster_path': '',
                    'backdrop_path': '',
                  },
                },
              ],
              'total': 1,
              'page': 1,
              'limit': 24,
              'pages': 1,
              'has_next': false,
              'has_prev': false,
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/tracking/history/88' && request.method == 'PATCH') {
          return http.Response(
            jsonEncode({
              'id': 88,
              'item_type': 'movie',
              'watched_at': '2024-01-15T20:00:00Z',
              'action': 'watch',
            }),
            200,
          );
        }
        return http.Response('{"removed":1}', 200);
      });

      final api = TrackItApiClient(httpClient: client)
        ..configure(baseUrl: 'https://api.example.com');
      final hist = await api.getHistory();
      expect(hist.items.single.movie?.title, 'The Shawshank Redemption');
      final updated = await api.updateHistoryEntry(88, DateTime.utc(2024, 1, 15, 20));
      expect(updated.watchedAt, '2024-01-15T20:00:00Z');
      await api.deleteHistoryEntry(88);

      expect(calls, [
        'GET /api/v1/tracking/history',
        'PATCH /api/v1/tracking/history/88',
        'DELETE /api/v1/tracking/history/88',
      ]);
    });
  });

  group('Custom Lists API & Models', () {
    test('CustomList models & ApiClient manage CRUD, items, reorder, and user lists', () async {
      final calls = <String>[];
      final sampleSummary = {
        'id': 7,
        'user_id': 1,
        'owner_username': 'alice',
        'name': 'MCU Watch Order',
        'description': 'Phase 1',
        'is_public': true,
        'items_count': 1,
        'created_at': '2026-12-13T10:00:00Z',
        'updated_at': '2026-12-13T10:00:00Z',
        'contains_item': true,
        'preview_posters': ['/ironman.jpg'],
      };
      final sampleDetail = {
        ...sampleSummary,
        'items': [
          {
            'id': 101,
            'list_id': 7,
            'item_type': 'movie',
            'position': 0,
            'notes': null,
            'added_at': '2026-12-13T10:01:00Z',
            'movie': {
              'id': 55,
              'tmdb_id': 1726,
              'slug': 'iron-man',
              'title': 'Iron Man',
              'overview': '',
              'poster_path': '/ironman.jpg',
              'backdrop_path': '',
            },
          },
        ],
      };

      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}${request.url.hasQuery ? '?${request.url.query}' : ''}');
        if (request.url.path == '/api/v1/lists' && request.method == 'GET') {
          return http.Response(jsonEncode([sampleSummary]), 200);
        }
        if (request.url.path == '/api/v1/lists' && request.method == 'POST') {
          return http.Response(jsonEncode(sampleSummary), 201);
        }
        if (request.url.path == '/api/v1/lists/7/items' && request.method == 'POST') {
          return http.Response(jsonEncode((sampleDetail['items'] as List).first), 201);
        }
        if (request.url.path == '/api/v1/lists/7/reorder' && request.method == 'PUT') {
          return http.Response(jsonEncode(sampleDetail), 200);
        }
        if (request.url.path == '/api/v1/lists/users/alice' && request.method == 'GET') {
          return http.Response(jsonEncode([sampleSummary]), 200);
        }
        return http.Response(jsonEncode(sampleDetail), 200);
      });

      final api = TrackItApiClient(httpClient: client)
        ..configure(baseUrl: 'https://api.example.com');
      final lists = await api.getLists(itemType: 'movie', itemId: 55);
      expect(lists.single.containsItem, isTrue);
      expect(lists.single.previewPosters, ['/ironman.jpg']);

      final created = await api.createList(name: 'MCU Watch Order', isPublic: true);
      expect(created.name, 'MCU Watch Order');

      final added = await api.addItemToList(7, itemType: 'movie', itemId: 55);
      expect(added.movie?.title, 'Iron Man');

      final reordered = await api.reorderList(7, [101]);
      expect(reordered.items.single.id, 101);

      final aliceLists = await api.getUserLists('alice');
      expect(aliceLists.single.ownerUsername, 'alice');

      expect(calls, [
        'GET /api/v1/lists?item_type=movie&item_id=55',
        'POST /api/v1/lists',
        'POST /api/v1/lists/7/items',
        'PUT /api/v1/lists/7/reorder',
        'GET /api/v1/lists/users/alice',
      ]);
    });
  });

  group('Release Notifications & Settings API & Models', () {
    test('User parses notification flags and ApiClient syncs releases & updates preferences',
        () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/v1/community/notifications/sync-releases') {
          return http.Response(
            jsonEncode({'created': 2, 'unread_count': 2, 'pending_requests_count': 0}),
            200,
          );
        }
        if (request.url.path == '/api/v1/community/notifications') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 91,
                  'type': 'episode_aired',
                  'is_read': false,
                  'created_at': '2026-12-13T12:00:00Z',
                  'release_date': '2026-12-13',
                  'show': {
                    'id': 42,
                    'tmdb_id': 1399,
                    'slug': 'the-signal',
                    'name': 'The Signal',
                    'overview': '',
                    'poster_path': '/signal.jpg',
                    'backdrop_path': '',
                    'status': 'Returning Series',
                    'total_episodes': 10,
                  },
                  'episode': {
                    'id': 501,
                    'season_number': 2,
                    'episode_number': 4,
                    'name': 'Deep Echo',
                    'overview': '',
                    'air_date': '2026-12-13',
                    'still_path': '',
                  },
                },
              ],
              'total': 1,
              'page': 1,
              'limit': 15,
              'pages': 1,
              'has_next': false,
              'has_prev': false,
              'unread_count': 1,
              'pending_requests_count': 0,
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'id': 1,
            'username': 'alice',
            'email': 'alice@example.com',
            'display_name': 'Alice',
            'timezone': 'UTC',
            'date_format': 'mdy',
            'is_private': false,
            'notify_new_episodes': false,
            'notify_movie_releases': true,
            'has_custom_tmdb_api_key': false,
            'tmdb_api_key_masked': null,
            'created_at': '2026-01-01T00:00:00Z',
          }),
          200,
        );
      });

      final api = TrackItApiClient(httpClient: client)
        ..configure(baseUrl: 'https://api.example.com');

      final synced = await api.syncReleaseNotifications();
      expect(synced.unreadCount, 2);

      final page = await api.getNotifications();
      expect(page.items.single.type, 'episode_aired');
      expect(page.items.single.show?.name, 'The Signal');
      expect(page.items.single.episode?.episodeNumber, 4);

      final updated = await api.updateMe(notifyNewEpisodes: false);
      expect(updated.notifyNewEpisodes, isFalse);
      expect(updated.notifyMovieReleases, isTrue);

      expect(calls, [
        'POST /api/v1/community/notifications/sync-releases',
        'GET /api/v1/community/notifications',
        'PATCH /api/v1/auth/me',
      ]);
    });
  });

  group('On-Demand Parent-Safe & Content Suitability', () {
    testWidgets('ContentSuitabilityPanel does not fetch until Reveal button is tapped',
        (WidgetTester tester) async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}?${request.url.query}');
        if (request.url.path == '/api/v1/catalog/shows/42/suitability') {
          return http.Response(
            jsonEncode({
              'verdict': 'unsafe',
              'verdict_label': 'Avoid with Family / Parents',
              'certification': 'TV-MA',
              'certification_country': 'US',
              'safe_with_parents': false,
              'sources': ['tmdb', 'dtdd'],
              'warnings': [
                {
                  'category': 'sex_nudity',
                  'label': 'Sex & Nudity',
                  'severity': 'severe',
                  'source': 'dtdd',
                  'yes_votes': 14,
                  'no_votes': 2,
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{"items":[],"total":0,"page":1,"limit":12,"pages":0,"has_next":false,"has_prev":false}', 200);
      });

      final app = AppState(httpClient: client)
        ..api.configure(baseUrl: 'https://api.example.com');

      await tester.pumpWidget(
        AppStateScope(
          appState: app,
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const Scaffold(
              body: ContentSuitabilityPanel(
                mediaType: 'show',
                itemId: 42,
                season: 1,
                episode: 2,
                compact: true,
              ),
            ),
          ),
        ),
      );

      // Before tapping Reveal/Warnings, zero API requests are made!
      expect(calls, isEmpty);
      expect(find.text('Warnings'), findsOneWidget);

      await tester.tap(find.text('Warnings'));
      await tester.pumpAndSettle();

      expect(calls, ['GET /api/v1/catalog/shows/42/suitability?region=US&season=1&episode=2']);
      expect(find.text('Avoid with Family / Parents'), findsOneWidget);
      expect(find.text('US · TV-MA'), findsOneWidget);
      expect(find.text('Sex & Nudity (14 yes / 2 no)'), findsOneWidget);

      // Also verify discoverCatalog parent_safe parameter wiring.
      await app.api.discoverCatalog(mediaType: 'movie', parentSafe: true, certCountry: 'IN');
      expect(
        calls.last,
        'GET /api/v1/catalog/discover?media_type=movie&category=trending&parent_safe=true&cert_country=IN&page=1&limit=12',
      );
    });
  });

  group('Rich Stats & Year-in-Review API & Models', () {
    test('UserStats and YearlyStats parse monthly breakdown, genres, decades, and top titles',
        () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/v1/stats/me/year/2025') {
          return http.Response(
            jsonEncode({
              'year': 2025,
              'available_years': [2026, 2025],
              'total_watch_minutes': 600,
              'movies_watched': 2,
              'episodes_watched': 5,
              'unique_shows_watched': 1,
              'active_days': 4,
              'longest_streak_days': 3,
              'top_month': {
                'month': '2025-07',
                'label': 'Jul',
                'watch_minutes': 400,
                'movies_count': 1,
                'episodes_count': 4,
              },
              'monthly_watch_time': [
                {
                  'month': '2025-07',
                  'label': 'Jul',
                  'watch_minutes': 400,
                  'movies_count': 1,
                  'episodes_count': 4,
                },
              ],
              'top_genres': [
                {'name': 'Drama', 'count': 6, 'watch_minutes': 500},
              ],
              'release_decades': [
                {'name': '1990s', 'count': 2, 'watch_minutes': 280},
              ],
              'top_movies': [
                {
                  'item_type': 'movie',
                  'title': 'The Shawshank Redemption',
                  'poster_path': '/shawshank.jpg',
                  'plays': 1,
                  'watch_minutes': 142,
                  'local_id': 10,
                },
              ],
              'top_shows': [
                {
                  'item_type': 'show',
                  'title': 'Game of Thrones',
                  'poster_path': '/got.jpg',
                  'plays': 5,
                  'watch_minutes': 275,
                  'local_id': 42,
                },
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'movies_watched': 2,
            'episodes_watched': 5,
            'shows_watching': 1,
            'shows_completed': 0,
            'total_watch_minutes': 600,
            'ratings_count': 1,
            'watchlist_count': 2,
            'available_years': [2026, 2025],
            'monthly_watch_time': [],
            'top_genres': [
              {'name': 'Drama', 'count': 6, 'watch_minutes': 500},
            ],
            'release_decades': [
              {'name': '1990s', 'count': 2, 'watch_minutes': 280},
            ],
          }),
          200,
        );
      });

      final api = TrackItApiClient(httpClient: client)
        ..configure(baseUrl: 'https://api.example.com');
      final stats = await api.getStats();
      expect(stats.availableYears, [2026, 2025]);
      expect(stats.topGenres.single.name, 'Drama');
      expect(stats.releaseDecades.single.name, '1990s');

      final yearly = await api.getYearlyStats(2025);
      expect(yearly.longestStreakDays, 3);
      expect(yearly.topMonth?.month, '2025-07');
      expect(yearly.topShows.single.title, 'Game of Thrones');
      expect(yearly.topMovies.single.title, 'The Shawshank Redemption');
      expect(calls, ['GET /api/v1/stats/me', 'GET /api/v1/stats/me/year/2025']);
    });
  });

  group('User Streaming Subscriptions API & Models', () {
    test('ApiClient lists providers, saves subscriptions on /auth/me, and filters discover',
        () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}${request.url.hasQuery ? '?${request.url.query}' : ''}');
        if (request.url.path == '/api/v1/catalog/providers') {
          return http.Response(
            jsonEncode([
              {
                'provider_id': 8,
                'provider_name': 'Netflix',
                'logo_path': '/netflix.jpg',
                'display_priority': 1,
              },
              {
                'provider_id': 122,
                'provider_name': 'JioHotstar',
                'logo_path': '/hotstar.jpg',
                'display_priority': 3,
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/v1/auth/me' && request.method == 'PATCH') {
          return http.Response(
            jsonEncode({
              'id': 1,
              'username': 'alice',
              'email': 'alice@example.com',
              'display_name': 'Alice',
              'timezone': 'UTC',
              'date_format': 'mdy',
              'is_private': false,
              'notify_new_episodes': true,
              'notify_movie_releases': true,
              'watch_region': 'IN',
              'streaming_subscriptions': [
                {'provider_id': 8, 'provider_name': 'Netflix', 'logo_path': '/netflix.jpg'},
                {'provider_id': 122, 'provider_name': 'JioHotstar', 'logo_path': '/hotstar.jpg'},
              ],
              'has_custom_tmdb_api_key': false,
              'tmdb_api_key_masked': null,
              'created_at': '2026-01-01T00:00:00Z',
            }),
            200,
          );
        }
        return http.Response(
          '{"items":[],"total":0,"page":1,"limit":12,"pages":0,"has_next":false,"has_prev":false}',
          200,
        );
      });

      final api = TrackItApiClient(httpClient: client)
        ..configure(baseUrl: 'https://api.example.com');
      final catalog = await api.getWatchProviderCatalog(region: 'IN');
      expect(catalog.map((p) => p.providerName), ['Netflix', 'JioHotstar']);

      final updated = await api.updateMe(
        watchRegion: 'IN',
        streamingSubscriptions: catalog,
      );
      expect(updated.watchRegion, 'IN');
      expect(updated.streamingSubscriptions.length, 2);

      await api.discoverCatalog(mediaType: 'movie', mySubscriptions: true);
      expect(calls, [
        'GET /api/v1/catalog/providers?region=IN',
        'PATCH /api/v1/auth/me',
        'GET /api/v1/catalog/discover?media_type=movie&category=trending&my_subscriptions=true&page=1&limit=12',
      ]);
    });

    test('TrackItApiClient retries transient 500 on GET once without retrying POST', () async {
      var getCount = 0;
      var postCount = 0;
      final client = MockClient((req) async {
        if (req.method == 'GET') {
          getCount += 1;
          if (getCount == 1) {
            return http.Response('{"detail":"deadlock"}', 500);
          }
          return http.Response('[{"provider_id":8,"provider_name":"Netflix","logo_path":"/n.jpg","display_priority":1}]', 200);
        }
        postCount += 1;
        return http.Response('{"detail":"fail"}', 500);
      });

      final api = TrackItApiClient(httpClient: client)
        ..configure(baseUrl: 'https://api.example.com');
      final providers = await api.getWatchProviderCatalog(region: 'US');
      expect(providers.length, 1);
      expect(providers.first.providerName, 'Netflix');
      expect(getCount, 2);

      await expectLater(
        () => api.login('alice', 'secret'),
        throwsA(isA<ApiException>()),
      );
      expect(postCount, 1);
    });
  });

  group('Sober Theme & ThemeMode persistence', () {
    test('AppState defaults to dark and persists light / dark / system', () async {
      SharedPreferences.setMockInitialValues({});
      final appState = AppState();
      await appState.init();
      expect(appState.themeMode, ThemeMode.dark);

      await appState.setThemeMode(ThemeMode.light);
      expect(appState.themeMode, ThemeMode.light);

      final reloadedLight = AppState();
      await reloadedLight.init();
      expect(reloadedLight.themeMode, ThemeMode.light);

      await reloadedLight.setThemeMode(ThemeMode.system);
      expect(reloadedLight.themeMode, ThemeMode.system);

      final reloadedSystem = AppState();
      await reloadedSystem.init();
      expect(reloadedSystem.themeMode, ThemeMode.system);
    });

    testWidgets('GlassCard uses flat sober surface without white gradient in dark & light', (
      tester,
    ) async {
      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildLightTheme(),
            darkTheme: buildAppTheme(),
            themeMode: mode,
            home: const Scaffold(
              body: LiquidGlassBackground(
                child: GlassCard(
                  child: Text('Card Content'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final containers = tester.widgetList<Container>(find.byType(Container));
        final decorated = containers
            .map((c) => c.decoration)
            .whereType<BoxDecoration>()
            .toList();
        expect(decorated, isNotEmpty);
        for (final box in decorated) {
          expect(box.gradient, isNull);
        }

        final expectedSurface =
            mode == ThemeMode.dark ? AppPalette.dark.surface : AppPalette.light.surface;
        expect(decorated.any((box) => box.color == expectedSurface), isTrue);
      }
    });
  });

  group('SearchResult watch status & completion bar', () {
    test('SearchResult parses watch fields and markWatchedLocally increments movie plays', () {
      final item = SearchResult.fromJson({
        'media_type': 'movie',
        'tmdb_id': 278,
        'title': 'The Shawshank Redemption',
        'year': 1994,
        'overview': 'Classic film.',
        'poster_path': '/p.jpg',
        'local_id': 9,
        'watched': true,
        'plays': 1,
        'progress_percent': 100.0,
        'watch_status': 'completed',
      });

      expect(item.isCompleted, isTrue);
      expect(item.plays, 1);

      final rewatched = item.markWatchedLocally(9);
      expect(rewatched.plays, 2);
      expect(rewatched.watched, isTrue);
      expect(rewatched.progressPercent, 100.0);
    });

    testWidgets('DiscoverCard shows Watched badge & Rewatch button for watched movie', (
      tester,
    ) async {
      const watchedMovie = SearchResult(
        mediaType: 'movie',
        tmdbId: 278,
        title: 'Inception',
        year: 2010,
        overview: 'Dream heist.',
        posterPath: '',
        localId: 5,
        watched: true,
        plays: 2,
        progressPercent: 100.0,
        watchStatus: 'completed',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: DiscoverCard(
              item: watchedMovie,
              showTypeBadge: true,
              onViewDetail: () {},
              onMarkShortcut: () {},
              onToggleWatchlist: () {},
            ),
          ),
        ),
      );

      expect(find.text('Watched · 2x'), findsOneWidget);
      expect(find.text('Rewatch'), findsOneWidget);
      expect(find.text('Mark Watched'), findsNothing);
    });

    testWidgets('DiscoverCard shows completion bar and status for started & completed shows', (
      tester,
    ) async {
      const partialShow = SearchResult(
        mediaType: 'tv',
        tmdbId: 1399,
        title: 'Game of Thrones',
        year: 2011,
        overview: 'Fantasy drama.',
        posterPath: '',
        localId: 11,
        watched: false,
        episodesWatched: 5,
        airedEpisodes: 10,
        progressPercent: 50.0,
        watchStatus: 'watching',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: DiscoverCard(
              item: partialShow,
              showTypeBadge: true,
              onViewDetail: () {},
              onMarkShortcut: () {},
            ),
          ),
        ),
      );

      expect(find.text('Watching · 50%'), findsOneWidget);
      expect(find.text('5/10 eps'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Complete All'), findsOneWidget);

      final doneShow = partialShow.markWatchedLocally(11);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: DiscoverCard(
              item: doneShow,
              showTypeBadge: true,
              onViewDetail: () {},
              onMarkShortcut: () {},
            ),
          ),
        ),
      );

      expect(find.text('Completed · 100%'), findsOneWidget);
      expect(find.text('10/10 eps'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Rewatch'), findsOneWidget);
    });
  });
}
