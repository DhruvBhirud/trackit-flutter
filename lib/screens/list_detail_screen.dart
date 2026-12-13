import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/poster_image.dart';
import '../widgets/shimmer.dart';
import 'movie_detail_screen.dart';
import 'public_profile_screen.dart';
import 'show_detail_screen.dart';

class ListDetailScreen extends StatefulWidget {
  final int listId;

  const ListDetailScreen({super.key, required this.listId});

  @override
  State<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends State<ListDetailScreen> {
  CustomListDetail? _list;
  bool _loading = true;
  String? _error;
  bool _loadedOnce = false;
  bool _reordering = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await AppStateScope.of(context).api.getListDetail(widget.listId);
      if (mounted) {
        setState(() {
          _list = res;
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

  Future<void> _editMetadata() async {
    final list = _list;
    if (list == null) return;
    final nameCtrl = TextEditingController(text: list.name);
    final descCtrl = TextEditingController(text: list.description ?? '');
    bool isPublic = list.isPublic;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Edit List Details'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'List Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Public List', style: TextStyle(fontSize: 14)),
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
              child: const Text('Save'),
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
      final updated = await AppStateScope.of(context).api.updateList(
            list.id,
            name: nextName,
            description: nextDesc,
            clearDescription: nextDesc.isEmpty,
            isPublic: isPublic,
          );
      if (!mounted) return;
      setState(() {
        _list = CustomListDetail(
          id: updated.id,
          userId: updated.userId,
          ownerUsername: updated.ownerUsername,
          name: updated.name,
          description: updated.description,
          isPublic: updated.isPublic,
          itemsCount: _list!.items.length,
          createdAt: updated.createdAt,
          updatedAt: updated.updatedAt,
          items: _list!.items,
        );
      });
      _showSnack('List details updated');
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    }
  }

  Future<void> _deleteList() async {
    final list = _list;
    if (list == null) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Delete custom list?',
      description: '"${list.name}" will be permanently deleted.',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await AppStateScope.of(context).api.deleteList(list.id);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      _showSnack(ApiException.readable(e), error: true);
    }
  }

  Future<void> _onReorderItem(int oldIndex, int newIndex) async {
    final list = _list;
    if (list == null || _reordering || newIndex == oldIndex) return;

    final previous = list.items;
    final reordered = [...previous];
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    setState(() {
      _list = list.copyWithItems(reordered);
      _reordering = true;
    });
    try {
      final updated = await AppStateScope.of(context).api.reorderList(
            list.id,
            reordered.map((x) => x.id).toList(),
          );
      if (mounted) setState(() => _list = updated);
    } catch (e) {
      if (mounted) {
        setState(() => _list = list.copyWithItems(previous));
        _showSnack(ApiException.readable(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _reordering = false);
    }
  }

  Future<void> _removeItem(CustomListItem item) async {
    final list = _list;
    if (list == null) return;
    final previous = list.items;
    final filtered = previous.where((x) => x.id != item.id).toList();
    setState(() => _list = list.copyWithItems(filtered));
    try {
      await AppStateScope.of(context).api.removeItemFromList(list.id, item.id);
    } catch (e) {
      if (mounted) {
        setState(() => _list = list.copyWithItems(previous));
        _showSnack(ApiException.readable(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final list = _list;
    final isOwner = app.user != null && list != null && app.user!.username == list.ownerUsername;
    final pad = MediaQuery.paddingOf(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(list?.name ?? 'Custom List'),
        actions: [
          if (isOwner) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit List',
              onPressed: _editMetadata,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.roseLight),
              tooltip: 'Delete List',
              onPressed: _deleteList,
            ),
          ],
        ],
      ),
      body: LiquidGlassBackground(
        child: _loading
            ? const ShimmerDetailSkeleton()
            : _error != null || list == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error ?? 'List not found',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.roseLight),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(onPressed: _load, child: const Text('Retry')),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    edgeOffset: pad.top + kToolbarHeight,
                    onRefresh: _load,
                    child: CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            pad.top + kToolbarHeight + 12,
                            16,
                            12,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: GlassCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          list.name,
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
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
                                              color: list.isPublic
                                                  ? AppColors.emeraldLight
                                                  : AppColors.amberLight,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              list.isPublic ? 'Public' : 'Private',
                                              style: const TextStyle(
                                                  fontSize: 11, fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (list.description != null &&
                                      list.description!.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      list.description!,
                                      style: const TextStyle(
                                          fontSize: 13, color: AppColors.textSecondary),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => PublicProfileScreen(
                                              username: list.ownerUsername,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          'Curated by @${list.ownerUsername}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.indigoLight,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        '· ${list.items.length} ${list.items.length == 1 ? 'title' : 'titles'}',
                                        style: const TextStyle(
                                            fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                  if (isOwner && list.items.length > 1) ...[
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Drag the handle to reorder titles.',
                                      style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (list.items.isEmpty)
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(16, 4, 16, pad.bottom + 24),
                            sliver: SliverToBoxAdapter(
                              child: GlassCard(
                                padding: const EdgeInsets.all(24),
                                child: const Text(
                                  'This list has no titles yet. Tap the list button on any movie or show to add items here.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.textSecondary),
                                ),
                              ),
                            ),
                          )
                        else if (isOwner)
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(16, 4, 16, pad.bottom + 24),
                            sliver: SliverReorderableList(
                              itemCount: list.items.length,
                              onReorderItem: _onReorderItem,
                              itemBuilder: (ctx, idx) {
                                final item = list.items[idx];
                                return Padding(
                                  key: ValueKey(item.id),
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _ListItemRow(
                                    index: idx,
                                    item: item,
                                    isOwner: true,
                                    dragIndex: idx,
                                    onRemove: () => _removeItem(item),
                                  ),
                                );
                              },
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(16, 4, 16, pad.bottom + 24),
                            sliver: SliverList.builder(
                              itemCount: list.items.length,
                              itemBuilder: (ctx, idx) {
                                final item = list.items[idx];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _ListItemRow(
                                    index: idx,
                                    item: item,
                                    isOwner: false,
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _ListItemRow extends StatelessWidget {
  final int index;
  final CustomListItem item;
  final bool isOwner;
  final int? dragIndex;
  final VoidCallback? onRemove;

  const _ListItemRow({
    required this.index,
    required this.item,
    required this.isOwner,
    this.dragIndex,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isMovie = item.itemType == 'movie';
    final posterPath = isMovie ? item.movie?.posterPath : item.show?.posterPath;
    final title = isMovie
        ? (item.movie?.title ?? 'Untitled Movie')
        : (item.show?.name ?? 'Untitled Show');
    final year = isMovie ? item.movie?.year : item.show?.year;
    final localId = isMovie ? item.movie?.id : item.show?.id;

    return GestureDetector(
      onTap: localId == null
          ? null
          : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => isMovie
                      ? MovieDetailScreen(movieId: localId)
                      : ShowDetailScreen(showId: localId),
                ),
              ),
      child: GlassCard(
        padding: const EdgeInsets.all(10),
        borderRadius: 16,
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '#${index + 1}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 6),
            PosterImage(path: posterPath, width: 46, height: 68, radius: 8),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: (isMovie ? AppColors.cyan : AppColors.indigo).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          isMovie ? 'MOVIE' : 'SHOW',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: isMovie ? AppColors.cyanLight : AppColors.indigoLight,
                          ),
                        ),
                      ),
                      if (year != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          '$year',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            if (isOwner) ...[
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.close, size: 18, color: AppColors.roseLight),
                  tooltip: 'Remove from list',
                  visualDensity: VisualDensity.compact,
                ),
              if (dragIndex != null)
                ReorderableDragStartListener(
                  index: dragIndex!,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Icon(Icons.drag_handle, color: AppColors.textMuted),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
