import 'dart:convert';

enum MedType { pill, capsule, syrup, injection, drops, cream }

/// Colors a medicine can have (stored as ARGB ints).
const medColors = [
  0xFF1F8A70,
  0xFF4C8DF6,
  0xFF8B6FE8,
  0xFFFF7A59,
  0xFFF2A93B,
  0xFFE86A9A,
];

/// A pause: doses are not due from [from] to [to] (dates, inclusive). [to] == null = still paused.
class PauseRange {
  final DateTime from;
  final DateTime? to;
  const PauseRange(this.from, [this.to]);
  bool covers(DateTime d) =>
      !d.isBefore(from) && (to == null || !d.isAfter(to!));
}

/// A medicine the user takes. Everything here is typed by the user; the app gives no
/// medical advice and never suggests or changes a dose.
class Medication {
  final String id;

  /// Number used to build notification ids (unique per medicine).
  final int nid;
  final String name;

  /// Free text typed by the user, e.g. "500 mg" or "2 tablets".
  final String dosage;

  /// Minutes after midnight, sorted, unique. 1 to [maxTimes] entries.
  final List<int> times;

  /// 1 = Monday ... 7 = Sunday. Empty = every day.
  final Set<int> weekdays;

  /// Date only (time ignored).
  final DateTime start;

  /// Date only, inclusive. null = no end date.
  final DateTime? end;
  final String notes;
  final bool remindersOn;
  final MedType type;

  /// ARGB int from [medColors].
  final int color;

  /// Pauses, oldest first. Past doses inside a pause are not counted as missed.
  final List<PauseRange> pauses;

  static const maxTimes = 8;

  const Medication({
    required this.id,
    required this.nid,
    required this.name,
    this.dosage = '',
    required this.times,
    this.weekdays = const {},
    required this.start,
    this.end,
    this.notes = '',
    this.remindersOn = true,
    this.type = MedType.pill,
    this.color = 0xFF1F8A70,
    this.pauses = const [],
  });

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Medication copyWith({
    String? name,
    String? dosage,
    List<int>? times,
    Set<int>? weekdays,
    DateTime? start,
    DateTime? end,
    bool clearEnd = false,
    String? notes,
    bool? remindersOn,
    MedType? type,
    int? color,
    List<PauseRange>? pauses,
  }) => Medication(
    id: id,
    nid: nid,
    name: name ?? this.name,
    dosage: dosage ?? this.dosage,
    times: times ?? this.times,
    weekdays: weekdays ?? this.weekdays,
    start: start ?? this.start,
    end: clearEnd ? null : (end ?? this.end),
    notes: notes ?? this.notes,
    remindersOn: remindersOn ?? this.remindersOn,
    type: type ?? this.type,
    color: color ?? this.color,
    pauses: pauses ?? this.pauses,
  );

  bool get isPaused => pauses.isNotEmpty && pauses.last.to == null;

  Medication pausedFrom(DateTime day) => isPaused
      ? this
      : copyWith(pauses: [...pauses, PauseRange(dateOnly(day))]);

  /// Ends the open pause the day before [day], so [day] is due again.
  Medication resumedOn(DateTime day) => !isPaused
      ? this
      : copyWith(
          pauses: [
            ...pauses.take(pauses.length - 1),
            PauseRange(
              pauses.last.from,
              dateOnly(day).subtract(const Duration(days: 1)),
            ),
          ],
        );

  bool get everyDay => weekdays.isEmpty || weekdays.length == 7;

  /// True when the medicine is scheduled on [day] (date range and weekday both match).
  bool dueOn(DateTime day) {
    final d = dateOnly(day);
    if (d.isBefore(dateOnly(start))) return false;
    if (end != null && d.isAfter(dateOnly(end!))) return false;
    if (pauses.any((p) => p.covers(d))) return false;
    return everyDay || weekdays.contains(d.weekday);
  }

  /// Null when valid, else a short error code used by the form.
  static String? validateName(String v) =>
      v.trim().isEmpty ? 'name' : (v.trim().length > 60 ? 'nameLong' : null);

  Map<String, dynamic> toJson() => {
    'id': id,
    'nid': nid,
    'name': name,
    'dose': dosage,
    'times': times,
    'days': weekdays.toList()..sort(),
    'start': dateOnly(start).toIso8601String(),
    'end': end == null ? null : dateOnly(end!).toIso8601String(),
    'notes': notes,
    'on': remindersOn,
    'type': type.name,
    'color': color,
    'pauses': [
      for (final p in pauses)
        [
          dateOnly(p.from).toIso8601String(),
          p.to == null ? null : dateOnly(p.to!).toIso8601String(),
        ],
    ],
  };

  factory Medication.fromJson(Map<String, dynamic> j) => Medication(
    id: j['id'] as String,
    nid: j['nid'] as int,
    name: j['name'] as String,
    dosage: j['dose'] as String? ?? '',
    times: ((j['times'] as List).map((e) => e as int).toSet().toList()..sort()),
    weekdays: ((j['days'] as List?) ?? const []).map((e) => e as int).toSet(),
    start: DateTime.parse(j['start'] as String),
    end: j['end'] == null ? null : DateTime.parse(j['end'] as String),
    notes: j['notes'] as String? ?? '',
    remindersOn: j['on'] as bool? ?? true,
    type: MedType.values.firstWhere(
      (x) => x.name == j['type'],
      orElse: () => MedType.pill,
    ),
    color: j['color'] as int? ?? 0xFF1F8A70,
    pauses: [
      for (final p in (j['pauses'] as List?) ?? const [])
        PauseRange(
          DateTime.parse((p as List)[0] as String),
          p[1] == null ? null : DateTime.parse(p[1] as String),
        ),
    ],
  );

  static String encodeList(List<Medication> l) =>
      jsonEncode([for (final m in l) m.toJson()]);
  static List<Medication> decodeList(String s) => [
    for (final e in jsonDecode(s) as List)
      Medication.fromJson(e as Map<String, dynamic>),
  ];
}

enum DoseStatus { taken, skipped }

/// What the user recorded for one scheduled dose.
class DoseLog {
  final String medId;

  /// Date only.
  final DateTime day;

  /// Scheduled minute of the day.
  final int minute;
  final DoseStatus status;
  final DateTime loggedAt;

  const DoseLog({
    required this.medId,
    required this.day,
    required this.minute,
    required this.status,
    required this.loggedAt,
  });

  static String keyOf(String medId, DateTime day, int minute) =>
      '$medId|${day.year}-${day.month}-${day.day}|$minute';
  String get key => keyOf(medId, day, minute);

  Map<String, dynamic> toJson() => {
    'm': medId,
    'd': Medication.dateOnly(day).toIso8601String(),
    'min': minute,
    's': status.name,
    'at': loggedAt.toIso8601String(),
  };

  factory DoseLog.fromJson(Map<String, dynamic> j) => DoseLog(
    medId: j['m'] as String,
    day: DateTime.parse(j['d'] as String),
    minute: j['min'] as int,
    status: j['s'] == 'skipped' ? DoseStatus.skipped : DoseStatus.taken,
    loggedAt: DateTime.parse(j['at'] as String),
  );

  static String encodeList(List<DoseLog> l) =>
      jsonEncode([for (final x in l) x.toJson()]);
  static List<DoseLog> decodeList(String s) => [
    for (final e in jsonDecode(s) as List)
      DoseLog.fromJson(e as Map<String, dynamic>),
  ];
}
