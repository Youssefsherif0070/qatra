import 'strings.dart';
import '../models/medication.dart';

/// Text for the redesigned Today screen (AR + EN).
extension TodayStrings on T {
  String _x(String en, String arabic) => ar ? arabic : en;
  String get nextDose => _x('Next dose', 'الجرعة الجاية');
  String get logReading => _x('Log a reading', 'سجّل قراءة');
  String get logShort => _x('Log', 'سجّل');
  String get remaining => _x('Remaining', 'متبقي');
  String get nothingDue =>
      _x('No doses left today', 'مفيش جرعات متبقية النهاردة');
  String get timeline => _x("Today's timeline", 'جدول النهاردة');
  String get lastGlucose => _x('Last glucose reading', 'آخر قراءة سكر');
  String get noGlucoseYet => _x('No reading yet', 'مفيش قراءات لسه');
  String get noGlucoseSub => _x(
    'Log your first reading. It takes a few seconds.',
    'سجّل أول قراءة. بتاخد ثواني.',
  );
  String get pdfTitle => _x('PDF report for your doctor', 'تقرير PDF لدكتورك');
  String get pdfSub => _x(
    'Your readings and averages in one clean file',
    'قراءاتك ومتوسطاتك في ملف واحد مرتب',
  );
  String get makePdf => _x('Create PDF', 'اعمل PDF');
  String get addMedHint => _x('Track your medicines too', 'تابع أدوية كمان');
  String get addMedHintSub => _x(
    'Add a medicine and Qatra reminds you at the right time.',
    'ضيف دواء وقطرة تفكرك في ميعاده.',
  );
  String get swipeHint => _x(
    'Swipe a dose: right = taken, left = skip',
    'اسحب الجرعة: يمين = خدته، شمال = تخطي',
  );
  String get caringMissed => _x(
    'A dose was not recorded. You can mark it now.',
    'في جرعة متسجلتش. تقدر تسجلها دلوقتي.',
  );
  String get happyAllDone =>
      _x('All of today\'s doses are done', 'خلصت كل جرعات النهاردة');
  String get streakWeek => _x('Last 7 days', 'آخر 7 أيام');
  String doseWord(int taken, int total) => _x(
    '$taken of $total doses taken today',
    'اتاخد $taken من $total جرعات النهاردة',
  );
  String get inRangeNote => _x('Within your range', 'جوه المدى بتاعك');
  String get aboveNote => _x('Above your range', 'فوق المدى بتاعك');
  String get belowNote => _x('Below your range', 'تحت المدى بتاعك');
  String get dayGreeting => _x('Hello', 'أهلاً');
}

extension NavStrings on T {
  String get quickAdd => ar ? 'إضافة سريعة' : 'Quick add';
  String get addGlucoseReminder =>
      ar ? 'إضافة تذكير قياس' : 'Add glucose reminder';
  String get addGlucoseReminderSub =>
      ar ? 'تذكير بميعاد تقيس فيه السكر' : 'A reminder to measure your glucose';
  String get addReadingSub =>
      ar ? 'سجّل قراءة سكر جديدة' : 'Record a new glucose reading';
  String get addMedicineSub => ar
      ? 'دواء بمواعيده وتذكيراته'
      : 'A medicine with its times and reminders';
}

extension MedCardStrings on T {
  String get pause => ar ? 'إيقاف مؤقت' : 'Pause';
  String get resume => ar ? 'استئناف' : 'Resume';
  String get pausedTag => ar ? 'موقوف' : 'Paused';
  String get pausedNote => ar
      ? 'التذكيرات متوقفة لحد ما تستأنف'
      : 'Reminders are off until you resume';
  String nextAt(String when) => ar ? 'الجاية: $when' : 'Next: $when';
  String get tomorrow => ar ? 'بكرة' : 'Tomorrow';
  String get noNext => ar ? 'مفيش جرعة جاية' : 'No upcoming dose';
  String get deleteSheetBodyNote =>
      ar ? 'هيتمسح معاه سجل جرعاته.' : 'Its dose history is removed too.';
  String get remindersOnTip => ar ? 'التذكيرات شغالة' : 'Reminders on';
  String get remindersOffTip => ar ? 'التذكيرات مقفولة' : 'Reminders off';
  String get kMorning => ar ? 'الصبح' : 'Morning';
  String get kNoon => ar ? 'الضهر' : 'Noon';
  String get kEvening => ar ? 'المسا' : 'Evening';
  String get kNight => ar ? 'بالليل' : 'Night';
  String typeName(MedType x) => switch (x) {
    MedType.pill => ar ? 'قرص' : 'Pill',
    MedType.capsule => ar ? 'كبسولة' : 'Capsule',
    MedType.syrup => ar ? 'شراب' : 'Syrup',
    MedType.injection => ar ? 'حقنة / قلم' : 'Injection / pen',
    MedType.drops => ar ? 'نقط' : 'Drops',
    MedType.cream => ar ? 'كريم' : 'Cream',
  };
}

extension FormStrings on T {
  String get medTypeLabel => ar ? 'نوع الدواء' : 'Type';
  String get medColorLabel => ar ? 'لون الدواء' : 'Color';
  String summaryFrom(String d) => ar ? 'من $d' : 'from $d';
  String summaryUntil(String d) => ar ? 'لحد $d' : 'until $d';
}

extension StepStrings on T {
  String get stepNext => ar ? 'التالي' : 'Next';
  String get stepBack => ar ? 'رجوع' : 'Back';
  String stepOf(int a, int b) => ar ? 'خطوة $a من $b' : 'Step $a of $b';
}

extension StepTitles on T {
  String stepTitle(int i) => switch (i) {
    0 => ar ? 'إيه الدواء؟' : 'What is the medicine?',
    1 => ar ? 'الجرعة (اختياري)' : 'Dose (optional)',
    2 => ar ? 'امتى بتاخده؟' : 'When do you take it?',
    _ => ar ? 'المدة والملاحظات' : 'Duration and notes',
  };
}
