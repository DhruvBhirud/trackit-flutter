import 'package:flutter/material.dart';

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

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  UserStats? _stats;
  YearlyStats? _yearly;
  int _selectedYear = DateTime.now().year;
  bool _yearScope = true; // true = selected year, false = lifetime last 12m
  bool _loading = true;
  bool _yearLoading = false;
  bool _loadedOnce = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppStateScope.of(context);
    if (app.user != null && !_loadedOnce) {
      _loadedOnce = true;
      Future.microtask(() {
        if (mounted) _load();
      });
    } else if (app.user == null) {
      _loading = false;
    }
  }

  Future<void> _load() async {
    final app = AppStateScope.of(context);
    if (app.user == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        app.api.getStats(),
        app.api.getYearlyStats(_selectedYear),
      ]);
      if (mounted) {
        setState(() {
          _stats = results[0] as UserStats;
          _yearly = results[1] as YearlyStats;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.readable(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectYear(int year) async {
    if (year == _selectedYear) return;
    setState(() {
      _selectedYear = year;
      _yearLoading = true;
    });
    try {
      final res = await AppStateScope.of(context).api.getYearlyStats(year);
      if (mounted) setState(() => _yearly = res);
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
      if (mounted) setState(() => _yearLoading = false);
    }
  }

  String _formatHours(int minutes) {
    final hrs = minutes / 60.0;
    if (hrs >= 10) return '${hrs.round()}h';
    return '${hrs.toStringAsFixed(1)}h';
  }

  String _formatDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final stats = _stats;
    final yearly = _yearly;
    final hours = (stats?.totalWatchMinutes ?? 0) ~/ 60;
    final mins = (stats?.totalWatchMinutes ?? 0) % 60;
    final pad = MediaQuery.paddingOf(context);

    final availableYears = (yearly?.availableYears.isNotEmpty == true)
        ? yearly!.availableYears
        : ((stats?.availableYears.isNotEmpty == true)
            ? stats!.availableYears
            : [_selectedYear]);

    final monthlyData = _yearScope && yearly != null
        ? yearly.monthlyWatchTime
        : (stats?.monthlyWatchTime ?? const <MonthlyWatchStat>[]);
    final genreData = _yearScope && yearly != null
        ? yearly.topGenres
        : (stats?.topGenres ?? const <NamedStatBucket>[]);
    final decadeData = _yearScope && yearly != null
        ? yearly.releaseDecades
        : (stats?.releaseDecades ?? const <NamedStatBucket>[]);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const LiquidGlassAppBar(title: Text('Watch Stats')),
      body: LiquidGlassBackground(
        child: app.user == null
            ? Center(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  child: const Text('Sign in to view your stats'),
                ),
              )
            : _loading
                ? const ShimmerListSkeleton(itemCount: 4, scrollable: true)
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, style: const TextStyle(color: AppColors.roseLight)),
                              const SizedBox(height: 10),
                              OutlinedButton(onPressed: _load, child: const Text('Retry')),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator.adaptive(
                        edgeOffset: pad.top + kToolbarHeight,
                        onRefresh: _load,
                        child: ListView(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            pad.top + kToolbarHeight + 12,
                            16,
                            pad.bottom + 24,
                          ),
                          children: [
                            const Text(
                              'Lifetime Statistics',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 12),
                            GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.4,
                              children: [
                                _statTile('Total Watch Time', '${hours}h ${mins}m',
                                    Icons.schedule, AppColors.indigoLight),
                                _statTile('Episodes Watched', '${stats?.episodesWatched ?? 0}',
                                    Icons.tv, AppColors.cyanLight),
                                _statTile('Movies Watched', '${stats?.moviesWatched ?? 0}',
                                    Icons.movie_outlined, AppColors.emeraldLight),
                                _statTile('Shows Completed', '${stats?.showsCompleted ?? 0}',
                                    Icons.check_circle_outline, AppColors.amberLight),
                                _statTile('Shows Watching', '${stats?.showsWatching ?? 0}',
                                    Icons.play_arrow, AppColors.indigoLight),
                                _statTile(
                                    'Ratings · Watchlist',
                                    '${stats?.ratingsCount ?? 0} · ${stats?.watchlistCount ?? 0}',
                                    Icons.star_outline,
                                    AppColors.amberLight),
                              ],
                            ),

                            const SizedBox(height: 20),
                            _buildYearInReviewCard(availableYears, yearly),

                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Visual Breakdown',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                ),
                                SegmentedButton<bool>(
                                  segments: [
                                    ButtonSegment(
                                      value: true,
                                      label: Text('$_selectedYear', style: const TextStyle(fontSize: 11)),
                                    ),
                                    const ButtonSegment(
                                      value: false,
                                      label: Text('12m', style: TextStyle(fontSize: 11)),
                                    ),
                                  ],
                                  selected: {_yearScope},
                                  onSelectionChanged: (sel) {
                                    setState(() => _yearScope = sel.first);
                                  },
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),
                            _buildMonthlyChart(monthlyData),

                            const SizedBox(height: 14),
                            _buildBucketCard(
                              title: 'Top Genres',
                              subtitle: 'Most watched genres by plays & hours',
                              buckets: genreData,
                              barColor: AppColors.indigoLight,
                            ),

                            const SizedBox(height: 14),
                            _buildBucketCard(
                              title: 'Release Decades',
                              subtitle: 'Distribution by release decade',
                              buckets: decadeData,
                              barColor: AppColors.emeraldLight,
                            ),
                          ],
                        ),
                      ),
      ),
    );
  }

  Widget _buildYearInReviewCard(List<int> years, YearlyStats? yearly) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 18, color: AppColors.amberLight),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$_selectedYear Year in Review',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final y in years)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('$y'),
                      selected: y == _selectedYear,
                      onSelected: (_) => _selectYear(y),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_yearLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (yearly != null) ...[
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.9,
              children: [
                _miniMetric(
                  'Watch Time',
                  _formatDuration(yearly.totalWatchMinutes),
                  '${yearly.moviesWatched}m · ${yearly.episodesWatched}e',
                ),
                _miniMetric(
                  'Active Days',
                  '${yearly.activeDays} days',
                  '${yearly.uniqueShowsWatched} shows',
                ),
                _miniMetric(
                  'Longest Streak',
                  '${yearly.longestStreakDays} ${yearly.longestStreakDays == 1 ? 'day' : 'days'}',
                  'Consecutive days',
                ),
                _miniMetric(
                  'Peak Month',
                  yearly.topMonth?.label ?? '—',
                  yearly.topMonth != null
                      ? _formatDuration(yearly.topMonth!.watchMinutes)
                      : 'No logs',
                ),
              ],
            ),
            if (yearly.topShows.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Top Shows of ${yearly.year}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.indigoLight,
                ),
              ),
              const SizedBox(height: 8),
              _buildTopMediaRow(yearly.topShows, isMovie: false),
            ],
            if (yearly.topMovies.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Top Movies of ${yearly.year}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.cyanLight,
                ),
              ),
              const SizedBox(height: 8),
              _buildTopMediaRow(yearly.topMovies, isMovie: true),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildTopMediaRow(List<YearInReviewTopItem> items, {required bool isMovie}) {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (ctx, idx) {
          final item = items[idx];
          return GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => isMovie
                    ? MovieDetailScreen(movieId: item.localId)
                    : ShowDetailScreen(showId: item.localId),
              ),
            ),
            child: SizedBox(
              width: 88,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PosterImage(path: item.posterPath, width: 88, height: 112, radius: 10),
                  const SizedBox(height: 5),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${item.plays}x · ${_formatHours(item.watchMinutes)}',
                    style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthlyChart(List<MonthlyWatchStat> months) {
    final maxMins = months.fold<int>(1, (acc, m) => m.watchMinutes > acc ? m.watchMinutes : acc);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Monthly Watch Time',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          Text(
            _yearScope ? 'Hours logged across $_selectedYear' : 'Rolling 12-month history',
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          if (months.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text('No watch activity yet.', style: TextStyle(color: AppColors.textSecondary)),
              ),
            )
          else
            SizedBox(
              height: 130,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final m in months)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (m.watchMinutes > 0)
                              Text(
                                _formatHours(m.watchMinutes),
                                maxLines: 1,
                                style: const TextStyle(fontSize: 8, color: AppColors.textMuted),
                              ),
                            const SizedBox(height: 3),
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: m.watchMinutes > 0
                                      ? (m.watchMinutes / maxMins).clamp(0.08, 1.0)
                                      : 0.04,
                                  widthFactor: 0.78,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(4)),
                                      gradient: m.watchMinutes > 0
                                          ? const LinearGradient(
                                              begin: Alignment.bottomCenter,
                                              end: Alignment.topCenter,
                                              colors: [AppColors.indigo, AppColors.cyanLight],
                                            )
                                          : null,
                                      color: m.watchMinutes > 0 ? null : AppColors.surfaceMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              m.label.isNotEmpty ? m.label.substring(0, 1) : '',
                              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBucketCard({
    required String title,
    required String subtitle,
    required List<NamedStatBucket> buckets,
    required Color barColor,
  }) {
    final maxCount = buckets.fold<int>(1, (acc, b) => b.count > acc ? b.count : acc);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          if (buckets.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No data recorded for this period yet.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            )
          else
            for (final b in buckets)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(b.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        Text(
                          '${b.count} plays · ${_formatHours(b.watchMinutes)}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (b.count / maxCount).clamp(0.05, 1.0),
                        minHeight: 7,
                        backgroundColor: AppColors.surfaceMuted,
                        color: barColor,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _miniMetric(String label, String value, String sub) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
