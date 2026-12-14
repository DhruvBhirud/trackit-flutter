import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/discover_card.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/shimmer.dart';
import 'auth_screens.dart';
import 'community_screen.dart';
import 'dashboard_screen.dart';
import 'discover_screen.dart';
import 'more_screen.dart';
import 'movie_detail_screen.dart';
import 'movies_screen.dart';
import 'public_profile_screen.dart';
import 'show_detail_screen.dart';
import 'watchlist_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  String? _discoverInitialQuery;
  int _discoverKeyNonce = 0;
  final List<ScrollController> _scrollControllers = List.generate(
    5,
    (_) => ScrollController(),
  );

  @override
  void dispose() {
    for (final c in _scrollControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _selectTab(int nextIndex) {
    if (nextIndex == _index) {
      final ctrl = _scrollControllers[nextIndex];
      if (ctrl.hasClients && ctrl.offset > 0) {
        ctrl.animateTo(
          0,
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    setState(() => _index = nextIndex);
  }

  void _openDiscoverWithQuery(String query) {
    setState(() {
      _discoverInitialQuery = query;
      _discoverKeyNonce++;
      _index = 2;
    });
  }

  void _openUniversalSearch() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.45,
        maxChildSize: 0.96,
        builder: (_, scrollCtrl) => _UniversalSearchSheet(
          scrollController: scrollCtrl,
          onOpenDiscover: (query) {
            Navigator.of(ctx).pop();
            _openDiscoverWithQuery(query);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final app = AppStateScope.of(context);
    final badge = app.badgeTotal;

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CustomPaint(painter: _TrackItLogoPainter()),
            ),
            const SizedBox(width: 8),
            const Text('TrackIT'),
          ],
        ),
        actions: [
          GlassCircleButton(
            tooltip: 'Quick Search',
            icon: Icon(CupertinoIcons.search, size: 18, color: c.textPrimary),
            onPressed: _openUniversalSearch,
          ),
          const SizedBox(width: 8),
          Stack(
            clipBehavior: Clip.none,
            children: [
              GlassCircleButton(
                tooltip: 'Community & Notifications',
                icon: Icon(CupertinoIcons.bell, size: 18, color: c.textPrimary),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CommunityScreen(
                      initialTabIndex: badge > 0 ? 2 : 0,
                    ),
                  ),
                ),
              ),
              if (badge > 0)
                Positioned(
                  right: -3,
                  top: -3,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.rose,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: c.background, width: 1.2),
                      ),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
          GlassCircleButton(
            tooltip: app.isLoggedIn ? 'My Profile' : 'Sign In',
            onPressed: () {
              if (app.user != null) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PublicProfileScreen(username: app.user!.username),
                  ),
                );
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              }
            },
            icon: app.user != null
                ? Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.indigo.withValues(alpha: 0.7),
                          AppColors.cyan.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      (app.user!.displayName.isNotEmpty
                              ? app.user!.displayName
                              : app.user!.username)[0]
                          .toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  )
                : Icon(CupertinoIcons.person, size: 18, color: c.textPrimary),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: LiquidGlassBackground(
        child: IndexedStack(
          index: _index,
          children: [
            DashboardScreen(
              isActive: _index == 0,
              scrollController: _scrollControllers[0],
              onSwitchTab: _selectTab,
            ),
            MoviesScreen(
              isActive: _index == 1,
              scrollController: _scrollControllers[1],
              onSwitchTab: _selectTab,
            ),
            DiscoverScreen(
              key: ValueKey('discover-$_discoverKeyNonce'),
              isActive: _index == 2,
              scrollController: _scrollControllers[2],
              initialQuery: _discoverInitialQuery,
            ),
            WatchlistScreen(
              isActive: _index == 3,
              scrollController: _scrollControllers[3],
            ),
            MoreScreen(scrollController: _scrollControllers[4]),
          ],
        ),
      ),
      bottomNavigationBar: LiquidGlassDock(
        selectedIndex: _index,
        onDestinationSelected: _selectTab,
        scrollController: _scrollControllers[_index],
        items: const [
          LiquidDockItem(
            icon: CupertinoIcons.tv,
            selectedIcon: CupertinoIcons.tv_fill,
            label: 'Shows',
          ),
          LiquidDockItem(
            icon: CupertinoIcons.film,
            selectedIcon: CupertinoIcons.film_fill,
            label: 'Movies',
          ),
          LiquidDockItem(
            icon: CupertinoIcons.compass,
            selectedIcon: CupertinoIcons.compass_fill,
            label: 'Discover',
          ),
          LiquidDockItem(
            icon: CupertinoIcons.bookmark,
            selectedIcon: CupertinoIcons.bookmark_fill,
            label: 'Watchlist',
          ),
          LiquidDockItem(
            icon: CupertinoIcons.ellipsis_circle,
            selectedIcon: CupertinoIcons.ellipsis_circle_fill,
            label: 'More',
          ),
        ],
      ),
    );
  }
}

class _UniversalSearchSheet extends StatefulWidget {
  final ScrollController scrollController;
  final ValueChanged<String> onOpenDiscover;

  const _UniversalSearchSheet({
    required this.scrollController,
    required this.onOpenDiscover,
  });

  @override
  State<_UniversalSearchSheet> createState() => _UniversalSearchSheetState();
}

class _UniversalSearchSheetState extends State<_UniversalSearchSheet> {
  final TextEditingController _ctrl = TextEditingController();
  Timer? _debounce;
  List<SearchResult> _results = const [];
  bool _loading = false;
  String? _error;

  final BusyTracker<String> _markingKeys = BusyTracker<String>();
  final BusyTracker<String> _watchlistKeys = BusyTracker<String>();
  final Set<String> _watchedKeys = <String>{};

  String _key(SearchResult r) => '${r.mediaType}-${r.tmdbId}';

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    _debounce?.cancel();
    if (val.trim().length < 2) {
      setState(() {
        _results = const [];
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), _runSearch);
  }

  Future<void> _runSearch() async {
    final q = _ctrl.text.trim();
    if (q.length < 2) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await AppStateScope.of(context).api.searchCatalog(q: q, limit: 12);
      if (mounted) {
        setState(() {
          _results = res.items;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.readable(e);
          _loading = false;
        });
      }
    }
  }

  bool _requireLogin() {
    if (AppStateScope.of(context).isLoggedIn) return true;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
    return false;
  }

  Future<void> _mark(SearchResult item) async {
    final k = _key(item);
    if (_markingKeys.has(k) || !_requireLogin()) return;
    final isShowRewatch = item.mediaType == 'tv' && (_watchedKeys.contains(k) || item.isCompleted);
    if (item.mediaType == 'tv') {
      final ok = await showConfirmDialog(
        context,
        title: isShowRewatch ? 'Log Full Show Rewatch?' : 'Mark Entire Show Watched?',
        description: isShowRewatch
            ? 'Log another watch for every aired episode of "${item.title}"?'
            : 'Import "${item.title}" if needed and mark all aired episodes watched?',
        confirmLabel: isShowRewatch ? 'Log Rewatch' : 'Mark All Watched',
      );
      if (!ok || !mounted) return;
    }
    setState(() => _markingKeys.add(k));
    try {
      final api = AppStateScope.of(context).api;
      int? localId = item.localId;
      localId ??= item.mediaType == 'tv'
          ? (await api.importShow(item.tmdbId)).id
          : (await api.importMovie(item.tmdbId)).id;
      if (item.mediaType == 'tv') {
        await api.watchShow(localId, rewatch: isShowRewatch);
      } else {
        await api.watchMovie(localId);
      }
      if (mounted) {
        setState(() {
          _watchedKeys.add(k);
          _results = _results
              .map((r) => _key(r) == k ? r.markWatchedLocally(localId!) : r)
              .toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.readable(e)), backgroundColor: AppColors.rose),
        );
      }
    } finally {
      if (mounted) setState(() => _markingKeys.remove(k));
    }
  }

  Future<void> _toggleWatchlist(SearchResult item) async {
    final k = _key(item);
    if (_watchlistKeys.has(k) || !_requireLogin()) return;
    setState(() => _watchlistKeys.add(k));
    try {
      final res = await AppStateScope.of(context).api.toggleDiscoverWatchlist(item);
      if (mounted) {
        setState(() {
          _results = _results.map((r) {
            if (_key(r) != k) return r;
            return r.copyWith(
              localId: res.localId,
              watchlistId: res.watchlistId,
              clearWatchlist: res.watchlistId == null,
            );
          }).toList();
        });
      }
    } finally {
      if (mounted) setState(() => _watchlistKeys.remove(k));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: LiquidGlass(
        borderRadius: 28,
        blur: 26,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: context.palette.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Search shows, movies, holiday, horror...',
                      prefixIcon: Icon(Icons.search, size: 20),
                    ),
                    onChanged: _onChanged,
                    onSubmitted: (_) => _runSearch(),
                  ),
                ),
                if (_ctrl.text.trim().isNotEmpty) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => widget.onOpenDiscover(_ctrl.text.trim()),
                    child: const Text('Discover'),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const ShimmerMediaCardList(
                    itemCount: 3,
                    padding: EdgeInsets.all(16),
                  )
                : _error != null
                    ? Center(child: Text(_error!, style: TextStyle(color: context.palette.roseAccent)))
                    : _results.isEmpty
                        ? Center(
                            child: Text(
                              'Type at least 2 characters to search TMDB.',
                              style: TextStyle(color: context.palette.textSecondary),
                            ),
                          )
                        : ListView.builder(
                            controller: widget.scrollController,
                            padding: const EdgeInsets.all(16),
                            itemCount: _results.length,
                            itemBuilder: (_, i) {
                              final item = _results[i];
                              final k = _key(item);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: DiscoverCard(
                                  item: item,
                                  showTypeBadge: true,
                                  marking: _markingKeys.has(k),
                                  watched: _watchedKeys.contains(k),
                                  watchlistBusy: _watchlistKeys.has(k),
                                  onMarkShortcut: () => _mark(item),
                                  onToggleWatchlist: () => _toggleWatchlist(item),
                                  onViewDetail: () {
                                    void updateLocal(int localId) {
                                      if (!mounted) return;
                                      setState(() {
                                        _results = _results
                                            .map((r) => _key(r) == k ? r.copyWith(localId: localId) : r)
                                            .toList();
                                      });
                                    }

                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => item.mediaType == 'tv'
                                            ? ShowDetailScreen(
                                                showId: item.localId,
                                                tmdbId: item.localId == null ? item.tmdbId : null,
                                                onResolvedLocalId: updateLocal,
                                              )
                                            : MovieDetailScreen(
                                                movieId: item.localId,
                                                tmdbId: item.localId == null ? item.tmdbId : null,
                                                onResolvedLocalId: updateLocal,
                                              ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
      ),
    );
  }
}

class _TrackItLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 512.0;
    final bgRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(24 * s, 24 * s, 464 * s, 464 * s),
      Radius.circular(108 * s),
    );
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF4F46E5), Color(0xFF4338CA)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRRect(bgRect, bgPaint);

    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final antenna = Path()
      ..moveTo(184 * s, 136 * s)
      ..lineTo(256 * s, 196 * s)
      ..lineTo(328 * s, 136 * s);
    canvas.drawPath(antenna, strokePaint);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(132 * s, 196 * s, 248 * s, 176 * s),
        Radius.circular(28 * s),
      ),
      strokePaint,
    );

    final play = Path()
      ..moveTo(232 * s, 246 * s)
      ..lineTo(302 * s, 284 * s)
      ..lineTo(232 * s, 322 * s)
      ..close();
    canvas.drawPath(play, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
