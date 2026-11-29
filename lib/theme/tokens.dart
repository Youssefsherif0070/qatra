import 'package:flutter/material.dart';

/// Design tokens: 4/8 spacing grid, radii and elevations used by every screen.
class Space {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32;
}

class Radii {
  static const double chip = 12, field = 16, card = 22, sheet = 28;
  static BorderRadius get cardR => BorderRadius.circular(card);
  static BorderRadius get fieldR => BorderRadius.circular(field);
}

class Elev {
  /// Cards are flat with a hairline border (see theme); only floating things lift.
  static const double none = 0, fab = 3, sheet = 6;
}

/// Minimum touch target (dp).
const double kMinTarget = 48;
