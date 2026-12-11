import 'dart:async';

import 'package:flutter/foundation.dart'
    show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:brian_app/data/apple_emoji_mart_preload.dart';
import 'package:brian_app/firebase_options.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/home_resolver.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/locale/locale_controller.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/theme_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:brian_app/services/user_profile_service.dart';

final themeProvider = ThemeProvider();
final localeController = LocaleController();

/// Системные панели всегда видимы (edge-to-edge) во всём приложении.
void configureSystemUiMode() {
  if (kIsWeb) return;
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
}

/// Прозрачные бары; иконки навигации под светлую/тёмную тему приложения.
void applySystemUiOverlayStyle(Brightness appBrightness) {
  final iconBrightness = appBrightness == Brightness.dark
      ? Brightness.light
      : Brightness.dark;
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconBrightness,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: iconBrightness,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
  );
}

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  await dotenv.load(fileName: '.env', isOptional: true);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await themeProvider.ensureLoaded();
  await localeController.ensureLoaded();
  await AppleEmojiMart.preload();
  configureSystemUiMode();
  await SystemChrome.setPreferredOrientations(
    const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
    ],
  );

  final platformBrightness =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;
  final isDarkSystem = platformBrightness == Brightness.dark;

  applySystemUiOverlayStyle(
    isDarkSystem ? Brightness.dark : Brightness.light,
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    themeProvider.addListener(_onThemeChanged);
    localeController.addListener(_onLocaleChanged);
    WidgetsBinding.instance.addObserver(this);
    _syncPlatformBrightness();
    configureSystemUiMode();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      configureSystemUiMode();
      applySystemUiOverlayStyle(
        themeProvider.isDark ? Brightness.dark : Brightness.light,
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    themeProvider.removeListener(_onThemeChanged);
    localeController.removeListener(_onLocaleChanged);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    _syncPlatformBrightness();
  }

  void _syncPlatformBrightness() {
    final b = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    themeProvider.updateSystemBrightness(b);
  }

  void _onThemeChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onLocaleChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Фактическая яркость (учёт system / light / dark).
    final effectiveBrightness =
        themeProvider.isDark ? Brightness.dark : Brightness.light;

    // После первого кадра включаем выбранную тему (в т.ч. тёмную), затем скрываем сплеш.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      themeProvider.setSplashRemoved();
      FlutterNativeSplash.remove();
    });

    // Настраиваем цвета иконок статус-бара и навигации под текущую тему.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      configureSystemUiMode();
      applySystemUiOverlayStyle(effectiveBrightness);
    });

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, authSnapshot) {
        UsersData.syncWithFirebase(authSnapshot.data);
        final user = authSnapshot.data;
        if (user != null) {
          unawaited(
            UserProfileService().ensureProfileForSession(user),
          );
        }
        return MaterialApp(
          key: ValueKey<Object>(authSnapshot.data?.uid ?? 'signed_out'),
          title: 'Ghosttime',
          debugShowCheckedModeBanner: false,
          locale: localeController.materialLocale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: (locales, supported) {
            return LocaleController.resolveLocaleList(
              locales ?? const [],
              supported,
            );
          },
          themeMode: themeProvider.themeMode,
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          home: HomeResolver(user: authSnapshot.data),
          // Фиксируем масштаб текста независимым от настроек телефона.
          builder: (context, child) {
            return ValueListenableBuilder<int>(
              valueListenable: UsersData.userProfileUiRevision,
              builder: (context, _, __) {
                final mq = MediaQuery.of(context);
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: effectiveBrightness ==
                            Brightness.dark
                        ? Brightness.light
                        : Brightness.dark,
                    systemNavigationBarColor: Colors.transparent,
                    systemNavigationBarDividerColor: Colors.transparent,
                    systemNavigationBarContrastEnforced: false,
                    systemNavigationBarIconBrightness: effectiveBrightness ==
                            Brightness.dark
                        ? Brightness.light
                        : Brightness.dark,
                  ),
                  child: MediaQuery(
                    data: mq.copyWith(
                      textScaler: const TextScaler.linear(1.0),
                    ),
                    child: child ?? const SizedBox.shrink(),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final colors = AppColors.forBrightness(
      brightness,
      themeProvider.primarySeed,
    );
    const fontFamily = 'Moscow Sans';

    final baseTextTheme = ThemeData(brightness: brightness).textTheme;
    final textTheme = TextTheme(
      displayLarge: baseTextTheme.displayLarge!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      displayMedium: baseTextTheme.displayMedium!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      headlineLarge: baseTextTheme.headlineLarge!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
        fontWeight: FontWeight.w800,
      ),
      headlineMedium: baseTextTheme.headlineMedium!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: baseTextTheme.titleLarge!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
        fontWeight: FontWeight.w800,
      ),
      titleMedium: baseTextTheme.titleMedium!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: baseTextTheme.titleSmall!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: baseTextTheme.bodyLarge!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
      ),
      bodyMedium: baseTextTheme.bodyMedium!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
      ),
      bodySmall: baseTextTheme.bodySmall!.copyWith(
        fontFamily: fontFamily,
        color: colors.textSecondary,
      ),
      labelLarge: baseTextTheme.labelLarge!.copyWith(
        fontFamily: fontFamily,
        color: colors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: baseTextTheme.labelMedium!.copyWith(
        fontFamily: fontFamily,
        color: colors.textSecondary,
      ),
      labelSmall: baseTextTheme.labelSmall!.copyWith(
        fontFamily: fontFamily,
        color: colors.textTertiary,
      ),
    );

    return ThemeData(
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: colors.primary,
        brightness: brightness,
      ).copyWith(
        surface: colors.surface,
        onSurface: colors.textPrimary,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
      ),
      useMaterial3: true,
      scaffoldBackgroundColor: Colors.transparent,
      fontFamily: fontFamily,
      textTheme: textTheme,
      // Иначе из темы подставляется focusedBorder толще enabled — поле вырастает по высоте.
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
      ),
      extensions: [colors],
    );
  }
}
