import 'package:diary/app/app_state.dart';
import 'package:diary/app/i18n.dart';
import 'package:diary/data/models/diary_entry.dart';
import 'package:diary/ui/calendar/calendar_page.dart';
import 'package:diary/ui/editor/editor_page.dart';
import 'package:diary/ui/home/home_page.dart';
import 'package:diary/ui/motion/motion_route.dart';
import 'package:diary/ui/motion/motion_spec.dart';
import 'package:diary/ui/motion/motion_tab_switcher.dart';
import 'package:diary/ui/motion/pressable_scale.dart';
import 'package:diary/ui/preview/entry_preview_page.dart';
import 'package:diary/ui/settings/settings_page.dart';
import 'package:diary/ui/widgets/surfaces.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _search = TextEditingController();
  bool _searching = false;
  final _showTop = ValueNotifier(false);
  late final _calendar = CalendarPage(onOpen: _openPreview);
  int _scrollSignal = 0;

  @override
  void dispose() {
    _search.dispose();
    _showTop.dispose();
    super.dispose();
  }

  // Saves, deletions and attachment restores already refresh DiaryAppState.
  void _openEditor() {
    Navigator.of(
      context,
    ).push<bool>(buildPageTransitionRoute(const EditorPage()));
  }

  void _openPreview(DiaryEntry entry) {
    Navigator.of(
      context,
    ).push<bool>(buildCardExpandPreviewRoute(EntryPreviewPage(entry: entry)));
  }

  void _select(int next) {
    FocusScope.of(context).unfocus();
    setState(() {
      if (next == 0 && _index == 0) _scrollSignal++;
      _index = next;
    });
  }

  void _closeSearch() {
    _search.clear();
    FocusScope.of(context).unfocus();
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final header = [
      tr(context, zh: '我的日记', en: 'My journal'),
      tr(context, zh: '日历', en: 'Calendar'),
      tr(context, zh: '设置', en: 'Settings'),
    ];
    final write = tr(context, zh: '写日记', en: 'New entry');
    final search = tr(context, zh: '搜索日记', en: 'Search entries');
    final navigation = _Navigation(
      wide: wide,
      index: _index,
      onSelect: _select,
    );
    final backToTop = ValueListenableBuilder<bool>(
      valueListenable: _showTop,
      builder: (_, visible, button) =>
          visible ? button! : const SizedBox.shrink(),
      child: GlassPanel(
        radius: 24,
        child: IconButton(
          tooltip: tr(context, zh: '回到顶部', en: 'Back to top'),
          onPressed: () => setState(() => _scrollSignal++),
          icon: const Icon(LucideIcons.arrowUp),
        ),
      ),
    );
    final inSearch =
        _index == 0 && !wide && (_searching || _search.text.isNotEmpty);
    final searchBox = TextField(
      controller: _search,
      autofocus: !wide,
      textInputAction: TextInputAction.search,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: search,
        fillColor: c.surfaceContainerLowest,
        prefixIcon: const Icon(LucideIcons.search, size: 19),
        suffixIcon: !wide || _search.text.isNotEmpty
            ? IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: _closeSearch,
              )
            : null,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
    return PopScope(
      canPop: !inSearch,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && inSearch) _closeSearch();
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(c.surface, c.primary, .057)!,
                c.surface,
                Color.lerp(c.surface, c.tertiary, .025)!,
              ],
              stops: const [0, .52, 1],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Row(
                  children: [
                    if (wide)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 0, 18),
                        child: SizedBox(
                          width: 206,
                          child: GlassPanel(
                            child: Column(
                              children: [
                                Expanded(
                                  child: SingleChildScrollView(
                                    child: Column(
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.fromLTRB(
                                            16,
                                            28,
                                            16,
                                            32,
                                          ),
                                          child: _Brand(),
                                        ),
                                        navigation,
                                      ],
                                    ),
                                  ),
                                ),
                                if (MediaQuery.sizeOf(context).height > 490)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      22,
                                      14,
                                      22,
                                      26,
                                    ),
                                    child: Column(
                                      children: [
                                        const Divider(),
                                        const SizedBox(height: 18),
                                        Row(
                                          children: [
                                            Icon(
                                              LucideIcons.bookHeart,
                                              color: c.primary,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 10),
                                            const Expanded(child: _DayCount()),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: ContentWidth(
                        width: 1260,
                        child: Column(
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                wide ? 32 : 18,
                                wide ? 24 : 10,
                                wide ? 32 : 18,
                                wide ? 22 : 14,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: inSearch
                                        ? searchBox
                                        : _index == 0
                                        ? _JournalHeader(
                                            wide: wide,
                                            title: header[0],
                                          )
                                        : Text(
                                            header[_index],
                                            style:
                                                theme.textTheme.headlineMedium,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                  ),
                                  if (_index == 0 && wide) ...[
                                    SizedBox(width: 224, child: searchBox),
                                    const SizedBox(width: 14),
                                    PressableScale(
                                      child: FilledButton.icon(
                                        onPressed: _openEditor,
                                        icon: const Icon(
                                          LucideIcons.squarePen,
                                          size: 18,
                                        ),
                                        label: Text(write),
                                      ),
                                    ),
                                  ] else if (_index == 0 && !inSearch)
                                    IconButton.filledTonal(
                                      style: IconButton.styleFrom(
                                        backgroundColor:
                                            c.surfaceContainerLowest,
                                        foregroundColor: c.onSurface,
                                      ),
                                      tooltip: search,
                                      onPressed: () =>
                                          setState(() => _searching = true),
                                      icon: const Icon(
                                        LucideIcons.search,
                                        size: 21,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: MotionTabSwitcher(
                                index: _index,
                                children: [
                                  HomePage(
                                    onCreate: _openEditor,
                                    onOpen: _openPreview,
                                    query: _search.text,
                                    scrollToTopSignal: _scrollSignal,
                                    onScrollStateChanged: (top) =>
                                        _showTop.value = top,
                                  ),
                                  _calendar,
                                  const SettingsPage(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: Selector<DiaryAppState, bool>(
                    selector: (_, state) => state.syncing,
                    builder: (_, syncing, _) => syncing
                        ? const LinearProgressIndicator(minHeight: 2)
                        : const SizedBox.shrink(),
                  ),
                ),
                if (wide && _index == 0)
                  Positioned(right: 22, bottom: 24, child: backToTop),
                if (!wide && MediaQuery.viewInsetsOf(context).bottom == 0)
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 410),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_index == 0)
                              Padding(
                                padding: const EdgeInsets.only(
                                  right: 4,
                                  bottom: 14,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    backToTop,
                                    const SizedBox(width: 12),
                                    FloatingActionButton(
                                      tooltip: write,
                                      onPressed: _openEditor,
                                      backgroundColor: c.primary,
                                      foregroundColor: c.onPrimary,
                                      shape: const CircleBorder(),
                                      child: const Icon(
                                        LucideIcons.squarePen,
                                        size: 24,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            GlassPanel(child: navigation),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JournalHeader extends StatelessWidget {
  const _JournalHeader({required this.wide, required this.title});

  final bool wide;
  final String title;

  @override
  Widget build(BuildContext context) {
    final quote = context.select(
      (DiaryAppState state) =>
          state.dailyQuoteEnabled ? state.dailyQuoteText.trim() : '',
    );
    final theme = Theme.of(context);
    if (quote.isEmpty) {
      return wide
          ? Text(
              title,
              style: theme.textTheme.headlineMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : const _Brand();
    }
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Row(
        children: [
          Icon(LucideIcons.quote, size: 19, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Flexible(
            child: Tooltip(
              message: quote,
              excludeFromSemantics: true,
              child: Text(
                quote,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: wide
                    ? theme.textTheme.titleMedium
                    : theme.textTheme.bodyLarge,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCount extends StatelessWidget {
  const _DayCount();

  @override
  Widget build(BuildContext context) {
    final days = context.select(
      (DiaryAppState state) => state.markedDays.length,
    );
    final theme = Theme.of(context);
    return Text(
      tr(context, zh: '已记录 $days 天', en: '$days days logged'),
      style: theme.textTheme.bodySmall!.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: ShapeDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(t.colorScheme.primary, t.colorScheme.surface, .25)!,
                t.colorScheme.primary,
              ],
            ),
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Icon(
            LucideIcons.feather,
            color: t.colorScheme.onPrimary,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Kidiary',
              style: t.textTheme.headlineSmall!.copyWith(letterSpacing: -.9),
            ),
          ),
        ),
      ],
    );
  }
}

class _Navigation extends StatelessWidget {
  const _Navigation({
    required this.index,
    required this.wide,
    required this.onSelect,
  });
  final int index;
  final bool wide;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final labels = [
      tr(context, zh: '日记', en: 'Journal'),
      tr(context, zh: '日历', en: 'Calendar'),
      tr(context, zh: '设置', en: 'Settings'),
    ];
    const icons = [
      LucideIcons.bookOpen,
      LucideIcons.calendarDays,
      LucideIcons.settings,
    ];
    final reduced = MotionSpec.reduceMotion(context);
    return Padding(
      padding: EdgeInsets.all(wide ? 12 : 5),
      child: SizedBox(
        height: wide ? 168 : 54,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedAlign(
              duration: reduced ? Duration.zero : MotionSpec.medium4,
              curve: MotionSpec.spring,
              alignment: wide
                  ? Alignment(0, index - 1.0)
                  : Alignment(index - 1.0, 0),
              child: FractionallySizedBox(
                widthFactor: wide ? 1 : 1 / 3,
                heightFactor: wide ? 1 / 3 : 1,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: Color.lerp(
                      c.surfaceContainerLowest,
                      c.primary,
                      .14,
                    )!,
                    shape: wide
                        ? RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(19),
                          )
                        : const StadiumBorder(),
                  ),
                ),
              ),
            ),
            Flex(
              direction: wide ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    child: Semantics(
                      selected: i == index,
                      button: true,
                      child: PressableScale(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(26),
                          onTap: () => onSelect(i),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: wide ? 16 : 3,
                              vertical: 4,
                            ),
                            child: Flex(
                              direction: wide ? Axis.horizontal : Axis.vertical,
                              mainAxisAlignment: wide
                                  ? MainAxisAlignment.start
                                  : MainAxisAlignment.center,
                              children: [
                                Icon(
                                  icons[i],
                                  size: 21,
                                  color: i == index
                                      ? c.primary
                                      : c.onSurfaceVariant,
                                ),
                                SizedBox(
                                  width: wide ? 14 : 0,
                                  height: wide ? 0 : 3,
                                ),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      labels[i],
                                      style: TextStyle(
                                        fontWeight: i == index
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        fontSize: wide ? 15 : 11,
                                        color: i == index
                                            ? c.primary
                                            : c.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
