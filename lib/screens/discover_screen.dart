import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/discover_card.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/shimmer.dart';
import 'auth_screens.dart';
import 'movie_detail_screen.dart';
import 'show_detail_screen.dart';

class DiscoverScreen extends StatefulWidget {
  final String? initialQuery;
  final bool isActive;
  final ScrollController? scrollController;

  const DiscoverScreen({
    super.key,
    this.initialQuery,
    this.isActive = true,
    this.scrollController,
  });

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  static const _quickPrompts = [
    'Upcoming movies',
    'Horror movies',
    'Holiday movies',
    'Independence Day movies India',
    'Patriotic Hindi movies',
    'Sci-Fi shows',
    'Anime series',
    'Korean thrillers',
  ];

  static const _themes = [
    ('', 'Any Theme'),
    ('holiday', 'Holiday'),
    ('christmas', 'Christmas'),
    ('halloween', 'Halloween'),
    ('independence', 'Independence Day'),
    ('patriotic', 'Patriotic'),
    ('anime', 'Anime'),
    ('superhero', 'Superhero'),
  ];

  static const _countries = [
    ('', 'Any Country'),
    ('US', 'United States'),
    ('IN', 'India'),
    ('GB', 'United Kingdom'),
    ('JP', 'Japan'),
    ('KR', 'South Korea'),
    ('FR', 'France'),
    ('ES', 'Spain'),
    ('DE', 'Germany'),
  ];

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _mediaType = 'all'; // all | tv | movie
  String _category = 'trending'; // trending | popular | top_rated | upcoming
  int? _genreId;
  String _country = '';
  String _theme = '';
  String _sort = 'popular'; // popular | top_rated | newest | soonest
  bool _parentSafeOnly = false;
  bool _mySubscriptionsOnly = false;
  int _page = 1;

  CatalogGenres _genres = const CatalogGenres(movie: [], tv: []);
  PaginatedResponse<SearchResult> _searchResults = PaginatedResponse.empty(limit: 18);
  bool _searchLoading = false;
  String? _searchError;

  List<SearchResult> _upcomingItems = const [];
  bool _upcomingLoading = true;

  List<SearchResult> _tvItems = const [];
  List<SearchResult> _movieItems = const [];
  bool _discoverLoading = true;
  String? _discoverError;

  final BusyTracker<String> _markingKeys = BusyTracker<String>();
  final BusyTracker<String> _watchlistKeys = BusyTracker<String>();
  final Set<String> _watchedKeys = <String>{};

  bool _loadedOnce = false;
  int? _loadedUserId;
  String? _loadedBaseUrl;

  String _itemKey(SearchResult r) => '${r.mediaType}-${r.tmdbId}';

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      _searchQuery = widget.initialQuery!.trim();
      _searchController.text = _searchQuery;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeScheduleLoad();
  }

  @override
  void didUpdateWidget(covariant DiscoverScreen oldWidget) {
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
    if (!_loadedOnce || userId != _loadedUserId || baseUrl != _loadedBaseUrl) {
      _loadedOnce = true;
      _loadedUserId = userId;
      _loadedBaseUrl = baseUrl;
      Future.microtask(() {
        if (!mounted) return;
        _loadGenres();
        _loadUpcoming();
        if (_searchQuery.isNotEmpty) {
          _runSearch();
        } else {
          _loadDiscover();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGenres() async {
    try {
      final res = await AppStateScope.of(context).api.getCatalogGenres();
      if (mounted) setState(() => _genres = res);
    } catch (_) {}
  }

  Future<void> _loadUpcoming({bool forceRefresh = false}) async {
    setState(() => _upcomingLoading = true);
    try {
      final api = AppStateScope.of(context).api;
      final res = await api.discoverCatalog(
        mediaType: 'all',
        category: 'upcoming',
        sort: 'soonest',
        limit: 12,
        forceRefresh: forceRefresh,
      );
      final combined = List<SearchResult>.from(res.items)
        ..sort((a, b) => (a.releaseDate ?? '9999-99-99').compareTo(b.releaseDate ?? '9999-99-99'));
      if (mounted) {
        setState(() {
          _upcomingItems = combined;
          _upcomingLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _upcomingLoading = false);
    }
  }

  Future<void> _runSearch({bool forceRefresh = false}) async {
    final q = _searchController.text.trim();
    setState(() {
      _searchQuery = q;
    });
    if (q.isEmpty) {
      _loadDiscover(forceRefresh: forceRefresh);
      return;
    }
    setState(() {
      _searchLoading = true;
      _searchError = null;
    });
    try {
      final res = await AppStateScope.of(context).api.searchCatalog(
            q: q,
            mediaType: _mediaType == 'all' ? 'multi' : _mediaType,
            page: _page,
            limit: 18,
            forceRefresh: forceRefresh,
          );
      if (mounted) {
        setState(() {
          _searchResults = res;
          _searchLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _searchError = ApiException.readable(e);
          _searchLoading = false;
        });
      }
    }
  }

  Future<void> _loadDiscover({bool forceRefresh = false}) async {
    setState(() {
      _discoverLoading = true;
      _discoverError = null;
    });
    try {
      final api = AppStateScope.of(context).api;
      final certCountry = AppStateScope.of(context).watchRegion;
      final futures = <Future<PaginatedResponse<SearchResult>>>[];
      final fetchTv = _mediaType == 'all' || _mediaType == 'tv';
      final fetchMovie = _mediaType == 'all' || _mediaType == 'movie';
      if (fetchTv) {
        futures.add(api.discoverCatalog(
          mediaType: 'tv',
          category: _category,
          genre: _genreId?.toString(),
          country: _country.isEmpty ? null : _country,
          theme: _theme.isEmpty ? null : _theme,
          sort: _sort,
          parentSafe: _parentSafeOnly,
          certCountry: certCountry,
          mySubscriptions: _mySubscriptionsOnly,
          page: _page,
          limit: 12,
          forceRefresh: forceRefresh,
        ));
      }
      if (fetchMovie) {
        futures.add(api.discoverCatalog(
          mediaType: 'movie',
          category: _category,
          genre: _genreId?.toString(),
          country: _country.isEmpty ? null : _country,
          theme: _theme.isEmpty ? null : _theme,
          sort: _sort,
          parentSafe: _parentSafeOnly,
          certCountry: certCountry,
          mySubscriptions: _mySubscriptionsOnly,
          page: _page,
          limit: 12,
          forceRefresh: forceRefresh,
        ));
      }
      final responses = await Future.wait(futures);
      if (!mounted) return;
      setState(() {
        int idx = 0;
        _tvItems = fetchTv ? responses[idx++].items : const [];
        _movieItems = fetchMovie ? responses[idx].items : const [];
        _discoverLoading = false;
      });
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

  void _patchResult(SearchResult updated) {
    final targetKey = _itemKey(updated);
    SearchResult replace(SearchResult r) => _itemKey(r) == targetKey ? updated : r;
    setState(() {
      _searchResults = PaginatedResponse<SearchResult>(
        items: _searchResults.items.map(replace).toList(),
        total: _searchResults.total,
        page: _searchResults.page,
        limit: _searchResults.limit,
        pages: _searchResults.pages,
        hasNext: _searchResults.hasNext,
        hasPrev: _searchResults.hasPrev,
      );
      _upcomingItems = _upcomingItems.map(replace).toList();
      _tvItems = _tvItems.map(replace).toList();
      _movieItems = _movieItems.map(replace).toList();
    });
  }

  Future<void> _markShortcut(SearchResult item) async {
    final key = _itemKey(item);
    if (_markingKeys.has(key)) return;
    if (!_requireLogin()) return;
    final isShowRewatch = item.mediaType == 'tv' && (_watchedKeys.contains(key) || item.isCompleted);

    if (item.mediaType == 'tv') {
      final ok = await showConfirmDialog(
        context,
        title: isShowRewatch ? 'Log Full Show Rewatch?' : 'Mark Entire Show Watched?',
        description: isShowRewatch
            ? 'Log another watch for every aired episode of "${item.title}"?'
            : 'Import "${item.title}" if needed and mark all aired episodes as watched?',
        confirmLabel: isShowRewatch ? 'Log Rewatch' : 'Mark All Watched',
      );
      if (!ok || !mounted) return;
    }

    setState(() => _markingKeys.add(key));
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
        final wasMovieWatched = item.mediaType == 'movie' && (_watchedKeys.contains(key) || item.isCompleted);
        _watchedKeys.add(key);
        _patchResult(item.markWatchedLocally(localId));
        _showSnack(
          (isShowRewatch || wasMovieWatched)
              ? 'Logged rewatch for "${item.title}"'
              : 'Marked "${item.title}" as watched',
        );
      }
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _markingKeys.remove(key));
    }
  }

  Future<void> _toggleWatchlist(SearchResult item) async {
    final key = _itemKey(item);
    if (_watchlistKeys.has(key)) return;
    if (!_requireLogin()) return;
    setState(() => _watchlistKeys.add(key));
    try {
      final res = await AppStateScope.of(context).api.toggleDiscoverWatchlist(item);
      if (mounted) {
        _patchResult(item.copyWith(
          localId: res.localId,
          watchlistId: res.watchlistId,
          clearWatchlist: res.watchlistId == null,
        ));
      }
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _watchlistKeys.remove(key));
    }
  }

  void _openDetail(SearchResult item) {
    if (item.mediaType == 'tv') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ShowDetailScreen(
            showId: item.localId,
            tmdbId: item.localId == null ? item.tmdbId : null,
            onResolvedLocalId: (localId) {
              if (mounted) _patchResult(item.copyWith(localId: localId));
            },
          ),
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MovieDetailScreen(
            movieId: item.localId,
            tmdbId: item.localId == null ? item.tmdbId : null,
            onResolvedLocalId: (localId) {
              if (mounted) _patchResult(item.copyWith(localId: localId));
            },
          ),
        ),
      );
    }
  }

  List<CatalogGenre> get _visibleGenres {
    if (_mediaType == 'tv') return _genres.tv;
    if (_mediaType == 'movie') return _genres.movie;
    final seen = <int>{};
    final out = <CatalogGenre>[];
    for (final g in [..._genres.movie, ..._genres.tv]) {
      if (seen.add(g.id)) out.add(g);
    }
    out.sort((a, b) => a.name.compareTo(b.name));
    return out;
  }

  Widget _buildCard(SearchResult item, {bool showType = true, bool showRelease = false}) {
    final k = _itemKey(item);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DiscoverCard(
        item: item,
        showTypeBadge: showType,
        showReleaseDate: showRelease,
        marking: _markingKeys.has(k),
        watched: _watchedKeys.contains(k),
        watchlistBusy: _watchlistKeys.has(k),
        onMarkShortcut: () => _markShortcut(item),
        onToggleWatchlist: () => _toggleWatchlist(item),
        onViewDetail: () => _openDetail(item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inSearchMode = _searchQuery.isNotEmpty;
    final pad = MediaQuery.paddingOf(context);

    return RefreshIndicator.adaptive(
      edgeOffset: pad.top,
      onRefresh: () async {
        await Future.wait([
          _loadUpcoming(forceRefresh: true),
          inSearchMode ? _runSearch(forceRefresh: true) : _loadDiscover(forceRefresh: true),
        ]);
      },
      child: ListView(
        controller: widget.scrollController,
        padding: EdgeInsets.fromLTRB(16, pad.top + 12, 16, pad.bottom + 24),
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search titles, genres, holiday, Indian patriotic...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _page = 1;
                        });
                        _loadDiscover();
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward, size: 19),
                    onPressed: () {
                      setState(() => _page = 1);
                      _runSearch();
                    },
                  ),
                ],
              ),
            ),
            onSubmitted: (_) {
              setState(() => _page = 1);
              _runSearch();
            },
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final prompt in _quickPrompts)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(prompt, style: const TextStyle(fontSize: 12)),
                      onPressed: () {
                        _searchController.text = prompt;
                        setState(() => _page = 1);
                        _runSearch();
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final mt in const [
                ('all', 'All'),
                ('tv', 'Shows'),
                ('movie', 'Movies'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(mt.$2),
                    selected: _mediaType == mt.$1,
                    onSelected: (_) {
                      setState(() {
                        _mediaType = mt.$1;
                        _genreId = null;
                        _page = 1;
                      });
                      inSearchMode ? _runSearch() : _loadDiscover();
                    },
                  ),
                ),
            ],
          ),

          if (inSearchMode) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Results for "$_searchQuery"',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '${_searchResults.total} total',
                  style: TextStyle(fontSize: 12, color: context.palette.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_searchLoading)
              const ShimmerMediaCardList(itemCount: 3)
            else if (_searchError != null)
              Center(
                child: Column(
                  children: [
                    Text(_searchError!, style: TextStyle(color: context.palette.roseAccent)),
                    TextButton(onPressed: _runSearch, child: const Text('Retry')),
                  ],
                ),
              )
            else if (_searchResults.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'No results found. Try another title or category phrase.',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                ),
              )
            else ...[
              for (final item in _searchResults.items) _buildCard(item, showType: true),
              PaginationBar(
                page: _searchResults.page,
                pages: _searchResults.pages,
                total: _searchResults.total,
                onPageChanged: (p) {
                  setState(() => _page = p);
                  _runSearch();
                },
              ),
            ],
          ] else ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final cat in const [
                    ('trending', 'Trending'),
                    ('popular', 'Popular'),
                    ('top_rated', 'Top Rated'),
                    ('upcoming', 'Upcoming'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat.$2),
                        selected: _category == cat.$1,
                        onSelected: (_) {
                          setState(() {
                            _category = cat.$1;
                            _sort = cat.$1 == 'upcoming' ? 'soonest' : 'popular';
                            _page = 1;
                          });
                          _loadDiscover();
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterDropdown<int?>(
                    label: 'Genre',
                    value: _genreId,
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('All Genres')),
                      for (final g in _visibleGenres)
                        DropdownMenuItem<int?>(value: g.id, child: Text(g.name)),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _genreId = v;
                        _page = 1;
                      });
                      _loadDiscover();
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterDropdown<String>(
                    label: 'Country',
                    value: _country,
                    items: [
                      for (final c in _countries)
                        DropdownMenuItem<String>(value: c.$1, child: Text(c.$2)),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _country = v;
                        _page = 1;
                      });
                      _loadDiscover();
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterDropdown<String>(
                    label: 'Theme',
                    value: _theme,
                    items: [
                      for (final t in _themes)
                        DropdownMenuItem<String>(value: t.$1, child: Text(t.$2)),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _theme = v;
                        _page = 1;
                      });
                      _loadDiscover();
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterDropdown<String>(
                    label: 'Sort',
                    value: _sort,
                    items: const [
                      DropdownMenuItem(value: 'popular', child: Text('Most Popular')),
                      DropdownMenuItem(value: 'top_rated', child: Text('Top Rated')),
                      DropdownMenuItem(value: 'newest', child: Text('Newest First')),
                      DropdownMenuItem(value: 'soonest', child: Text('Soonest Release')),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _sort = v;
                        _page = 1;
                      });
                      _loadDiscover();
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    avatar: Icon(
                      Icons.shield_outlined,
                      size: 15,
                      color: _parentSafeOnly
                          ? context.palette.emeraldAccent
                          : context.palette.textSecondary,
                    ),
                    label: const Text('Parent-Safe'),
                    selected: _parentSafeOnly,
                    onSelected: (selected) {
                      setState(() {
                        _parentSafeOnly = selected;
                        _page = 1;
                      });
                      _loadDiscover();
                    },
                  ),
                  if ((AppStateScope.of(context).user?.streamingSubscriptions.isNotEmpty == true)) ...[
                    const SizedBox(width: 8),
                    FilterChip(
                      avatar: Icon(
                        Icons.play_circle_outline,
                        size: 15,
                        color: _mySubscriptionsOnly
                            ? context.palette.indigoAccent
                            : context.palette.textSecondary,
                      ),
                      label: const Text('My Subscriptions'),
                      selected: _mySubscriptionsOnly,
                      onSelected: (selected) {
                        setState(() {
                          _mySubscriptionsOnly = selected;
                          _page = 1;
                        });
                        _loadDiscover();
                      },
                    ),
                  ],
                ],
              ),
            ),

            // Dedicated Upcoming Movies & Shows section
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.event, size: 18, color: context.palette.amberAccent),
                    const SizedBox(width: 6),
                    const Text(
                      'Upcoming Movies & Shows',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _category = 'upcoming';
                      _sort = 'soonest';
                      _page = 1;
                    });
                    _loadDiscover();
                  },
                  child: const Text('See All'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_upcomingLoading)
              const ShimmerMediaCardList(itemCount: 2)
            else if (_upcomingItems.isNotEmpty)
              for (final item in _upcomingItems.take(6))
                _buildCard(item, showType: true, showRelease: true),

            const SizedBox(height: 12),
            if (_discoverLoading)
              const ShimmerMediaCardList(itemCount: 3)
            else if (_discoverError != null)
              Center(
                child: Column(
                  children: [
                    Text(_discoverError!, style: TextStyle(color: context.palette.roseAccent)),
                    TextButton(onPressed: _loadDiscover, child: const Text('Retry')),
                  ],
                ),
              )
            else ...[
              if (_tvItems.isNotEmpty) ...[
                const Text(
                  'TV Shows',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                for (final item in _tvItems)
                  _buildCard(item, showType: false, showRelease: _category == 'upcoming'),
              ],
              if (_movieItems.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'Movies',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                for (final item in _movieItems)
                  _buildCard(item, showType: false, showRelease: _category == 'upcoming'),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          dropdownColor: c.surfaceHighlight,
          style: TextStyle(fontSize: 12, color: c.textPrimary),
          hint: Text(label),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
