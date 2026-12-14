import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  String? _busyKey;
  String? _error;
  String? _notice;

  Future<void> _toggleSetting({
    required String key,
    bool? notifyNewEpisodes,
    bool? notifyMovieReleases,
  }) async {
    if (_busyKey != null) return;
    setState(() {
      _busyKey = key;
      _error = null;
      _notice = null;
    });
    try {
      final app = AppStateScope.of(context);
      final updated = await app.api.updateMe(
        notifyNewEpisodes: notifyNewEpisodes,
        notifyMovieReleases: notifyMovieReleases,
      );
      app.setUser(updated);
      if (mounted) {
        setState(() => _notice = 'Notification settings updated.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = ApiException.readable(e));
      }
    } finally {
      if (mounted) setState(() => _busyKey = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final app = AppStateScope.of(context);
    final user = app.user;
    final pad = MediaQuery.paddingOf(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const LiquidGlassAppBar(title: Text('Notification Settings')),
      body: LiquidGlassBackground(
        child: user == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Sign in from the More tab to configure release alerts.',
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
                  if (_notice != null) ...[
                    GlassCard(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        _notice!,
                        style: TextStyle(color: c.emeraldAccent, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  GlassSection(
                    children: [
                      SwitchListTile.adaptive(
                        secondary: Icon(Icons.tv_outlined, color: c.indigoAccent),
                        title: const Text(
                          'New Episode Alerts',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Alert when a tracked or watchlisted show airs a new episode (excludes dropped shows)',
                          style: TextStyle(fontSize: 12, color: c.textSecondary),
                        ),
                        value: user.notifyNewEpisodes,
                        onChanged: _busyKey != null
                            ? null
                            : (val) => _toggleSetting(
                                  key: 'episodes',
                                  notifyNewEpisodes: val,
                                ),
                      ),
                      SwitchListTile.adaptive(
                        secondary: Icon(Icons.movie_outlined, color: c.cyanAccent),
                        title: const Text(
                          'Movie Release Alerts',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Alert when a watchlisted movie reaches its release date',
                          style: TextStyle(fontSize: 12, color: c.textSecondary),
                        ),
                        value: user.notifyMovieReleases,
                        onChanged: _busyKey != null
                            ? null
                            : (val) => _toggleSetting(
                                  key: 'movies',
                                  notifyMovieReleases: val,
                                ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
