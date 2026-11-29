import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/reading.dart';

Color statusColor(GlucoseStatus s) => switch (s) {
  GlucoseStatus.low => Colors.red.shade700,
  GlucoseStatus.inRange => Colors.green.shade700,
  GlucoseStatus.high => Colors.orange.shade800,
};

final dateFmt = DateFormat('yyyy-MM-dd');
final timeFmt = DateFormat('HH:mm');
final dateTimeFmt = DateFormat('yyyy-MM-dd  HH:mm');
