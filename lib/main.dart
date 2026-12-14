import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'screens/auth_screens.dart';
import 'screens/main_shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/shimmer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlassWidgets.initialize();
  runApp(const TrackItApp());
}

class TrackItApp extends StatefulWidget {
  final http.Client? httpClient;

  const TrackItApp({super.key, this.httpClient});

  @override
  State<TrackItApp> createState() => _TrackItAppState();
}

class _TrackItAppState extends State<TrackItApp> {
  late final AppState _appState = AppState(httpClient: widget.httpClient);
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final Future<void> _initFuture;
  bool _wasLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _appState.addListener(_onAppStateChanged);
    _initFuture = _appState.init();
  }

  void _onAppStateChanged() {
    final nowLoggedIn = _appState.isLoggedIn;
    if (nowLoggedIn != _wasLoggedIn) {
      _wasLoggedIn = nowLoggedIn;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      });
    }
  }

  @override
  void dispose() {
    _appState.removeListener(_onAppStateChanged);
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      appState: _appState,
      child: ListenableBuilder(
        listenable: _appState,
        builder: (context, _) {
          final mode = _appState.themeMode;
          final effectiveBrightness = switch (mode) {
            ThemeMode.light => Brightness.light,
            ThemeMode.dark => Brightness.dark,
            ThemeMode.system => MediaQuery.platformBrightnessOf(context),
          };
          return LiquidGlassWidgets.wrap(
            brightnessResolver: Theme.maybeBrightnessOf,
            theme: GlassThemeData.ios27(brightness: effectiveBrightness),
            child: MaterialApp(
              navigatorKey: _navigatorKey,
              title: 'TrackIT',
              debugShowCheckedModeBanner: false,
              themeMode: mode,
              theme: buildLightTheme(),
              darkTheme: buildAppTheme(),
              scrollBehavior: const LiquidScrollBehavior(),
              home: FutureBuilder<void>(
                future: _initFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const ShimmerBootScreen();
                  }
                  if (!_appState.isLoggedIn) {
                    return LoginScreen(
                      key: ValueKey('login-${_appState.apiBaseUrl}'),
                    );
                  }
                  return MainShell(
                    key: ValueKey('shell-${_appState.user!.id}-${_appState.apiBaseUrl}'),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
