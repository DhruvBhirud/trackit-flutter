import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/add_to_list_sheet.dart';
import '../widgets/discover_card.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/poster_image.dart';
import '../widgets/shimmer.dart';
import 'auth_screens.dart';
import 'movie_detail_screen.dart';

class MoviesScreen extends StatefulWidget {
  final ValueChanged<int>? onSwitchTab;
  final bool isActive;
  final ScrollController? scrollController;

  const MoviesScreen({
    super.key,
    this.onSwitchTab,
    this.isActive = true,
    this.scrollController,
  });

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  final TextEditingController _searchController = TextEditingController();

  PaginatedResponse<MyMovieItem> _moviesPage = PaginatedResponse.empty(limit: 12);
  bool _loading = true;
  String? _error;
  int _page = 1;
  String _search = '';

  String _discoverCategory = 'trending'; // trending | popular | upcoming
  List<SearchResult> _discoverMovies = const [];
  bool _discoverLoading = true;
  String? _discoverError;

  final BusyTracker<int> _rewatchIds = BusyTracker<int>();
  final BusyTracker<int> _watchlistMovieIds = BusyTracker<int>();
  final BusyTracker<int> _watchingTmdbIds = BusyTracker<int>();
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
  void didUpdateWidget(covariant MoviesScreen oldWidget) {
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
      _loadMyMovies(forceRefresh: forceRefresh),
      _loadDiscoverMovies(forceRefresh: forceRefresh),
    ]);
  }

  Future<void> _loadMyMovies({bool forceRefresh = false}) async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      if (mounted) {
        setState(() {
          _moviesPage = PaginatedResponse.empty(limit: 12);
          _loading = false;
          _error = null;
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await app.api.getMyMovies(
        page: _page,
        limit: 12,
        q: _search.trim().isEmpty ? null : _search.trim(),
        forceRefresh: forceRefresh,
      );
      if (mounted) {
        setState(() {
          _moviesPage = res;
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

  Future<void> _loadDiscoverMovies({bool forceRefresh = false}) async {
    final app = AppStateScope.of(context);
    setState(() {
      _discoverLoading = true;
      _discoverError = null;
    });
    try {
      final res = await app.api.discoverCatalog(
        mediaType: 'movie',
        category: _discoverCategory,
        sort: _discoverCategory == 'upcoming' ? 'soonest' : 'popular',
        limit: 12,
        forceRefresh: forceRefresh,
      );
      if (mounted) {
        setState(() {
          _discoverMovies = res.items;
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
    if (AppStateScope.of(context).isLoggedIn) return true;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
    return false;
  }

  Future<void> _logRewatch(MyMovieItem item) async {
    if (_rewatchIds.has(item.movie.id)) return;
    if (!_requireLogin()) return;
    setState(() => _rewatchIds.add(item.movie.id));
    try {
      await AppStateScope.of(context).api.watchMovie(item.movie.id);
      await _loadMyMovies();
      _showSnack('Logged rewatch of "${item.movie.title}"');
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _rewatchIds.remove(item.movie.id));
    }
  }

  Future<void> _toggleMyMovieWatchlist(MyMovieItem item) async {
    if (_watchlistMovieIds.has(item.movie.id)) return;
    if (!_requireLogin()) return;
    final api = AppStateScope.of(context).api;
    setState(() => _watchlistMovieIds.add(item.movie.id));
    try {
      int? nextWl;
      if (item.watchlistId != null) {
        await api.removeFromWatchlist(item.watchlistId!);
        nextWl = null;
      } else {
        nextWl = await api.addToWatchlist(itemType: 'movie', itemId: item.movie.id);
      }
      if (!mounted) return;
      setState(() {
        final items = _moviesPage.items.map((it) {
          if (it.movie.id != item.movie.id) return it;
          return nextWl == null
              ? it.copyWith(clearWatchlist: true)
              : it.copyWith(watchlistId: nextWl);
        }).toList();
        _moviesPage = PaginatedResponse<MyMovieItem>(
          items: items,
          total: _moviesPage.total,
          page: _moviesPage.page,
          limit: _moviesPage.limit,
          pages: _moviesPage.pages,
          hasNext: _moviesPage.hasNext,
          hasPrev: _moviesPage.hasPrev,
        );
      });
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _watchlistMovieIds.remove(item.movie.id));
    }
  }

  Future<void> _watchFromDiscover(SearchResult item) async {
    if (_watchingTmdbIds.has(item.tmdbId)) return;
    if (!_requireLogin()) return;
    final wasWatched = item.isCompleted;
    setState(() => _watchingTmdbIds.add(item.tmdbId));
    try {
      final api = AppStateScope.of(context).api;
      int? localId = item.localId;
      if (localId == null) {
        final imported = await api.importMovie(item.tmdbId);
        localId = imported.id;
      }
      await api.watchMovie(localId);
      if (!mounted) return;
      setState(() {
        _discoverMovies = _discoverMovies
            .map((d) => d.tmdbId == item.tmdbId ? d.markWatchedLocally(localId!) : d)
            .toList();
      });
      await _loadMyMovies();
      _showSnack(wasWatched ? 'Logged rewatch for "${item.title}"' : 'Marked "${item.title}" as watched');
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _watchingTmdbIds.remove(item.tmdbId));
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
        _discoverMovies = _discoverMovies.map((d) {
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

  void _openMovieDetail(int movieId) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => MovieDetailScreen(movieId: movieId)))
        .then((_) => _loadMyMovies());
  }

  void _openDiscoverMovieDetail(SearchResult item) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => MovieDetailScreen(
              movieId: item.localId,
              tmdbId: item.localId == null ? item.tmdbId : null,
              onResolvedLocalId: (localId) {
                if (!mounted) return;
                setState(() {
                  _discoverMovies = _discoverMovies
                      .map((d) => d.tmdbId == item.tmdbId ? d.copyWith(localId: localId) : d)
                      .toList();
                });
              },
            ),
          ),
        )
        .then((_) => _loadMyMovies());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final loggedIn = AppStateScope.of(context).isLoggedIn;
    final pad = MediaQuery.paddingOf(context);
    return RefreshIndicator.adaptive(
      edgeOffset: pad.top,
      onRefresh: () => _loadAll(forceRefresh: true),
      child: ListView(
        controller: widget.scrollController,
        padding: EdgeInsets.fromLTRB(16, pad.top + 12, 16, pad.bottom + 24),
        children: [
          if (loggedIn) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Watched Movies',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${_moviesPage.total} movies',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search watched movies...',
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
                          _loadMyMovies();
                        },
                      )
                    : null,
              ),
              onSubmitted: (val) {
                setState(() {
                  _search = val;
                  _page = 1;
                });
                _loadMyMovies();
              },
              onChanged: (val) {
                if (val.isEmpty && _search.isNotEmpty) {
                  setState(() {
                    _search = '';
                    _page = 1;
                  });
                  _loadMyMovies();
                } else {
                  setState(() {});
                }
              },
            ),
            const SizedBox(height: 12),
            if (_loading)
              const ShimmerMediaCardList(itemCount: 3)
            else if (_error != null)
              Center(
                child: Column(
                  children: [
                    Text(_error!, style: TextStyle(color: c.roseAccent)),
                    TextButton(onPressed: _loadMyMovies, child: const Text('Retry')),
                  ],
                ),
              )
            else if (_moviesPage.items.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                ),
                child: Text(
                  'No watched movies yet. Pick one from Browse Movies below or Discover.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.textSecondary, fontSize: 13),
                ),
              )
            else ...[
              for (final item in _moviesPage.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _WatchedMovieCard(
                    item: item,
                    rewatchBusy: _rewatchIds.has(item.movie.id),
                    watchlistBusy: _watchlistMovieIds.has(item.movie.id),
                    onOpen: () => _openMovieDetail(item.movie.id),
                    onRewatch: () => _logRewatch(item),
                    onToggleWatchlist: () => _toggleMyMovieWatchlist(item),
                  ),
                ),
              PaginationBar(
                page: _moviesPage.page,
                pages: _moviesPage.pages,
                total: _moviesPage.total,
                onPageChanged: (p) {
                  setState(() => _page = p);
                  _loadMyMovies();
                },
              ),
            ],
            const SizedBox(height: 22),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Browse Movies',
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
                        _loadDiscoverMovies();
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
            Center(
              child: Column(
                children: [
                  Text(_discoverError!, style: TextStyle(color: c.roseAccent)),
                  TextButton(
                    onPressed: () => _loadDiscoverMovies(forceRefresh: true),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          else
            for (final item in _discoverMovies)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DiscoverCard(
                  item: item,
                  showReleaseDate: _discoverCategory == 'upcoming',
                  marking: _watchingTmdbIds.has(item.tmdbId),
                  watchlistBusy: _watchlistTmdbIds.has(item.tmdbId),
                  onMarkShortcut: () => _watchFromDiscover(item),
                  onToggleWatchlist: () => _toggleDiscoverWatchlist(item),
                  onViewDetail: () => _openDiscoverMovieDetail(item),
                ),
              ),
        ],
      ),
    );
  }
}

class _WatchedMovieCard extends StatelessWidget {
  final MyMovieItem item;
  final bool rewatchBusy;
  final bool watchlistBusy;
  final VoidCallback onOpen;
  final VoidCallback onRewatch;
  final VoidCallback onToggleWatchlist;

  const _WatchedMovieCard({
    required this.item,
    required this.rewatchBusy,
    required this.watchlistBusy,
    required this.onOpen,
    required this.onRewatch,
    required this.onToggleWatchlist,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final inWatchlist = item.watchlistId != null;
    return GlassCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onOpen,
            child: PosterImage(
              path: item.movie.posterPath,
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
                    item.movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (item.movie.year != null)
                      Text(
                        '${item.movie.year}',
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    if (item.movie.runtime != null)
                      Text(
                        '${item.movie.runtime}m',
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.emerald.withValues(alpha: c.isDark ? 0.16 : 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '${item.plays} ${item.plays == 1 ? 'play' : 'plays'}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: c.emeraldAccent,
                        ),
                      ),
                    ),
                    if (item.rating != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star, size: 13, color: c.amberAccent),
                          const SizedBox(width: 2),
                          Text(
                            '${item.rating}/10',
                            style: TextStyle(fontSize: 11, color: c.amberAccent),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: rewatchBusy ? null : onRewatch,
                      icon: const Icon(Icons.replay, size: 14),
                      label: Text(
                        rewatchBusy ? 'Saving...' : '+ Log Rewatch',
                        style: const TextStyle(fontSize: 12),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.indigo,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                      onPressed: () => showAddToListSheet(
                        context,
                        itemType: 'movie',
                        localId: item.movie.id,
                        tmdbId: item.movie.tmdbId,
                        title: item.movie.title,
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
          ),
        ],
      ),
    );
  }
}
