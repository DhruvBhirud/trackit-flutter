import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import 'auth_screens.dart';

class TmdbSettingsScreen extends StatefulWidget {
  const TmdbSettingsScreen({super.key});

  @override
  State<TmdbSettingsScreen> createState() => _TmdbSettingsScreenState();
}

class _TmdbSettingsScreenState extends State<TmdbSettingsScreen> {
  final TextEditingController _keyController = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  bool _testing = false;
  bool _removing = false;
  String? _statusMessage;
  bool? _statusSuccess;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    final trimmed = _keyController.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _statusMessage = 'Enter a TMDB v3 API key or v4 Read Access Token first.';
        _statusSuccess = false;
      });
      return;
    }
    setState(() {
      _saving = true;
      _statusMessage = null;
    });
    try {
      final app = AppStateScope.of(context);
      final updated = await app.api.updateMe(
        tmdbApiKey: trimmed,
        setTmdbApiKey: true,
      );
      app.setUser(updated);
      _keyController.clear();
      if (mounted) {
        setState(() {
          _statusMessage = 'Custom TMDB key saved. Your account now uses your key.';
          _statusSuccess = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = ApiException.readable(e);
          _statusSuccess = false;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _testKey() async {
    final trimmed = _keyController.text.trim();
    setState(() {
      _testing = true;
      _statusMessage = null;
    });
    try {
      final app = AppStateScope.of(context);
      final res = await app.api.testTmdbKey(
        apiKey: trimmed.isEmpty ? null : trimmed,
      );
      if (mounted) {
        setState(() {
          _statusMessage = res.detail;
          _statusSuccess = res.valid;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = ApiException.readable(e);
          _statusSuccess = false;
        });
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _removeKey() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Remove Custom TMDB Key?',
      description: 'Your account will revert to using the shared server TMDB API key.',
      confirmLabel: 'Remove Key',
      danger: true,
    );
    if (!ok || !mounted) return;

    setState(() {
      _removing = true;
      _statusMessage = null;
    });
    try {
      final app = AppStateScope.of(context);
      final updated = await app.api.updateMe(
        tmdbApiKey: null,
        setTmdbApiKey: true,
      );
      app.setUser(updated);
      if (mounted) {
        setState(() {
          _statusMessage = 'Custom TMDB key removed. Switched back to server default.';
          _statusSuccess = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = ApiException.readable(e);
          _statusSuccess = false;
        });
      }
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final user = app.user;

    return Scaffold(
      appBar: AppBar(title: const Text('TMDB API Key')),
      body: user == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Sign in to configure a personal TMDB API key.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                      child: const Text('Sign In'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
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
                          Icon(
                            user.hasCustomTmdbApiKey ? Icons.verified_user : Icons.cloud_done_outlined,
                            color: user.hasCustomTmdbApiKey
                                ? AppColors.emeraldLight
                                : AppColors.indigoLight,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            user.hasCustomTmdbApiKey
                                ? 'Active: Personal TMDB Key'
                                : 'Active: Server Default TMDB Key',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        user.hasCustomTmdbApiKey
                            ? 'Stored key: ${user.tmdbApiKeyMasked ?? 'Configured'}. If your key is expired, rate-limited, or rejected by TMDB, requests automatically fall back to the server default key.'
                            : 'You are currently using the shared server TMDB key. Optionally store your own free v3 API Key or v4 Read Access Token below.',
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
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
                      Text(
                        user.hasCustomTmdbApiKey ? 'Replace Custom Key' : 'Add Custom TMDB Key',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _keyController,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'TMDB v3 API Key or v4 Read Access Token',
                          hintText: 'Paste key or Bearer token...',
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                      if (_statusMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (_statusSuccess == true ? AppColors.emerald : AppColors.rose)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: (_statusSuccess == true ? AppColors.emerald : AppColors.rose)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            _statusMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: _statusSuccess == true
                                  ? AppColors.emeraldLight
                                  : AppColors.roseLight,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: _saving ? null : _saveKey,
                            icon: const Icon(Icons.save_outlined, size: 16),
                            label: Text(_saving ? 'Saving...' : 'Save Key'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _testing ? null : _testKey,
                            icon: const Icon(Icons.bolt, size: 16),
                            label: Text(
                              _testing
                                  ? 'Testing...'
                                  : (_keyController.text.trim().isNotEmpty
                                      ? 'Test Entered Key'
                                      : 'Test Active Key'),
                            ),
                          ),
                          if (user.hasCustomTmdbApiKey)
                            OutlinedButton.icon(
                              onPressed: _removing ? null : _removeKey,
                              icon: const Icon(Icons.delete_outline,
                                  size: 16, color: AppColors.roseLight),
                              label: Text(
                                _removing ? 'Removing...' : 'Use Default',
                                style: const TextStyle(color: AppColors.roseLight),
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
