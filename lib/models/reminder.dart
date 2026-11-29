import 'dart:convert';

/// What the reminder is for. Used only as a label; no medical meaning.
enum ReminderKind { fasting, beforeMeal, afterMeal, bedtime, custom }

/// A daily reminder to RECORD a glucose reading. It never contains advice or doses.
class Reminder {
  final int id; // also used as the notification id
  final int hour;
  final int minute;
  final ReminderKind kind;
  final bool enabled;

  const Reminder({
    required this.id,
    required this.hour,
    required this.minute,
    this.kind = ReminderKind.custom,
    this.enabled = true,
  });

  Reminder copyWith({
    int? hour,
    int? minute,
    ReminderKind? kind,
    bool? enabled,
  }) => Reminder(
    id: id,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    kind: kind ?? this.kind,
    enabled: enabled ?? this.enabled,
  );

  int get minutesOfDay => hour * 60 + minute;

  Map<String, dynamic> toJson() => {
    'id': id,
    'h': hour,
    'm': minute,
    'kind': kind.name,
    'on': enabled,
  };

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
    id: j['id'] as int,
    hour: j['h'] as int,
    minute: j['m'] as int,
    kind: ReminderKind.values.firstWhere(
      (k) => k.name == j['kind'],
      orElse: () => ReminderKind.custom,
    ),
    enabled: j['on'] as bool? ?? true,
  );

  static String encodeList(List<Reminder> l) =>
      jsonEncode([for (final r in l) r.toJson()]);
  static List<Reminder> decodeList(String s) => [
    for (final e in jsonDecode(s) as List)
      Reminder.fromJson(e as Map<String, dynamic>),
  ];

  /// Next time this reminder fires after [from].
  DateTime nextFire(DateTime from) {
    var d = DateTime(from.year, from.month, from.day, hour, minute);
    if (!d.isAfter(from)) {
      d = DateTime(from.year, from.month, from.day + 1, hour, minute);
    }
    return d;
  }
}
