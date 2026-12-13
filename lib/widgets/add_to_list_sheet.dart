import 'package:flutter/material.dart';

import '../models/models.dart';
import '../screens/lists_screen.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

Future<void> showAddToListSheet(
  BuildContext context, {
  required String itemType,
  int? localId,
  int? tmdbId,
  required String title,
  ValueChanged<int>? onImported,
}) async {
  final app = AppStateScope.maybeOf(context);
  if (app == null || !app.isLoggedIn) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please sign in to save titles to custom lists.'),
        backgroundColor: AppColors.rose,
      ),
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _AddToListSheetBody(
      app: app,
      itemType: itemType,
      initialLocalId: localId,
      tmdbId: tmdbId,
      title: title,
      onImported: onImported,
    ),
  );
}

class _AddToListSheetBody extends StatefulWidget {
  final AppState app;
  final String itemType;
  final int? initialLocalId;
  final int? tmdbId;
  final String title;
  final ValueChanged<int>? onImported;

  const _AddToListSheetBody({
    required this.app,
    required this.itemType,
    this.initialLocalId,
    this.tmdbId,
    required this.title,
    this.onImported,
  });

  @override
  State<_AddToListSheetBody> createState() => _AddToListSheetBodyState();
}

class _AddToListSheetBodyState extends State<_AddToListSheetBody> {
  final TextEditingController _nameCtrl = TextEditingController();
  final BusyTracker<int> _busyIds = BusyTracker<int>();

  int? _resolvedLocalId;
  List<CustomListSummary> _lists = const [];
  bool _loading = true;
  bool _creating = false;
  bool _newPublic = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _resolvedLocalId = widget.initialLocalId;
    _loadLists();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<int> _ensureLocalId() async {
    if (_resolvedLocalId != null) return _resolvedLocalId!;
    if (widget.tmdbId == null) {
      throw const ApiException('Missing title identifier', 400);
    }
    final api = widget.app.api;
    final int id;
    if (widget.itemType == 'movie') {
      final m = await api.importMovie(widget.tmdbId!);
      id = m.id;
    } else {
      final s = await api.importShow(widget.tmdbId!);
      id = s.id;
    }
    _resolvedLocalId = id;
    widget.onImported?.call(id);
    return id;
  }

  Future<void> _loadLists() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final id = await _ensureLocalId();
      final lists = await widget.app.api.getLists(
        itemType: widget.itemType,
        itemId: id,
      );
      if (mounted) {
        setState(() {
          _lists = lists;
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

  Future<void> _toggle(CustomListSummary list) async {
    final targetId = _resolvedLocalId;
    if (targetId == null || _busyIds.has(list.id)) return;
    setState(() {
      _busyIds.add(list.id);
      _error = null;
    });
    try {
      if (list.containsItem) {
        await widget.app.api.removeMediaFromList(
          list.id,
          itemType: widget.itemType,
          itemId: targetId,
        );
      } else {
        await widget.app.api.addItemToList(
          list.id,
          itemType: widget.itemType,
          itemId: targetId,
        );
      }
      if (mounted) {
        setState(() {
          _lists = _lists
              .map(
                (l) => l.id == list.id
                    ? l.copyWith(
                        containsItem: !list.containsItem,
                        itemsCount: list.containsItem
                            ? (l.itemsCount > 0 ? l.itemsCount - 1 : 0)
                            : l.itemsCount + 1,
                      )
                    : l,
              )
              .toList();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.readable(e));
    } finally {
      if (mounted) setState(() => _busyIds.remove(list.id));
    }
  }

  Future<void> _createAndAdd() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty || _creating) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final id = await _ensureLocalId();
      final created = await widget.app.api.createList(
        name: name,
        isPublic: _newPublic,
      );
      await widget.app.api.addItemToList(
        created.id,
        itemType: widget.itemType,
        itemId: id,
      );
      if (!mounted) return;
      _nameCtrl.clear();
      setState(() {
        _lists = [created.copyWith(containsItem: true, itemsCount: 1), ..._lists];
      });
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.readable(e));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + bottomPad + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Add to Custom List',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.push(MaterialPageRoute(builder: (_) => const ListsScreen()));
                },
                child: const Text('Manage'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: AppColors.roseLight),
            ),
          ],
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: _loading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : _lists.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No custom lists yet. Create your first one below!',
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: _lists.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (_, idx) {
                          final list = _lists[idx];
                          final busy = _busyIds.has(list.id);
                          return InkWell(
                            onTap: busy ? null : () => _toggle(list),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: list.containsItem
                                    ? AppColors.indigo.withValues(alpha: 0.16)
                                    : AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: list.containsItem
                                      ? AppColors.indigo.withValues(alpha: 0.6)
                                      : AppColors.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    list.isPublic ? Icons.public : Icons.lock_outline,
                                    size: 16,
                                    color: list.isPublic
                                        ? AppColors.emeraldLight
                                        : AppColors.amberLight,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          list.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '${list.itemsCount} ${list.itemsCount == 1 ? 'item' : 'items'}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  busy
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : Icon(
                                          list.containsItem
                                              ? Icons.check_circle
                                              : Icons.add_circle_outline,
                                          color: list.containsItem
                                              ? AppColors.indigoLight
                                              : AppColors.textMuted,
                                        ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _createAndAdd(),
                  decoration: const InputDecoration(
                    hintText: 'New list name...',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _creating ? null : _createAndAdd,
                child: Text(_creating ? '...' : 'Create'),
              ),
            ],
          ),
          Row(
            children: [
              Checkbox(
                value: _newPublic,
                onChanged: (v) => setState(() => _newPublic = v ?? true),
                visualDensity: VisualDensity.compact,
              ),
              const Text(
                'Public list (visible on profile)',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
