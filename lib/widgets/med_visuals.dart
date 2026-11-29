import 'package:flutter/material.dart';

import '../models/medication.dart';

IconData typeIcon(MedType t) => switch (t) {
  MedType.pill => Icons.medication_rounded,
  MedType.capsule => Icons.medication_liquid_rounded,
  MedType.syrup => Icons.local_drink_rounded,
  MedType.injection => Icons.vaccines_rounded,
  MedType.drops => Icons.water_drop_rounded,
  MedType.cream => Icons.sanitizer_rounded,
};

enum DayPart { morning, noon, evening, night }

DayPart dayPartOf(int minute) {
  final h = minute ~/ 60;
  if (h >= 5 && h < 12) return DayPart.morning;
  if (h >= 12 && h < 17) return DayPart.noon;
  if (h >= 17 && h < 21) return DayPart.evening;
  return DayPart.night;
}

IconData dayPartIcon(DayPart p) => switch (p) {
  DayPart.morning => Icons.wb_sunny_outlined,
  DayPart.noon => Icons.light_mode_rounded,
  DayPart.evening => Icons.wb_twilight_rounded,
  DayPart.night => Icons.nightlight_round,
};

/// Text color that reads on a surface tinted with [c] (AA in light and dark).
Color medInk(BuildContext context, Color c) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return dark
      ? Color.lerp(c, Colors.white, 0.45)!
      : Color.lerp(c, const Color(0xFF0B1513), 0.55)!;
}
