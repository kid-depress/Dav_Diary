import 'dart:convert';

import 'package:diary/app/app.dart';
import 'package:diary/app/app_state.dart';
import 'package:diary/data/models/diary_entry.dart';
import 'package:diary/data/models/webdav_config.dart';
import 'package:diary/data/repositories/settings_repository.dart';
import 'package:diary/ui/editor/editor_page.dart';
import 'package:diary/ui/home/home_shell.dart';
import 'package:diary/ui/settings/settings_page.dart';
import 'package:diary/ui/settings/trash_page.dart';
import 'package:diary/ui/widgets/entry_card.dart';
import 'package:diary/ui/widgets/surfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DemoState extends ChangeNotifier implements DiaryAppState {
  @override
  List<DiaryEntry> entries = List.generate(6, (i) {
    final day = DateTime.now().subtract(Duration(days: i));
    final body = [
      '傍晚沿着湖边走了很久。远处的山一点点变成蓝色，水面上还留着一小片金色。',
      '窗外在下雨，刚好读完了上次借的那本书。',
      '早起十分钟，给自己做了一杯手冲咖啡。',
      '门前的树落了叶，路好像宽了一点。',
      '在街角遇见一只橘猫。',
      '今天终于把阳台收拾好了。',
    ][i];
    return DiaryEntry(
      id: '$i',
      title: ['湖边散步', '雨天读书', '清晨', '回家的路', '偶遇', '周末小记'][i],
      deltaJson: jsonEncode([
        {'insert': '$body\n'},
      ]),
      plainText: body,
      createdAt: day,
      updatedAt: day,
      eventAt: day,
      mood: i.isEven ? '🙂' : '',
      weather: i == 1 ? '🌧️' : '',
      location: i == 0 ? '西湖' : '',
      attachments: const [],
    );
  });
  @override
  Set<DateTime> get markedDays =>
      entries.map((e) => DateUtils.dateOnly(e.eventAt)).toSet();
  @override
  bool syncing = false;
  void setSyncing(bool value) {
    syncing = value;
    notifyListeners();
  }

  void replaceEntries(List<DiaryEntry> value) {
    entries = value;
    notifyListeners();
  }

  @override
  String get dailyQuoteText => '慢慢走，沿途的风景也值得收藏。';
  @override
  bool dailyQuoteEnabled = true;
  @override
  Future<void> setDailyQuoteEnabled(bool enabled) async {
    dailyQuoteEnabled = enabled;
    notifyListeners();
  }

  @override
  String homeLayoutMode = 'grid';
  @override
  Future<void> setHomeLayoutMode(String mode) async {
    homeLayoutMode = mode;
    notifyListeners();
  }

  @override
  List<DiaryEntry> entriesOfDay(DateTime day) =>
      entries.where((e) => DateUtils.isSameDay(day, e.eventAt)).toList();
  @override
  ThemeMode get themeMode => ThemeMode.system;
  @override
  Color? get themeSeedColor => null;
  @override
  Locale locale = const Locale('zh', 'CN');
  @override
  WebDavConfig get webDavConfig => const WebDavConfig();
  @override
  DateTime? get lastSyncAt => null;
  @override
  Future<List<DiaryEntry>> listDeletedEntries() async => entries;
  int refreshCount = 0;
  @override
  Future<void> refreshEntries() async {
    refreshCount++;
  }

  DiaryEntry? saved;
  @override
  Future<void> saveEntry(DiaryEntry entry) async {
    saved = entry;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget demo(
  DemoState state, {
  Widget page = const HomeShell(),
  Brightness brightness = Brightness.light,
}) => ChangeNotifierProvider<DiaryAppState>.value(
  value: state,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: diaryTheme(brightness: brightness),
    locale: state.locale,
    supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      FlutterQuillLocalizations.delegate,
    ],
    home: page,
  ),
);

void setSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('journal quote follows the setting in the upper left', (
    tester,
  ) async {
    final state = DemoState();
    setSize(tester, const Size(360, 740));
    await tester.pumpWidget(demo(state));
    await tester.pumpAndSettle();
    final quote = find.text(state.dailyQuoteText);
    expect(quote, findsOneWidget);
    expect(
      tester.getRect(quote).right,
      lessThan(tester.getRect(find.byTooltip('搜索日记')).left),
    );
    final listTop = tester.getRect(find.text('全部日记')).top;
    expect(tester.getRect(quote).bottom, lessThan(listTop));
    expect(listTop, lessThan(120));
    await state.setDailyQuoteEnabled(false);
    await tester.pumpAndSettle();
    expect(quote, findsNothing);
    expect(find.text('Kidiary'), findsOneWidget);
    await state.setDailyQuoteEnabled(true);
    tester.view.physicalSize = const Size(1152, 680);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(quote).right,
      lessThan(tester.getRect(find.byType(TextField)).left),
    );
  });

  testWidgets('mobile navigation stays fixed with new entry above it', (
    tester,
  ) async {
    setSize(tester, const Size(390, 844));
    await tester.pumpWidget(demo(DemoState()));
    await tester.pumpAndSettle();
    final bar = find.ancestor(
      of: find.text('日记'),
      matching: find.byType(GlassPanel),
    );
    final bounds = tester.getRect(bar);
    final create = find.byTooltip('写日记');
    expect(tester.getRect(create).bottom, lessThan(bounds.top));
    for (final label in ['日历', '设置', '日记']) {
      await tester.tap(find.descendant(of: bar, matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(tester.getRect(bar), bounds);
      expect(create, label == '日记' ? findsOneWidget : findsNothing);
    }
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.byType(EditorPage), findsOneWidget);
  });

  testWidgets(
    'scroll and sync overlays leave visible cards mounted and unchanged',
    (tester) async {
      final state = DemoState();
      final sample = state.entries.first;
      state.entries = List.generate(40, (i) => sample.copyWith(id: 'item$i'));
      setSize(tester, const Size(390, 844));
      await tester.pumpWidget(demo(state));
      await tester.pumpAndSettle();
      final scroll = tester
          .widget<CustomScrollView>(find.byType(CustomScrollView))
          .controller!;
      scroll.jumpTo(340);
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('item4'));
      final original = tester.widget<EntryCard>(card);
      expect(find.byTooltip('回到顶部'), findsNothing);
      scroll.jumpTo(380);
      await tester.pumpAndSettle();
      expect(find.byTooltip('回到顶部'), findsOneWidget);
      expect(
        tester
            .getRect(find.byTooltip('回到顶部'))
            .overlaps(tester.getRect(find.byTooltip('写日记'))),
        isFalse,
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.widget<EntryCard>(card), same(original));
      state.setSyncing(true);
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.widget<EntryCard>(card), same(original));
      state.setSyncing(false);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('回到顶部'));
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
      expect(find.byTooltip('回到顶部'), findsNothing);
    },
  );

  testWidgets(
    'preview returns without reloading and both tabs reflect changes',
    (tester) async {
      final state = DemoState();
      setSize(tester, const Size(1152, 680));
      await tester.pumpWidget(demo(state));
      await tester.pumpAndSettle();
      await tester.tap(find.text('湖边散步'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(state.refreshCount, 0);
      await tester.tap(find.text('日历').last);
      await tester.pumpAndSettle();
      state.replaceEntries([state.entries.first.copyWith(title: '新标题')]);
      await tester.pumpAndSettle();
      expect(find.text('已记录 1 天'), findsOneWidget);
      expect(find.text('新标题'), findsOneWidget);
      await tester.tap(find.text('日记').last);
      await tester.pumpAndSettle();
      expect(find.text('新标题'), findsOneWidget);
      expect(find.byType(EntryCard), findsOneWidget);
    },
  );

  test('custom accents and list mode survive reopening preferences', () async {
    SharedPreferences.setMockInitialValues({
      'theme_seed_color': 0xFF586E8D,
      'home_layout_mode': 'masonry',
    });
    final settings = SettingsRepository();
    expect(await settings.loadThemeSeedColor(), const Color(0xFF586E8D));
    expect(await settings.loadHomeLayoutMode(), 'grid');
    await settings.saveThemeSeedColor(null);
    await settings.saveHomeLayoutMode('list');
    expect(await SettingsRepository().loadThemeSeedColor(), isNull);
    expect(await SettingsRepository().loadHomeLayoutMode(), 'list');
    await settings.saveThemeSeedColor(diarySeed);
    expect(await SettingsRepository().loadThemeSeedColor(), diarySeed);
  });

  testWidgets('a desktop search stays visible after resizing', (tester) async {
    final state = DemoState();
    setSize(tester, const Size(1000, 700));
    await tester.pumpWidget(demo(state));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '雨天');
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    expect(find.text('雨天'), findsOneWidget);
    expect(find.byType(EntryCard), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(EntryCard), findsWidgets);
  });

  for (final size in [const Size(360, 740), const Size(1152, 680)]) {
    testWidgets('search, layout and navigation at $size', (tester) async {
      final state = DemoState();
      setSize(tester, size);
      await tester.pumpWidget(demo(state));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('列表视图'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EntryCard>(find.byType(EntryCard).first).compact,
        isTrue,
      );
      if (size.width < 840) await tester.tap(find.byTooltip('搜索日记'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '咖啡');
      await tester.pumpAndSettle();
      expect(find.text('清晨'), findsOneWidget);
      expect(find.byType(EntryCard), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'missing');
      await tester.pumpAndSettle();
      expect(find.text('没有找到日记'), findsOneWidget);
      await tester.tap(find.text('日历').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('今天'));
      await tester.pumpAndSettle();
      expect(find.byType(EntryCard), findsOneWidget);
      await tester.tap(find.text('设置').last);
      await tester.pumpAndSettle();
      expect(find.text('云同步'), findsOneWidget);
    });
  }
  testWidgets('a 320-wide journal fits two columns or a full row', (
    tester,
  ) async {
    setSize(tester, const Size(320, 640));
    await tester.pumpWidget(demo(DemoState()));
    await tester.pumpAndSettle();
    final cards = find.byType(EntryCard);
    final left = tester.getRect(cards.first);
    final right = tester.getRect(cards.at(1));
    expect(left.top, right.top);
    expect(left.left, 8);
    expect(right.right, 312);

    await tester.tap(find.byTooltip('列表视图'));
    await tester.pumpAndSettle();
    final row = tester.getRect(cards.first);
    expect(row.left, left.left);
    expect(row.right, right.right);
  });

  testWidgets('small windows and English dark mode', (tester) async {
    final state = DemoState()..locale = const Locale('en', 'US');
    setSize(tester, const Size(320, 490));
    for (final page in const [
      AppearanceSettingsPage(),
      WebDavSettingsPage(),
      TrashPage(),
      EditorPage(),
      HomeShell(),
    ]) {
      await tester.pumpWidget(
        demo(state, page: page, brightness: Brightness.dark),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('edit keeps existing title and body', (tester) async {
    final state = DemoState();
    setSize(tester, const Size(390, 800));
    await tester.pumpWidget(demo(state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('湖边散步'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(state.saved?.title, state.entries.first.title);
    expect(state.saved?.plainText, state.entries.first.plainText);
  });
}
