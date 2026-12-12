import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../services/api_client.dart';

class AppState extends ChangeNotifier {
  AppState({http.Client? httpClient}) : api = TrackItApiClient(httpClient: httpClient);

  static const _kTokenKey = 'trackit_token';
  static const _kBaseUrlKey = 'trackit_api_base_url';
  static const _kRegionKey = 'trackit_watch_region';

  final TrackItApiClient api;

  User? _user;
  bool _loading = true;
  int _unreadCount = 0;
  int _pendingRequestsCount = 0;
  String _watchRegion = 'US';
  DateTime? _lastUnreadFetch;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get loading => _loading;
  int get unreadCount => _unreadCount;
  int get pendingRequestsCount => _pendingRequestsCount;
  int get badgeTotal => _unreadCount > _pendingRequestsCount ? _unreadCount : _pendingRequestsCount;
  String get watchRegion => _watchRegion;
  String get apiBaseUrl => api.baseUrl;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_kBaseUrlKey);
    final savedToken = prefs.getString(_kTokenKey);
    final savedRegion = prefs.getString(_kRegionKey);

    if (savedRegion != null && RegExp(r'^[A-Za-z]{2}$').hasMatch(savedRegion)) {
      _watchRegion = savedRegion.toUpperCase();
    }
    api.configure(
      baseUrl: savedUrl ?? AppConfig.defaultApiBaseUrl,
      token: savedToken,
    );

    if (savedToken != null && savedToken.isNotEmpty) {
      try {
        _user = await api.me(timeout: const Duration(seconds: 8));
        await refreshUnreadCounts(force: true);
      } catch (_) {
        _user = null;
        await prefs.remove(_kTokenKey);
        api.configure(clearToken: true);
      }
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> setAuthSession(String accessToken, User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, accessToken);
    api.configure(token: accessToken);
    _user = user;
    _loading = false;
    notifyListeners();
    unawaited(refreshUnreadCounts(force: true));
  }

  void setUser(User? nextUser) {
    _user = nextUser;
    notifyListeners();
  }

  Future<void> setServerUrl(String url) async {
    final normalized = AppConfig.normalizeBaseUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrlKey, normalized);
    api.configure(baseUrl: normalized);
    _user = null;
    _unreadCount = 0;
    _pendingRequestsCount = 0;
    final token = prefs.getString(_kTokenKey);
    if (token != null && token.isNotEmpty) {
      try {
        _user = await api.me(timeout: const Duration(seconds: 8));
        await refreshUnreadCounts(force: true);
      } catch (_) {
        _user = null;
      }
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
    await prefs.remove(_kTokenKey);
    api.configure(clearToken: true);
    _user = null;
    _unreadCount = 0;
    _pendingRequestsCount = 0;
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
}

/// Concurrent per-key busy tracker (matches React's useBusySet).
class BusyTracker<T> {
  final Set<T> _active = <T>{};
  bool has(T key) => _active.contains(key);
  void add(T key) => _active.add(key);
  void remove(T key) => _active.remove(key);
}
