import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/server_url_dialog.dart';
import 'activate_device_screen.dart';
import 'auth_screens.dart';
import 'calendar_screen.dart';
import 'community_screen.dart';
import 'history_screen.dart';
import 'lists_screen.dart';
import 'public_profile_screen.dart';
import 'settings_api_apps_screen.dart';
import 'settings_backup_screen.dart';
import 'settings_notifications_screen.dart';
import 'settings_subscriptions_screen.dart';
import 'settings_tmdb_screen.dart';
import 'stats_screen.dart';

class MoreScreen extends StatelessWidget {
  final ScrollController? scrollController;

  const MoreScreen({super.key, this.scrollController});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final app = AppStateScope.of(context);
    final user = app.user;
    final pad = MediaQuery.paddingOf(context);
    final themeLabel = switch (app.themeMode) {
      ThemeMode.dark => 'Dark',
      ThemeMode.light => 'Light',
      ThemeMode.system => 'Device Settings',
    };

    return ListView(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(16, pad.top + 12, 16, pad.bottom + 24),
      children: [
        // Account card
        GlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: user == null
              ? Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: c.surfaceMuted,
                      child: Icon(Icons.person_outline, color: c.textSecondary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Not signed in',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          Text(
                            'Sign in to sync shows, movies, and community',
                            style: TextStyle(fontSize: 12, color: c.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                      child: const Text('Sign In'),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.indigo.withValues(alpha: 0.75),
                            AppColors.cyan.withValues(alpha: 0.55),
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                          width: 1.0,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        (user.displayName.isNotEmpty ? user.displayName : user.username)[0]
                            .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName.isNotEmpty ? user.displayName : user.username,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@${user.username} · ${user.isPrivate ? 'Private' : 'Public'}',
                            style: TextStyle(fontSize: 12, color: c.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PublicProfileScreen(username: user.username),
                        ),
                      ),
                      child: const Text('Profile', style: TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.only(left: 14, bottom: 8),
          child: Text(
            'SOCIAL & INSIGHTS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: c.textSecondary,
            ),
          ),
        ),
        GlassSection(
          children: [
            _MenuTile(
              icon: CupertinoIcons.list_bullet_below_rectangle,
              badgeColor: const Color(0xFFEC4899),
              title: 'Custom Lists',
              subtitle: 'Watch orders, themed collections & public lists',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ListsScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.calendar,
              badgeColor: AppColors.cyan,
              title: 'Airing Calendar',
              subtitle: 'Schedule for upcoming episodes, movie releases & .ics sync',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CalendarScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.clock,
              badgeColor: const Color(0xFF6366F1),
              title: 'Watch History',
              subtitle: 'Chronological timeline, edit watch dates, or remove plays',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.person_2,
              badgeColor: AppColors.indigo,
              title: 'Community',
              subtitle: 'Activity feed, discover people, followers & requests',
              badgeCount: app.badgeTotal,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CommunityScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.chart_bar,
              badgeColor: AppColors.emerald,
              title: 'Watch Stats',
              subtitle: 'Movies, episodes, total watch time, ratings',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StatsScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.only(left: 14, bottom: 8),
          child: Text(
            'SETTINGS & INTEGRATIONS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: c.textSecondary,
            ),
          ),
        ),
        GlassSection(
          children: [
            _MenuTile(
              icon: CupertinoIcons.paintbrush,
              badgeColor: AppColors.indigo,
              title: 'Theme ($themeLabel)',
              subtitle: 'Light, Dark, or follow Device Settings',
              onTap: () => _pickThemeMode(context, app),
            ),
            _MenuTile(
              icon: CupertinoIcons.play_rectangle,
              badgeColor: AppColors.emerald,
              title: 'Streaming Subscriptions',
              subtitle: (user?.streamingSubscriptions.isNotEmpty == true)
                  ? '${user!.streamingSubscriptions.length} selected (${user.streamingSubscriptions.take(3).map((s) => s.providerName).join(', ')})'
                  : 'Select Netflix, JioHotstar, Prime Video, etc.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SubscriptionSettingsScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.bell,
              badgeColor: AppColors.indigo,
              title: 'Notification Settings',
              subtitle: 'Toggle new episode & movie release alerts',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.lock,
              badgeColor: AppColors.amber,
              title: 'TMDB API Key',
              subtitle: user?.hasCustomTmdbApiKey == true
                  ? 'Personal key active (with server fallback)'
                  : 'Using server default · Optional personal key',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TmdbSettingsScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.cloud_download,
              badgeColor: AppColors.cyan,
              title: 'Backup & Restore',
              subtitle: 'Export TrackIT JSON, import TV Time CSV/ZIP',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BackupSettingsScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.cube,
              badgeColor: const Color(0xFF7C3AED),
              title: 'API Apps (OAuth & Trakt)',
              subtitle: 'Client credentials for scrobblers and external integrations',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ApiAppsScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.tv,
              badgeColor: const Color(0xFF2563EB),
              title: 'Activate Device',
              subtitle: 'Authorize a TV or third-party app with a device code',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ActivateDeviceScreen()),
              ),
            ),
            _MenuTile(
              icon: CupertinoIcons.globe,
              badgeColor: const Color(0xFF0D9488),
              title: 'Streaming Region (${app.watchRegion})',
              subtitle: 'Default region for "Where to Watch" providers',
              onTap: () => _pickRegion(context, app),
            ),
            _MenuTile(
              icon: CupertinoIcons.layers,
              badgeColor: c.textMuted,
              title: 'Backend Server URL',
              subtitle: app.apiBaseUrl,
              onTap: () => showServerUrlDialog(context, app),
            ),
          ],
        ),
        if (user != null) ...[
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.rose.withValues(alpha: 0.12),
              side: BorderSide(color: AppColors.rose.withValues(alpha: 0.35)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Sign Out?',
                description: 'You can sign back in anytime.',
                confirmLabel: 'Sign Out',
                danger: true,
              );
              if (ok) await app.logout();
            },
            icon: Icon(CupertinoIcons.square_arrow_right, size: 18, color: c.roseAccent),
            label: Text(
              'Sign Out',
              style: TextStyle(color: c.roseAccent, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pickThemeMode(BuildContext context, AppState app) async {
    const options = [
      (ThemeMode.dark, 'Dark', 'Sober black & dark charcoal surfaces', CupertinoIcons.moon_fill),
      (ThemeMode.light, 'Light', 'Clean bright white & slate surfaces', CupertinoIcons.sun_max_fill),
      (
        ThemeMode.system,
        'Device Settings',
        'Automatically match your device appearance',
        CupertinoIcons.device_phone_portrait,
      ),
    ];
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: LiquidGlass(
            borderRadius: 26,
            blur: 24,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ctx.palette.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Appearance',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final opt in options)
                  ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Icon(opt.$4, size: 19, color: ctx.palette.indigoAccent),
                    title: Text(opt.$2, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      opt.$3,
                      style: TextStyle(fontSize: 12, color: ctx.palette.textSecondary),
                    ),
                    trailing: app.themeMode == opt.$1
                        ? Icon(
                            CupertinoIcons.checkmark_alt,
                            color: ctx.palette.indigoAccent,
                            size: 18,
                          )
                        : null,
                    onTap: () => Navigator.of(ctx).pop(opt.$1),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selected != null) {
      await app.setThemeMode(selected);
    }
  }

  Future<void> _pickRegion(BuildContext context, AppState app) async {
    const regions = [
      ('US', 'United States (US)'),
      ('IN', 'India (IN)'),
      ('GB', 'United Kingdom (GB)'),
      ('CA', 'Canada (CA)'),
      ('AU', 'Australia (AU)'),
      ('DE', 'Germany (DE)'),
      ('FR', 'France (FR)'),
      ('JP', 'Japan (JP)'),
    ];
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: LiquidGlass(
            borderRadius: 26,
            blur: 28,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Default Streaming Region',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final r in regions)
                          ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            title: Text(r.$2, style: const TextStyle(fontSize: 14)),
                            trailing: app.watchRegion == r.$1
                                ? Icon(
                                    CupertinoIcons.checkmark_alt,
                                    color: ctx.palette.indigoAccent,
                                    size: 18,
                                  )
                                : null,
                            onTap: () => Navigator.of(ctx).pop(r.$1),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selected != null) {
      await app.setWatchRegion(selected);
    }
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final int badgeCount;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: c.isDark ? 0.24 : 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: badgeColor.withValues(alpha: c.isDark ? 0.45 : 0.35),
                  width: 0.7,
                ),
              ),
              child: Icon(icon, size: 17, color: c.isDark ? Colors.white : badgeColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                ],
              ),
            ),
            if (badgeCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: AppColors.rose,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            Icon(CupertinoIcons.chevron_forward, size: 16, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}
