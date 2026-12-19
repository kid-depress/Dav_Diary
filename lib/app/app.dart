import 'package:diary/app/app_state.dart';
import 'package:diary/app/i18n.dart';
import 'package:diary/data/database/app_database.dart';
import 'package:diary/data/repositories/diary_repository.dart';
import 'package:diary/data/repositories/settings_repository.dart';
import 'package:diary/services/daily_quote_service.dart';
import 'package:diary/services/storage_service.dart';
import 'package:diary/services/sync_service.dart';
import 'package:diary/ui/home/home_shell.dart';
import 'package:diary/ui/motion/motion_route.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:provider/provider.dart';

class DiaryAppBootstrap extends StatefulWidget {
  const DiaryAppBootstrap({super.key});

  @override
  State<DiaryAppBootstrap> createState() => _DiaryAppBootstrapState();
}

class _DiaryAppBootstrapState extends State<DiaryAppBootstrap> {
  late final DiaryAppState _appState;
  late final Future<void> _initFuture;

  @override
  void initState() {
    super.initState();
    final diaryRepository = DiaryRepository(AppDatabase.instance);
    final settingsRepository = SettingsRepository();
    final syncService = SyncService(diaryRepository, settingsRepository);
    const storageService = StorageService();
    const dailyQuoteService = DailyQuoteService();
    _appState = DiaryAppState(
      diaryRepository: diaryRepository,
      settingsRepository: settingsRepository,
      syncService: syncService,
      storageService: storageService,
      dailyQuoteService: dailyQuoteService,
    );
    _initFuture = _appState.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initFuture,
      builder: (context, snapshot) {
        return ChangeNotifierProvider<DiaryAppState>.value(
          value: _appState,
          child: Selector<DiaryAppState, (Locale, ThemeMode, Color?)>(
            selector: (_, state) =>
                (state.locale, state.themeMode, state.themeSeedColor),
            builder: (context, appearance, _) {
              final (locale, themeMode, seed) = appearance;
              return DynamicColorBuilder(
                builder: (light, dark) => MaterialApp(
                  onGenerateTitle: (context) =>
                      tr(context, zh: '日记', en: 'Diary'),
                  debugShowCheckedModeBanner: false,
                  locale: locale,
                  supportedLocales: const [
                    Locale('zh', 'CN'),
                    Locale('en', 'US'),
                  ],
                  themeMode: themeMode,
                  theme: diaryTheme(
                    brightness: Brightness.light,
                    seedColor: seed ?? light?.primary ?? diarySeed,
                  ),
                  darkTheme: diaryTheme(
                    brightness: Brightness.dark,
                    seedColor: seed ?? light?.primary ?? diarySeed,
                  ),
                  localizationsDelegates: const [
                    GlobalMaterialLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    FlutterQuillLocalizations.delegate,
                  ],
                  home: const HomeShell(),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

const diarySeed = Color(0xFF32786D);

ThemeData diaryTheme({
  required Brightness brightness,
  Color seedColor = diarySeed,
}) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: brightness,
  );
  Color wash(Color color, double amount) =>
      Color.lerp(color, base.primary, amount)!;
  final paper = dark ? wash(const Color(0xFF1D2024), .045) : Colors.white;
  final scheme = base.copyWith(
    primaryContainer: Color.lerp(paper, base.primary, dark ? .25 : .18),
    onPrimaryContainer: base.onSurface,
    surface: wash(
      dark ? const Color(0xFF101215) : const Color(0xFFFAFBFC),
      dark ? .028 : .042,
    ),
    surfaceContainerLowest: paper,
    surfaceContainerLow: wash(paper, dark ? .07 : .055),
    surfaceContainer: wash(paper, dark ? .105 : .085),
    surfaceContainerHigh: wash(paper, dark ? .14 : .11),
    surfaceContainerHighest: wash(paper, dark ? .19 : .15),
  );
  final theme = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamilyFallback: const [
      'Microsoft YaHei UI',
      'PingFang SC',
      'Noto Sans CJK SC',
    ],
  );
  final text = theme.textTheme;
  RoundedSuperellipseBorder shape(double radius) =>
      RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius));
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(17),
    borderSide: BorderSide.none,
  );
  return theme.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge!.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
      ),
      headlineMedium: text.headlineMedium!.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -.7,
      ),
      headlineSmall: text.headlineSmall!.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -.5,
      ),
      titleLarge: text.titleLarge!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -.3,
      ),
      titleMedium: text.titleMedium!.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: text.bodyMedium!.copyWith(height: 1.55, letterSpacing: 0),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: MotionPageTransitionsBuilder(),
        TargetPlatform.windows: MotionPageTransitionsBuilder(),
      },
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: paper,
      surfaceTintColor: Colors.transparent,
      shape: shape(28).copyWith(
        side: BorderSide(
          color: scheme.outline.withValues(alpha: dark ? .22 : .13),
          width: .7,
        ),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    appBarTheme: AppBarThemeData(
      centerTitle: true,
      toolbarHeight: 64,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleMedium!.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      surfaceTintColor: Colors.transparent,
      backgroundColor: scheme.surface,
      actionsPadding: const EdgeInsets.only(right: 12),
    ),
    dividerTheme: DividerThemeData(
      thickness: .7,
      space: 1,
      color: scheme.outlineVariant.withValues(alpha: .52),
    ),
    listTileTheme: ListTileThemeData(
      shape: shape(18),
      iconColor: scheme.primary,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: paper,
      shape: shape(32),
      elevation: 4,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: paper,
      shape: shape(20),
      elevation: 4,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 600),
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 19),
        textStyle: text.labelLarge!.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        side: BorderSide.none,
        backgroundColor: scheme.surfaceContainerLow,
        selectedBackgroundColor: scheme.primaryContainer,
        selectedForegroundColor: scheme.onPrimaryContainer,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: scheme.surfaceContainerLow,
      selectedColor: scheme.secondaryContainer,
      iconTheme: IconThemeData(color: scheme.primary, size: 17),
      labelStyle: text.labelLarge!.copyWith(color: scheme.onSurface),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      border: field,
      enabledBorder: field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      focusedBorder: field.copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: shape(18),
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: text.bodyMedium!.copyWith(
        color: scheme.onInverseSurface,
      ),
    ),
  );
}
