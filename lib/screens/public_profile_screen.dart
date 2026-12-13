import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/follow_widgets.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/poster_image.dart';
import '../widgets/shimmer.dart';
import 'auth_screens.dart';
import 'list_detail_screen.dart';
import 'lists_screen.dart';
import 'movie_detail_screen.dart';
import 'settings_tmdb_screen.dart';
import 'show_detail_screen.dart';

class PublicProfileScreen extends StatefulWidget {
  final String username;

  const PublicProfileScreen({super.key, required this.username});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  CommunityUserSummary? _profile;
  bool _loading = true;
  String? _error;
  bool _followBusy = false;
  bool _privacyBusy = false;

  // Shows tab
  PaginatedResponse<PublicUserShow> _showsPage = PaginatedResponse.empty(limit: 12);
  bool _showsLoading = false;
  int _showsPageNum = 1;
  String _showsStatus = 'all';
  String _showsQuery = '';
  final TextEditingController _showsSearchCtrl = TextEditingController();

  // Movies tab
  PaginatedResponse<PublicUserMovie> _moviesPage = PaginatedResponse.empty(limit: 12);
  bool _moviesLoading = false;
  int _moviesPageNum = 1;
  String _moviesQuery = '';
  final TextEditingController _moviesSearchCtrl = TextEditingController();

  // Watchlist tab
  PaginatedResponse<WatchlistItem> _wlPage = PaginatedResponse.empty(limit: 12);
  bool _wlLoading = false;
  int _wlPageNum = 1;
  String _wlType = 'all';

  // Lists tab
  List<CustomListSummary> _lists = const [];
  bool _listsLoading = false;

  // Followers / Following tabs
  PaginatedResponse<CommunityUserSummary> _followersPage = PaginatedResponse.empty(limit: 18);
  bool _followersLoading = false;
  int _followersPageNum = 1;

  PaginatedResponse<CommunityUserSummary> _followingPage = PaginatedResponse.empty(limit: 18);
  bool _followingLoading = false;
  int _followingPageNum = 1;

  final BusyTracker<String> _busyUsers = BusyTracker<String>();
  bool _loadedOnce = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      _loadProfile();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _showsSearchCtrl.dispose();
    _moviesSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await AppStateScope.of(context).api.getCommunityUser(widget.username);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _loading = false;
      });
      await Future.wait([
        if (profile.canViewLibrary) ...[
          _loadShows(),
          _loadMovies(),
          _loadWatchlist(),
          _loadUserLists(),
        ],
        _loadFollowers(),
        _loadFollowing(),
      ]);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.readable(e);
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadShows() async {
    setState(() => _showsLoading = true);
    try {
      final res = await AppStateScope.of(context).api.getUserShows(
            widget.username,
            page: _showsPageNum,
            limit: 12,
            status: _showsStatus == 'all' ? null : _showsStatus,
            q: _showsQuery.trim().isEmpty ? null : _showsQuery.trim(),
          );
      if (mounted) {
        setState(() {
          _showsPage = res;
          _showsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _showsLoading = false);
    }
  }

  Future<void> _loadMovies() async {
    setState(() => _moviesLoading = true);
    try {
      final res = await AppStateScope.of(context).api.getUserMovies(
            widget.username,
            page: _moviesPageNum,
            limit: 12,
            q: _moviesQuery.trim().isEmpty ? null : _moviesQuery.trim(),
          );
      if (mounted) {
        setState(() {
          _moviesPage = res;
          _moviesLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _moviesLoading = false);
    }
  }

  Future<void> _loadWatchlist() async {
    setState(() => _wlLoading = true);
    try {
      final res = await AppStateScope.of(context).api.getUserWatchlist(
            widget.username,
            page: _wlPageNum,
            limit: 12,
            itemType: _wlType == 'all' ? null : _wlType,
          );
      if (mounted) {
        setState(() {
          _wlPage = res;
          _wlLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _wlLoading = false);
    }
  }

  Future<void> _loadUserLists() async {
    setState(() => _listsLoading = true);
    try {
      final res = await AppStateScope.of(context).api.getUserLists(widget.username);
      if (mounted) {
        setState(() {
          _lists = res;
          _listsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _listsLoading = false);
    }
  }

  Future<void> _loadFollowers() async {
    setState(() => _followersLoading = true);
    try {
      final res = await AppStateScope.of(context).api.getUserFollowers(
            widget.username,
            page: _followersPageNum,
            limit: 18,
          );
      if (mounted) {
        setState(() {
          _followersPage = res;
          _followersLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _followersLoading = false);
    }
  }

  Future<void> _loadFollowing() async {
    setState(() => _followingLoading = true);
    try {
      final res = await AppStateScope.of(context).api.getUserFollowing(
            widget.username,
            page: _followingPageNum,
            limit: 18,
          );
      if (mounted) {
        setState(() {
          _followingPage = res;
          _followingLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _followingLoading = false);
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

  Future<void> _toggleProfileFollow() async {
    final p = _profile;
    if (p == null || _followBusy) return;
    if (!_requireLogin()) return;
    setState(() => _followBusy = true);
    try {
      final api = AppStateScope.of(context).api;
      if (p.isFollowing || p.followRequested) {
        await api.unfollowUser(p.username);
      } else {
        await api.followUser(p.username);
      }
      await _loadProfile();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _followBusy = false);
    }
  }

  Future<void> _acceptIncoming() async {
    final p = _profile;
    if (p == null || _followBusy) return;
    setState(() => _followBusy = true);
    try {
      await AppStateScope.of(context).api.acceptFollowRequest(p.username);
      await _loadProfile();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _followBusy = false);
    }
  }

  Future<void> _declineIncoming() async {
    final p = _profile;
    if (p == null || _followBusy) return;
    setState(() => _followBusy = true);
    try {
      await AppStateScope.of(context).api.declineFollowRequest(p.username);
      await _loadProfile();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _followBusy = false);
    }
  }

  Future<void> _removeSelfFollower(String username) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Remove Follower?',
      description: 'Remove @$username from your followers?',
      confirmLabel: 'Remove',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busyUsers.add(username));
    try {
      await AppStateScope.of(context).api.removeFollower(username);
      await _loadProfile();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _busyUsers.remove(username));
    }
  }

  Future<void> _togglePrivacy() async {
    final p = _profile;
    if (p == null || _privacyBusy) return;
    final app = AppStateScope.of(context);
    setState(() => _privacyBusy = true);
    try {
      final updated = await app.api.updateMe(isPrivate: !p.isPrivate);
      app.setUser(updated);
      await _loadProfile();
      _showSnack(updated.isPrivate ? 'Profile is now Private' : 'Profile is now Public');
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _privacyBusy = false);
    }
  }

  Future<void> _toggleFollowInList(CommunityUserSummary u) async {
    if (_busyUsers.has(u.username)) return;
    if (!_requireLogin()) return;
    setState(() => _busyUsers.add(u.username));
    try {
      final api = AppStateScope.of(context).api;
      if (u.isFollowing || u.followRequested) {
        await api.unfollowUser(u.username);
      } else {
        await api.followUser(u.username);
      }
      await Future.wait([_loadFollowers(), _loadFollowing()]);
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _busyUsers.remove(u.username));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final profile = _profile;
    final isSelf = app.user?.username == widget.username;

    return Scaffold(
      appBar: LiquidGlassAppBar(title: Text('@${widget.username}')),
      body: LiquidGlassBackground(
        child: _loading
            ? const ShimmerDetailSkeleton()
          : _error != null || profile == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error ?? 'User not found',
                            style: const TextStyle(color: AppColors.roseLight)),
                        const SizedBox(height: 10),
                        ElevatedButton(onPressed: _loadProfile, child: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : NestedScrollView(
                  headerSliverBuilder: (context, _) => [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeaderCard(app, profile, isSelf),
                            if (profile.incomingRequestPending && !isSelf) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.indigo.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.indigo.withValues(alpha: 0.4)),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '@${profile.username} wants to follow you.',
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                    FilledButton(
                                      onPressed: _followBusy ? null : _acceptIncoming,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.emerald,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                      ),
                                      child: const Text('Accept', style: TextStyle(fontSize: 12)),
                                    ),
                                    const SizedBox(width: 6),
                                    OutlinedButton(
                                      onPressed: _followBusy ? null : _declineIncoming,
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                      ),
                                      child: const Text('Decline', style: TextStyle(fontSize: 12)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _TabHeaderDelegate(
                        TabBar(
                          controller: _tabController,
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          indicatorColor: AppColors.indigoLight,
                          tabs: [
                            Tab(text: 'Shows (${profile.showsWatching + profile.showsCompleted})'),
                            Tab(text: 'Movies (${profile.moviesWatched})'),
                            Tab(text: 'Want to Watch (${profile.watchlistCount})'),
                            Tab(text: profile.canViewLibrary ? 'Lists (${_lists.length})' : 'Lists'),
                            Tab(text: 'Followers (${profile.followersCount})'),
                            Tab(text: 'Following (${profile.followingCount})'),
                          ],
                        ),
                      ),
                    ),
                  ],
                  body: TabBarView(
                    controller: _tabController,
                    children: [
                      profile.canViewLibrary
                          ? _buildShowsTab()
                          : _PrivateLockView(profile: profile),
                      profile.canViewLibrary
                          ? _buildMoviesTab()
                          : _PrivateLockView(profile: profile),
                      profile.canViewLibrary
                          ? _buildWatchlistTab()
                          : _PrivateLockView(profile: profile),
                      profile.canViewLibrary
                          ? _buildListsTab(isSelf)
                          : _PrivateLockView(profile: profile),
                      _buildUserListTab(
                        page: _followersPage,
                        loading: _followersLoading,
                        currentUser: app.user?.username,
                        canFollow: app.isLoggedIn,
                        allowRemoveFollower: isSelf,
                        onPageChanged: (p) {
                          setState(() => _followersPageNum = p);
                          _loadFollowers();
                        },
                      ),
                      _buildUserListTab(
                        page: _followingPage,
                        loading: _followingLoading,
                        currentUser: app.user?.username,
                        canFollow: app.isLoggedIn,
                        allowRemoveFollower: false,
                        onPageChanged: (p) {
                          setState(() => _followingPageNum = p);
                          _loadFollowing();
                        },
                      ),
                    ],
                  ),
                ),
      ),
    );
  }

  Widget _buildHeaderCard(AppState app, CommunityUserSummary profile, bool isSelf) {
    final name = profile.displayName.isNotEmpty ? profile.displayName : profile.username;
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.indigo.withValues(alpha: 0.25),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.indigoLight,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (profile.isPrivate) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.lock, size: 15, color: AppColors.amberLight),
                        ],
                      ],
                    ),
                    Text(
                      '@${profile.username}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (!isSelf)
                FollowButtonWidget(
                  isFollowing: profile.isFollowing,
                  followRequested: profile.followRequested,
                  followsYou: profile.followsYou,
                  busy: _followBusy,
                  onPressed: _toggleProfileFollow,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _MiniBadge(label: 'Followers', value: '${profile.followersCount}'),
              _MiniBadge(label: 'Following', value: '${profile.followingCount}'),
              _MiniBadge(label: 'Shows', value: '${profile.showsWatching + profile.showsCompleted}'),
              _MiniBadge(label: 'Movies', value: '${profile.moviesWatched}'),
              _MiniBadge(label: 'Episodes', value: '${profile.episodesWatched}'),
            ],
          ),
          if (isSelf) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.isPrivate ? 'Private Account' : 'Public Account',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        profile.isPrivate
                            ? 'Followers must be approved before viewing your library.'
                            : 'Anyone can view your watched library and follow you.',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: profile.isPrivate,
                  onChanged: _privacyBusy ? null : (_) => _togglePrivacy(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TmdbSettingsScreen()),
              ),
              icon: const Icon(Icons.vpn_key_outlined, size: 16),
              label: Text(
                app.user?.hasCustomTmdbApiKey == true
                    ? 'TMDB API Key (Custom Active)'
                    : 'Manage TMDB API Key',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ] else if (profile.followsYou && app.isLoggedIn) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHighlight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Follows you',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => _removeSelfFollower(profile.username),
                  child: const Text(
                    'Remove Follower',
                    style: TextStyle(fontSize: 12, color: AppColors.roseLight),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShowsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _showsSearchCtrl,
          decoration: const InputDecoration(
            hintText: 'Filter shows...',
            prefixIcon: Icon(Icons.search, size: 18),
          ),
          onSubmitted: (v) {
            setState(() {
              _showsQuery = v;
              _showsPageNum = 1;
            });
            _loadShows();
          },
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final s in const [
                ('all', 'All'),
                ('watching', 'Watching'),
                ('completed', 'Completed'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s.$2),
                    selected: _showsStatus == s.$1,
                    onSelected: (_) {
                      setState(() {
                        _showsStatus = s.$1;
                        _showsPageNum = 1;
                      });
                      _loadShows();
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_showsLoading)
          const ShimmerMediaCardList(itemCount: 3)
        else if (_showsPage.items.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No shows in this view.', style: TextStyle(color: AppColors.textSecondary)),
            ),
          )
        else ...[
          for (final s in _showsPage.items)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              leading: PosterImage(path: s.show.posterPath, width: 46, height: 68, size: 'w154'),
              title: Text(s.show.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${s.episodesWatched}/${s.airedEpisodes} eps (${s.progressPercent.toStringAsFixed(0)}%) · ${s.status}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              trailing: s.rating != null
                  ? Text('${s.rating}/10', style: const TextStyle(color: AppColors.amberLight))
                  : null,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ShowDetailScreen(showId: s.show.id)),
              ),
            ),
          PaginationBar(
            page: _showsPage.page,
            pages: _showsPage.pages,
            total: _showsPage.total,
            onPageChanged: (p) {
              setState(() => _showsPageNum = p);
              _loadShows();
            },
          ),
        ],
      ],
    );
  }

  Widget _buildMoviesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _moviesSearchCtrl,
          decoration: const InputDecoration(
            hintText: 'Filter movies...',
            prefixIcon: Icon(Icons.search, size: 18),
          ),
          onSubmitted: (v) {
            setState(() {
              _moviesQuery = v;
              _moviesPageNum = 1;
            });
            _loadMovies();
          },
        ),
        const SizedBox(height: 12),
        if (_moviesLoading)
          const ShimmerMediaCardList(itemCount: 3)
        else if (_moviesPage.items.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No movies watched yet.', style: TextStyle(color: AppColors.textSecondary)),
            ),
          )
        else ...[
          for (final m in _moviesPage.items)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              leading: PosterImage(path: m.movie.posterPath, width: 46, height: 68, size: 'w154'),
              title: Text(m.movie.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${m.movie.year ?? ''} · ${m.plays} ${m.plays == 1 ? 'play' : 'plays'}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              trailing: m.rating != null
                  ? Text('${m.rating}/10', style: const TextStyle(color: AppColors.amberLight))
                  : null,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => MovieDetailScreen(movieId: m.movie.id)),
              ),
            ),
          PaginationBar(
            page: _moviesPage.page,
            pages: _moviesPage.pages,
            total: _moviesPage.total,
            onPageChanged: (p) {
              setState(() => _moviesPageNum = p);
              _loadMovies();
            },
          ),
        ],
      ],
    );
  }

  Widget _buildWatchlistTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            for (final t in const [('all', 'All'), ('show', 'Shows'), ('movie', 'Movies')])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(t.$2),
                  selected: _wlType == t.$1,
                  onSelected: (_) {
                    setState(() {
                      _wlType = t.$1;
                      _wlPageNum = 1;
                    });
                    _loadWatchlist();
                  },
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_wlLoading)
          const ShimmerMediaCardList(itemCount: 3)
        else if (_wlPage.items.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Watchlist is empty.', style: TextStyle(color: AppColors.textSecondary)),
            ),
          )
        else ...[
          for (final wl in _wlPage.items)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              leading: PosterImage(
                path: wl.movie?.posterPath ?? wl.show?.posterPath ?? '',
                width: 46,
                height: 68,
                size: 'w154',
              ),
              title: Text(
                wl.movie?.title ?? wl.show?.name ?? 'Untitled',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                wl.itemType == 'movie' ? 'Movie' : 'TV Show',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              onTap: () {
                if (wl.movie != null) {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => MovieDetailScreen(movieId: wl.movie!.id)),
                  );
                } else if (wl.show != null) {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ShowDetailScreen(showId: wl.show!.id)),
                  );
                }
              },
            ),
          PaginationBar(
            page: _wlPage.page,
            pages: _wlPage.pages,
            total: _wlPage.total,
            onPageChanged: (p) {
              setState(() => _wlPageNum = p);
              _loadWatchlist();
            },
          ),
        ],
      ],
    );
  }

  Widget _buildListsTab(bool isSelf) {
    if (_listsLoading) return const ShimmerListSkeleton(itemCount: 4, scrollable: true);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (isSelf) ...[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ListsScreen()),
                );
                if (mounted) _loadUserLists();
              },
              icon: const Icon(Icons.playlist_add, size: 16),
              label: const Text('Manage My Lists', style: TextStyle(fontSize: 12)),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_lists.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Center(
              child: Text(
                isSelf
                    ? 'You have not created any custom lists yet.'
                    : '@${widget.username} has not shared any public lists yet.',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          for (final list in _lists)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ListDetailScreen(listId: list.id)),
                ),
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 16,
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (list.previewPosters.isNotEmpty) ...[
                      SizedBox(
                        height: 68,
                        child: Row(
                          children: [
                            for (var i = 0; i < 4; i++) ...[
                              Expanded(
                                child: i < list.previewPosters.length
                                    ? PosterImage(
                                        path: list.previewPosters[i],
                                        width: double.infinity,
                                        height: 68,
                                        radius: 8,
                                      )
                                    : Container(
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceMuted,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                              ),
                              if (i < 3) const SizedBox(width: 6),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            list.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                        Icon(
                          list.isPublic ? Icons.public : Icons.lock_outline,
                          size: 14,
                          color: list.isPublic ? AppColors.emeraldLight : AppColors.amberLight,
                        ),
                      ],
                    ),
                    if (list.description != null && list.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        list.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      '${list.itemsCount} ${list.itemsCount == 1 ? 'title' : 'titles'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.indigoLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildUserListTab({
    required PaginatedResponse<CommunityUserSummary> page,
    required bool loading,
    required String? currentUser,
    required bool canFollow,
    required bool allowRemoveFollower,
    required ValueChanged<int> onPageChanged,
  }) {
    if (loading) return const ShimmerListSkeleton(itemCount: 4, scrollable: true);
    if (page.items.isEmpty) {
      return const Center(
        child: Text('No users in this list.', style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final u in page.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: UserFollowCard(
              profile: u,
              isSelf: currentUser == u.username,
              canFollow: canFollow,
              busy: _busyUsers.has(u.username),
              onOpenProfile: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PublicProfileScreen(username: u.username)),
              ),
              onToggleFollow: () => _toggleFollowInList(u),
              onRemoveFollower:
                  allowRemoveFollower ? () => _removeSelfFollower(u.username) : null,
            ),
          ),
        PaginationBar(
          page: page.page,
          pages: page.pages,
          total: page.total,
          onPageChanged: onPageChanged,
        ),
      ],
    );
  }
}

class _PrivateLockView extends StatelessWidget {
  final CommunityUserSummary profile;

  const _PrivateLockView({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 42, color: AppColors.amberLight),
            const SizedBox(height: 10),
            Text(
              profile.followRequested
                  ? 'Follow request pending. Once @${profile.username} approves, you can view their library.'
                  : 'This profile is private. Follow @${profile.username} to request access.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String label;
  final String value;

  const _MiniBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabHeaderDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppColors.background,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) => false;
}
