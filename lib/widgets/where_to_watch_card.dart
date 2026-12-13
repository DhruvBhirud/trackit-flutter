import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

const _commonRegions = ['US', 'IN', 'GB', 'CA', 'AU', 'DE', 'FR', 'JP'];

const _regionLabels = {
  'US': 'US — United States',
  'IN': 'IN — India',
  'GB': 'GB — United Kingdom',
  'CA': 'CA — Canada',
  'AU': 'AU — Australia',
  'DE': 'DE — Germany',
  'FR': 'FR — France',
  'JP': 'JP — Japan',
  'KR': 'KR — South Korea',
  'ES': 'ES — Spain',
};

String _regionDisplay(String code) => _regionLabels[code] ?? code;

String? _resolveProviderUrl(String providerName, String title, String? fallbackLink) {
  final norm = providerName.trim().toLowerCase();
  final q = Uri.encodeQueryComponent(title.trim());
  if (q.isNotEmpty) {
    if (norm.contains('netflix')) return 'https://www.netflix.com/search?q=$q';
    if (norm.contains('hotstar')) return 'https://www.hotstar.com/in/explore?search_query=$q';
    if (norm.contains('jiocinema')) return 'https://www.jiocinema.com/search/$q';
    if (norm.contains('prime video') || norm.contains('amazon')) {
      return 'https://www.primevideo.com/search/ref=atv_nb_sr?phrase=$q';
    }
    if (norm.contains('apple tv')) return 'https://tv.apple.com/search?term=$q';
    if (norm.contains('disney')) return 'https://www.disneyplus.com/search?q=$q';
    if (norm == 'max' || norm.startsWith('hbo max')) return 'https://play.max.com/search?q=$q';
    if (norm.contains('hulu')) return 'https://www.hulu.com/search?q=$q';
    if (norm.contains('paramount')) return 'https://www.paramountplus.com/search/';
    if (norm.contains('peacock')) return 'https://www.peacocktv.com/search?q=$q';
    if (norm.contains('crunchyroll')) return 'https://www.crunchyroll.com/search?q=$q';
    if (norm.contains('google play')) return 'https://play.google.com/store/search?q=$q&c=movies';
    if (norm.contains('youtube')) return 'https://www.youtube.com/results?search_query=$q';
    if (norm.contains('sonyliv') || norm.contains('sony liv')) {
      return 'https://www.sonyliv.com/search?q=$q';
    }
    if (norm.contains('zee5')) return 'https://www.zee5.com/search?q=$q';
    if (norm.contains('mubi')) return 'https://mubi.com/en/search?query=$q';
  }
  return fallbackLink;
}

class WhereToWatchCard extends StatefulWidget {
  final String mediaType; // "movie" | "tv"
  final int localId;
  final String title;

  const WhereToWatchCard({
    super.key,
    required this.mediaType,
    required this.localId,
    required this.title,
  });

  @override
  State<WhereToWatchCard> createState() => _WhereToWatchCardState();
}

class _WhereToWatchCardState extends State<WhereToWatchCard> {
  WatchProviders? _data;
  bool _loading = true;
  bool _error = false;
  String? _loadedRegion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final region = AppStateScope.of(context).watchRegion;
    if (_loadedRegion != region) {
      _load(region);
    }
  }

  Future<void> _load(String region) async {
    _loadedRegion = region;
    setState(() {
      _loading = true;
      _error = false;
    });
    final app = AppStateScope.of(context);
    try {
      final res = await app.api.getWatchProviders(
        mediaType: widget.mediaType,
        localId: widget.localId,
        region: region,
      );
      if (mounted) {
        setState(() {
          _data = res;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    }
  }

  Future<void> _openUrl(String? rawUrl) async {
    if (rawUrl == null || rawUrl.isEmpty) return;
    final uri = Uri.tryParse(rawUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final region = app.watchRegion;
    final subscribedIds = {
      for (final s in (app.user?.streamingSubscriptions ?? const <WatchProviderItem>[]))
        s.providerId,
    };
    final options = <String>{region, ..._commonRegions, ...?_data?.availableRegions}.toList()..sort();

    final buckets = <({String label, List<WatchProviderItem> items})>[
      if ((_data?.flatrate ?? []).isNotEmpty) (label: 'Stream', items: _data!.flatrate),
      if ((_data?.free ?? []).isNotEmpty) (label: 'Free', items: _data!.free),
      if ((_data?.ads ?? []).isNotEmpty) (label: 'With Ads', items: _data!.ads),
      if ((_data?.rent ?? []).isNotEmpty) (label: 'Rent', items: _data!.rent),
      if ((_data?.buy ?? []).isNotEmpty) (label: 'Buy', items: _data!.buy),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.play_circle_outline, color: AppColors.indigoLight, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Where to Watch',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'TMDB & JustWatch streaming availability',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              DropdownButton<String>(
                value: region,
                dropdownColor: AppColors.surface,
                underline: const SizedBox.shrink(),
                style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                items: options
                    .map((c) => DropdownMenuItem(value: c, child: Text(_regionDisplay(c))))
                    .toList(),
                onChanged: (next) {
                  if (next != null) {
                    app.setWatchRegion(next);
                    _load(next);
                  }
                },
              ),
            ],
          ),
          const Divider(height: 20),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(minHeight: 3),
            )
          else if (_error)
            const Text(
              'Streaming availability is currently unavailable.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            )
          else if (buckets.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No streaming, rent, or buy providers listed in ${_regionDisplay(region)}.',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                if ((_data?.availableRegions ?? []).isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Available in:',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                      ..._data!.availableRegions.take(6).map(
                            (code) => ActionChip(
                              label: Text(code, style: const TextStyle(fontSize: 11)),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                app.setWatchRegion(code);
                                _load(code);
                              },
                            ),
                          ),
                    ],
                  ),
                ],
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...buckets.map((bucket) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bucket.label.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: bucket.items.map((p) {
                              final logoUrl = AppConfig.tmdbImageUrl(p.logoPath, size: 'w92');
                              final href = _resolveProviderUrl(
                                p.providerName,
                                widget.title,
                                _data?.link,
                              );
                              final isSubscribed = subscribedIds.contains(p.providerId);
                              return InkWell(
                                onTap: href != null ? () => _openUrl(href) : null,
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSubscribed
                                        ? AppColors.emerald.withValues(alpha: 0.14)
                                        : AppColors.surfaceMuted,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSubscribed
                                          ? AppColors.emerald.withValues(alpha: 0.6)
                                          : AppColors.borderStrong,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (logoUrl != null) ...[
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(6),
                                          child: CachedNetworkImage(
                                            imageUrl: logoUrl,
                                            width: 24,
                                            height: 24,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      Text(
                                        p.providerName,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (isSubscribed) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: AppColors.emerald.withValues(alpha: 0.25),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Text(
                                            'Plan',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.emeraldLight,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (href != null) ...[
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.open_in_new,
                                          size: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    )),
                if (_data?.link != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _openUrl(_data!.link),
                      icon: const Icon(Icons.open_in_new, size: 13),
                      label: const Text('View on TMDB / JustWatch', style: TextStyle(fontSize: 11)),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
