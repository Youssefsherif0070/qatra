import 'package:flutter/material.dart';

/// Qatra brand colors. Deep green, soft warm backgrounds, one warm accent.
class Brand {
  static const teal = Color(0xFF1F8A70);
  static const tealDeep = Color(0xFF0B3D3A);
  static const mint = Color(0xFF4FD1A5);
  static const ink = Color(0xFF12302D);
  static const warm = Color(0xFFF2994A);
  static const paper = Color(0xFFF7F5EF);
  static const tint = Color(0xFFEAF3EF);
  static const muted = Color(0xFF6B7F7B);
  static const pink = Color(0xFF3FA37F);
  static const bgLight = Color(0xFFF7F5EF);
  static const bgDark = Color(0xFF0B1513);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1F8A70), Color(0xFF13605A), Color(0xFF0B3D3A)],
    stops: [0, 0.55, 1.2],
  );
}

ThemeData buildTheme(Brightness b, {List<String>? fontFallback}) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: Brand.teal, brightness: b)
      .copyWith(
        primary: dark ? Brand.mint : const Color(0xFF187059),
        surface: dark ? const Color(0xFF13211E) : Colors.white,
      );
  final radius = BorderRadius.circular(16);
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'PlexArabic',
    fontFamilyFallback: fontFallback,
    colorScheme: scheme,
    extensions: [dark ? QStatus.dark : QStatus.light],
    scaffoldBackgroundColor: dark ? Brand.bgDark : Brand.bgLight,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'PlexArabic',
        fontFamilyFallback: fontFallback,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: dark ? Colors.white : Brand.ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: TextStyle(
          fontFamily: 'PlexArabic',
          fontFamilyFallback: fontFallback,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: TextStyle(
          fontFamily: 'PlexArabic',
          fontFamilyFallback: fontFallback,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      side: BorderSide(color: scheme.outlineVariant),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      elevation: 0,
      height: 68,
      indicatorColor: scheme.primary.withValues(alpha: 0.14),
      labelTextStyle: WidgetStateProperty.all(
        TextStyle(
          fontFamily: 'PlexArabic',
          fontFamilyFallback: fontFallback,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(
        fontFamily: 'PlexArabic',
        fontFamilyFallback: fontFallback,
        color: scheme.onInverseSurface,
        fontSize: 14,
      ),
      actionTextColor: scheme.inversePrimary,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Brand.teal,
      foregroundColor: Colors.white,
      elevation: 0,
      highlightElevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
  );
}

/// Dose status colors. Always shown with an icon and a word, never color alone.
class QStatus extends ThemeExtension<QStatus> {
  final Color upcoming, taken, skipped, missed;
  const QStatus({
    required this.upcoming,
    required this.taken,
    required this.skipped,
    required this.missed,
  });
  static const light = QStatus(
    upcoming: Color(0xFF2F6FD6),
    taken: Color(0xFF16805A),
    skipped: Color(0xFFB87408),
    missed: Color(0xFFD14B45),
  );
  static const dark = QStatus(
    upcoming: Color(0xFF7DB0FF),
    taken: Color(0xFF4FD1A5),
    skipped: Color(0xFFF2B65A),
    missed: Color(0xFFFF8F89),
  );
  @override
  QStatus copyWith({
    Color? upcoming,
    Color? taken,
    Color? skipped,
    Color? missed,
  }) => QStatus(
    upcoming: upcoming ?? this.upcoming,
    taken: taken ?? this.taken,
    skipped: skipped ?? this.skipped,
    missed: missed ?? this.missed,
  );
  @override
  QStatus lerp(QStatus? o, double t) => o == null
      ? this
      : QStatus(
          upcoming: Color.lerp(upcoming, o.upcoming, t)!,
          taken: Color.lerp(taken, o.taken, t)!,
          skipped: Color.lerp(skipped, o.skipped, t)!,
          missed: Color.lerp(missed, o.missed, t)!,
        );
}
