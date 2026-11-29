import 'dart:convert';

enum GlucoseUnit { mgdl, mmol }

const double mgdlPerMmol = 18.016;

/// User preferences. Target range is stored in mg/dL and is set by the user
/// (ideally from their doctor). The app does NOT decide what is healthy.
class AppSettings {
  final GlucoseUnit unit;

  /// null = NOT configured. The app never assumes a clinical target.
  final double? lowMgdl;
  final double? highMgdl;
  final bool arabic;
  final bool dark;
  final String patientName;

  /// '' (not said), 'type1', 'type2', 'gestational', 'other'. Only a label for the profile.
  final String diabetesType;
  final bool onboarded;

  const AppSettings({
    this.unit = GlucoseUnit.mgdl,
    this.lowMgdl,
    this.highMgdl,
    this.arabic = true,
    this.dark = false,
    this.patientName = '',
    this.diabetesType = '',
    this.onboarded = false,
  });

  AppSettings copyWith({
    GlucoseUnit? unit,
    double? lowMgdl,
    double? highMgdl,
    bool? arabic,
    bool? dark,
    String? patientName,
    String? diabetesType,
    bool? onboarded,
    bool clearTargets = false,
  }) => AppSettings(
    unit: unit ?? this.unit,
    lowMgdl: clearTargets ? null : (lowMgdl ?? this.lowMgdl),
    highMgdl: clearTargets ? null : (highMgdl ?? this.highMgdl),
    arabic: arabic ?? this.arabic,
    dark: dark ?? this.dark,
    patientName: patientName ?? this.patientName,
    diabetesType: diabetesType ?? this.diabetesType,
    onboarded: onboarded ?? this.onboarded,
  );

  Map<String, dynamic> toJson() => {
    'unit': unit.name,
    'low': lowMgdl,
    'high': highMgdl,
    'arabic': arabic,
    'dark': dark,
    'name': patientName,
    'dtype': diabetesType,
    'onboarded': onboarded,
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
    unit: j['unit'] == 'mmol' ? GlucoseUnit.mmol : GlucoseUnit.mgdl,
    lowMgdl: (j['low'] as num?)?.toDouble(),
    highMgdl: (j['high'] as num?)?.toDouble(),
    arabic: j['arabic'] as bool? ?? true,
    dark: j['dark'] as bool? ?? false,
    patientName: j['name'] as String? ?? '',
    diabetesType: j['dtype'] as String? ?? '',
    // Settings saved by the first version (before onboarding existed) count as onboarded.
    onboarded: j['onboarded'] as bool? ?? true,
  );

  String encode() => jsonEncode(toJson());

  bool get hasTargets => lowMgdl != null && highMgdl != null;

  /// Convert stored mg/dL to the display unit.
  double toDisplay(double mgdl) =>
      unit == GlucoseUnit.mgdl ? mgdl : mgdl / mgdlPerMmol;

  /// Convert a typed value in the display unit back to mg/dL.
  double fromDisplay(double v) =>
      unit == GlucoseUnit.mgdl ? v : v * mgdlPerMmol;

  String format(double mgdl) {
    final v = toDisplay(mgdl);
    return unit == GlucoseUnit.mgdl
        ? v.round().toString()
        : v.toStringAsFixed(1);
  }

  String get unitLabel => unit == GlucoseUnit.mgdl ? 'mg/dL' : 'mmol/L';
}
