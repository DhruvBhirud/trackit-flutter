import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'auth_screens.dart';

class BackupSettingsScreen extends StatefulWidget {
  const BackupSettingsScreen({super.key});

  @override
  State<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends State<BackupSettingsScreen> {
  List<BackupJob> _jobs = const [];
  bool _loadingJobs = true;
  bool _exporting = false;
  bool _importingTvTime = false;
  bool _restoringJson = false;
  bool _skipDuplicates = true;
  String? _error;
  Timer? _pollTimer;
  final Set<String> _expandedNotFoundIds = <String>{};
  bool _loadedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      _loadJobs();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadJobs({bool quiet = false}) async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      if (mounted) {
        setState(() {
          _loadingJobs = false;
          _jobs = const [];
        });
      }
      return;
    }
    if (!quiet) {
      setState(() {
        _loadingJobs = true;
        _error = null;
      });
    }
    try {
      final res = await app.api.getBackupJobs();
      if (!mounted) return;
      setState(() {
        _jobs = res;
        _loadingJobs = false;
      });
      _syncPolling(res);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.readable(e);
          _loadingJobs = false;
        });
      }
    }
  }

  void _syncPolling(List<BackupJob> jobs) {
    final hasActive = jobs.any((j) => j.isActive);
    if (hasActive && (_pollTimer == null || !_pollTimer!.isActive)) {
      _pollTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
        _loadJobs(quiet: true);
      });
    } else if (!hasActive) {
      _pollTimer?.cancel();
      _pollTimer = null;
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

  Future<void> _exportJson() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final bytes = await AppStateScope.of(context).api.exportJsonBackupBytes();
      final dir = await getTemporaryDirectory();
      final ts = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final file = File('${dir.path}/trackit-backup-$ts.json');
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/json')],
        subject: 'TrackIT Backup JSON',
      );
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _importTvTime() async {
    if (_importingTvTime) return;
    final picked = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: const ['csv', 'zip'],
    );
    if (picked == null || picked.files.isEmpty || !mounted) return;

    setState(() => _importingTvTime = true);
    try {
      final files = <({String name, Uint8List bytes})>[];
      for (final f in picked.files) {
        final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
        if (bytes != null) {
          files.add((name: f.name, bytes: bytes));
        }
      }
      if (files.isEmpty) {
        _showSnack('Could not read selected files.', error: true);
        return;
      }
      if (!mounted) return;
      final job = await AppStateScope.of(context).api.importTvTimeFiles(
            files,
            skipDuplicates: _skipDuplicates,
          );
      _showSnack('TV Time import started (${job.jobId})');
      await _loadJobs();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _importingTvTime = false);
    }
  }

  Future<void> _restoreJson() async {
    if (_restoringJson) return;
    final picked = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: true,
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null || picked.files.isEmpty || !mounted) return;
    final f = picked.files.first;
    final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
    if (bytes == null) {
      _showSnack('Could not read JSON file.', error: true);
      return;
    }

    setState(() => _restoringJson = true);
    try {
      if (!mounted) return;
      final counts = await AppStateScope.of(context).api.importJsonBackup(f.name, bytes);
      final imported =
          (counts['imported_movies'] ?? 0) + (counts['imported_episodes'] ?? 0);
      _showSnack('JSON restore finished ($imported items)');
      await _loadJobs();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _restoringJson = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: !app.isLoggedIn
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Sign in to export or import backups.',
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
          : RefreshIndicator(
              onRefresh: _loadJobs,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _ActionCard(
                    title: 'Export TrackIT Backup (JSON)',
                    subtitle:
                        'Download all watched movies, episode history, ratings, and watchlist.',
                    buttonLabel: _exporting ? 'Preparing...' : 'Export & Share JSON',
                    icon: Icons.download_outlined,
                    busy: _exporting,
                    onPressed: _exportJson,
                  ),
                  const SizedBox(height: 12),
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
                        const Text(
                          'Import from TV Time (CSV / ZIP)',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Pick seen_episode.csv, seen_movie.csv, watchlist CSVs, or your TV Time GDPR zip.',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Skip already-watched duplicates',
                              style: TextStyle(fontSize: 13)),
                          value: _skipDuplicates,
                          onChanged: (v) => setState(() => _skipDuplicates = v),
                        ),
                        FilledButton.icon(
                          onPressed: _importingTvTime ? null : _importTvTime,
                          icon: const Icon(Icons.upload_file_outlined, size: 18),
                          label: Text(_importingTvTime
                              ? 'Uploading...'
                              : 'Select TV Time CSV / ZIP'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ActionCard(
                    title: 'Restore TrackIT JSON',
                    subtitle: 'Restore a previous TrackIT JSON backup file.',
                    buttonLabel: _restoringJson ? 'Restoring...' : 'Select TrackIT JSON',
                    icon: Icons.restore,
                    busy: _restoringJson,
                    onPressed: _restoreJson,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent Jobs',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 20),
                        onPressed: _loadJobs,
                      ),
                    ],
                  ),
                  if (_loadingJobs)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null)
                    Text(_error!, style: const TextStyle(color: AppColors.roseLight))
                  else if (_jobs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'No backup/import jobs yet.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    for (final job in _jobs)
                      _BackupJobCard(
                        job: job,
                        expandedNotFound: _expandedNotFoundIds.contains(job.jobId),
                        onToggleNotFound: () => setState(() {
                          if (_expandedNotFoundIds.contains(job.jobId)) {
                            _expandedNotFoundIds.remove(job.jobId);
                          } else {
                            _expandedNotFoundIds.add(job.jobId);
                          }
                        }),
                      ),
                ],
              ),
            ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final IconData icon;
  final bool busy;
  final VoidCallback onPressed;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.icon,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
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
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : onPressed,
            icon: Icon(icon, size: 17),
            label: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}

class _BackupJobCard extends StatelessWidget {
  final BackupJob job;
  final bool expandedNotFound;
  final VoidCallback onToggleNotFound;

  const _BackupJobCard({
    required this.job,
    required this.expandedNotFound,
    required this.onToggleNotFound,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (job.percent.clamp(0, 100)) / 100.0;
    final Color statusColor = switch (job.status) {
      'completed' => AppColors.emeraldLight,
      'failed' => AppColors.roseLight,
      _ => AppColors.amberLight,
    };

    return Container(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                job.kind.toUpperCase(),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              Text(
                job.status.toUpperCase(),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: pct,
            minHeight: 5,
            backgroundColor: AppColors.surfaceMuted,
            color: statusColor,
          ),
          const SizedBox(height: 8),
          Text(
            'Movies: ${job.importedMovies}/${job.totalMovies} · Episodes: ${job.importedEpisodes} · Shows: ${job.processedShows}/${job.totalShows} · Watchlist: ${job.watchlistedMovies + job.watchlistedShows}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            'Started ${AppConfig.formatRelativeTime(job.createdAt)} · Skipped: ${job.skippedDuplicates}',
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          if (job.error != null) ...[
            const SizedBox(height: 6),
            Text(job.error!, style: const TextStyle(fontSize: 12, color: AppColors.roseLight)),
          ],
          if (job.notFoundCount > 0) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: onToggleNotFound,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                '${expandedNotFound ? 'Hide' : 'Show'} ${job.notFoundCount} unmatched titles',
                style: const TextStyle(fontSize: 12, color: AppColors.amberLight),
              ),
            ),
            if (expandedNotFound)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  job.notFound.join(', '),
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
