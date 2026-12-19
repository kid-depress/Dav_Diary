import 'package:diary/app/app_state.dart';
import 'package:diary/app/i18n.dart';
import 'package:diary/data/models/diary_entry.dart';
import 'package:diary/ui/motion/motion_spec.dart';
import 'package:diary/ui/widgets/entry_card.dart';
import 'package:diary/ui/widgets/surfaces.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({required this.onOpen, super.key});

  final ValueChanged<DiaryEntry> onOpen;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  final _timeline = ScrollController();
  List<DiaryEntry>? _statsSource;
  late Map<DateTime, _DayHeatStat> _stats;
  int _maxCount = 0;
  int _maxText = 0;

  @override
  void dispose() {
    _timeline.dispose();
    super.dispose();
  }

  DateTime _dayKey(DateTime day) => DateTime(day.year, day.month, day.day);

  void _updateDailyStats(List<DiaryEntry> entries) {
    if (identical(_statsSource, entries)) return;
    final stats = <DateTime, _DayHeatStat>{};
    for (final entry in entries) {
      final day = _dayKey(entry.eventAt);
      final textLength = entry.plainText.trim().length;
      final existing = stats[day];
      if (existing == null) {
        stats[day] = _DayHeatStat(count: 1, textLength: textLength);
      } else {
        stats[day] = _DayHeatStat(
          count: existing.count + 1,
          textLength: existing.textLength + textLength,
        );
      }
    }
    _statsSource = entries;
    _stats = stats;
    _maxCount = stats.values.fold(0, (n, s) => s.count > n ? s.count : n);
    _maxText = stats.values.fold(
      0,
      (n, s) => s.textLength > n ? s.textLength : n,
    );
  }

  double _heatLevel(
    _DayHeatStat? stat, {
    required int maxCount,
    required int maxTextLength,
  }) {
    if (stat == null) {
      return 0;
    }
    final countScore = maxCount <= 0 ? 0.0 : stat.count / maxCount;
    final textScore = maxTextLength <= 0
        ? 0.0
        : stat.textLength / maxTextLength;
    return countScore > textScore ? countScore : textScore;
  }

  void _select(DateTime? day) {
    setState(() {
      _selectedDay = day;
      if (day != null) _focusedDay = day;
    });
    if (_timeline.hasClients && _timeline.offset > 0) _timeline.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final allEntries = context.select((DiaryAppState state) => state.entries);
    final c = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    _updateDailyStats(allEntries);
    final locale = isZh(context) ? 'zh_CN' : 'en_US';
    final selected = _selectedDay;
    final entries = selected == null
        ? allEntries
        : context.read<DiaryAppState>().entriesOfDay(selected);
    Color heatColor(double level) =>
        Color.lerp(c.surfaceContainerLow, c.primary, level * .63)!;
    Widget dayCell(BuildContext context, DateTime day, DateTime focused) {
      final heat = _heatLevel(
        _stats[_dayKey(day)],
        maxCount: _maxCount,
        maxTextLength: _maxText,
      );
      final active = isSameDay(day, selected);
      final today = isSameDay(day, DateTime.now());
      final fill = active
          ? c.primary
          : heat > 0
          ? heatColor(heat)
          : Colors.transparent;
      final foreground = active
          ? c.onPrimary
          : heat > 0
          ? (fill.computeLuminance() > .18 ? Colors.black87 : Colors.white)
          : day.month == focused.month
          ? c.onSurface
          : c.outline;
      return Center(
        child: AnimatedContainer(
          duration: MotionSpec.reduceMotion(context)
              ? Duration.zero
              : MotionSpec.short4,
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            border: today ? Border.all(color: c.primary, width: 1.6) : null,
          ),
          child: Text(
            '${day.day}',
            style: text.bodyMedium!.copyWith(
              color: foreground,
              fontWeight: active || today ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      );
    }

    final calendar = Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TableCalendar<DiaryEntry>(
              locale: locale,
              focusedDay: _focusedDay,
              firstDay: DateTime.utc(2010),
              lastDay: DateTime.utc(2100, 12, 31),
              availableGestures: AvailableGestures.horizontalSwipe,
              pageAnimationEnabled: !MotionSpec.reduceMotion(context),
              headerStyle: HeaderStyle(
                titleCentered: true,
                formatButtonVisible: false,
                titleTextStyle: text.titleMedium!,
                headerPadding: const EdgeInsets.only(bottom: 8),
                leftChevronIcon: Icon(
                  LucideIcons.chevronLeft,
                  color: c.primary,
                  size: 20,
                ),
                rightChevronIcon: Icon(
                  LucideIcons.chevronRight,
                  color: c.primary,
                  size: 20,
                ),
              ),
              rowHeight: 46,
              daysOfWeekHeight: 28,
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: text.bodySmall!.copyWith(
                  color: c.onSurfaceVariant,
                ),
                weekendStyle: text.bodySmall!.copyWith(color: c.primary),
              ),
              selectedDayPredicate: (day) => isSameDay(day, selected),
              onDaySelected: (day, _) =>
                  _select(isSameDay(day, selected) ? null : day),
              onPageChanged: (day) => setState(() {
                _focusedDay = day;
                if (_selectedDay?.month != day.month ||
                    _selectedDay?.year != day.year) {
                  _selectedDay = null;
                }
              }),
              calendarBuilders: CalendarBuilders<DiaryEntry>(
                prioritizedBuilder: dayCell,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: () => _select(DateTime.now()),
                  child: Text(tr(context, zh: '今天', en: 'Today')),
                ),
                Expanded(
                  child: FittedBox(
                    alignment: Alignment.centerRight,
                    fit: BoxFit.scaleDown,
                    child: _HeatLegend(heatFillColorBuilder: heatColor),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    final title = selected == null
        ? tr(context, zh: '时间线', en: 'Timeline')
        : DateFormat(
            isZh(context) ? 'M月d日 EEEE' : 'EEE, MMM d',
            locale,
          ).format(selected);
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final split = MediaQuery.sizeOf(context).width >= 1020;
    final feed = CustomScrollView(
      controller: _timeline,
      slivers: [
        if (!split) SliverToBoxAdapter(child: calendar),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(4, split ? 0 : 14, 0, 10),
            child: Row(
              children: [
                Expanded(child: Text(title, style: text.titleLarge)),
                if (selected != null)
                  TextButton(
                    onPressed: () => _select(null),
                    child: Text(tr(context, zh: '显示全部', en: 'Show all')),
                  )
                else
                  Text(
                    tr(
                      context,
                      zh: '${entries.length} 篇',
                      en: '${entries.length} entries',
                    ),
                    style: text.labelLarge!.copyWith(color: c.primary),
                  ),
              ],
            ),
          ),
        ),
        if (entries.isEmpty)
          SliverToBoxAdapter(
            child: EmptyMessage(
              icon: LucideIcons.calendarDays,
              title: selected == null
                  ? tr(context, zh: '暂无日记', en: 'No entries yet')
                  : tr(context, zh: '这天没有日记', en: 'No entries on this day'),
            ),
          )
        else
          SliverList.separated(
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final entry = entries[index];
              return EntryCard(
                key: ValueKey(entry.id),
                entry: entry,
                compact: true,
                onTap: () => widget.onOpen(entry),
              );
            },
          ),
        SliverToBoxAdapter(child: SizedBox(height: wide ? 32 : 110)),
      ],
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 18),
      child: split
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    primary: false,
                    padding: const EdgeInsets.only(bottom: 16),
                    child: calendar,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(flex: 6, child: feed),
              ],
            )
          : feed,
    );
  }
}

class _HeatLegend extends StatelessWidget {
  const _HeatLegend({required this.heatFillColorBuilder});

  final Color Function(double heat) heatFillColorBuilder;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tr(context, zh: '少', en: 'Less'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.72),
              fontWeight: FontWeight.w500,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 6),
          ...List<Widget>.generate(5, (index) {
            final heat = index / 4;
            return Container(
              margin: const EdgeInsets.only(right: 4),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: heatFillColorBuilder(heat),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
          Text(
            tr(context, zh: '多', en: 'More'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.72),
              fontWeight: FontWeight.w500,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeatStat {
  const _DayHeatStat({required this.count, required this.textLength});

  final int count;
  final int textLength;
}
