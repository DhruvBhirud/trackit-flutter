import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/add_to_list_sheet.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/discover_card.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/poster_image.dart';
import '../widgets/shimmer.dart';
import 'auth_screens.dart';
import 'calendar_screen.dart';
import 'show_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onSwitchTab;
  final bool isActive;
  final ScrollController? scrollController;

  const DashboardScreen({
    super.key,
    this.onSwitchTab,
    this.isActive = true,
    this.scrollController,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();

  PaginatedResponse<MyShowItem> _upNextPage = PaginatedResponse.empty(limit: 12);
  bool _upNextLoading = true;
  String? _upNextError;
  String _upNextSort = 'last_watched'; // last_watched | air_date

  PaginatedResponse<MyShowItem> _showsPage = PaginatedResponse.empty(limit: 12);
  bool _showsLoading = true;
  String? _showsError;
  String _statusFilter = 'all';
  int _page = 1;
  String _search = '';

  String _discoverCategory = 'trending'; // trending | popular | upcoming
  List<SearchResult> _discoverShows = const [];
  bool _discoverLoading = true;
  String? _discoverError;

  final BusyTracker<int> _watchingNextEpIds = BusyTracker<int>();
  final BusyTracker<int> _hidingShowIds = BusyTracker<int>();
  final BusyTracker<int> _markingShowIds = BusyTracker<int>();
  final BusyTracker<int> _watchlistShowIds = BusyTracker<int>();
  final BusyTracker<int> _markingTmdbIds = BusyTracker<int>();
  final BusyTracker<int> _watchlistTmdbIds = BusyTracker<int>();

  int? _loadedUserId;
  String? _loadedBaseUrl;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeScheduleLoad();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _maybeScheduleLoad();
    }
  }

  void _maybeScheduleLoad() {
    if (!widget.isActive) return;
    final app = AppStateScope.of(context);
    final userId = app.user?.id;
    final baseUrl = app.apiBaseUrl;
    if (!_initialized || userId != _loadedUserId || baseUrl != _loadedBaseUrl) {
      _initialized = true;
      _loadedUserId = userId;
      _loadedBaseUrl = baseUrl;
      Future.microtask(() {
        if (mounted) _loadAll();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAll({bool forceRefresh = false}) async {
    await Future.wait([
      _loadUpNext(forceRefresh: forceRefresh),
      _loadMyShows(forceRefresh: forceRefresh),
      _loadDiscoverShows(forceRefresh: forceRefresh),
    ]);
  }

  Future<void> _loadUpNext({bool forceRefresh = false}) async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      if (mounted) {
        setState(() {
          _upNextPage = PaginatedResponse.empty(limit: 12);
          _upNextLoading = false;
          _upNextError = null;
        });
      }
      return;
    }

    setState(() {
      _upNextLoading = true;
      _upNextError = null;
    });
    try {
      final res = await app.api.getUpNext(
        page: 1,
        limit: 12,
        sort: _upNextSort,
        forceRefresh: forceRefresh,
      );
      if (mounted) {
        setState(() {
          _upNextPage = res;
          _upNextLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _upNextError = ApiException.readable(e);
          _upNextLoading = false;
        });
      }
    }
  }

  Future<void> _loadMyShows({bool forceRefresh = false}) async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      if (mounted) {
        setState(() {
          _showsPage = PaginatedResponse.empty(limit: 12);
          _showsLoading = false;
          _showsError = null;
        });
      }
      return;
    }

    setState(() {
      _showsLoading = true;
      _showsError = null;
    });
    try {
      final res = await app.api.getMyShows(
        page: _page,
        limit: 12,
        status: _statusFilter == 'all' ? null : _statusFilter,
        q: _search.trim().isEmpty ? null : _search.trim(),
        forceRefresh: forceRefresh,
      );
      if (mounted) {
        setState(() {
          _showsPage = res;
          _showsLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _showsError = ApiException.readable(e);
          _showsLoading = false;
        });
      }
    }
  }

  Future<void> _loadDiscoverShows({bool forceRefresh = false}) async {
    final app = AppStateScope.of(context);
    setState(() {
      _discoverLoading = true;
      _discoverError = null;
    });
    try {
      final res = await app.api.discoverCatalog(
        mediaType: 'tv',
        category: _discoverCategory,
        sort: _discoverCategory == 'upcoming' ? 'soonest' : 'popular',
        limit: 12,
        forceRefresh: forceRefresh,
      );
      if (mounted) {
        setState(() {
          _discoverShows = res.items;
          _discoverLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _discoverError = ApiException.readable(e);
          _discoverLoading = false;
        });
      }
    }
  }

  void _showSnack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.rose : AppColors.emerald,
      ),
    );
  }

  bool _requireLogin() {
    final app = AppStateScope.of(context);
    if (app.isLoggedIn) return true;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
    return false;
  }

  Future<void> _markNextEpisode(MyShowItem item) async {
    final ep = item.progress.nextEpisode;
    if (ep == null || _watchingNextEpIds.has(item.show.id)) return;
    if (!_requireLogin()) return;

    setState(() => _watchingNextEpIds.add(item.show.id));
    try {
      await AppStateScope.of(context).api.watchEpisode(ep.id);
      await Future.wait([
        _loadUpNext(forceRefresh: true),
        _loadMyShows(forceRefresh: true),
      ]);
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _watchingNextEpIds.remove(item.show.id));
    }
  }

  Future<void> _toggleHideShow(MyShowItem item) async {
    if (_hidingShowIds.has(item.show.id)) return;
    if (!_requireLogin()) return;
    final api = AppStateScope.of(context).api;
    final currentlyHidden = item.progress.hidden;

    setState(() => _hidingShowIds.add(item.show.id));
    try {
      if (currentlyHidden) {
        await api.unhideShow(item.show.id);
      } else {
        await api.hideShow(item.show.id);
      }
      await Future.wait([
        _loadUpNext(forceRefresh: true),
        _loadMyShows(forceRefresh: true),
      ]);
      _showSnack(
        currentlyHidden
            ? 'Restored "${item.show.name}" back to Up Next'
            : 'Dropped "${item.show.name}" from Up Next',
      );
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _hidingShowIds.remove(item.show.id));
    }
  }

  Future<void> _markAllShow(MyShowItem item) async {
    if (_markingShowIds.has(item.show.id)) return;
    if (!_requireLogin()) return;

    final confirmed = await showConfirmDialog(
      context,
      title: 'Mark All Watched?',
      description:
          'This will mark every aired episode of "${item.show.name}" as watched. You can unwatch individual episodes later.',
      confirmLabel: 'Mark All Watched',
    );
    if (!confirmed || !mounted) return;

    setState(() => _markingShowIds.add(item.show.id));
    try {
      await AppStateScope.of(context).api.watchShow(item.show.id);
      await Future.wait([
        _loadUpNext(forceRefresh: true),
        _loadMyShows(forceRefresh: true),
      ]);
      _showSnack('Marked "${item.show.name}" as watched');
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _markingShowIds.remove(item.show.id));
    }
  }

  Future<void> _toggleShowWatchlist(MyShowItem item) async {
    if (_watchlistShowIds.has(item.show.id)) return;
    if (!_requireLogin()) return;
    final api = AppStateScope.of(context).api;
    final currentWlId = item.progress.watchlistId;

    setState(() => _watchlistShowIds.add(item.show.id));
    try {
      int? nextWlId;
      if (currentWlId != null) {
        await api.removeFromWatchlist(currentWlId);
        nextWlId = null;
      } else {
        nextWlId = await api.addToWatchlist(itemType: 'show', itemId: item.show.id);
      }
      if (!mounted) return;
      setState(() {
        final nextItems = _showsPage.items.map((it) {
          if (it.show.id != item.show.id) return it;
          return MyShowItem(
            show: it.show,
            progress: nextWlId == null
                ? it.progress.copyWith(clearWatchlist: true)
                : it.progress.copyWith(watchlistId: nextWlId),
          );
        }).toList();
        _showsPage = PaginatedResponse<MyShowItem>(
          items: nextItems,
          total: _showsPage.total,
          page: _showsPage.page,
          limit: _showsPage.limit,
          pages: _showsPage.pages,
          hasNext: _showsPage.hasNext,
          hasPrev: _showsPage.hasPrev,
        );
      });
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _watchlistShowIds.remove(item.show.id));
    }
  }

  Future<void> _markAllFromDiscover(SearchResult item) async {
    if (_markingTmdbIds.has(item.tmdbId)) return;
    if (!_requireLogin()) return;
    final isShowRewatch = item.isCompleted;

    final confirmed = await showConfirmDialog(
      context,
      title: isShowRewatch ? 'Log Full Show Rewatch?' : 'Mark Entire Show Watched?',
      description: isShowRewatch
          ? 'Log another watch for every aired episode of "${item.title}"?'
          : 'Import "${item.title}" if needed and mark all aired episodes as watched?',
      confirmLabel: isShowRewatch ? 'Log Rewatch' : 'Mark All Watched',
    );
    if (!confirmed || !mounted) return;

    setState(() => _markingTmdbIds.add(item.tmdbId));
    try {
      final api = AppStateScope.of(context).api;
      int? localId = item.localId;
      if (localId == null) {
        final imported = await api.importShow(item.tmdbId);
        localId = imported.id;
      }
      await api.watchShow(localId, rewatch: isShowRewatch);
      if (!mounted) return;
      setState(() {
        _discoverShows = _discoverShows
            .map((d) => d.tmdbId == item.tmdbId ? d.markWatchedLocally(localId!) : d)
            .toList();
      });
      await Future.wait([
        _loadUpNext(forceRefresh: true),
        _loadMyShows(forceRefresh: true),
      ]);
      _showSnack(isShowRewatch ? 'Logged rewatch for "${item.title}"' : 'Marked "${item.title}" as watched');
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _markingTmdbIds.remove(item.tmdbId));
    }
  }

  Future<void> _toggleDiscoverWatchlist(SearchResult item) async {
    if (_watchlistTmdbIds.has(item.tmdbId)) return;
    if (!_requireLogin()) return;
    setState(() => _watchlistTmdbIds.add(item.tmdbId));
    try {
      final res = await AppStateScope.of(context).api.toggleDiscoverWatchlist(item);
      if (!mounted) return;
      setState(() {
        _discoverShows = _discoverShows.map((d) {
          if (d.tmdbId != item.tmdbId) return d;
          return d.copyWith(
            localId: res.localId,
            watchlistId: res.watchlistId,
            clearWatchlist: res.watchlistId == null,
          );
        }).toList();
      });
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _watchlistTmdbIds.remove(item.tmdbId));
    }
  }

  void _openShowDetail(int showId) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ShowDetailScreen(showId: showId)))
        .then((_) {
      if (mounted) {
        _loadUpNext(forceRefresh: true);
        _loadMyShows(forceRefresh: true);
      }
    });
  }

  void _openDiscoverShowDetail(SearchResult item) {
    Navigator.of(context)
        .push(
      MaterialPageRoute(
        builder: (_) => ShowDetailScreen(
          showId: item.localId,
          tmdbId: item.localId == null ? item.tmdbId : null,
          onResolvedLocalId: (localId) {
            if (!mounted) return;
            setState(() {
              _discoverShows = _discoverShows
                  .map((d) => d.tmdbId == item.tmdbId ? d.copyWith(localId: localId) : d)
                  .toList();
            });
          },
        ),
      ),
    )
        .then((_) {
      if (mounted) {
        _loadUpNext(forceRefresh: true);
        _loadMyShows(forceRefresh: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final app = AppStateScope.of(context);
    final pad = MediaQuery.paddingOf(context);
    return RefreshIndicator.adaptive(
      edgeOffset: pad.top,
      onRefresh: () => _loadAll(forceRefresh: true),
      child: ListView(
        controller: widget.scrollController,
        padding: EdgeInsets.fromLTRB(16, pad.top + 12, 16, pad.bottom + 24),
        children: [
          if (!app.isLoggedIn) ...[
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.indigo.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Track your TV shows & movies',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sign in to track episode progress, build your watchlist, connect with friends, and sync backups.',
                    style: TextStyle(fontSize: 13, color: c.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      FilledButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        ),
                        child: const Text('Sign In'),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RegisterScreen()),
                        ),
                        child: const Text('Create Account'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            // Up Next Deck
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.play_circle_outline, size: 20, color: c.emeraldAccent),
                    const SizedBox(width: 6),
                    Text(
                      'Up Next (${_upNextPage.total})',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Airing Calendar',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const CalendarScreen()))
                          .then((_) {
                        if (mounted) {
                          _loadUpNext(forceRefresh: true);
                          _loadMyShows(forceRefresh: true);
                        }
                      }),
                      icon: const Icon(Icons.calendar_month_outlined, size: 20),
                    ),
                    ChoiceChip(
                      label: const Text('Recent', style: TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                      selected: _upNextSort == 'last_watched',
                      onSelected: (_) {
                        if (_upNextSort == 'last_watched') return;
                        setState(() => _upNextSort = 'last_watched');
                        _loadUpNext(forceRefresh: true);
                      },
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('Air Date', style: TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                      selected: _upNextSort == 'air_date',
                      onSelected: (_) {
                        if (_upNextSort == 'air_date') return;
                        setState(() => _upNextSort = 'air_date');
                        _loadUpNext(forceRefresh: true);
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_upNextLoading)
              const ShimmerMediaCardList(itemCount: 1)
            else if (_upNextError != null)
              _ErrorCard(
                message: _upNextError!,
                onRetry: () => _loadUpNext(forceRefresh: true),
              )
            else if (_upNextPage.items.isEmpty)
              GlassCard(
                borderRadius: 16,
                padding: const EdgeInsets.all(16),
                child: Text(
                  "You're all caught up! Watch an episode from a show to add it to Up Next.",
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
              )
            else
              SizedBox(
                height: 186,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _upNextPage.items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, idx) {
                    final item = _upNextPage.items[idx];
                    return SizedBox(
                      width: 288,
                      child: _UpNextCard(
                        item: item,
                        nextBusy: _watchingNextEpIds.has(item.show.id),
                        hideBusy: _hidingShowIds.has(item.show.id),
                        onOpen: () => _openShowDetail(item.show.id),
                        onMarkNext: () => _markNextEpisode(item),
                        onDropShow: () => _toggleHideShow(item),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My Shows',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${_showsPage.total} tracked',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search tracked shows...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _search = '';
                            _page = 1;
                          });
                          _loadMyShows();
                        },
                      )
                    : null,
              ),
              onSubmitted: (val) {
                setState(() {
                  _search = val;
                  _page = 1;
                });
                _loadMyShows();
              },
              onChanged: (val) {
                if (val.isEmpty && _search.isNotEmpty) {
                  setState(() {
                    _search = '';
                    _page = 1;
                  });
                  _loadMyShows();
                } else {
                  setState(() {});
                }
              },
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final tab in const [
                    ('all', 'All'),
                    ('watching', 'Watching'),
                    ('completed', 'Completed'),
                    ('plan_to_watch', 'Plan to Watch'),
                    ('hidden', 'Dropped'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(tab.$2),
                        selected: _statusFilter == tab.$1,
                        onSelected: (_) {
                          setState(() {
                            _statusFilter = tab.$1;
                            _page = 1;
                          });
                          _loadMyShows();
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_showsLoading)
              const ShimmerMediaCardList(itemCount: 3)
            else if (_showsError != null)
              _ErrorCard(
                message: _showsError!,
                onRetry: () => _loadMyShows(forceRefresh: true),
              )
            else if (_showsPage.items.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  children: [
                    Icon(Icons.tv_off, size: 34, color: c.textMuted),
                    const SizedBox(height: 8),
                    Text(
                      _search.isNotEmpty || _statusFilter != 'all'
                          ? 'No matching shows in your library.'
                          : 'No tracked shows yet. Pick one below or from Discover.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              )
            else ...[
              for (final item in _showsPage.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _MyShowCard(
                    item: item,
                    nextBusy: _watchingNextEpIds.has(item.show.id),
                    markAllBusy: _markingShowIds.has(item.show.id),
                    watchlistBusy: _watchlistShowIds.has(item.show.id),
                    hideBusy: _hidingShowIds.has(item.show.id),
                    onOpen: () => _openShowDetail(item.show.id),
                    onMarkNext: () => _markNextEpisode(item),
                    onMarkAll: () => _markAllShow(item),
                    onToggleWatchlist: () => _toggleShowWatchlist(item),
                    onToggleHide: () => _toggleHideShow(item),
                  ),
                ),
              PaginationBar(
                page: _showsPage.page,
                pages: _showsPage.pages,
                total: _showsPage.total,
                onPageChanged: (nextPage) {
                  setState(() => _page = nextPage);
                  _loadMyShows();
                },
              ),
            ],
            const SizedBox(height: 22),
          ],

          // Browse Shows section (always visible)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Browse Shows',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              if (widget.onSwitchTab != null)
                TextButton(
                  onPressed: () => widget.onSwitchTab!(2),
                  child: const Text('Full Discover'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final cat in const [
                  ('trending', 'Trending'),
                  ('popular', 'Popular'),
                  ('upcoming', 'Upcoming'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat.$2),
                      selected: _discoverCategory == cat.$1,
                      onSelected: (_) {
                        setState(() => _discoverCategory = cat.$1);
                        _loadDiscoverShows();
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_discoverLoading)
            const ShimmerMediaCardList(itemCount: 3)
          else if (_discoverError != null)
            _ErrorCard(
              message: _discoverError!,
              onRetry: () => _loadDiscoverShows(forceRefresh: true),
            )
          else
            for (final item in _discoverShows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DiscoverCard(
                  item: item,
                  showReleaseDate: _discoverCategory == 'upcoming',
                  marking: _markingTmdbIds.has(item.tmdbId),
                  watchlistBusy: _watchlistTmdbIds.has(item.tmdbId),
                  onMarkShortcut: () => _markAllFromDiscover(item),
                  onToggleWatchlist: () => _toggleDiscoverWatchlist(item),
                  onViewDetail: () => _openDiscoverShowDetail(item),
                ),
              ),
        ],
      ),
    );
  }
}

class _UpNextCard extends StatelessWidget {
  final MyShowItem item;
  final bool nextBusy;
  final bool hideBusy;
  final VoidCallback onOpen;
  final VoidCallback onMarkNext;
  final VoidCallback onDropShow;

  const _UpNextCard({
    required this.item,
    required this.nextBusy,
    required this.hideBusy,
    required this.onOpen,
    required this.onMarkNext,
    required this.onDropShow,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final p = item.progress;
    final nextEp = p.nextEpisode;
    final pct = (p.progressPercent.clamp(0, 100)) / 100.0;

    return GlassCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: onOpen,
                child: PosterImage(
                  path: item.show.posterPath,
                  width: 62,
                  height: 92,
                  size: 'w185',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: onOpen,
                      child: Text(
                        item.show.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 3),
                    if (nextEp != null) ...[
                      Text(
                        'S${nextEp.seasonNumber}E${nextEp.episodeNumber}${nextEp.airDate != null ? ' · ${nextEp.airDate}' : ''}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: c.indigoAccent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nextEp.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ],
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 5,
                        backgroundColor: c.surfaceMuted,
                        color: AppColors.emerald,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${p.episodesWatched}/${p.airedEpisodes} aired (${p.progressPercent.toStringAsFixed(0)}%)',
                      style: TextStyle(fontSize: 11, color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: (nextBusy || hideBusy || nextEp == null) ? null : onMarkNext,
                  icon: const Icon(Icons.check, size: 15),
                  label: Text(
                    nextBusy ? 'Marking...' : 'Mark Next Episode',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.emerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.outlined(
                onPressed: (hideBusy || nextBusy) ? null : onDropShow,
                tooltip: 'Drop / Hide Show',
                icon: const Icon(Icons.visibility_off_outlined, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MyShowCard extends StatelessWidget {
  final MyShowItem item;
  final bool nextBusy;
  final bool markAllBusy;
  final bool watchlistBusy;
  final bool hideBusy;
  final VoidCallback onOpen;
  final VoidCallback onMarkNext;
  final VoidCallback onMarkAll;
  final VoidCallback onToggleWatchlist;
  final VoidCallback onToggleHide;

  const _MyShowCard({
    required this.item,
    required this.nextBusy,
    required this.markAllBusy,
    required this.watchlistBusy,
    required this.hideBusy,
    required this.onOpen,
    required this.onMarkNext,
    required this.onMarkAll,
    required this.onToggleWatchlist,
    required this.onToggleHide,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final p = item.progress;
    final nextEp = p.nextEpisode;
    final inWatchlist = p.watchlistId != null;
    final pct = (p.progressPercent.clamp(0, 100)) / 100.0;

    return GlassCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: onOpen,
                child: PosterImage(
                  path: item.show.posterPath,
                  width: 72,
                  height: 108,
                  size: 'w185',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: onOpen,
                      child: Text(
                        item.show.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (item.show.year != null)
                          Text(
                            '${item.show.year}',
                            style: TextStyle(fontSize: 12, color: c.textSecondary),
                          ),
                        if (item.show.year != null) const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.status == 'completed'
                                ? AppColors.emerald.withValues(alpha: c.isDark ? 0.16 : 0.12)
                                : AppColors.indigo.withValues(alpha: c.isDark ? 0.16 : 0.12),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            p.status.replaceAll('_', ' ').toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: p.status == 'completed'
                                  ? c.emeraldAccent
                                  : c.indigoAccent,
                            ),
                          ),
                        ),
                        if (p.rating != null) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.star, size: 13, color: c.amberAccent),
                          const SizedBox(width: 2),
                          Text(
                            '${p.rating}/10',
                            style: TextStyle(fontSize: 11, color: c.amberAccent),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 6,
                        backgroundColor: c.surfaceMuted,
                        color: p.status == 'completed' ? AppColors.emerald : AppColors.indigo,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${p.episodesWatched}/${p.airedEpisodes} aired (${p.progressPercent.toStringAsFixed(0)}%)',
                      style: TextStyle(fontSize: 11, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (nextEp != null)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: nextBusy ? null : onMarkNext,
                    icon: const Icon(Icons.check, size: 15),
                    label: Text(
                      nextBusy
                          ? 'Saving...'
                          : 'Up Next S${nextEp.seasonNumber}E${nextEp.episodeNumber}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                  ),
                )
              else
                Expanded(
                  child: OutlinedButton(
                    onPressed: onOpen,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    child: const Text('Open Show', style: TextStyle(fontSize: 12)),
                  ),
                ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: markAllBusy ? null : onMarkAll,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                child: Text(
                  markAllBusy ? '...' : 'Mark All',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.outlined(
                onPressed: watchlistBusy ? null : onToggleWatchlist,
                tooltip: inWatchlist ? 'Remove from Watchlist' : 'Add to Watchlist',
                icon: Icon(
                  inWatchlist ? Icons.bookmark : Icons.bookmark_border,
                  size: 18,
                  color: inWatchlist ? c.amberAccent : c.textSecondary,
                ),
              ),
              const SizedBox(width: 4),
              IconButton.outlined(
                onPressed: hideBusy ? null : onToggleHide,
                tooltip: p.hidden ? 'Restore to Up Next' : 'Drop / Hide Show',
                icon: Icon(
                  p.hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 18,
                  color: p.hidden ? c.amberAccent : c.textSecondary,
                ),
              ),
              const SizedBox(width: 4),
              IconButton.outlined(
                onPressed: () => showAddToListSheet(
                  context,
                  itemType: 'show',
                  localId: item.show.id,
                  tmdbId: item.show.tmdbId,
                  title: item.show.name,
                ),
                tooltip: 'Add to Custom List',
                icon: Icon(
                  Icons.playlist_add,
                  size: 18,
                  color: c.indigoAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.rose.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.rose.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: c.roseAccent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: TextStyle(fontSize: 13, color: c.roseAccent)),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
