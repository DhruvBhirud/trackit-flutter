import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/poster_image.dart';
import '../widgets/shimmer.dart';
import 'list_detail_screen.dart';

class ListsScreen extends StatefulWidget {
  const ListsScreen({super.key});

  @override
  State<ListsScreen> createState() => _ListsScreenState();
}

class _ListsScreenState extends State<ListsScreen> {
  List<CustomListSummary> _lists = const [];
  bool _loading = true;
  String? _error;
  bool _loadedOnce = false;
  final BusyTracker<int> _busyIds = BusyTracker<int>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      _loadLists();
    }
  }

  Future<void> _loadLists() async {
    final app = AppStateScope.of(context);
    if (!app.isLoggedIn) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await app.api.getLists();
      if (mounted) {
        setState(() {
          _lists = res;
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
        backgroundColor: error ? AppColors.rose : AppColors.surfaceHighlight,
      ),
    );
  }

  Future<void> _openEditor({CustomListSummary? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    bool isPublic = existing?.isPublic ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(existing == null ? 'Create Custom List' : 'Edit Custom List'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'List Name',
                  hintText: 'e.g. MCU Watch Order',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Public List', style: TextStyle(fontSize: 14)),
                subtitle: const Text(
                  'Visible on your profile',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
                value: isPublic,
                onChanged: (v) => setModalState(() => isPublic = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );

    final nextName = nameCtrl.text.trim();
    final nextDesc = descCtrl.text.trim();
    nameCtrl.dispose();
    descCtrl.dispose();

    if (saved != true || nextName.isEmpty || !mounted) return;
    try {
      final api = AppStateScope.of(context).api;
      if (existing == null) {
        final created = await api.createList(
          name: nextName,
          description: nextDesc.isEmpty ? null : nextDesc,
          isPublic: isPublic,
        );
        if (!mounted) return;
        setState(() => _lists = [created, ..._lists]);
        _showSnack('Created "${created.name}"');
      } else {
        final updated = await api.updateList(
          existing.id,
          name: nextName,
          description: nextDesc,
          clearDescription: nextDesc.isEmpty,
          isPublic: isPublic,
        );
        if (!mounted) return;
        setState(() {
          _lists = _lists.map((l) => l.id == updated.id ? updated : l).toList();
        });
        _showSnack('Updated "${updated.name}"');
      }
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    }
  }

  Future<void> _togglePrivacy(CustomListSummary list) async {
    if (_busyIds.has(list.id)) return;
    setState(() => _busyIds.add(list.id));
    try {
      final updated = await AppStateScope.of(context).api.updateList(
            list.id,
            isPublic: !list.isPublic,
          );
      if (!mounted) return;
      setState(() {
        _lists = _lists.map((l) => l.id == updated.id ? updated : l).toList();
      });
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    } finally {
      if (mounted) setState(() => _busyIds.remove(list.id));
    }
  }

  Future<void> _deleteList(CustomListSummary list) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete custom list?',
      description: '"${list.name}" (${list.itemsCount} items) will be permanently deleted.',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await AppStateScope.of(context).api.deleteList(list.id);
      if (!mounted) return;
      setState(() => _lists = _lists.where((l) => l.id != list.id).toList());
      _showSnack('Deleted "${list.name}"');
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final pad = MediaQuery.paddingOf(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: const Text('Custom Lists'),
        actions: [
          if (app.isLoggedIn)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'New List',
              onPressed: () => _openEditor(),
            ),
        ],
      ),
      body: LiquidGlassBackground(
        child: !app.isLoggedIn
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Sign in from the More tab to create and share custom lists.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              )
            : RefreshIndicator(
                edgeOffset: pad.top + kToolbarHeight,
                onRefresh: _loadLists,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    pad.top + kToolbarHeight + 12,
                    16,
                    pad.bottom + 24,
                  ),
                  children: [
                    if (_loading)
                      const ShimmerListSkeleton(itemCount: 4)
                    else if (_error != null)
                      GlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(
                              _error!,
                              style: const TextStyle(color: AppColors.roseLight),
                            ),
                            const SizedBox(height: 8),
                            FilledButton(
                              onPressed: _loadLists,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    else if (_lists.isEmpty)
                      GlassCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(Icons.playlist_add, size: 42, color: AppColors.indigoLight),
                            const SizedBox(height: 10),
                            const Text(
                              'No Custom Lists Yet',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Group movies & shows into watch orders, favorites, or weekend picks.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () => _openEditor(),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Create First List'),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final list in _lists)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _CustomListCard(
                            list: list,
                            privacyBusy: _busyIds.has(list.id),
                            onOpen: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ListDetailScreen(listId: list.id),
                                ),
                              );
                              if (mounted) _loadLists();
                            },
                            onTogglePrivacy: () => _togglePrivacy(list),
                            onEdit: () => _openEditor(existing: list),
                            onDelete: () => _deleteList(list),
                          ),
                        ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _CustomListCard extends StatelessWidget {
  final CustomListSummary list;
  final bool privacyBusy;
  final VoidCallback onOpen;
  final VoidCallback onTogglePrivacy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CustomListCard({
    required this.list,
    required this.privacyBusy,
    required this.onOpen,
    required this.onTogglePrivacy,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderRadius: 18,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (list.previewPosters.isNotEmpty) ...[
            SizedBox(
              height: 82,
              child: Row(
                children: [
                  for (var i = 0; i < 4; i++) ...[
                    Expanded(
                      child: i < list.previewPosters.length
                          ? PosterImage(
                              path: list.previewPosters[i],
                              width: double.infinity,
                              height: 82,
                              radius: 8,
                            )
                          : Container(
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                    ),
                    if (i < 3) const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  list.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: privacyBusy ? null : onTogglePrivacy,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        list.isPublic ? Icons.public : Icons.lock_outline,
                        size: 13,
                        color: list.isPublic ? AppColors.emeraldLight : AppColors.amberLight,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        list.isPublic ? 'Public' : 'Private',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (list.description != null && list.description!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              list.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '${list.itemsCount} ${list.itemsCount == 1 ? 'title' : 'titles'}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.indigoLight,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                tooltip: 'Edit List',
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.roseLight),
                tooltip: 'Delete List',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}
