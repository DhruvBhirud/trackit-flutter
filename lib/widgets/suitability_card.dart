import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'liquid_glass.dart';

class ContentSuitabilityPanel extends StatefulWidget {
  final String mediaType; // 'movie' | 'show'
  final int itemId;
  final int? season;
  final int? episode;
  final String region;
  final bool compact;

  const ContentSuitabilityPanel({
    super.key,
    required this.mediaType,
    required this.itemId,
    this.season,
    this.episode,
    this.region = 'US',
    this.compact = false,
  });

  @override
  State<ContentSuitabilityPanel> createState() => _ContentSuitabilityPanelState();
}

class _ContentSuitabilityPanelState extends State<ContentSuitabilityPanel> {
  ContentSuitability? _data;
  bool _revealed = false;
  bool _loading = false;
  String? _error;

  Future<void> _toggleReveal() async {
    if (_revealed) {
      setState(() => _revealed = false);
      return;
    }
    if (_data != null) {
      setState(() => _revealed = true);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = AppStateScope.of(context).api;
      final res = widget.mediaType == 'movie'
          ? await api.getMovieSuitability(widget.itemId, region: widget.region)
          : await api.getShowSuitability(
              widget.itemId,
              region: widget.region,
              season: widget.season,
              episode: widget.episode,
            );
      if (mounted) {
        setState(() {
          _data = res;
          _revealed = true;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.readable(e);
          _revealed = true;
          _loading = false;
        });
      }
    }
  }

  ({Color accent, IconData icon}) _verdictStyle(AppPalette c, String verdict) {
    switch (verdict) {
      case 'safe':
        return (accent: c.emeraldAccent, icon: Icons.verified_user_outlined);
      case 'unsafe':
        return (accent: c.roseAccent, icon: Icons.gpp_bad_outlined);
      case 'caution':
        return (accent: c.amberAccent, icon: Icons.warning_amber_rounded);
      default:
        return (accent: c.textSecondary, icon: Icons.shield_outlined);
    }
  }

  Widget _buildResultBox(AppPalette c, ContentSuitability data) {
    final style = _verdictStyle(c, data.verdict);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: style.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: style.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(style.icon, size: 18, color: style.accent),
              Text(
                data.verdictLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: style.accent,
                ),
              ),
              if (data.certification != null && data.certification!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.surfaceMuted,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '${data.certificationCountry} · ${data.certification}',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                ),
              if (data.sources.isNotEmpty)
                Text(
                  data.sources
                      .map((s) => s == 'dtdd' ? 'DoesTheDogDie' : 'TMDB')
                      .join(' + '),
                  style: TextStyle(fontSize: 10, color: c.textMuted),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (data.warnings.isEmpty)
            Text(
              'No major nudity, gore, or trigger warnings flagged.',
              style: TextStyle(fontSize: 12, color: c.textSecondary),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final w in data.warnings)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (w.severity == 'severe'
                              ? AppColors.rose
                              : w.severity == 'moderate'
                                  ? AppColors.amber
                                  : c.surfaceMuted)
                          .withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: (w.severity == 'severe'
                                ? c.roseAccent
                                : w.severity == 'moderate'
                                    ? c.amberAccent
                                    : c.border)
                            .withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      w.yesVotes > 0
                          ? '${w.label} (${w.yesVotes} yes / ${w.noVotes} no)'
                          : w.label,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    if (widget.compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(
            onPressed: _loading ? null : _toggleReveal,
            icon: Icon(
              _revealed ? Icons.visibility_off_outlined : Icons.shield_outlined,
              size: 14,
              color: _revealed ? c.textSecondary : c.amberAccent,
            ),
            label: Text(
              _loading ? 'Checking...' : (_revealed ? 'Hide Warnings' : 'Warnings'),
              style: const TextStyle(fontSize: 11),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          if (_revealed) ...[
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _error!,
                  style: TextStyle(fontSize: 11, color: c.roseAccent),
                ),
              )
            else if (_data != null)
              _buildResultBox(c, _data!),
          ],
        ],
      );
    }

    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, size: 18, color: c.amberAccent),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Parent-Safe & Content Warnings',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _loading ? null : _toggleReveal,
                icon: Icon(
                  _revealed ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 15,
                  color: _revealed ? c.textSecondary : c.amberAccent,
                ),
                label: Text(
                  _loading ? 'Checking...' : (_revealed ? 'Hide' : 'Reveal'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap Reveal to check age rating and nudity/gore/trigger alerts on demand.',
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          if (_revealed) ...[
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _error!,
                  style: TextStyle(fontSize: 12, color: c.roseAccent),
                ),
              )
            else if (_data != null)
              _buildResultBox(c, _data!),
          ],
        ],
      ),
    );
  }
}
