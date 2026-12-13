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
  final bool importing;
  final bool marking;
  final bool watched;
  final bool watchlistBusy;
  final VoidCallback onImport;
  final VoidCallback? onMarkShortcut;
  final VoidCallback? onToggleWatchlist;
  final VoidCallback? onViewDetail;

  const DiscoverCard({
    super.key,
    required this.item,
    this.showTypeBadge = false,
    this.showReleaseDate = false,
    this.importing = false,
    this.marking = false,
    this.watched = false,
    this.watchlistBusy = false,
    required this.onImport,
    this.onMarkShortcut,
    this.onToggleWatchlist,
    this.onViewDetail,
  });

  @override
  Widget build(BuildContext context) {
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
            onTap: item.localId != null ? onViewDetail : null,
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
                              ? AppColors.indigo.withValues(alpha: 0.2)
                              : AppColors.cyan.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          item.mediaType == 'tv' ? 'SHOW' : 'MOVIE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: item.mediaType == 'tv'
                                ? AppColors.indigoLight
                                : AppColors.cyanLight,
                          ),
                        ),
                      ),
                    if ((showReleaseDate || isFutureRelease) && formattedRelease != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.amber.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_today, size: 10, color: AppColors.amberLight),
                            const SizedBox(width: 4),
                            Text(
                              formattedRelease,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.amberLight,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (item.year != null)
                      Text(
                        '${item.year}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: item.localId != null ? onViewDetail : null,
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (item.overview.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.overview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (item.localId != null)
                      OutlinedButton.icon(
                        onPressed: onViewDetail,
                        icon: const Icon(Icons.open_in_new, size: 13),
                        label: const Text('View', style: TextStyle(fontSize: 11)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          side: const BorderSide(color: AppColors.borderStrong),
                          foregroundColor: AppColors.textPrimary,
                        ),
                      )
                    else
                      ElevatedButton.icon(
                        onPressed: (importing || marking) ? null : onImport,
                        icon: importing
                            ? const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.download, size: 13),
                        label: Text(
                          importing ? 'Importing...' : 'Import & Track',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: AppColors.surfaceHighlight,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    if (onMarkShortcut != null && !isFutureRelease)
                      ElevatedButton.icon(
                        onPressed: (importing || marking) ? null : onMarkShortcut,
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
                              ? AppColors.emerald.withValues(alpha: 0.25)
                              : AppColors.emerald,
                          foregroundColor: watched ? AppColors.emeraldLight : Colors.white,
                        ),
                      ),
                    if (onToggleWatchlist != null)
                      OutlinedButton.icon(
                        onPressed: (importing || marking || watchlistBusy)
                            ? null
                            : onToggleWatchlist,
                        icon: Icon(
                          inWatchlist ? Icons.bookmark : Icons.bookmark_border,
                          size: 13,
                          color: inWatchlist ? AppColors.cyanLight : AppColors.textSecondary,
                        ),
                        label: Text(
                          watchlistBusy ? '...' : (inWatchlist ? 'Watchlisted' : 'Watchlist'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: inWatchlist ? AppColors.cyanLight : AppColors.textPrimary,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor:
                              inWatchlist ? AppColors.cyan.withValues(alpha: 0.14) : AppColors.surfaceMuted,
                          side: BorderSide(
                            color: inWatchlist
                                ? AppColors.cyan.withValues(alpha: 0.5)
                                : AppColors.borderStrong,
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
                        icon: const Icon(
                          Icons.playlist_add,
                          size: 14,
                          color: AppColors.indigoLight,
                        ),
                        label: const Text(
                          'List',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: AppColors.surfaceMuted,
                          side: const BorderSide(color: AppColors.borderStrong),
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
