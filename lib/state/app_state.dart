import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../services/api_client.dart';

class AppState extends ChangeNotifier {
  AppState({http.Client? httpClient}) : api = TrackItApiClient(httpClient: httpClient);

  static const _kTokenKey = 'trackit_token';
  static const _kUserJsonKey = 'trackit_user_json';
  static const _kBaseUrlKey = 'trackit_api_base_url';
  static const _kRegionKey = 'trackit_watch_region';
  static const _kThemeModeKey = 'trackit_theme_mode';

  final TrackItApiClient api;

  User? _user;
  bool _loading = true;
  int _unreadCount = 0;
  int _pendingRequestsCount = 0;
  String _watchRegion = 'US';
  ThemeMode _themeMode = ThemeMode.dark;
  DateTime? _lastUnreadFetch;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get loading => _loading;
  int get unreadCount => _unreadCount;
  int get pendingRequestsCount => _pendingRequestsCount;
  int get badgeTotal => _unreadCount > _pendingRequestsCount ? _unreadCount : _pendingRequestsCount;
  String get watchRegion => _watchRegion;
  ThemeMode get themeMode => _themeMode;
  String get apiBaseUrl => api.baseUrl;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_kBaseUrlKey);
    final savedToken = prefs.getString(_kTokenKey);
    final savedUser = _readPersistedUser(prefs);
    final savedRegion = prefs.getString(_kRegionKey);
    final savedTheme = prefs.getString(_kThemeModeKey);

    if (savedRegion != null && RegExp(r'^[A-Za-z]{2}$').hasMatch(savedRegion)) {
      _watchRegion = savedRegion.toUpperCase();
    }
    _themeMode = switch (savedTheme) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
    api.configure(
      baseUrl: savedUrl ?? AppConfig.defaultApiBaseUrl,
      token: savedToken,
    );

    if (savedToken != null && savedToken.isNotEmpty) {
      if (savedUser != null) {
        // Restore cached user immediately so offline/slow cold starts keep the session alive.
        _user = savedUser;
        _loading = false;
        notifyListeners();
        unawaited(_syncSessionUser(prefs));
        unawaited(refreshUnreadCounts(force: true));
        return;
      }
      await _syncSessionUser(prefs, timeout: const Duration(seconds: 20));
      if (_user != null) {
        unawaited(refreshUnreadCounts(force: true));
      }
    }

    _loading = false;
    notifyListeners();
  }

  User? _readPersistedUser(SharedPreferences prefs) {
    final raw = prefs.getString(_kUserJsonKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final user = User.fromJson(decoded);
        if (user.id > 0 || user.username.isNotEmpty) return user;
      }
    } catch (_) {
      // Ignore corrupt cache and let /auth/me refresh it.
    }
    return null;
  }

  Future<void> _savePersistedUser(SharedPreferences prefs, User user) async {
    await prefs.setString(_kUserJsonKey, jsonEncode(user.toJson()));
  }

  Future<void> _clearPersistedSession(SharedPreferences prefs) async {
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kUserJsonKey);
    api.configure(clearToken: true);
    _user = null;
    _unreadCount = 0;
    _pendingRequestsCount = 0;
  }

  Future<void> _syncSessionUser(
    SharedPreferences prefs, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    try {
      final freshUser = await api.me(timeout: timeout);
      _user = freshUser;
      await _savePersistedUser(prefs, freshUser);
      notifyListeners();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _clearPersistedSession(prefs);
        notifyListeners();
      }
    } catch (_) {
      // Preserve existing token & cached user across network/cold-start errors.
    }
  }

  Future<void> setAuthSession(String accessToken, User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, accessToken);
    await _savePersistedUser(prefs, user);
    api.configure(token: accessToken);
    _user = user;
    _loading = false;
    notifyListeners();
    unawaited(refreshUnreadCounts(force: true));
  }

  void setUser(User? nextUser) {
    _user = nextUser;
    notifyListeners();
    unawaited(() async {
      final prefs = await SharedPreferences.getInstance();
      if (nextUser == null) {
        await prefs.remove(_kUserJsonKey);
      } else {
        await _savePersistedUser(prefs, nextUser);
      }
    }());
  }

  Future<void> setServerUrl(String url) async {
    final normalized = AppConfig.normalizeBaseUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrlKey, normalized);
    api.configure(baseUrl: normalized);
    final token = prefs.getString(_kTokenKey);
    if (token != null && token.isNotEmpty) {
      await _syncSessionUser(prefs, timeout: const Duration(seconds: 20));
      if (_user != null) {
        await refreshUnreadCounts(force: true);
      }
    } else {
      _user = null;
      _unreadCount = 0;
      _pendingRequestsCount = 0;
    }
    notifyListeners();
  }

  Future<void> setWatchRegion(String code) async {
    final upper = code.trim().toUpperCase();
    if (!RegExp(r'^[A-Za-z]{2}$').hasMatch(upper)) return;
    _watchRegion = upper;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRegionKey, upper);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeModeKey, raw);
    notifyListeners();
  }

  Future<void> refreshUnreadCounts({bool force = false}) async {
    if (_user == null) return;
    final now = DateTime.now();
    if (!force &&
        _lastUnreadFetch != null &&
        now.difference(_lastUnreadFetch!).inSeconds < 25) {
      return;
    }
    _lastUnreadFetch = now;
    try {
      final counts = await api.getUnreadCounts();
      _unreadCount = counts.unreadCount;
      _pendingRequestsCount = counts.pendingRequestsCount;
      notifyListeners();
    } catch (_) {
      // Non-fatal
    }
  }

  void applyUnreadCounts(int unread, int pending) {
    _unreadCount = unread;
    _pendingRequestsCount = pending;
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await _clearPersistedSession(prefs);
    notifyListeners();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState appState,
    required super.child,
  }) : super(notifier: appState);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope not found in widget tree');
    return scope!.notifier!;
  }

  static AppState? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppStateScope>()?.notifier;
  }
}

/// Concurrent per-key busy tracker (matches React's useBusySet).
class BusyTracker<T> {
  final Set<T> _active = <T>{};
  bool has(T key) => _active.contains(key);
  void add(T key) => _active.add(key);
  void remove(T key) => _active.remove(key);
}
