import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/shimmer.dart';

class SubscriptionSettingsScreen extends StatefulWidget {
  const SubscriptionSettingsScreen({super.key});

  @override
  State<SubscriptionSettingsScreen> createState() => _SubscriptionSettingsScreenState();
}

class _SubscriptionSettingsScreenState extends State<SubscriptionSettingsScreen> {
  static const _regions = [
    ('US', 'US — United States'),
    ('IN', 'IN — India'),
    ('GB', 'GB — United Kingdom'),
    ('CA', 'CA — Canada'),
    ('AU', 'AU — Australia'),
    ('DE', 'DE — Germany'),
    ('FR', 'FR — France'),
    ('JP', 'JP — Japan'),
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  late String _region;
  List<WatchProviderItem> _selected = [];
  List<WatchProviderItem> _catalog = const [];
  bool _loadingCatalog = true;
  bool _saving = false;
  bool _initialized = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final app = AppStateScope.of(context);
      _region = (app.user?.watchRegion.isNotEmpty == true)
          ? app.user!.watchRegion
          : app.watchRegion;
      _selected = List<WatchProviderItem>.from(
        app.user?.streamingSubscriptions ?? const <WatchProviderItem>[],
      );
      _loadProviders();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProviders() async {
    setState(() {
      _loadingCatalog = true;
      _error = null;
    });
    try {
      final list = await AppStateScope.of(context).api.getWatchProviderCatalog(region: _region);
      if (mounted) {
        setState(() {
          _catalog = list;
          _loadingCatalog = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.readable(e);
          _loadingCatalog = false;
        });
      }
    }
  }

  void _toggleProvider(WatchProviderItem item) {
    setState(() {
      final exists = _selected.any((s) => s.providerId == item.providerId);
      if (exists) {
        _selected = _selected.where((s) => s.providerId != item.providerId).toList();
      } else {
        _selected = [..._selected, item];
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final app = AppStateScope.of(context);
      final updated = await app.api.updateMe(
        watchRegion: _region,
        streamingSubscriptions: _selected,
      );
      app.setUser(updated);
      await app.setWatchRegion(_region);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Streaming subscriptions saved'),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.readable(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final c = context.palette;
    final pad = MediaQuery.paddingOf(context);
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _catalog
        : _catalog.where((p) => p.providerName.toLowerCase().contains(query)).toList();
    final selectedIds = _selected.map((s) => s.providerId).toSet();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: const Text('Subscriptions'),
        actions: [
          if (app.isLoggedIn)
            TextButton(
              onPressed: _saving ? null : _save,
              child: Text(
                _saving ? 'Saving...' : 'Save',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
      body: LiquidGlassBackground(
        child: !app.isLoggedIn
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Sign in from the More tab to save your streaming subscriptions.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.textSecondary),
                  ),
                ),
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  pad.top + kToolbarHeight + 12,
                  16,
                  pad.bottom + 24,
                ),
                children: [
                  if (_error != null) ...[
                    GlassCard(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        _error!,
                        style: TextStyle(color: c.roseAccent, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  GlassCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Active Subscriptions (${_selected.length})',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                            ),
                            DropdownButton<String>(
                              value: _regions.any((r) => r.$1 == _region) ? _region : 'US',
                              dropdownColor: c.surface,
                              underline: const SizedBox.shrink(),
                              style: TextStyle(fontSize: 12, color: c.textPrimary),
                              items: _regions
                                  .map((r) => DropdownMenuItem(value: r.$1, child: Text(r.$2)))
                                  .toList(),
                              onChanged: (next) {
                                if (next == null) return;
                                setState(() => _region = next);
                                _loadProviders();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_selected.isEmpty)
                          Text(
                            'Tap streaming services below (Netflix, JioHotstar, Prime Video, etc.) to highlight titles you can watch immediately.',
                            style: TextStyle(fontSize: 12, color: c.textSecondary),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final s in _selected)
                                InputChip(
                                  avatar: AppConfig.tmdbImageUrl(s.logoPath, size: 'w92') != null
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(4),
                                          child: CachedNetworkImage(
                                            imageUrl:
                                                AppConfig.tmdbImageUrl(s.logoPath, size: 'w92')!,
                                            width: 20,
                                            height: 20,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : null,
                                  label: Text(s.providerName, style: const TextStyle(fontSize: 12)),
                                  onDeleted: () => _toggleProvider(s),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search Netflix, Hotstar, Prime...',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loadingCatalog)
                    const ShimmerListSkeleton(itemCount: 4)
                  else
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final p in filtered)
                          _ProviderTile(
                            provider: p,
                            selected: selectedIds.contains(p.providerId),
                            onTap: () => _toggleProvider(p),
                          ),
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}

class _ProviderTile extends StatelessWidget {
  final WatchProviderItem provider;
  final bool selected;
  final VoidCallback onTap;

  const _ProviderTile({
    required this.provider,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final logoUrl = AppConfig.tmdbImageUrl(provider.logoPath, size: 'w92');
    final tileWidth = (MediaQuery.sizeOf(context).width - 42) / 2;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: tileWidth,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.indigo.withValues(alpha: c.isDark ? 0.22 : 0.14)
              : c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? c.indigoAccent : c.border,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: logoUrl != null
                  ? CachedNetworkImage(
                      imageUrl: logoUrl,
                      width: 30,
                      height: 30,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 30,
                      height: 30,
                      color: c.surfaceMuted,
                      child: const Icon(Icons.tv, size: 16),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                provider.providerName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? (c.isDark ? Colors.white : c.indigoAccent)
                      : c.textSecondary,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_circle, size: 16, color: c.indigoAccent),
          ],
        ),
      ),
    );
  }
}
