import 'package:flutter/material.dart';

import '../config/app_config.dart';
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
import 'movie_detail_screen.dart';
import 'public_profile_screen.dart';
import 'settings_notifications_screen.dart';
import 'show_detail_screen.dart';

class CommunityScreen extends StatefulWidget {
  final int initialTabIndex;

  const CommunityScreen({super.key, this.initialTabIndex = 0});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  // Feed
  PaginatedResponse<CommunityFeedItem> _feedPage = PaginatedResponse.empty(limit: 20);
  bool _feedLoading = false;
  String? _feedError;
  int _feedPageNum = 1;

  // People directory
  PaginatedResponse<CommunityUserSummary> _peoplePage = PaginatedResponse.empty(limit: 18);
  bool _peopleLoading = false;
  String? _peopleError;
  int _peoplePageNum = 1;
  String _peopleFilter = 'all'; // all | following | followers | requests
  String _peopleSearch = '';

  // Notifications
  NotificationPage? _notificationsPage;
  bool _notificationsLoading = false;
  String? _notificationsError;
  int _notifPageNum = 1;
  bool _markingAllRead = false;

  final BusyTracker<String> _busyUsernames = BusyTracker<String>();
  bool _wasLoggedIn = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 2),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final loggedIn = AppStateScope.of(context).isLoggedIn;
    if (!_initialized || loggedIn != _wasLoggedIn) {
      _initialized = true;
      _wasLoggedIn = loggedIn;
      _loadAll();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([
      _loadFeed(),
      _loadPeople(),
      _loadNotifications(),
    ]);
  }

  Future<void> _loadFeed() async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      if (mounted) {
        setState(() {
          _feedPage = PaginatedResponse.empty(limit: 20);
          _feedLoading = false;
          _feedError = null;
        });
      }
      return;
    }
    setState(() {
      _feedLoading = true;
      _feedError = null;
    });
    try {
      final res = await app.api.getFeed(page: _feedPageNum, limit: 20);
      if (mounted) {
        setState(() {
          _feedPage = res;
          _feedLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _feedError = ApiException.readable(e);
          _feedLoading = false;
        });
      }
    }
  }

  Future<void> _loadPeople() async {
    final app = AppStateScope.of(context);
    setState(() {
      _peopleLoading = true;
      _peopleError = null;
    });
    try {
      if (_peopleFilter == 'requests') {
        if (!app.isLoggedIn) {
          setState(() {
            _peoplePage = PaginatedResponse.empty(limit: 18);
            _peopleLoading = false;
          });
          return;
        }
        final reqs = await app.api.getFollowRequests(page: _peoplePageNum, limit: 18);
        if (mounted) {
          setState(() {
            _peoplePage = reqs;
            _peopleLoading = false;
          });
        }
        return;
      }

      final res = await app.api.getCommunityUsers(
        filter: app.isLoggedIn ? _peopleFilter : 'all',
        q: _peopleSearch.trim().isEmpty ? null : _peopleSearch.trim(),
        page: _peoplePageNum,
        limit: 18,
      );
      if (mounted) {
        setState(() {
          _peoplePage = res;
          _peopleLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _peopleError = ApiException.readable(e);
          _peopleLoading = false;
        });
      }
    }
  }

  Future<void> _loadNotifications() async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      if (mounted) {
        setState(() {
          _notificationsPage = null;
          _notificationsLoading = false;
          _notificationsError = null;
        });
      }
      return;
    }
    setState(() {
      _notificationsLoading = true;
      _notificationsError = null;
    });
    try {
      final res = await app.api.getNotifications(page: _notifPageNum, limit: 20);
      app.applyUnreadCounts(res.unreadCount, res.pendingRequestsCount);
      if (mounted) {
        setState(() {
          _notificationsPage = res;
          _notificationsLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _notificationsError = ApiException.readable(e);
          _notificationsLoading = false;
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

  Future<void> _toggleFollow(CommunityUserSummary target) async {
    if (_busyUsernames.has(target.username)) return;
    if (!_requireLogin()) return;
    final api = AppStateScope.of(context).api;
    setState(() => _busyUsernames.add(target.username));
    try {
      final st = (target.isFollowing || target.followRequested)
          ? await api.unfollowUser(target.username)
          : await api.followUser(target.username);
      if (!mounted) return;
      _patchUserFollow(target.username, st);
      await _loadFeed();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _busyUsernames.remove(target.username));
    }
  }

  void _patchUserFollow(String username, FollowStatus st) {
    setState(() {
      final items = _peoplePage.items
          .map((u) => u.username == username ? u.copyWithFollow(st) : u)
          .toList();
      _peoplePage = PaginatedResponse<CommunityUserSummary>(
        items: items,
        total: _peoplePage.total,
        page: _peoplePage.page,
        limit: _peoplePage.limit,
        pages: _peoplePage.pages,
        hasNext: _peoplePage.hasNext,
        hasPrev: _peoplePage.hasPrev,
      );
      if (_notificationsPage != null) {
        final notifs = _notificationsPage!.items.map((n) {
          if (n.actor?.username != username) return n;
          return n.copyWith(actor: n.actor!.copyWithFollow(st));
        }).toList();
        _notificationsPage = NotificationPage(
          items: notifs,
          total: _notificationsPage!.total,
          page: _notificationsPage!.page,
          limit: _notificationsPage!.limit,
          pages: _notificationsPage!.pages,
          hasNext: _notificationsPage!.hasNext,
          hasPrev: _notificationsPage!.hasPrev,
          unreadCount: _notificationsPage!.unreadCount,
          pendingRequestsCount: _notificationsPage!.pendingRequestsCount,
        );
      }
    });
  }

  Future<void> _acceptRequest(String username) async {
    if (_busyUsernames.has(username)) return;
    setState(() => _busyUsernames.add(username));
    try {
      await AppStateScope.of(context).api.acceptFollowRequest(username);
      if (mounted) {
        _showSnack('Accepted follow request from @$username');
      }
      await Future.wait([_loadPeople(), _loadNotifications()]);
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _busyUsernames.remove(username));
    }
  }

  Future<void> _declineRequest(String username) async {
    if (_busyUsernames.has(username)) return;
    setState(() => _busyUsernames.add(username));
    try {
      await AppStateScope.of(context).api.declineFollowRequest(username);
      await Future.wait([_loadPeople(), _loadNotifications()]);
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _busyUsernames.remove(username));
    }
  }

  Future<void> _removeFollower(String username) async {
    if (_busyUsernames.has(username)) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Remove Follower?',
      description: 'Remove @$username from your followers list?',
      confirmLabel: 'Remove',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busyUsernames.add(username));
    try {
      await AppStateScope.of(context).api.removeFollower(username);
      await _loadPeople();
      _showSnack('Removed @$username');
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _busyUsernames.remove(username));
    }
  }

  Future<void> _markAllNotificationsRead() async {
    if (_markingAllRead) return;
    setState(() => _markingAllRead = true);
    try {
      await AppStateScope.of(context).api.markNotificationsRead();
      if (!mounted) return;
      final app = AppStateScope.of(context);
      app.applyUnreadCounts(0, app.pendingRequestsCount);
      await _loadNotifications();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _markingAllRead = false);
    }
  }

  Future<void> _syncReleaseAlerts() async {
    setState(() => _notificationsLoading = true);
    try {
      final res = await AppStateScope.of(context).api.syncReleaseNotifications();
      if (!mounted) return;
      AppStateScope.of(context).applyUnreadCounts(res.unreadCount, res.pendingRequestsCount);
      await _loadNotifications();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
      if (mounted) setState(() => _notificationsLoading = false);
    }
  }

  void _openProfile(String username) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => PublicProfileScreen(username: username)))
        .then((_) => _loadAll());
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final pendingReqCount = app.pendingRequestsCount;
    final unreadCount = app.unreadCount;

    return Scaffold(
      appBar: LiquidGlassAppBar(
        title: const Text('Community'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.indigoLight,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: [
            const Tab(text: 'Activity'),
            Tab(text: pendingReqCount > 0 ? 'People ($pendingReqCount)' : 'People'),
            Tab(text: (unreadCount + pendingReqCount) > 0 ? 'Alerts (${unreadCount + pendingReqCount})' : 'Alerts'),
          ],
        ),
      ),
      body: LiquidGlassBackground(
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildFeedTab(app),
            _buildPeopleTab(app),
            _buildNotificationsTab(app),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedTab(AppState app) {
    if (!app.isLoggedIn) {
      return _SignInPrompt(
        message: 'Sign in to see movies and episodes your friends are watching.',
        onSignIn: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        ),
      );
    }
    return RefreshIndicator.adaptive(
      onRefresh: _loadFeed,
      child: _feedLoading
          ? const ShimmerListSkeleton(itemCount: 4, scrollable: true)
          : _feedError != null
              ? _CenterError(message: _feedError!, onRetry: _loadFeed)
              : _feedPage.items.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 40),
                        const Icon(Icons.people_outline, size: 42, color: AppColors.textMuted),
                        const SizedBox(height: 10),
                        const Text(
                          'No activity yet. Follow people in the People tab to see what they watch.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: OutlinedButton(
                            onPressed: () => _tabController.animateTo(1),
                            child: const Text('Browse People'),
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (final item in _feedPage.items) ...[
                          _FeedCard(
                            item: item,
                            onOpenUser: () => _openProfile(item.user.username),
                            onOpenMedia: () {
                              if (item.movie != null) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => MovieDetailScreen(movieId: item.movie!.id),
                                  ),
                                );
                              } else if (item.show != null) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ShowDetailScreen(showId: item.show!.id),
                                  ),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 10),
                        ],
                        PaginationBar(
                          page: _feedPage.page,
                          pages: _feedPage.pages,
                          total: _feedPage.total,
                          onPageChanged: (p) {
                            setState(() => _feedPageNum = p);
                            _loadFeed();
                          },
                        ),
                      ],
                    ),
    );
  }

  Widget _buildPeopleTab(AppState app) {
    final currentUser = app.user?.username;
    return RefreshIndicator(
      onRefresh: _loadPeople,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_peopleFilter != 'requests')
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search users by username or display name...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _peopleSearch = '';
                              _peoplePageNum = 1;
                            });
                            _loadPeople();
                          },
                        )
                      : null,
                ),
                onSubmitted: (val) {
                  setState(() {
                    _peopleSearch = val;
                    _peoplePageNum = 1;
                  });
                  _loadPeople();
                },
                onChanged: (val) {
                  if (val.isEmpty && _peopleSearch.isNotEmpty) {
                    setState(() {
                      _peopleSearch = '';
                      _peoplePageNum = 1;
                    });
                    _loadPeople();
                  } else {
                    setState(() {});
                  }
                },
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in [
                  ('all', 'Discover'),
                  if (app.isLoggedIn) ...[
                    ('following', 'Following'),
                    ('followers', 'Followers'),
                    (
                      'requests',
                      app.pendingRequestsCount > 0
                          ? 'Requests (${app.pendingRequestsCount})'
                          : 'Requests'
                    ),
                  ],
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _peopleFilter == f.$1,
                      onSelected: (_) {
                        setState(() {
                          _peopleFilter = f.$1;
                          _peoplePageNum = 1;
                        });
                        _loadPeople();
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_peopleLoading)
            const ShimmerListSkeleton(itemCount: 4, padding: EdgeInsets.zero)
          else if (_peopleError != null)
            _CenterError(message: _peopleError!, onRetry: _loadPeople)
          else if (_peoplePage.items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No users found in this view.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else ...[
            for (final u in _peoplePage.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: UserFollowCard(
                  profile: u,
                  isSelf: currentUser == u.username,
                  canFollow: app.isLoggedIn,
                  busy: _busyUsernames.has(u.username),
                  onOpenProfile: () => _openProfile(u.username),
                  onToggleFollow: () => _toggleFollow(u),
                  onAcceptRequest:
                      u.incomingRequestPending ? () => _acceptRequest(u.username) : null,
                  onDeclineRequest:
                      u.incomingRequestPending ? () => _declineRequest(u.username) : null,
                  onRemoveFollower:
                      _peopleFilter == 'followers' ? () => _removeFollower(u.username) : null,
                ),
              ),
            PaginationBar(
              page: _peoplePage.page,
              pages: _peoplePage.pages,
              total: _peoplePage.total,
              onPageChanged: (p) {
                setState(() => _peoplePageNum = p);
                _loadPeople();
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotificationsTab(AppState app) {
    if (!app.isLoggedIn) {
      return _SignInPrompt(
        message: 'Sign in to view your follow notifications and requests.',
        onSignIn: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        ),
      );
    }

    return RefreshIndicator.adaptive(
      onRefresh: _loadNotifications,
      child: _notificationsLoading
          ? const ShimmerListSkeleton(itemCount: 4, scrollable: true)
          : _notificationsError != null
              ? _CenterError(message: _notificationsError!, onRetry: _loadNotifications)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${app.unreadCount} unread · ${app.pendingRequestsCount} requests',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ),
                        IconButton(
                          onPressed: _syncReleaseAlerts,
                          tooltip: 'Check Release Alerts',
                          icon: const Icon(Icons.refresh, size: 18),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NotificationSettingsScreen(),
                            ),
                          ),
                          tooltip: 'Notification Settings',
                          icon: const Icon(Icons.tune, size: 18),
                          visualDensity: VisualDensity.compact,
                        ),
                        if (app.unreadCount > 0)
                          TextButton(
                            onPressed: _markingAllRead ? null : _markAllNotificationsRead,
                            child: Text(_markingAllRead ? 'Marking...' : 'Mark all read'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if ((_notificationsPage?.items ?? const []).isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: Text(
                            'No notifications yet.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else ...[
                      for (final n in _notificationsPage!.items)
                        _NotificationCard(
                          notification: n,
                          busy: n.actor != null && _busyUsernames.has(n.actor!.username),
                          onOpenActor: n.actor != null ? () => _openProfile(n.actor!.username) : null,
                          onOpenMedia: (n.type == 'episode_aired' && n.show != null)
                              ? () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ShowDetailScreen(showId: n.show!.id),
                                    ),
                                  )
                              : (n.type == 'movie_released' && n.movie != null)
                                  ? () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => MovieDetailScreen(movieId: n.movie!.id),
                                        ),
                                      )
                                  : null,
                          onAccept: n.type == 'follow_request' && n.actor != null
                              ? () => _acceptRequest(n.actor!.username)
                              : null,
                          onDecline: n.type == 'follow_request' && n.actor != null
                              ? () => _declineRequest(n.actor!.username)
                              : null,
                          onToggleFollow: n.actor != null ? () => _toggleFollow(n.actor!) : null,
                        ),
                      PaginationBar(
                        page: _notificationsPage!.page,
                        pages: _notificationsPage!.pages,
                        total: _notificationsPage!.total,
                        onPageChanged: (p) {
                          setState(() => _notifPageNum = p);
                          _loadNotifications();
                        },
                      ),
                    ],
                  ],
                ),
    );
  }
}

class _FeedCard extends StatelessWidget {
  final CommunityFeedItem item;
  final VoidCallback onOpenUser;
  final VoidCallback onOpenMedia;

  const _FeedCard({
    required this.item,
    required this.onOpenUser,
    required this.onOpenMedia,
  });

  @override
  Widget build(BuildContext context) {
    final actorName =
        item.user.displayName.isNotEmpty ? item.user.displayName : item.user.username;
    final posterPath = item.movie?.posterPath ?? item.show?.posterPath ?? '';
    final String verb;
    final String title;
    if (item.activityType == 'watched_movie' && item.movie != null) {
      verb = 'watched movie';
      title = item.movie!.title;
    } else if (item.activityType == 'watched_episode' && item.show != null) {
      final ep = item.episode;
      verb = ep != null ? 'watched S${ep.seasonNumber}E${ep.episodeNumber} of' : 'watched episode of';
      title = item.show!.name;
    } else if (item.activityType == 'watchlist_add') {
      verb = 'added to watchlist';
      title = item.movie?.title ?? item.show?.name ?? 'title';
    } else {
      verb = item.activityType.replaceAll('_', ' ');
      title = item.movie?.title ?? item.show?.name ?? '';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onOpenMedia,
            child: PosterImage(path: posterPath, width: 52, height: 76, size: 'w154'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: onOpenUser,
                  child: Text(
                    '$actorName (@${item.user.username})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.indigoLight,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                GestureDetector(
                  onTap: onOpenMedia,
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                      children: [
                        TextSpan(text: '$verb ', style: const TextStyle(color: AppColors.textSecondary)),
                        TextSpan(text: title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                if (item.episode != null && item.episode!.name.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.episode!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  AppConfig.formatRelativeTime(item.timestamp),
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final CommunityNotification notification;
  final bool busy;
  final VoidCallback? onOpenActor;
  final VoidCallback? onOpenMedia;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onToggleFollow;

  const _NotificationCard({
    required this.notification,
    required this.busy,
    this.onOpenActor,
    this.onOpenMedia,
    this.onAccept,
    this.onDecline,
    this.onToggleFollow,
  });

  @override
  Widget build(BuildContext context) {
    final isEpisode = notification.type == 'episode_aired';
    final isMovie = notification.type == 'movie_released';
    if (isEpisode || isMovie) {
      final posterPath = isEpisode ? notification.show?.posterPath : notification.movie?.posterPath;
      final ep = notification.episode;
      final epCode = ep != null
          ? 'S${ep.seasonNumber.toString().padLeft(2, '0')}E${ep.episodeNumber.toString().padLeft(2, '0')}'
          : '';
      final headline = isEpisode
          ? '${notification.show?.name ?? 'Tracked Show'} $epCode'
          : (notification.movie?.title ?? 'Watchlisted Movie');
      final subline = isEpisode
          ? (ep != null && ep.name.isNotEmpty ? 'Aired: ${ep.name}' : 'New episode aired')
          : 'Released from your Watchlist';

      return GestureDetector(
        onTap: onOpenMedia,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: notification.isRead
                ? AppColors.surface
                : AppColors.indigo.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: notification.isRead
                  ? AppColors.border
                  : AppColors.indigo.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              PosterImage(
                path: posterPath,
                width: 44,
                height: 64,
                radius: 8,
                fallbackIcon: isEpisode ? Icons.tv_outlined : Icons.movie_outlined,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: (isEpisode ? AppColors.indigo : AppColors.cyan)
                                .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isEpisode ? 'NEW EPISODE' : 'MOVIE RELEASE',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: isEpisode ? AppColors.indigoLight : AppColors.cyanLight,
                            ),
                          ),
                        ),
                        if (notification.releaseDate != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            notification.releaseDate!,
                            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      headline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      subline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                AppConfig.formatRelativeTime(notification.createdAt),
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    final actor = notification.actor;
    final actorName =
        actor == null ? 'Someone' : (actor.displayName.isNotEmpty ? actor.displayName : '@${actor.username}');
    final String msg;
    switch (notification.type) {
      case 'new_follower':
      case 'followed_you':
        msg = '$actorName started following you.';
        break;
      case 'follow_request':
        msg = '$actorName requested to follow you.';
        break;
      case 'follow_request_accepted':
      case 'follow_accepted':
        msg = '$actorName accepted your follow request.';
        break;
      default:
        msg = '$actorName (${notification.type})';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: notification.isRead
            ? AppColors.surface
            : AppColors.indigo.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: notification.isRead
              ? AppColors.border
              : AppColors.indigo.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onOpenActor,
                  child: Text(
                    msg,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              Text(
                AppConfig.formatRelativeTime(notification.createdAt),
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
          if (actor != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (onAccept != null && actor.incomingRequestPending) ...[
                  FilledButton(
                    onPressed: busy ? null : onAccept,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Accept', style: TextStyle(fontSize: 12)),
                  ),
                  if (onDecline != null)
                    OutlinedButton(
                      onPressed: busy ? null : onDecline,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Decline', style: TextStyle(fontSize: 12)),
                    ),
                ] else if (onToggleFollow != null) ...[
                  FollowButtonWidget(
                    isFollowing: actor.isFollowing,
                    followRequested: actor.followRequested,
                    followsYou: actor.followsYou,
                    busy: busy,
                    compact: true,
                    onPressed: onToggleFollow!,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SignInPrompt extends StatelessWidget {
  final String message;
  final VoidCallback onSignIn;

  const _SignInPrompt({required this.message, required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 42, color: AppColors.textMuted),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            FilledButton(onPressed: onSignIn, child: const Text('Sign In')),
          ],
        ),
      ),
    );
  }
}

class _CenterError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _CenterError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, style: const TextStyle(color: AppColors.roseLight)),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
