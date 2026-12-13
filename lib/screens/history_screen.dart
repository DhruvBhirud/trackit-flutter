import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/poster_image.dart';
import '../widgets/shimmer.dart';
import 'auth_screens.dart';
import 'movie_detail_screen.dart';
import 'show_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  PaginatedResponse<WatchHistoryItem> _pageData = PaginatedResponse.empty(limit: 24);
  bool _loading = true;
  String? _error;
  String _typeFilter = 'all'; // all | movie | episode
  String _search = '';
  int _page = 1;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      Future.microtask(_loadHistory);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      if (mounted) {
        setState(() {
          _pageData = PaginatedResponse.empty(limit: 24);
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
      final res = await app.api.getHistory(
        page: _page,
        limit: 24,
        itemType: _typeFilter == 'all' ? null : _typeFilter,
        q: _search.trim().isEmpty ? null : _search.trim(),
      );
      if (mounted) {
        setState(() {
          _pageData = res;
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

  String _formatTimestamp(String iso) {
    final parsed = DateTime.tryParse(iso)?.toLocal();
    if (parsed == null) return iso;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final entryDay = DateTime(parsed.year, parsed.month, parsed.day);
    final timeStr = DateFormat('h:mm a').format(parsed);
    if (entryDay == today) return 'Today · $timeStr';
    if (entryDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday · $timeStr';
    }
    return '${DateFormat('EEE, MMM d, y').format(parsed)} · $timeStr';
  }

  String _itemTitle(WatchHistoryItem item) {
    if (item.movie != null) return item.movie!.title;
    if (item.show != null && item.episode != null) {
      return '${item.show!.name} · S${item.episode!.seasonNumber}E${item.episode!.episodeNumber}';
    }
    return item.episode?.name ?? 'Watch Entry';
  }

  Future<void> _pickAndSaveDate(WatchHistoryItem item) async {
    final initial = DateTime.tryParse(item.watchedAt)?.toLocal() ?? DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime?.hour ?? initial.hour,
      pickedTime?.minute ?? initial.minute,
    );
    if (!mounted) return;

    try {
      await AppStateScope.of(context).api.updateHistoryEntry(item.id, combined);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Updated watch date'),
          backgroundColor: AppColors.emerald,
        ),
      );
      await _loadHistory();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.readable(e)), backgroundColor: AppColors.rose),
        );
      }
    }
  }

  Future<void> _confirmDeletePlay(WatchHistoryItem item) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Remove this play?',
      description: 'Remove "${_itemTitle(item)}" (${_formatTimestamp(item.watchedAt)}) from your history?',
      confirmLabel: 'Remove Play',
      danger: true,
    );
    if (!ok || !mounted) return;

    try {
      await AppStateScope.of(context).api.deleteHistoryEntry(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Removed play from history'),
          backgroundColor: AppColors.emerald,
        ),
      );
      await _loadHistory();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.readable(e)), backgroundColor: AppColors.rose),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final pad = MediaQuery.paddingOf(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(app.isLoggedIn ? 'Watch History (${_pageData.total})' : 'Watch History'),
      ),
      body: LiquidGlassBackground(
        child: !app.isLoggedIn
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: GlassCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.clock, size: 42, color: AppColors.indigoLight),
                        const SizedBox(height: 12),
                        const Text(
                          'Sign in to browse and edit your chronological watch history.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                          ),
                          child: const Text('Sign In'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : RefreshIndicator.adaptive(
                edgeOffset: pad.top + kToolbarHeight,
                onRefresh: _loadHistory,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    pad.top + kToolbarHeight + 12,
                    16,
                    pad.bottom + 24,
                  ),
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Filter watch history...',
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
                                  _loadHistory();
                                },
                              )
                            : null,
                      ),
                      onSubmitted: (val) {
                        setState(() {
                          _search = val;
                          _page = 1;
                        });
                        _loadHistory();
                      },
                      onChanged: (val) {
                        if (val.isEmpty && _search.isNotEmpty) {
                          setState(() {
                            _search = '';
                            _page = 1;
                          });
                          _loadHistory();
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
                            ('movie', 'Movies'),
                            ('episode', 'Episodes'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(tab.$2),
                                selected: _typeFilter == tab.$1,
                                onSelected: (_) {
                                  setState(() {
                                    _typeFilter = tab.$1;
                                    _page = 1;
                                  });
                                  _loadHistory();
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_loading)
                      const ShimmerMediaCardList(itemCount: 4)
                    else if (_error != null)
                      GlassCard(
                        padding: const EdgeInsets.all(14),
                        accentBorder: AppColors.rose.withValues(alpha: 0.4),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: AppColors.roseLight),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(_error!,
                                  style: const TextStyle(color: AppColors.roseLight)),
                            ),
                            TextButton(onPressed: _loadHistory, child: const Text('Retry')),
                          ],
                        ),
                      )
                    else if (_pageData.items.isEmpty)
                      GlassCard(
                        padding: const EdgeInsets.all(24),
                        child: const Column(
                          children: [
                            Icon(CupertinoIcons.clock, size: 36, color: AppColors.textMuted),
                            SizedBox(height: 8),
                            Text(
                              'No watch plays found yet.',
                              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      for (final item in _pageData.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _HistoryCard(
                            item: item,
                            subtitleDate: _formatTimestamp(item.watchedAt),
                            onOpen: () {
                              if (item.movie != null) {
                                Navigator.of(context)
                                    .push(
                                      MaterialPageRoute(
                                        builder: (_) => MovieDetailScreen(movieId: item.movie!.id),
                                      ),
                                    )
                                    .then((_) => _loadHistory());
                              } else if (item.show != null) {
                                Navigator.of(context)
                                    .push(
                                      MaterialPageRoute(
                                        builder: (_) => ShowDetailScreen(showId: item.show!.id),
                                      ),
                                    )
                                    .then((_) => _loadHistory());
                              }
                            },
                            onEditDate: () => _pickAndSaveDate(item),
                            onDelete: () => _confirmDeletePlay(item),
                          ),
                        ),
                      PaginationBar(
                        page: _pageData.page,
                        pages: _pageData.pages,
                        total: _pageData.total,
                        onPageChanged: (nextPage) {
                          setState(() => _page = nextPage);
                          _loadHistory();
                        },
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final WatchHistoryItem item;
  final String subtitleDate;
  final VoidCallback onOpen;
  final VoidCallback onEditDate;
  final VoidCallback onDelete;

  const _HistoryCard({
    required this.item,
    required this.subtitleDate,
    required this.onOpen,
    required this.onEditDate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isMovie = item.itemType == 'movie' && item.movie != null;
    final posterPath = isMovie ? item.movie!.posterPath : (item.show?.posterPath ?? '');
    final title = isMovie ? item.movie!.title : (item.show?.name ?? 'Show');

    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          GestureDetector(
            onTap: onOpen,
            child: PosterImage(path: posterPath, width: 54, height: 80, size: 'w185'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: onOpen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        isMovie
                            ? 'MOVIE'
                            : item.episode != null
                                ? 'S${item.episode!.seasonNumber}E${item.episode!.episodeNumber}'
                                : 'EPISODE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isMovie ? AppColors.cyanLight : AppColors.indigoLight,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.action.toUpperCase(),
                          style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  if (!isMovie && item.episode != null)
                    Text(
                      item.episode!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  const SizedBox(height: 3),
                  Text(
                    subtitleDate,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Edit Watch Date',
            onPressed: onEditDate,
            icon: const Icon(Icons.edit_calendar_outlined, size: 19, color: AppColors.indigoLight),
          ),
          IconButton(
            tooltip: 'Remove Play',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.roseLight),
          ),
        ],
      ),
    );
  }
}
