import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/shimmer.dart';
import 'activate_device_screen.dart';
import 'auth_screens.dart';

class ApiAppsScreen extends StatefulWidget {
  const ApiAppsScreen({super.key});

  @override
  State<ApiAppsScreen> createState() => _ApiAppsScreenState();
}

class _ApiAppsScreenState extends State<ApiAppsScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _urisCtrl = TextEditingController();

  List<OAuthClientModel> _apps = const [];
  bool _loading = true;
  bool _creating = false;
  String? _error;
  OAuthClientModel? _justCreated;
  final BusyTracker<String> _deletingIds = BusyTracker<String>();
  bool _loadedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      _loadApps();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _urisCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await app.api.getOAuthApps();
      if (mounted) {
        setState(() {
          _apps = res.items;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.readable(e);
          _loading = false;
        });
      }
    }
  }

  void _showSnack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.rose : AppColors.emerald,
      ),
    );
  }

  Future<void> _createApp() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showSnack('Application name is required', error: true);
      return;
    }
    final uris = _urisCtrl.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    setState(() => _creating = true);
    try {
      final created = await AppStateScope.of(context).api.createOAuthApp(
            name: name,
            description: _descCtrl.text.trim(),
            redirectUris: uris,
          );
      _nameCtrl.clear();
      _descCtrl.clear();
      _urisCtrl.clear();
      if (mounted) {
        setState(() {
          _justCreated = created;
          _apps = [created, ..._apps];
        });
      }
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _deleteApp(OAuthClientModel client) async {
    if (_deletingIds.has(client.clientId)) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Delete API App?',
      description: 'Revoke "${client.name}" (${client.clientId})?',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (!ok || !mounted) return;

    setState(() => _deletingIds.add(client.clientId));
    try {
      await AppStateScope.of(context).api.deleteOAuthApp(client.clientId);
      if (mounted) {
        setState(() {
          _apps = _apps.where((a) => a.clientId != client.clientId).toList();
          if (_justCreated?.clientId == client.clientId) _justCreated = null;
        });
      }
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _deletingIds.remove(client.clientId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('API Apps (OAuth & Trakt)')),
      body: !app.isLoggedIn
          ? Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                child: const Text('Sign In to Manage API Apps'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Trakt-Compatible API & Device Auth',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Base URL: ${app.apiBaseUrl}\nUse your Client ID as trakt-api-key header for Plex, Kodi, or custom scrobblers.',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ActivateDeviceScreen()),
                        ),
                        icon: const Icon(Icons.devices, size: 16),
                        label: const Text('Activate Device Code'),
                      ),
                    ],
                  ),
                ),
                if (_justCreated != null && _justCreated!.clientSecret != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.emerald.withValues(alpha: 0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Copy your Client Secret now (shown once):',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emeraldLight,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          'Client ID: ${_justCreated!.clientId}\nSecret: ${_justCreated!.clientSecret}',
                          style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                        ),
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: _justCreated!.clientSecret!),
                            );
                            _showSnack('Client secret copied');
                          },
                          icon: const Icon(Icons.copy, size: 15),
                          label: const Text('Copy Secret'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Create New Application',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(labelText: 'Application Name'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _descCtrl,
                        decoration: const InputDecoration(labelText: 'Description (optional)'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _urisCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Redirect URIs (one per line)',
                          hintText: 'https://example.com/callback',
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _creating ? null : _createApp,
                        child: Text(_creating ? 'Creating...' : 'Create Application'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Your Applications',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                if (_loading)
                  const ShimmerListSkeleton(itemCount: 3, padding: EdgeInsets.zero)
                else if (_error != null)
                  Text(_error!, style: const TextStyle(color: AppColors.roseLight))
                else if (_apps.isEmpty)
                  const Text(
                    'No OAuth applications created yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  for (final client in _apps)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  client.name,
                                  style: const TextStyle(
                                      fontSize: 15, fontWeight: FontWeight.w700),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    size: 18, color: AppColors.roseLight),
                                onPressed: _deletingIds.has(client.clientId)
                                    ? null
                                    : () => _deleteApp(client),
                              ),
                            ],
                          ),
                          if (client.description.isNotEmpty)
                            Text(
                              client.description,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textSecondary),
                            ),
                          const SizedBox(height: 4),
                          SelectableText(
                            'Client ID: ${client.clientId}',
                            style: const TextStyle(fontSize: 12, color: AppColors.indigoLight),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
    );
  }
}
