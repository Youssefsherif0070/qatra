import 'dart:convert';

/// When the reading was taken relative to meals / day.
enum MealContext { fasting, beforeMeal, afterMeal, bedtime, other }

/// Glucose status compared with the user's own target range.
enum GlucoseStatus { low, inRange, high }

/// One glucose reading. The value is ALWAYS stored in mg/dL.
/// Conversion to mmol/L happens only when displaying (see units.dart logic in Settings).
class Reading {
  final String id;
  final double mgdl;
  final DateTime time;
  final MealContext context;
  final String note;

  const Reading({
    required this.id,
    required this.mgdl,
    required this.time,
    required this.context,
    this.note = '',
  });

  Reading copyWith({
    double? mgdl,
    DateTime? time,
    MealContext? context,
    String? note,
  }) => Reading(
    id: id,
    mgdl: mgdl ?? this.mgdl,
    time: time ?? this.time,
    context: context ?? this.context,
    note: note ?? this.note,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'mgdl': mgdl,
    'time': time.toIso8601String(),
    'context': context.name,
    'note': note,
  };

  factory Reading.fromJson(Map<String, dynamic> j) => Reading(
    id: j['id'] as String,
    mgdl: (j['mgdl'] as num).toDouble(),
    time: DateTime.parse(j['time'] as String),
    context: MealContext.values.firstWhere(
      (c) => c.name == j['context'],
      orElse: () => MealContext.other,
    ),
    note: (j['note'] ?? '') as String,
  );

  static String encodeList(List<Reading> l) =>
      jsonEncode(l.map((r) => r.toJson()).toList());

  static List<Reading> decodeList(String s) => (jsonDecode(s) as List)
      .map((e) => Reading.fromJson(e as Map<String, dynamic>))
      .toList();
}
