import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../screens/auth_screens.dart';
import '../screens/movie_detail_screen.dart';
import '../screens/show_detail_screen.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'liquid_glass.dart';
import 'poster_image.dart';

class TitleExtrasSection extends StatefulWidget {
  final String mediaType; // 'movie' | 'tv'
  final List<CastMember> cast;
  final List<CrewMember> crew;
  final List<TrailerVideo> trailers;
  final List<SearchResult> similar;

  const TitleExtrasSection({
    super.key,
    required this.mediaType,
    this.cast = const [],
    this.crew = const [],
    this.trailers = const [],
    this.similar = const [],
  });

  @override
  State<TitleExtrasSection> createState() => _TitleExtrasSectionState();
}

class _TitleExtrasSectionState extends State<TitleExtrasSection> {
  int? _openingTmdbId;

  Future<void> _openTrailer(TrailerVideo video) async {
    final uri = Uri.tryParse(video.url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openSimilar(SearchResult item) async {
    if (_openingTmdbId != null) return;
    final navigator = Navigator.of(context);
    final isMovie = item.mediaType == 'movie' ||
        (item.mediaType.isEmpty && widget.mediaType == 'movie');

    if (item.localId != null) {
      await navigator.push(
        MaterialPageRoute(
          builder: (_) => isMovie
              ? MovieDetailScreen(movieId: item.localId!)
              : ShowDetailScreen(showId: item.localId!),
        ),
      );
      return;
    }

    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      await navigator.push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    setState(() => _openingTmdbId = item.tmdbId);
    try {
      final int localId;
      if (isMovie) {
        localId = (await app.api.importMovie(item.tmdbId)).id;
      } else {
        localId = (await app.api.importShow(item.tmdbId)).id;
      }
      if (!mounted) return;
      await navigator.push(
        MaterialPageRoute(
          builder: (_) => isMovie
              ? MovieDetailScreen(movieId: localId)
              : ShowDetailScreen(showId: localId),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiException.readable(e)),
          backgroundColor: AppColors.rose,
        ),
      );
    } finally {
      if (mounted) setState(() => _openingTmdbId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasTrailers = widget.trailers.isNotEmpty;
    final hasCredits = widget.cast.isNotEmpty || widget.crew.isNotEmpty;
    final hasSimilar = widget.similar.isNotEmpty;
    if (!hasTrailers && !hasCredits && !hasSimilar) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasTrailers) ...[
          GlassCard(
            borderRadius: 20,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(CupertinoIcons.play_rectangle_fill,
                        size: 18, color: AppColors.indigoLight),
                    SizedBox(width: 8),
                    Text(
                      'Trailers & Videos',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 168,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.trailers.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, idx) {
                      final video = widget.trailers[idx];
                      final isYt = video.site.toLowerCase() == 'youtube';
                      final thumbUrl = isYt
                          ? 'https://img.youtube.com/vi/${video.key}/hqdefault.jpg'
                          : null;
                      return GestureDetector(
                        onTap: () => _openTrailer(video),
                        child: Container(
                          width: 210,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (thumbUrl != null)
                                      CachedNetworkImage(
                                        imageUrl: thumbUrl,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) => const Center(
                                          child: Icon(Icons.play_circle_outline,
                                              color: AppColors.textMuted),
                                        ),
                                      )
                                    else
                                      Center(
                                        child: Text(video.site,
                                            style: const TextStyle(color: AppColors.textMuted)),
                                      ),
                                    ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
                                    const Center(
                                      child: CircleAvatar(
                                        radius: 20,
                                        backgroundColor: AppColors.indigo,
                                        child: Icon(Icons.play_arrow, color: Colors.white),
                                      ),
                                    ),
                                    if (video.official)
                                      Positioned(
                                        left: 8,
                                        top: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.7),
                                            borderRadius: BorderRadius.circular(5),
                                          ),
                                          child: const Text(
                                            'Official',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.emeraldLight,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      video.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 12, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      video.type.isNotEmpty ? video.type : video.site,
                                      style: const TextStyle(
                                          fontSize: 10, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (hasCredits) ...[
          GlassCard(
            borderRadius: 20,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(CupertinoIcons.person_2_fill, size: 18, color: AppColors.cyanLight),
                    SizedBox(width: 8),
                    Text(
                      'Cast & Crew',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                if (widget.crew.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final member in widget.crew)
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            '${member.name} · ${member.job}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                    ],
                  ),
                ],
                if (widget.cast.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 188,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.cast.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, idx) {
                        final person = widget.cast[idx];
                        return Container(
                          width: 102,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              PosterImage(
                                path: person.profilePath,
                                width: 102,
                                height: 128,
                                size: 'w185',
                                radius: 0,
                              ),
                              Padding(
                                padding: const EdgeInsets.all(7),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      person.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 11, fontWeight: FontWeight.w700),
                                    ),
                                    if (person.character.isNotEmpty)
                                      Text(
                                        person.character,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 10, color: AppColors.textSecondary),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (hasSimilar) ...[
          GlassCard(
            borderRadius: 20,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(CupertinoIcons.sparkles, size: 18, color: AppColors.amberLight),
                    SizedBox(width: 8),
                    Text(
                      'More Like This',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 212,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.similar.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, idx) {
                      final item = widget.similar[idx];
                      final isBusy = _openingTmdbId == item.tmdbId;
                      return GestureDetector(
                        onTap: () => _openSimilar(item),
                        child: Container(
                          width: 112,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              PosterImage(
                                path: item.posterPath,
                                width: 112,
                                height: 152,
                                size: 'w185',
                                radius: 0,
                              ),
                              Padding(
                                padding: const EdgeInsets.all(7),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isBusy ? 'Opening...' : item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 11, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      item.year != null
                                          ? '${item.year}'
                                          : (item.localId != null ? 'In Library' : 'TMDB'),
                                      style: const TextStyle(
                                          fontSize: 10, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}
