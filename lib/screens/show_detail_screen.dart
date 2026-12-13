import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/add_to_list_sheet.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/poster_image.dart';
import '../widgets/rating_bar.dart';
import '../widgets/shimmer.dart';
import '../widgets/suitability_card.dart';
import '../widgets/title_extras_section.dart';
import '../widgets/where_to_watch_card.dart';

class ShowDetailScreen extends StatefulWidget {
  final int? showId;
  final int? tmdbId;
  final ValueChanged<int>? onResolvedLocalId;

  const ShowDetailScreen({
    super.key,
    this.showId,
    this.tmdbId,
    this.onResolvedLocalId,
  }) : assert(showId != null || tmdbId != null);

  @override
  State<ShowDetailScreen> createState() => _ShowDetailScreenState();
}

class _ShowDetailScreenState extends State<ShowDetailScreen> {
  static const int _episodesPerPage = 24;

  ShowDetail? _show;
  ShowProgress? _progress;
  Set<int> _watchedIds = <int>{};
  int _activeSeasonNum = 1;
  int _episodePage = 1;
  bool _loading = true;
  bool _bulkBusy = false;
  final BusyTracker<int> _busyEpisodes = BusyTracker<int>();
  String? _error;
  bool _loadedOnce = false;

  int? get _resolvedShowId => _show?.id ?? widget.showId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      _loadInitial();
    }
  }

  Future<void> _loadInitial() async {
    final app = AppStateScope.of(context);
    try {
      final ShowDetail show;
      ShowProgress? prog;
      if (widget.showId != null) {
        final showFut = app.api.getShow(widget.showId!);
        final progFut = app.user != null
            ? app.api
                .getShowProgress(widget.showId!)
                .then<ShowProgress?>((value) => value)
                .catchError((_) => null)
            : Future<ShowProgress?>.value(null);
        show = await showFut;
        prog = await progFut;
      } else {
        show = await app.api.getShowByTmdb(widget.tmdbId!);
        widget.onResolvedLocalId?.call(show.id);
        if (app.user != null) {
          prog = await app.api
              .getShowProgress(show.id)
              .then<ShowProgress?>((value) => value)
              .catchError((_) => null);
        }
      }
      if (!mounted) return;
      final nonSpecials = show.seasons.where((s) => s.tmdbSeasonNumber > 0).toList();
      setState(() {
        _show = show;
        if (nonSpecials.isNotEmpty) {
          _activeSeasonNum = nonSpecials.first.tmdbSeasonNumber;
        } else if (show.seasons.isNotEmpty) {
          _activeSeasonNum = show.seasons.first.tmdbSeasonNumber;
        }
        if (prog != null) {
          _progress = prog;
          _watchedIds = prog.watchedEpisodeIds.toSet();
        }
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.readable(e);
          _loading = false;
        });
      }
    }
  }

  Future<void> _refreshProgress() async {
    final app = AppStateScope.of(context);
    final showId = _resolvedShowId;
    if (app.user == null || showId == null) return;
    final prog = await app.api.getShowProgress(showId);
    if (!mounted) return;
    setState(() {
      _progress = prog;
      _watchedIds = prog.watchedEpisodeIds.toSet();
    });
  }

  int _episodePlays(int episodeId) {
    final p = _progress?.episodePlays[episodeId] ?? 0;
    if (p > 0) return p;
    return _watchedIds.contains(episodeId) ? 1 : 0;
  }

  Future<void> _watchEpisode(
    int episodeId, {
    bool markPrevInSeason = false,
    bool markPrevSeasons = false,
    DateTime? watchedAt,
  }) async {
    HapticFeedback.lightImpact();
    final app = AppStateScope.of(context);
    final isBulk = markPrevInSeason || markPrevSeasons;
    setState(() {
      _error = null;
      if (isBulk) {
        _bulkBusy = true;
      } else {
        _busyEpisodes.add(episodeId);
      }
    });
    try {
      await app.api.watchEpisode(
        episodeId,
        markPreviousInSeason: markPrevInSeason,
        markPreviousSeasons: markPrevSeasons,
        watchedAt: watchedAt,
      );
      await _refreshProgress();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() {
          if (isBulk) {
            _bulkBusy = false;
          } else {
            _busyEpisodes.remove(episodeId);
          }
        });
      }
    }
  }

  Future<void> _backdateEpisode(Episode ep) async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(1950),
      lastDate: now.add(const Duration(days: 1)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now),
    );
    if (!mounted) return;
    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime?.hour ?? 20,
      pickedTime?.minute ?? 0,
    );
    await _watchEpisode(ep.id, watchedAt: combined);
  }

  Future<void> _unwatchEpisode(int episodeId) async {
    final app = AppStateScope.of(context);
    setState(() {
      _error = null;
      _busyEpisodes.add(episodeId);
    });
    try {
      await app.api.unwatchEpisode(episodeId);
      await _refreshProgress();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busyEpisodes.remove(episodeId));
    }
  }

  Future<void> _handleEpisodeTap(Episode ep) async {
    if (_episodePlays(ep.id) > 0) {
      await _watchEpisode(ep.id);
      return;
    }
    final show = _show;
    if (show == null) {
      await _watchEpisode(ep.id);
      return;
    }

    final todayIso = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    bool isEligible(Episode e) => e.airDate == null || e.airDate!.compareTo(todayIso) <= 0;

    var priorInSeason = 0;
    var priorSeasons = 0;
    for (final s in show.seasons) {
      if (s.tmdbSeasonNumber == ep.seasonNumber) {
        for (final cand in s.episodes) {
          if (cand.episodeNumber < ep.episodeNumber &&
              isEligible(cand) &&
              !_watchedIds.contains(cand.id)) {
            priorInSeason++;
          }
        }
      } else if (s.tmdbSeasonNumber > 0 && s.tmdbSeasonNumber < ep.seasonNumber) {
        for (final cand in s.episodes) {
          if (isEligible(cand) && !_watchedIds.contains(cand.id)) {
            priorSeasons++;
          }
        }
      }
    }

    if (priorInSeason == 0 && priorSeasons == 0) {
      await _watchEpisode(ep.id);
      return;
    }

    if (!mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: LiquidGlass(
          borderRadius: 26,
          blur: 24,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Mark S${ep.seasonNumber}E${ep.episodeNumber} as watched',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                '"${ep.name}" has earlier unwatched episodes. Choose what to mark:',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(ctx).pop('single'),
                icon: const Icon(Icons.check, size: 16, color: AppColors.emeraldLight),
                label: Text('Only S${ep.seasonNumber}E${ep.episodeNumber}'),
                style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft, padding: const EdgeInsets.all(14)),
              ),
              const SizedBox(height: 8),
              if (priorInSeason > 0) ...[
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(ctx).pop('season'),
                  icon: const Icon(Icons.playlist_add_check, size: 18, color: AppColors.indigoLight),
                  label: Text(
                    'Mark previous in Season ${ep.seasonNumber} too (+$priorInSeason eps)',
                  ),
                  style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft, padding: const EdgeInsets.all(14)),
                ),
                const SizedBox(height: 8),
              ],
              if (priorSeasons > 0)
                FilledButton.icon(
                  onPressed: () => Navigator.of(ctx).pop('all_prev'),
                  icon: const Icon(Icons.layers, size: 16),
                  label: Text(
                    'Mark previous in Season ${ep.seasonNumber} + all previous seasons (+${priorInSeason + priorSeasons} eps)',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.indigo,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.all(14),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (choice == 'single') {
      await _watchEpisode(ep.id);
    } else if (choice == 'season') {
      await _watchEpisode(ep.id, markPrevInSeason: true);
    } else if (choice == 'all_prev') {
      await _watchEpisode(ep.id, markPrevInSeason: true, markPrevSeasons: true);
    }
  }

  Future<void> _watchSeason(int seasonId, {bool rewatch = false}) async {
    final app = AppStateScope.of(context);
    setState(() {
      _bulkBusy = true;
      _error = null;
    });
    try {
      await app.api.watchSeason(seasonId, rewatch: rewatch);
      await _refreshProgress();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _bulkBusy = false);
    }
  }

  Future<void> _confirmUnwatchSeason(Season season) async {
    final label =
        season.tmdbSeasonNumber == 0 ? 'Specials' : 'Season ${season.tmdbSeasonNumber}';
    final ok = await showConfirmDialog(
      context,
      title: 'Unwatch $label?',
      description:
          'This removes all watch plays for every episode in $label from your history.',
      confirmLabel: 'Unwatch $label',
      danger: true,
    );
    if (!ok || !mounted) return;
    final app = AppStateScope.of(context);
    setState(() {
      _bulkBusy = true;
      _error = null;
    });
    try {
      await app.api.unwatchSeason(season.id);
      await _refreshProgress();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _bulkBusy = false);
    }
  }

  Future<void> _confirmUnwatchShow(ShowDetail show) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Unwatch all seasons of ${show.name}?',
      description:
          'This removes all episode watch history across all seasons of "${show.name}" and resets progress to 0%.',
      confirmLabel: 'Unwatch All Seasons',
      danger: true,
    );
    if (!ok || !mounted) return;
    final app = AppStateScope.of(context);
    setState(() {
      _bulkBusy = true;
      _error = null;
    });
    try {
      await app.api.unwatchShow(show.id);
      await _refreshProgress();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _bulkBusy = false);
    }
  }

  Future<void> _toggleHidden() async {
    if (_show == null) return;
    final app = AppStateScope.of(context);
    final currentlyHidden = _progress?.hidden ?? false;
    setState(() {
      _bulkBusy = true;
      _error = null;
    });
    try {
      if (currentlyHidden) {
        await app.api.unhideShow(_show!.id);
      } else {
        await app.api.hideShow(_show!.id);
      }
      await _refreshProgress();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _bulkBusy = false);
    }
  }

  Future<void> _toggleWatchlist() async {
    if (_show == null) return;
    final app = AppStateScope.of(context);
    setState(() {
      _bulkBusy = true;
      _error = null;
    });
    try {
      if (_progress?.watchlistId != null) {
        await app.api.removeFromWatchlist(_progress!.watchlistId!);
      } else {
        await app.api.addToWatchlist(itemType: 'show', itemId: _show!.id);
      }
      await _refreshProgress();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _bulkBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final show = _show;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(title: Text(show?.name ?? 'Show')),
      body: LiquidGlassBackground(
        child: _loading
            ? const ShimmerDetailSkeleton()
            : show == null
                ? Center(child: Text(_error ?? 'Show not found.'))
                : _buildBody(app, show),
      ),
    );
  }

  Widget _buildBody(AppState app, ShowDetail show) {
    Season? currentSeason;
    for (final s in show.seasons) {
      if (s.tmdbSeasonNumber == _activeSeasonNum) {
        currentSeason = s;
        break;
      }
    }
    final seasonEpisodes = currentSeason?.episodes ?? const <Episode>[];
    final totalPages = (seasonEpisodes.length / _episodesPerPage).ceil();
    final safePage = totalPages > 0 ? _episodePage.clamp(1, totalPages) : 1;
    final pagedEpisodes = seasonEpisodes.skip((safePage - 1) * _episodesPerPage).take(_episodesPerPage).toList();

    final todayIso = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final eligibleSeasonEps = seasonEpisodes
        .where((ep) => ep.airDate == null || ep.airDate!.compareTo(todayIso) <= 0)
        .toList();
    final seasonUnwatchedCount =
        eligibleSeasonEps.where((ep) => _episodePlays(ep.id) == 0).length;
    final seasonAnyWatched = seasonEpisodes.any((ep) => _episodePlays(ep.id) > 0);
    final seasonAllWatched = eligibleSeasonEps.isNotEmpty && seasonUnwatchedCount == 0;
    final minSeasonPlays = seasonAllWatched
        ? eligibleSeasonEps.map((e) => _episodePlays(e.id)).reduce((a, b) => a < b ? a : b)
        : 0;

    final pad = MediaQuery.paddingOf(context);
    return RefreshIndicator(
      edgeOffset: pad.top + kToolbarHeight,
      onRefresh: _refreshProgress,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          pad.top + kToolbarHeight + 12,
          16,
          pad.bottom + 24,
        ),
        children: [
          GlassCard(
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PosterImage(path: show.posterPath, width: 108, height: 162, size: 'w500'),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            show.name,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (show.year != null)
                                Chip(
                                  label: Text('${show.year}', style: const TextStyle(fontSize: 11)),
                                  visualDensity: VisualDensity.compact,
                                ),
                              if (show.status.isNotEmpty)
                                Chip(
                                  label: Text(show.status, style: const TextStyle(fontSize: 11)),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'TMDB: ${show.tmdbId}${show.imdbId != null ? ' · ${show.imdbId}' : ''}',
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                          if (show.runtime != null)
                            Text(
                              'Runtime ~${show.runtime}m',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (show.overview.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    show.overview,
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(fontSize: 12, color: AppColors.roseLight)),
                ],
                if (app.user != null) ...[
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Overall Progress', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      Text(
                        '${_progress?.episodesWatched ?? 0} / ${_progress?.airedEpisodes ?? 0} aired (${(_progress?.progressPercent ?? 0).round()}%)',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: ((_progress?.progressPercent ?? 0) / 100).clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceHighlight,
                      color: AppColors.indigo,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _bulkBusy ? null : _toggleWatchlist,
                        icon: Icon(
                          _progress?.watchlistId != null ? Icons.bookmark : Icons.bookmark_border,
                          size: 16,
                          color: AppColors.cyanLight,
                        ),
                        label: Text(
                          _progress?.watchlistId != null
                              ? 'Remove from Watchlist'
                              : 'Add to Watchlist',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _bulkBusy
                            ? null
                            : () => showAddToListSheet(
                                  context,
                                  itemType: 'show',
                                  localId: show.id,
                                  tmdbId: show.tmdbId,
                                  title: show.name,
                                ),
                        icon: const Icon(
                          Icons.playlist_add,
                          size: 16,
                          color: AppColors.indigoLight,
                        ),
                        label: const Text('Add to List'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _bulkBusy ? null : _toggleHidden,
                        icon: Icon(
                          (_progress?.hidden ?? false)
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 16,
                          color: (_progress?.hidden ?? false)
                              ? AppColors.amberLight
                              : AppColors.textSecondary,
                        ),
                        label: Text(
                          (_progress?.hidden ?? false)
                              ? 'Restore to Up Next'
                              : 'Drop / Hide Show',
                        ),
                      ),
                      if (_watchedIds.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: _bulkBusy ? null : () => _confirmUnwatchShow(show),
                          icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.roseLight),
                          label: const Text('Unwatch All Seasons'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  RatingBarWidget(
                    itemType: 'show',
                    itemId: show.id,
                    currentRating: _progress?.rating,
                    onUpdated: (nextRating) {
                      setState(() {
                        if (_progress != null) {
                          _progress = _progress!.copyWith(
                            rating: nextRating,
                            clearRating: nextRating == null,
                          );
                        }
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          ContentSuitabilityPanel(
            mediaType: 'show',
            itemId: show.id,
            region: app.watchRegion,
          ),
          const SizedBox(height: 16),
          WhereToWatchCard(mediaType: 'tv', localId: show.id, title: show.name),
          const SizedBox(height: 16),
          TitleExtrasSection(
            mediaType: 'tv',
            cast: show.cast,
            crew: show.crew,
            trailers: show.trailers,
            similar: show.similar,
          ),
          const SizedBox(height: 2),

          // Season tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: show.seasons.map((s) {
                final selected = s.tmdbSeasonNumber == _activeSeasonNum;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      s.tmdbSeasonNumber == 0 ? 'Specials' : 'Season ${s.tmdbSeasonNumber}',
                    ),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _activeSeasonNum = s.tmdbSeasonNumber;
                        _episodePage = 1;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          if (app.user != null && currentSeason != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (seasonUnwatchedCount > 0)
                  FilledButton.icon(
                    onPressed: _bulkBusy ? null : () => _watchSeason(currentSeason!.id),
                    icon: const Icon(Icons.done_all, size: 15),
                    label: Text(
                      currentSeason.tmdbSeasonNumber == 0
                          ? 'Mark Specials Watched'
                          : 'Mark Season Watched ($seasonUnwatchedCount)',
                    ),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.emerald),
                  ),
                if (eligibleSeasonEps.isNotEmpty && seasonAnyWatched)
                  OutlinedButton.icon(
                    onPressed: _bulkBusy
                        ? null
                        : () => _watchSeason(currentSeason!.id, rewatch: true),
                    icon: const Icon(Icons.replay, size: 15),
                    label: Text(
                      seasonAllWatched && minSeasonPlays > 0
                          ? 'Watched ${minSeasonPlays}x — Rewatch Season'
                          : 'Rewatch Season',
                    ),
                  ),
                if (seasonAnyWatched)
                  OutlinedButton.icon(
                    onPressed: _bulkBusy ? null : () => _confirmUnwatchSeason(currentSeason!),
                    icon: const Icon(Icons.delete_outline, size: 15, color: AppColors.roseLight),
                    label: const Text('Unwatch Season'),
                  ),
              ],
            ),
          ],

          const SizedBox(height: 12),
          if (currentSeason != null) ...[
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < pagedEpisodes.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _buildEpisodeTile(app, pagedEpisodes[i]),
                  ],
                ],
              ),
            ),
            PaginationBar(
              page: safePage,
              pages: totalPages,
              total: seasonEpisodes.length,
              onPageChanged: (p) => setState(() => _episodePage = p),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEpisodeTile(AppState app, Episode ep) {
    final plays = _episodePlays(ep.id);
    final watched = plays > 0;
    final epBusy = _bulkBusy || _busyEpisodes.has(ep.id);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'E${ep.episodeNumber.toString().padLeft(2, '0')}  ',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.indigoLight,
                        ),
                      ),
                      TextSpan(
                        text: ep.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              if (watched)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${plays}x watched',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.emeraldLight,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${ep.airDate ?? 'TBA'}${ep.runtime != null ? ' · ${ep.runtime}m' : ''}${ep.overview.isNotEmpty ? ' — ${ep.overview}' : ''}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (app.user != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: watched
                  ? [
                      FilledButton.icon(
                        onPressed: epBusy ? null : () => _handleEpisodeTap(ep),
                        icon: const Icon(Icons.replay, size: 14),
                        label: const Text('+ Log Rewatch', style: TextStyle(fontSize: 11)),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.surfaceHighlight,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      OutlinedButton(
                        onPressed: epBusy ? null : () => _unwatchEpisode(ep.id),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: AppColors.roseLight,
                        ),
                        child: const Text('Unwatch', style: TextStyle(fontSize: 11)),
                      ),
                    ]
                  : [
                      FilledButton.icon(
                        onPressed: epBusy ? null : () => _handleEpisodeTap(ep),
                        icon: const Icon(Icons.check, size: 14),
                        label: const Text('Watch', style: TextStyle(fontSize: 11)),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.indigo,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: epBusy ? null : () => _backdateEpisode(ep),
                icon: const Icon(Icons.history, size: 14),
                label: const Text('Log Past Date', style: TextStyle(fontSize: 11)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          ContentSuitabilityPanel(
            mediaType: 'show',
            itemId: _resolvedShowId!,
            season: ep.seasonNumber,
            episode: ep.episodeNumber,
            region: app.watchRegion,
            compact: true,
          ),
        ],
      ),
    );
  }
}
