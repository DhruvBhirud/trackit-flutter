import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/shimmer.dart';
import 'auth_screens.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  UserStats? _stats;
  bool _loading = true;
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
      final res = await app.api.getStats();
      if (mounted) setState(() => _stats = res);
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.readable(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final stats = _stats;
    final hours = (stats?.totalWatchMinutes ?? 0) ~/ 60;
    final mins = (stats?.totalWatchMinutes ?? 0) % 60;

    return Scaffold(
      appBar: const LiquidGlassAppBar(title: Text('Watch Stats')),
      body: app.user == null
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
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text(
                        'Lifetime Statistics',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 14),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.4,
                        children: [
                          _statTile('Total Watch Time', '${hours}h ${mins}m', Icons.schedule, AppColors.indigoLight),
                          _statTile('Episodes Watched', '${stats?.episodesWatched ?? 0}', Icons.tv, AppColors.cyanLight),
                          _statTile('Movies Watched', '${stats?.moviesWatched ?? 0}', Icons.movie_outlined, AppColors.emeraldLight),
                          _statTile('Shows Completed', '${stats?.showsCompleted ?? 0}', Icons.check_circle_outline, AppColors.amberLight),
                          _statTile('Shows Watching', '${stats?.showsWatching ?? 0}', Icons.play_arrow, AppColors.indigoLight),
                          _statTile('Ratings · Watchlist', '${stats?.ratingsCount ?? 0} · ${stats?.watchlistCount ?? 0}', Icons.star_outline, AppColors.amberLight),
                        ],
                      ),
                    ],
                  ),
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
