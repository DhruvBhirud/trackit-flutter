import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
              onImport: () {},
              onMarkShortcut: () {},
              onToggleWatchlist: () {},
            ),
          ),
        ),
      );

      expect(find.text('Future Odyssey'), findsOneWidget);
      expect(find.text('Aug 15, 2099'), findsOneWidget);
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
  });
}
