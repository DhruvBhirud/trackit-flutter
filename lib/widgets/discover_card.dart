import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'add_to_list_sheet.dart';
import 'liquid_glass.dart';
import 'poster_image.dart';

class DiscoverCard extends StatelessWidget {
  final SearchResult item;
  final bool showTypeBadge;
  final bool showReleaseDate;
  final bool marking;
  final bool watched;
  final bool watchlistBusy;
  final VoidCallback? onMarkShortcut;
  final VoidCallback? onToggleWatchlist;
  final VoidCallback? onViewDetail;

  const DiscoverCard({
    super.key,
    required this.item,
    this.showTypeBadge = false,
    this.showReleaseDate = false,
    this.marking = false,
    this.watched = false,
    this.watchlistBusy = false,
    this.onMarkShortcut,
    this.onToggleWatchlist,
    this.onViewDetail,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final inWatchlist = item.watchlistId != null;
    final todayIso = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final isFutureRelease =
        item.releaseDate != null && item.releaseDate!.compareTo(todayIso) > 0;
    final formattedRelease = AppConfig.formatReleaseDate(item.releaseDate);

    return GlassCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onViewDetail,
            child: PosterImage(
              path: item.posterPath,
              width: 76,
              height: 112,
              size: 'w185',
              fallbackIcon: item.mediaType == 'tv' ? Icons.tv : Icons.movie_outlined,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (showTypeBadge)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: item.mediaType == 'tv'
                              ? AppColors.indigo.withValues(alpha: c.isDark ? 0.20 : 0.12)
                              : AppColors.cyan.withValues(alpha: c.isDark ? 0.20 : 0.12),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          item.mediaType == 'tv' ? 'SHOW' : 'MOVIE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: item.mediaType == 'tv'
                                ? c.indigoAccent
                                : c.cyanAccent,
                          ),
                        ),
                      ),
                    if ((showReleaseDate || isFutureRelease) && formattedRelease != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.amber.withValues(alpha: c.isDark ? 0.16 : 0.14),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.calendar_today, size: 10, color: c.amberAccent),
                            const SizedBox(width: 4),
                            Text(
                              formattedRelease,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: c.amberAccent,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (item.year != null)
                      Text(
                        '${item.year}',
                        style: TextStyle(fontSize: 11, color: c.textSecondary),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onViewDetail,
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                if (item.overview.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.overview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.textSecondary, height: 1.35),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onViewDetail,
                      icon: const Icon(Icons.open_in_new, size: 13),
                      label: const Text('View', style: TextStyle(fontSize: 11)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        side: BorderSide(color: c.borderStrong),
                        foregroundColor: c.textPrimary,
                      ),
                    ),
                    if (onMarkShortcut != null && !isFutureRelease)
                      ElevatedButton.icon(
                        onPressed: marking ? null : onMarkShortcut,
                        icon: Icon(
                          item.mediaType == 'movie' ? Icons.check : Icons.done_all,
                          size: 13,
                        ),
                        label: Text(
                          marking
                              ? 'Saving...'
                              : item.mediaType == 'movie'
                                  ? (watched ? 'Watched' : 'Mark Watched')
                                  : (watched ? 'All Watched' : 'Mark All'),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: watched
                              ? AppColors.emerald.withValues(alpha: c.isDark ? 0.25 : 0.16)
                              : AppColors.emerald,
                          foregroundColor: watched ? c.emeraldAccent : Colors.white,
                        ),
                      ),
                    if (onToggleWatchlist != null)
                      OutlinedButton.icon(
                        onPressed: (marking || watchlistBusy) ? null : onToggleWatchlist,
                        icon: Icon(
                          inWatchlist ? Icons.bookmark : Icons.bookmark_border,
                          size: 13,
                          color: inWatchlist ? c.cyanAccent : c.textSecondary,
                        ),
                        label: Text(
                          watchlistBusy ? '...' : (inWatchlist ? 'Watchlisted' : 'Watchlist'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: inWatchlist ? c.cyanAccent : c.textPrimary,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor:
                              inWatchlist ? AppColors.cyan.withValues(alpha: 0.14) : c.surfaceMuted,
                          side: BorderSide(
                            color: inWatchlist
                                ? AppColors.cyan.withValues(alpha: 0.5)
                                : c.borderStrong,
                          ),
                        ),
                      ),
                    if (AppStateScope.maybeOf(context)?.isLoggedIn == true)
                      OutlinedButton.icon(
                        onPressed: () => showAddToListSheet(
                          context,
                          itemType: item.mediaType == 'movie' ? 'movie' : 'show',
                          localId: item.localId,
                          tmdbId: item.tmdbId,
                          title: item.title,
                        ),
                        icon: Icon(
                          Icons.playlist_add,
                          size: 14,
                          color: c.indigoAccent,
                        ),
                        label: const Text(
                          'List',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: c.surfaceMuted,
                          side: BorderSide(color: c.borderStrong),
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
