import 'package:diary/app/app_state.dart';
import 'package:diary/app/i18n.dart';
import 'package:diary/data/models/diary_entry.dart';
import 'package:diary/ui/home/day_banner.dart';
import 'package:diary/ui/motion/motion_spec.dart';
import 'package:diary/ui/widgets/entry_card.dart';
import 'package:diary/ui/widgets/surfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    required this.onCreate,
    required this.onOpen,
    required this.onScrollStateChanged,
    required this.query,
    required this.scrollToTopSignal,
    super.key,
  });

  final VoidCallback onCreate;
  final ValueChanged<DiaryEntry> onOpen;
  final ValueChanged<bool> onScrollStateChanged;
  final String query;
  final int scrollToTopSignal;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = ScrollController();

  List<DiaryEntry>? _lastEntries;
  String? _lastQuery;
  List<DiaryEntry> _filteredEntries = const [];

  List<DiaryEntry> _filterEntries(List<DiaryEntry> entries, String query) {
    if (identical(entries, _lastEntries) && query == _lastQuery) {
      return _filteredEntries;
    }
    _lastEntries = entries;
    _lastQuery = query;
    // listActive already orders by event time, then by last edit.
    _filteredEntries = query.isEmpty
        ? entries
        : entries
              .where(
                (entry) =>
                    entry.title.toLowerCase().contains(query) ||
                    entry.plainText.toLowerCase().contains(query),
              )
              .toList();
    return _filteredEntries;
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query == oldWidget.query &&
        widget.scrollToTopSignal == oldWidget.scrollToTopSignal) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      if (MotionSpec.reduceMotion(context) || widget.query != oldWidget.query) {
        _scrollController.jumpTo(0);
      } else {
        _scrollController.animateTo(
          0,
          duration: MotionSpec.medium4,
          curve: MotionSpec.emphasizedDecelerate,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (allEntries, layout, quote) = context.select(
      (DiaryAppState state) => (
        state.entries,
        state.homeLayoutMode,
        state.dailyQuoteEnabled ? state.dailyQuoteText : '',
      ),
    );
    final query = widget.query.trim().toLowerCase();
    final entries = _filterEntries(allEntries, query);
    final list = layout == 'list';
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final label = query.isEmpty
        ? tr(context, zh: '全部日记', en: 'All entries')
        : tr(context, zh: '搜索结果', en: 'Results');
    return LayoutBuilder(
      builder: (context, box) {
        final padding = wide ? 32.0 : 18.0;
        final gap = wide ? 18.0 : 12.0;
        final width = box.maxWidth - 2 * padding;
        final columns = width < 300 || list
            ? 1
            : (width / 238).floor().clamp(2, 4);
        return NotificationListener<ScrollUpdateNotification>(
          onNotification: (event) {
            if (event.depth == 0) {
              widget.onScrollStateChanged(event.metrics.pixels > 360);
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: context.read<DiaryAppState>().refreshEntries,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              controller: _scrollController,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: padding),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        if (query.isEmpty)
                          RepaintBoundary(child: DayBanner(quote: quote)),
                        if (entries.isNotEmpty)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              2,
                              query.isEmpty ? 20 : 0,
                              0,
                              14,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          label,
                                          style: theme.textTheme.titleLarge,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        '${entries.length}',
                                        style: theme.textTheme.titleMedium!
                                            .copyWith(color: c.primary),
                                      ),
                                    ],
                                  ),
                                ),
                                Material(
                                  shape: const StadiumBorder(),
                                  color: c.surfaceContainerLowest,
                                  child: Row(
                                    children: [
                                      for (final mode in ['grid', 'list'])
                                        IconButton(
                                          tooltip: mode == 'grid'
                                              ? tr(
                                                  context,
                                                  zh: '网格视图',
                                                  en: 'Grid view',
                                                )
                                              : tr(
                                                  context,
                                                  zh: '列表视图',
                                                  en: 'List view',
                                                ),
                                          isSelected: layout == mode,
                                          style: IconButton.styleFrom(
                                            backgroundColor: layout == mode
                                                ? Color.lerp(
                                                    c.surfaceContainerLowest,
                                                    c.primary,
                                                    .16,
                                                  )
                                                : Colors.transparent,
                                            foregroundColor: layout == mode
                                                ? c.primary
                                                : c.onSurfaceVariant,
                                          ),
                                          icon: Icon(
                                            mode == 'grid'
                                                ? LucideIcons.layoutGrid
                                                : LucideIcons.list,
                                            size: 18,
                                          ),
                                          onPressed: () => context
                                              .read<DiaryAppState>()
                                              .setHomeLayoutMode(mode),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (entries.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: wide ? 24 : 92),
                      child: Center(
                        child: query.isNotEmpty
                            ? EmptyMessage(
                                icon: LucideIcons.searchX,
                                title: tr(
                                  context,
                                  zh: '没有找到日记',
                                  en: 'No matches',
                                ),
                                detail: tr(
                                  context,
                                  zh: '试试其他标题或正文关键词',
                                  en: 'Try a different title or keyword.',
                                ),
                              )
                            : EmptyMessage(
                                icon: LucideIcons.notebookPen,
                                title: tr(
                                  context,
                                  zh: '写下第一篇日记',
                                  en: 'Your first entry',
                                ),
                                detail: tr(
                                  context,
                                  zh: '今天，有什么想记住的？',
                                  en: 'What would you like to remember today?',
                                ),
                                action: FilledButton.icon(
                                  onPressed: widget.onCreate,
                                  icon: const Icon(LucideIcons.plus, size: 18),
                                  label: Text(
                                    tr(
                                      context,
                                      zh: '开始记录',
                                      en: 'Start writing',
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      padding,
                      0,
                      padding,
                      wide ? 34 : 112,
                    ),
                    sliver: SliverMasonryGrid.count(
                      key: ValueKey(columns),
                      crossAxisCount: columns,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      childCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        return EntryCard(
                          key: ValueKey(entry.id),
                          entry: entry,
                          compact: columns == 1,
                          onTap: () => widget.onOpen(entry),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
