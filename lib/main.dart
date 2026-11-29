import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/strings.dart';
import 'providers/app_state.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'services/notifications.dart';
import 'services/secure_kv.dart';
import 'services/storage.dart';
import 'theme/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final storage = Storage(prefs, secure: await openSecureStore());
  await storage.init();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(
        storage,
        notifications: LocalNotificationService(),
      ),
      child: const GlucoseApp(),
    ),
  );
}

/// The encrypted store, or null when this platform has none.
///
/// Readings are health data, so they are encrypted at rest whenever the
/// platform can do it. When it cannot (a desktop without a keyring, a Keystore
/// that failed after a restore), the app still starts and falls back to plain
/// shared_preferences rather than locking the user out of their own log.
Future<SecureKv?> openSecureStore() async {
  final kv = FlutterSecureKv();
  return await kv.probe() ? kv : null;
}

class GlucoseApp extends StatelessWidget {
  /// [splashDuration] is shortened in tests.
  final Duration splashDuration;

  /// Only used by screenshot tests to supply an Arabic-capable font.
  final List<String>? fontFallback;
  const GlucoseApp({
    super.key,
    this.splashDuration = const Duration(milliseconds: 1900),
    this.fontFallback,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    final t = T(s.arabic);
    return ChangeNotifierProvider.value(
      value: app.meds,
      child: MaterialApp(
        title: t.appTitle,
        debugShowCheckedModeBanner: false,
        // Force text direction from our own setting (no extra localization package needed).
        builder: (context, child) => Directionality(
          textDirection: s.arabic ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        ),
        locale: Locale(s.arabic ? 'ar' : 'en'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        themeMode: s.dark ? ThemeMode.dark : ThemeMode.light,
        theme: buildTheme(Brightness.light, fontFallback: fontFallback),
        darkTheme: buildTheme(Brightness.dark, fontFallback: fontFallback),
        home: AppRoot(splashDuration: splashDuration),
      ),
    );
  }
}

/// Chooses what to show: splash, then onboarding (first run) or the app.
class AppRoot extends StatefulWidget {
  final Duration splashDuration;
  const AppRoot({super.key, required this.splashDuration});
  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  bool _splashDone = false;
  late bool _inOnboarding = !context.read<AppState>().settings.onboarded;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final Widget page;
    if (!_splashDone) {
      page = SplashScreen(
        key: const ValueKey('splash'),
        duration: widget.splashDuration,
        onDone: () => setState(() => _splashDone = true),
      );
    } else if (app.loadError != null) {
      page = const LoadErrorScreen(key: ValueKey('error'));
    } else if (_inOnboarding) {
      page = OnboardingScreen(
        key: const ValueKey('onboarding'),
        onDone: () => setState(() => _inOnboarding = false),
      );
    } else {
      page = const HomeScreen(key: ValueKey('home'));
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOut,
      child: page,
    );
  }
}
