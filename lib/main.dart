import 'package:flutter/material.dart';

import 'screens/main_shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TrackItApp());
}

class TrackItApp extends StatefulWidget {
  const TrackItApp({super.key});

  @override
  State<TrackItApp> createState() => _TrackItAppState();
}

class _TrackItAppState extends State<TrackItApp> {
  final AppState _appState = AppState();
  late final Future<void> _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _appState.init();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      appState: _appState,
      child: MaterialApp(
        title: 'TrackIT',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: FutureBuilder<void>(
          future: _initFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return const MainShell();
          },
        ),
      ),
    );
  }
}
