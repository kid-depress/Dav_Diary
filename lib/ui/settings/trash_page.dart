import 'package:diary/app/app_state.dart';
import 'package:diary/app/i18n.dart';
import 'package:diary/data/models/diary_entry.dart';
import 'package:diary/ui/motion/motion_dialog.dart';
import 'package:diary/ui/widgets/surfaces.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class TrashPage extends StatefulWidget {
  const TrashPage({super.key});

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  bool _loading = true;
  bool _clearing = false;
  List<DiaryEntry> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await context.read<DiaryAppState>().listDeletedEntries();
    if (!mounted) {
      return;
    }
    setState(() {
      _items = entries;
      _loading = false;
    });
  }

  Future<void> _restore(DiaryEntry entry) async {
    await context.read<DiaryAppState>().restoreEntry(entry.id);
    if (!mounted) {
      return;
    }
    await _load();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr(context, zh: '已恢复', en: 'Restored')),
      ),
    );
  }

  Future<void> _deleteForever(DiaryEntry entry) async {
    final confirmed = await showMotionDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, zh: '彻底删除', en: 'Delete Forever')),
        content: Text(
          tr(
            context,
            zh: '彻底删除后不可恢复，是否继续？',
            en: 'This cannot be undone. Continue?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tr(context, zh: '取消', en: 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tr(context, zh: '删除', en: 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await context.read<DiaryAppState>().deleteEntryForever(entry.id);
    if (!mounted) {
      return;
    }
    await _load();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr(context, zh: '已彻底删除', en: 'Deleted permanently')),
      ),
    );
  }

  Future<void> _clearAll() async {
    if (_clearing || _items.isEmpty) {
      return;
    }
    final confirmed = await showMotionDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, zh: '清空回收站', en: 'Empty Trash')),
        content: Text(
          tr(
            context,
            zh: '将彻底删除回收站中的全部日记，是否继续？',
            en: 'All trashed entries will be permanently deleted. Continue?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tr(context, zh: '取消', en: 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tr(context, zh: '清空', en: 'Empty')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _clearing = true);
    final removed = await context.read<DiaryAppState>().clearDeletedEntries();
    if (!mounted) {
      return;
    }
    await _load();
    if (!mounted) {
      return;
    }
    setState(() => _clearing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(context, zh: '已清空 $removed 条', en: 'Removed $removed entries'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, zh: '回收站', en: 'Trash')),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: (_items.isEmpty || _clearing) ? null : _clearAll,
            child: _clearing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(tr(context, zh: '清空', en: 'Empty')),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ContentWidth(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: CustomScrollView(
                    slivers: [
                      if (_items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: EmptyMessage(
                              icon: Icons.delete_sweep_outlined,
                              title: tr(
                                context,
                                zh: '回收站为空',
                                en: 'Trash is empty',
                              ),
                              detail: tr(
                                context,
                                zh: '删除的日记会先保留在这里。',
                                en: 'Deleted entries will appear here first.',
                              ),
                            ),
                          ),
                        )
                      else ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                            child: Text(
                              tr(
                                context,
                                zh: '已删除 ${_items.length} 篇日记',
                                en: '${_items.length} deleted entries',
                              ),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                          sliver: SliverList.separated(
                            itemCount: _items.length,
                            itemBuilder: (context, index) {
                              final entry = _items[index];
                              return RepaintBoundary(
                                key: ValueKey('trash_${entry.id}'),
                                child: _TrashEntryCard(
                                  entry: entry,
                                  onRestore: () => _restore(entry),
                                  onDeleteForever: () => _deleteForever(entry),
                                ),
                              );
                            },
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 10),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _TrashEntryCard extends StatelessWidget {
  const _TrashEntryCard({
    required this.entry,
    required this.onRestore,
    required this.onDeleteForever,
  });

  final DiaryEntry entry;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final updatedText = DateFormat('yyyy-MM-dd HH:mm').format(entry.updatedAt);
    final eventText = DateFormat('yyyy-MM-dd').format(entry.eventAt);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.title.trim().isEmpty
                  ? tr(context, zh: '无标题', en: 'Untitled')
                  : entry.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              entry.summary.isEmpty
                  ? tr(context, zh: '（无正文）', en: '(No text)')
                  : entry.summary,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
            const SizedBox(height: 10),
            Text(
              tr(
                context,
                zh: '记录于 $eventText · 删除于 $updatedText',
                en: 'Event $eventText · Deleted $updatedText',
              ),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.tonalIcon(
                  onPressed: onRestore,
                  icon: const Icon(Icons.restore_outlined, size: 18),
                  label: Text(tr(context, zh: '恢复', en: 'Restore')),
                ),
                FilledButton.tonalIcon(
                  onPressed: onDeleteForever,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.errorContainer,
                    foregroundColor: colors.onErrorContainer,
                  ),
                  icon: const Icon(Icons.delete_forever_outlined, size: 18),
                  label: Text(tr(context, zh: '彻底删除', en: 'Delete Forever')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
