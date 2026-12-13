import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/poster_image.dart';
import '../widgets/shimmer.dart';
import 'auth_screens.dart';
import 'movie_detail_screen.dart';
import 'show_detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalendarResponse? _calendar;
  bool _loading = true;
  String? _error;

  late DateTime _startDate;
  int _days = 14;
  String _typeFilter = 'all'; // all | episodes | movies
  final BusyTracker<int> _watchingEpIds = BusyTracker<int>();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      Future.microtask(_loadCalendar);
    }
  }

  static String _isoDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String _formatDayHeading(String isoDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayIso = _isoDate(today);
    final tomorrowIso = _isoDate(today.add(const Duration(days: 1)));
    final yesterdayIso = _isoDate(today.subtract(const Duration(days: 1)));
    if (isoDate == todayIso) return 'Today';
    if (isoDate == tomorrowIso) return 'Tomorrow';
    if (isoDate == yesterdayIso) return 'Yesterday';
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    return DateFormat('EEE, MMM d, y').format(parsed);
  }

  Future<void> _loadCalendar() async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      if (mounted) {
        setState(() {
          _calendar = null;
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
      final res = await app.api.getCalendar(
        startDate: _isoDate(_startDate),
        days: _days,
      );
      if (mounted) {
        setState(() {
          _calendar = res;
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

  Future<void> _markEpisodeWatched(int episodeId) async {
    if (_watchingEpIds.has(episodeId)) return;
    setState(() => _watchingEpIds.add(episodeId));
    try {
      await AppStateScope.of(context).api.watchEpisode(episodeId);
      await _loadCalendar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ApiException.readable(e)),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _watchingEpIds.remove(episodeId));
    }
  }

  Future<void> _copyFeedUrl(String fullUrl) async {
    await Clipboard.setData(ClipboardData(text: fullUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied .ics calendar feed URL'),
        backgroundColor: AppColors.emerald,
      ),
    );
  }

  Future<void> _openFeedUrl(String fullUrl) async {
    final uri = Uri.tryParse(fullUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final pad = MediaQuery.paddingOf(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayIso = _isoDate(today);

    final cal = _calendar;
    final fullFeedUrl = (cal != null && cal.feedPath.isNotEmpty)
        ? '${app.apiBaseUrl}${cal.feedPath}'
        : null;

    final visibleDays = <CalendarDayGroup>[];
    if (cal != null) {
      for (final day in cal.dates) {
        final eps = _typeFilter == 'movies' ? const <CalendarEpisodeItem>[] : day.episodes;
        final movs = _typeFilter == 'episodes' ? const <CalendarMovieItem>[] : day.movies;
        if (eps.isNotEmpty || movs.isNotEmpty) {
          visibleDays.add(CalendarDayGroup(date: day.date, episodes: eps, movies: movs));
        }
      }
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const LiquidGlassAppBar(title: Text('Airing Calendar')),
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
                        const Icon(CupertinoIcons.calendar, size: 42, color: AppColors.cyanLight),
                        const SizedBox(height: 12),
                        const Text(
                          'Sign in to view your personal airing calendar.',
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
                onRefresh: _loadCalendar,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    pad.top + kToolbarHeight + 12,
                    16,
                    pad.bottom + 24,
                  ),
                  children: [
                    // Navigation + window selector
                    GlassCard(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  setState(() => _startDate = _startDate.subtract(const Duration(days: 7)));
                                  _loadCalendar();
                                },
                                icon: const Icon(CupertinoIcons.chevron_left, size: 14),
                                label: const Text('Prev', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                ),
                              ),
                              FilledButton(
                                onPressed: () {
                                  setState(() {
                                    _startDate = today;
                                    _days = 14;
                                  });
                                  _loadCalendar();
                                },
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  minimumSize: Size.zero,
                                ),
                                child: const Text('Today', style: TextStyle(fontSize: 12)),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  setState(() => _startDate = _startDate.add(const Duration(days: 7)));
                                  _loadCalendar();
                                },
                                icon: const Icon(CupertinoIcons.chevron_right, size: 14),
                                label: const Text('Next', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final d in const [7, 14, 30])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text('$d days', style: const TextStyle(fontSize: 11)),
                                      visualDensity: VisualDensity.compact,
                                      selected: _days == d && _startDate != today.subtract(const Duration(days: 3)),
                                      onSelected: (_) {
                                        setState(() => _days = d);
                                        _loadCalendar();
                                      },
                                    ),
                                  ),
                                ChoiceChip(
                                  label: const Text('Recent + Upcoming', style: TextStyle(fontSize: 11)),
                                  visualDensity: VisualDensity.compact,
                                  selected: _days == 17 && _startDate == today.subtract(const Duration(days: 3)),
                                  onSelected: (_) {
                                    setState(() {
                                      _startDate = today.subtract(const Duration(days: 3));
                                      _days = 17;
                                    });
                                    _loadCalendar();
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final tab in [
                                  ('all', 'All (${(cal?.totalEpisodes ?? 0) + (cal?.totalMovies ?? 0)})'),
                                  ('episodes', 'Episodes (${cal?.totalEpisodes ?? 0})'),
                                  ('movies', 'Movies (${cal?.totalMovies ?? 0})'),
                                ])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(tab.$2, style: const TextStyle(fontSize: 11)),
                                      visualDensity: VisualDensity.compact,
                                      selected: _typeFilter == tab.$1,
                                      onSelected: (_) => setState(() => _typeFilter = tab.$1),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (fullFeedUrl != null) ...[
                      const SizedBox(height: 12),
                      GlassCard(
                        borderRadius: 16,
                        padding: const EdgeInsets.all(12),
                        accentBorder: AppColors.indigo.withValues(alpha: 0.35),
                        child: Row(
                          children: [
                            const Icon(CupertinoIcons.calendar_badge_plus,
                                size: 22, color: AppColors.indigoLight),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Apple / Google Calendar Sync (.ics)',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    fullFeedUrl,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Copy Feed URL',
                              onPressed: () => _copyFeedUrl(fullFeedUrl),
                              icon: const Icon(Icons.copy, size: 18),
                            ),
                            IconButton(
                              tooltip: 'Open / Subscribe',
                              onPressed: () => _openFeedUrl(fullFeedUrl),
                              icon: const Icon(Icons.open_in_new, size: 18, color: AppColors.indigoLight),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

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
                              child: Text(_error!, style: const TextStyle(color: AppColors.roseLight)),
                            ),
                            TextButton(onPressed: _loadCalendar, child: const Text('Retry')),
                          ],
                        ),
                      )
                    else if (visibleDays.isEmpty)
                      GlassCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(CupertinoIcons.calendar, size: 36, color: AppColors.textMuted),
                            const SizedBox(height: 8),
                            Text(
                              'No airing episodes or watchlisted movie releases between ${cal?.startDate ?? _isoDate(_startDate)} and ${cal?.endDate ?? ''}.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final day in visibleDays) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    _formatDayHeading(day.date),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: day.date == todayIso
                                          ? AppColors.emeraldLight
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    day.date,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                              Text(
                                '${day.episodes.length + day.movies.length} item${day.episodes.length + day.movies.length == 1 ? '' : 's'}',
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        for (final epItem in day.episodes)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassCard(
                              borderRadius: 16,
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => Navigator.of(context)
                                        .push(
                                          MaterialPageRoute(
                                            builder: (_) => ShowDetailScreen(showId: epItem.show.id),
                                          ),
                                        )
                                        .then((_) => _loadCalendar()),
                                    child: PosterImage(
                                      path: epItem.show.posterPath,
                                      width: 54,
                                      height: 80,
                                      size: 'w185',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => Navigator.of(context)
                                          .push(
                                            MaterialPageRoute(
                                              builder: (_) => ShowDetailScreen(showId: epItem.show.id),
                                            ),
                                          )
                                          .then((_) => _loadCalendar()),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                'S${epItem.episode.seasonNumber}E${epItem.episode.episodeNumber}',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.indigoLight,
                                                ),
                                              ),
                                              if (epItem.watched) ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                      horizontal: 6, vertical: 1),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.emerald.withValues(alpha: 0.2),
                                                    borderRadius: BorderRadius.circular(5),
                                                  ),
                                                  child: const Text(
                                                    'Watched',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.emeraldLight,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            epItem.show.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            epItem.episode.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (!epItem.watched && epItem.airDate.compareTo(todayIso) <= 0)
                                    FilledButton.icon(
                                      onPressed: _watchingEpIds.has(epItem.episode.id)
                                          ? null
                                          : () => _markEpisodeWatched(epItem.episode.id),
                                      icon: const Icon(Icons.check, size: 15),
                                      label: Text(
                                        _watchingEpIds.has(epItem.episode.id) ? '...' : 'Watch',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.emerald,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        minimumSize: Size.zero,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        for (final movItem in day.movies)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassCard(
                              borderRadius: 16,
                              padding: const EdgeInsets.all(10),
                              accentBorder: AppColors.cyan.withValues(alpha: 0.35),
                              child: GestureDetector(
                                onTap: () => Navigator.of(context)
                                    .push(
                                      MaterialPageRoute(
                                        builder: (_) => MovieDetailScreen(movieId: movItem.movie.id),
                                      ),
                                    )
                                    .then((_) => _loadCalendar()),
                                child: Row(
                                  children: [
                                    PosterImage(
                                      path: movItem.movie.posterPath,
                                      width: 54,
                                      height: 80,
                                      size: 'w185',
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'MOVIE RELEASE',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.cyanLight,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            movItem.movie.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const Text(
                                            'From your watchlist',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                  ],
                ),
              ),
      ),
    );
  }
}
