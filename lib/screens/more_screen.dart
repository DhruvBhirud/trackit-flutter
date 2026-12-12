import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import 'activate_device_screen.dart';
import 'auth_screens.dart';
import 'community_screen.dart';
import 'public_profile_screen.dart';
import 'settings_api_apps_screen.dart';
import 'settings_backup_screen.dart';
import 'settings_tmdb_screen.dart';
import 'stats_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  Future<void> _editServerUrl(BuildContext context, AppState app) async {
    final ctrl = TextEditingController(text: app.apiBaseUrl);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Server API URL'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Backend Base URL',
            hintText: 'http://192.168.1.50:8000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (saved != null && saved.isNotEmpty) {
      await app.setServerUrl(saved);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('API URL updated to ${app.apiBaseUrl}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final user = app.user;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Account card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: user == null
              ? Row(
                  children: [
                    const CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.surfaceMuted,
                      child: Icon(Icons.person_outline, color: AppColors.textSecondary),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Not signed in',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          Text(
                            'Sign in to sync shows, movies, and community',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.indigo.withValues(alpha: 0.25),
                      child: Text(
                        (user.displayName.isNotEmpty ? user.displayName : user.username)[0]
                            .toUpperCase(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.indigoLight,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName.isNotEmpty ? user.displayName : user.username,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '@${user.username} · ${user.isPrivate ? 'Private' : 'Public'}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PublicProfileScreen(username: user.username),
                        ),
                      ),
                      child: const Text('Profile'),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Social & Insights',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        _MenuTile(
          icon: Icons.people_outline,
          title: 'Community',
          subtitle: 'Activity feed, discover people, followers & requests',
          badgeCount: app.badgeTotal,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CommunityScreen()),
          ),
        ),
        _MenuTile(
          icon: Icons.bar_chart_rounded,
          title: 'Watch Stats',
          subtitle: 'Movies, episodes, total watch time, ratings',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const StatsScreen()),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Settings & Integrations',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        _MenuTile(
          icon: Icons.vpn_key_outlined,
          title: 'TMDB API Key',
          subtitle: user?.hasCustomTmdbApiKey == true
              ? 'Personal key active (with server fallback)'
              : 'Using server default · Optional personal key',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TmdbSettingsScreen()),
          ),
        ),
        _MenuTile(
          icon: Icons.backup_outlined,
          title: 'Backup & Restore',
          subtitle: 'Export TrackIT JSON, import TV Time CSV/ZIP',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BackupSettingsScreen()),
          ),
        ),
        _MenuTile(
          icon: Icons.extension_outlined,
          title: 'API Apps (OAuth & Trakt)',
          subtitle: 'Client credentials for scrobblers and external integrations',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ApiAppsScreen()),
          ),
        ),
        _MenuTile(
          icon: Icons.devices,
          title: 'Activate Device',
          subtitle: 'Authorize a TV or third-party app with a device code',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ActivateDeviceScreen()),
          ),
        ),
        _MenuTile(
          icon: Icons.public,
          title: 'Streaming Region (${app.watchRegion})',
          subtitle: 'Default region for "Where to Watch" providers',
          onTap: () async {
            final selected = await showDialog<String>(
              context: context,
              builder: (ctx) => SimpleDialog(
                title: const Text('Default Streaming Region'),
                children: [
                  for (final r in const [
                    ('US', 'United States (US)'),
                    ('IN', 'India (IN)'),
                    ('GB', 'United Kingdom (GB)'),
                    ('CA', 'Canada (CA)'),
                    ('AU', 'Australia (AU)'),
                    ('DE', 'Germany (DE)'),
                    ('FR', 'France (FR)'),
                    ('JP', 'Japan (JP)'),
                  ])
                    SimpleDialogOption(
                      onPressed: () => Navigator.of(ctx).pop(r.$1),
                      child: Text(r.$2),
                    ),
                ],
              ),
            );
            if (selected != null) {
              await app.setWatchRegion(selected);
            }
          },
        ),
        _MenuTile(
          icon: Icons.dns_outlined,
          title: 'Backend Server URL',
          subtitle: app.apiBaseUrl,
          onTap: () => _editServerUrl(context, app),
        ),
        if (user != null) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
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
            icon: const Icon(Icons.logout, size: 18, color: AppColors.roseLight),
            label: const Text('Sign Out', style: TextStyle(color: AppColors.roseLight)),
          ),
        ],
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int badgeCount;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(icon, size: 22, color: AppColors.indigoLight),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
