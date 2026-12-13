import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/poster_image.dart';
import 'auth_screens.dart';
import 'movie_detail_screen.dart';
import 'show_detail_screen.dart';

class WatchlistScreen extends StatefulWidget {
  final bool isActive;
  final ScrollController? scrollController;

  const WatchlistScreen({super.key, this.isActive = true, this.scrollController});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  PaginatedResponse<WatchlistItem> _data = PaginatedResponse.empty(limit: 12);
  String _typeFilter = 'all'; // all | movie | show
  int _page = 1;
  bool _loading = true;
  String? _error;
  final BusyTracker<int> _busyItems = BusyTracker<int>();
  int? _loadedUserId;
  String? _loadedBaseUrl;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeScheduleLoad();
  }

  @override
  void didUpdateWidget(covariant WatchlistScreen oldWidget) {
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
    if (userId == null) {
      _initialized = false;
      _loadedUserId = null;
      _loadedBaseUrl = baseUrl;
      return;
    }
    if (!_initialized || userId != _loadedUserId || baseUrl != _loadedBaseUrl) {
      _initialized = true;
      _loadedUserId = userId;
      _loadedBaseUrl = baseUrl;
      Future.microtask(() {
        if (mounted) _load();
      });
    }
  }

  Future<void> _load() async {
    final app = AppStateScope.of(context);
    if (app.user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await app.api.getWatchlist(
        page: _page,
        limit: 12,
        itemType: _typeFilter == 'all' ? null : _typeFilter,
      );
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.readable(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _remove(int id) async {
    final app = AppStateScope.of(context);
    setState(() => _busyItems.add(id));
    try {
      await app.api.removeFromWatchlist(id);
      await _load();
    } finally {
      if (mounted) setState(() => _busyItems.remove(id));
    }
  }

  Future<void> _markMovieWatched(WatchlistItem item) async {
    if (item.movie == null) return;
    final app = AppStateScope.of(context);
    setState(() => _busyItems.add(item.id));
    try {
      await app.api.watchMovie(item.movie!.id);
      await _load();
    } finally {
      if (mounted) setState(() => _busyItems.remove(item.id));
    }
  }

  Future<void> _markShowWatched(WatchlistItem item) async {
    if (item.show == null) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Mark all episodes as watched?',
      description:
          'This will log all aired episodes of "${item.show!.name}" as watched and remove it from your watchlist.',
      confirmLabel: 'Mark All Watched',
    );
    if (!ok || !mounted) return;
    final app = AppStateScope.of(context);
    setState(() => _busyItems.add(item.id));
    try {
      await app.api.watchShow(item.show!.id);
      await _load();
    } finally {
      if (mounted) setState(() => _busyItems.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    if (app.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (app.user == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bookmark_outline, size: 48, color: AppColors.cyanLight),
              const SizedBox(height: 12),
              const Text(
                'Sign in to see your Watchlist',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                style: FilledButton.styleFrom(backgroundColor: AppColors.indigo),
                child: const Text('Sign In'),
              ),
            ],
          ),
        ),
      );
    }

    final pad = MediaQuery.paddingOf(context);
    return RefreshIndicator.adaptive(
      edgeOffset: pad.top,
      onRefresh: _load,
      child: ListView(
        controller: widget.scrollController,
        padding: EdgeInsets.fromLTRB(16, pad.top + 12, 16, pad.bottom + 24),
        children: [
          Text(
            'Watchlist (${_data.total})',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Movies & shows queued to watch next.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            children: [
              for (final t in ['all', 'movie', 'show'])
                ChoiceChip(
                  label: Text(
                    t == 'all'
                        ? 'All'
                        : t == 'movie'
                            ? 'Movies'
                            : 'TV Shows',
                  ),
                  selected: _typeFilter == t,
                  onSelected: (_) {
                    setState(() {
                      _typeFilter = t;
                      _page = 1;
                    });
                    _load();
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(_error!, style: const TextStyle(color: AppColors.roseLight)),
                    const SizedBox(height: 8),
                    OutlinedButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              ),
            )
          else if (_data.items.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(
                child: Text(
                  'Your watchlist is empty.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else ...[
            for (final item in _data.items) ...[
              _buildItemCard(item),
              const SizedBox(height: 10),
            ],
            PaginationBar(
              page: _data.page,
              pages: _data.pages,
              total: _data.total,
              onPageChanged: (p) {
                setState(() => _page = p);
                _load();
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemCard(WatchlistItem item) {
    final title = item.movie?.title ?? item.show?.name ?? 'Item #${item.id}';
    final poster = item.movie?.posterPath ?? item.show?.posterPath;
    final busy = _busyItems.has(item.id);

    void openDetail() {
      if (item.movie != null) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => MovieDetailScreen(movieId: item.movie!.id)),
        );
      } else if (item.show != null) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ShowDetailScreen(showId: item.show!.id)),
        );
      }
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: openDetail,
            child: PosterImage(path: poster, width: 64, height: 96, size: 'w185'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      item.itemType.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.cyanLight,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: busy ? null : () => _remove(item.id),
                      icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.roseLight),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Remove',
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: openDetail,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
                Text('Rank #${item.rank}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                const SizedBox(height: 8),
                if (item.movie != null)
                  FilledButton.icon(
                    onPressed: busy ? null : () => _markMovieWatched(item),
                    icon: const Icon(Icons.check, size: 14),
                    label: Text(busy ? 'Saving...' : 'Mark Watched', style: const TextStyle(fontSize: 11)),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  )
                else if (item.show != null)
                  FilledButton.icon(
                    onPressed: busy ? null : () => _markShowWatched(item),
                    icon: const Icon(Icons.done_all, size: 14),
                    label: Text(busy ? 'Saving...' : 'Mark All', style: const TextStyle(fontSize: 11)),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
