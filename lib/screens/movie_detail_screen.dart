import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/add_to_list_sheet.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/poster_image.dart';
import '../widgets/rating_bar.dart';
import '../widgets/shimmer.dart';
import '../widgets/suitability_card.dart';
import '../widgets/title_extras_section.dart';
import '../widgets/where_to_watch_card.dart';

class MovieDetailScreen extends StatefulWidget {
  final int? movieId;
  final int? tmdbId;
  final ValueChanged<int>? onResolvedLocalId;

  const MovieDetailScreen({
    super.key,
    this.movieId,
    this.tmdbId,
    this.onResolvedLocalId,
  }) : assert(movieId != null || tmdbId != null);

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  Movie? _movie;
  MovieUserStatus? _status;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  bool _loadedOnce = false;

  int? get _resolvedMovieId => _movie?.id ?? widget.movieId;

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
      final Movie movie;
      MovieUserStatus? status;
      if (widget.movieId != null) {
        final movieFut = app.api.getMovie(widget.movieId!);
        final statusFut = app.user != null
            ? app.api
                .getMovieStatus(widget.movieId!)
                .catchError((_) => const MovieUserStatus(watched: false, plays: 0))
            : Future<MovieUserStatus?>.value(null);
        final results = await Future.wait([movieFut, statusFut]);
        movie = results[0] as Movie;
        status = results[1] as MovieUserStatus?;
      } else {
        movie = await app.api.getMovieByTmdb(widget.tmdbId!);
        widget.onResolvedLocalId?.call(movie.id);
        if (app.user != null) {
          status = await app.api
              .getMovieStatus(movie.id)
              .catchError((_) => const MovieUserStatus(watched: false, plays: 0));
        }
      }
      if (!mounted) return;
      setState(() {
        _movie = movie;
        _status = status;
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

  Future<void> _refreshStatus() async {
    final app = AppStateScope.of(context);
    final movieId = _resolvedMovieId;
    if (app.user == null || movieId == null) return;
    final st = await app.api.getMovieStatus(movieId);
    if (mounted) setState(() => _status = st);
  }

  Future<void> _logWatch({DateTime? watchedAt}) async {
    final movieId = _resolvedMovieId;
    if (movieId == null) return;
    final app = AppStateScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.api.watchMovie(movieId, watchedAt: watchedAt);
      await _refreshStatus();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logWatchPastDate() async {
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
    await _logWatch(watchedAt: combined);
  }

  Future<void> _toggleWatchlist() async {
    if (_movie == null) return;
    final app = AppStateScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_status?.watchlistId != null) {
        await app.api.removeFromWatchlist(_status!.watchlistId!);
      } else {
        await app.api.addToWatchlist(itemType: 'movie', itemId: _movie!.id);
      }
      await _refreshStatus();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final movie = _movie;
    final pad = MediaQuery.paddingOf(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(title: Text(movie?.title ?? 'Movie')),
      body: LiquidGlassBackground(
        child: _loading
            ? const ShimmerDetailSkeleton()
            : movie == null
                ? Center(child: Text(_error ?? 'Movie not found.'))
                : RefreshIndicator(
                    edgeOffset: pad.top + kToolbarHeight,
                    onRefresh: _refreshStatus,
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
                                PosterImage(
                                  path: movie.posterPath,
                                  width: 112,
                                  height: 168,
                                  size: 'w500',
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        movie.title,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          if (movie.year != null)
                                            Chip(
                                              label: Text('${movie.year}', style: const TextStyle(fontSize: 11)),
                                              visualDensity: VisualDensity.compact,
                                            ),
                                          if (movie.runtime != null)
                                            Chip(
                                              label: Text('${movie.runtime}m', style: const TextStyle(fontSize: 11)),
                                              visualDensity: VisualDensity.compact,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'TMDB: ${movie.tmdbId}${movie.imdbId != null ? ' · ${movie.imdbId}' : ''}',
                                        style: TextStyle(fontSize: 11, color: context.palette.textMuted),
                                      ),
                                      if (movie.releaseDate != null)
                                        Text(
                                          'Released: ${movie.releaseDate}',
                                          style: TextStyle(fontSize: 11, color: context.palette.textSecondary),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (movie.overview.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Text(
                                movie.overview,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: context.palette.textSecondary,
                                  height: 1.5,
                                ),
                              ),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(_error!, style: TextStyle(fontSize: 12, color: context.palette.roseAccent)),
                            ],
                            if (app.user != null) ...[
                              const Divider(height: 24),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  FilledButton.icon(
                                    onPressed: _busy ? null : _logWatch,
                                    icon: const Icon(Icons.check, size: 16),
                                    label: Text(
                                      (_status?.plays ?? 0) > 0
                                          ? 'Watched (${_status!.plays}x) — Log Rewatch'
                                          : 'Mark as Watched',
                                    ),
                                    style: FilledButton.styleFrom(backgroundColor: AppColors.emerald),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _busy ? null : _logWatchPastDate,
                                    icon: const Icon(Icons.history, size: 16),
                                    label: const Text('Log Past Date'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _busy ? null : _toggleWatchlist,
                                    icon: Icon(
                                      _status?.watchlistId != null
                                          ? Icons.bookmark
                                          : Icons.bookmark_border,
                                      size: 16,
                                      color: context.palette.cyanAccent,
                                    ),
                                    label: Text(
                                      _status?.watchlistId != null
                                          ? 'Remove from Watchlist'
                                          : 'Add to Watchlist',
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => showAddToListSheet(
                                              context,
                                              itemType: 'movie',
                                              localId: movie.id,
                                              tmdbId: movie.tmdbId,
                                              title: movie.title,
                                            ),
                                    icon: Icon(
                                      Icons.playlist_add,
                                      size: 16,
                                      color: context.palette.indigoAccent,
                                    ),
                                    label: const Text('Add to List'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              RatingBarWidget(
                                itemType: 'movie',
                                itemId: movie.id,
                                currentRating: _status?.rating,
                                onUpdated: (nextRating) {
                                  setState(() {
                                    _status = (_status ?? const MovieUserStatus(watched: false, plays: 0))
                                        .copyWith(rating: nextRating, clearRating: nextRating == null);
                                  });
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ContentSuitabilityPanel(
                        mediaType: 'movie',
                        itemId: movie.id,
                        region: app.watchRegion,
                      ),
                      const SizedBox(height: 16),
                      WhereToWatchCard(
                        mediaType: 'movie',
                        localId: movie.id,
                        title: movie.title,
                      ),
                      const SizedBox(height: 16),
                      TitleExtrasSection(
                        mediaType: 'movie',
                        cast: movie.cast,
                        crew: movie.crew,
                        trailers: movie.trailers,
                        similar: movie.similar,
                      ),
                    ],
                  ),
                ),
      ),
    );
  }
}
