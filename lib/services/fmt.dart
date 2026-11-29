import 'package:intl/intl.dart';

/// Times and numbers use Western digits everywhere (one numeral system).
String fmtMinute(int minute, bool arabic) {
  final h = minute ~/ 60, m = minute % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  final suffix = h < 12 ? (arabic ? 'ص' : 'AM') : (arabic ? 'م' : 'PM');
  return '$h12:${m.toString().padLeft(2, '0')} $suffix';
}

const _arDays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];
const _arMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// "Thursday, Nov 26" / "الخميس 26 نوفمبر" with Western digits.
String fmtLongDate(DateTime d, bool arabic) => arabic
    ? '${_arDays[d.weekday - 1]} ${d.day} ${_arMonths[d.month - 1]}'
    : DateFormat('EEEE, MMM d', 'en').format(d);
