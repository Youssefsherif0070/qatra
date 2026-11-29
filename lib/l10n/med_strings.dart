import '../models/medication.dart';
import '../services/schedule.dart';
import 'strings.dart';

/// Arabic / English text for the medicine features.
extension MedStrings on T {
  String _x(String en, String arabic) => ar ? arabic : en;

  String get medicines => _x('Medicines', 'الأدوية');
  String get glucoseReminders => _x('Glucose reminders', 'تذكيرات القياس');
  String get addMedicine => _x('Add medicine', 'إضافة دواء');
  String get editMedicine => _x('Edit medicine', 'تعديل الدواء');
  String get medName => _x('Medicine name', 'اسم الدواء');
  String get dosage => _x('Dosage (optional)', 'الجرعة (اختياري)');
  String get dosageHint =>
      _x('e.g. 500 mg, 1 tablet', 'مثلاً 500 مجم، قرص واحد');
  String get timesLabel => _x('Reminder times', 'مواعيد التذكير');
  String get addTime => _x('Add a time', 'إضافة موعد');
  String get frequency => _x('How often', 'كل قد إيه');
  String get everyDay => _x('Every day', 'كل يوم');
  String get specificDays => _x('Specific days', 'أيام محددة');
  String get startDate => _x('Start date', 'تاريخ البداية');
  String get endDate => _x('End date', 'تاريخ النهاية');
  String get noEndDate => _x('No end date', 'من غير تاريخ نهاية');
  String get clearEnd => _x('Remove end date', 'شيل تاريخ النهاية');
  String get notesOpt => _x('Notes (optional)', 'ملاحظات (اختياري)');
  String get remindMe => _x('Remind me', 'ذكّرني');
  String get remindMeSub =>
      _x('Show a notification at each time', 'إشعار في كل موعد');

  String get errCheckFields =>
      _x('Please check the highlighted fields', 'راجع الخانات اللي فيها خطأ');
  String get errName => _x('Enter the medicine name', 'اكتب اسم الدواء');
  String get errNameLong =>
      _x('Name is too long (60 letters max)', 'الاسم طويل (60 حرف كحد أقصى)');
  String get errTimes => _x('Add at least one time', 'ضيف موعد واحد على الأقل');
  String get errDays =>
      _x('Choose at least one day', 'اختار يوم واحد على الأقل');
  String get errEnd => _x(
    'End date must be on or after the start date',
    'تاريخ النهاية لازم يكون بعد البداية أو نفس اليوم',
  );
  String get errTimeDup =>
      _x('That time is already added', 'الموعد ده مضاف قبل كده');
  String errTimeMax(int n) =>
      _x('Up to $n times a day', 'لحد $n مواعيد في اليوم');

  String get noMedicines => _x('No medicines yet', 'لسه مفيش أدوية');
  String get noMedicinesBody => _x(
    'Add a medicine and its times, and Qatra will remind you and keep track of what you took.',
    'ضيف دواء ومواعيده، وقطرة هتفكرك وتسجل اللي خدته.',
  );
  String get deleteMedTitle => _x('Delete this medicine?', 'تمسح الدواء ده؟');
  String deleteMedBody(String n) => _x(
    '"$n" and its taken/skipped history will be removed. Its reminders will stop.',
    'هيتمسح "$n" وسجل الجرعات بتاعته، والتذكيرات هتقف.',
  );
  String get medDeleted => _x('Medicine deleted', 'تم حذف الدواء');
  String get medSaved => _x('Medicine saved', 'تم حفظ الدواء');
  String get medLoadErrorTitle =>
      _x('We could not read your medicines', 'مقدرناش نقرأ الأدوية المحفوظة');
  String get medLoadErrorBody => _x(
    'The saved data may be damaged. Try again, or start an empty list. A copy of the damaged data stays on the device.',
    'ممكن البيانات تكون تالفة. جرب تاني، أو ابدأ قايمة فاضية. نسخة من البيانات التالفة بتفضل على الجهاز.',
  );
  String get startEmptyList => _x('Start an empty list', 'ابدأ قايمة فاضية');

  String get notTakingYet => _x('Not started yet', 'لسه ما بدأش');
  String get ended => _x('Course ended', 'انتهى');
  String timesPerDay(int n) => ar
      ? (n == 1
            ? 'مرة في اليوم'
            : n == 2
            ? 'مرتين في اليوم'
            : '$n مرات في اليوم')
      : (n == 1
            ? 'Once a day'
            : n == 2
            ? 'Twice a day'
            : '$n times a day');

  static const _enDays = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _arDays = [
    '',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  String dayShort(int d) => ar ? _arDays[d] : _enDays[d];

  /// Order shown in the form (Saturday first in Arabic, Monday first in English).
  List<int> get dayOrder =>
      ar ? const [6, 7, 1, 2, 3, 4, 5] : const [1, 2, 3, 4, 5, 6, 7];

  String frequencyText(Medication m) {
    final base = timesPerDay(m.times.length);
    if (m.everyDay) return base;
    final days =
        ([...m.weekdays]..sort(
              (a, b) => dayOrder.indexOf(a).compareTo(dayOrder.indexOf(b)),
            ))
            .map(dayShort)
            .join(ar ? '، ' : ', ');
    return '$base · $days';
  }

  // ---- doses ----
  String get todaysDoses => _x("Today's medicines", 'أدوية النهاردة');
  String get taken => _x('Taken', 'اتاخد');
  String get skipped => _x('Skipped', 'اتخطى');
  String get upcoming => _x('Upcoming', 'جاي');
  String get missed => _x('Not recorded', 'مش متسجل');
  String get markTaken => _x('Taken', 'خدته');
  String get markSkipped => _x('Skip', 'تخطي');
  String get changeAnswer => _x('Change', 'تغيير');
  String get noDosesToday =>
      _x('Nothing scheduled today', 'مفيش أدوية النهاردة');
  String get allDone =>
      _x('All of today\'s doses are recorded', 'كل جرعات النهاردة متسجلة');
  String get nextDoses => _x('Next doses', 'الجرعات الجاية');
  String get history => _x('History', 'السجل');
  String get adherence => _x('Adherence', 'الالتزام');
  String get last7 => _x('Last 7 days', 'آخر 7 أيام');
  String get last30 => _x('Last 30 days', 'آخر 30 يوم');
  String get noAdherenceYet =>
      _x('No doses were due yet', 'لسه مفيش جرعات حل ميعادها');
  String adherenceDetail(Adherence a) => _x(
    '${a.taken} taken, ${a.skipped} skipped, ${a.missed} not recorded',
    '${a.taken} اتاخدت، ${a.skipped} اتخطت، ${a.missed} مش متسجلة',
  );
  String get noHistory => _x('No recorded doses yet', 'لسه مفيش جرعات متسجلة');
  String stateLabel(DoseState s) => switch (s) {
    DoseState.taken => taken,
    DoseState.skipped => skipped,
    DoseState.upcoming => upcoming,
    DoseState.missed => missed,
  };
  String get medDisclaimer => _x(
    'Qatra only reminds you and keeps your record. It does not give medical advice or suggest doses. Follow your doctor\'s instructions.',
    'قطرة بتفكرك وبتسجل بس. مش بتدي نصيحة طبية ومش بتقترح جرعات. اتبع تعليمات دكتورك.',
  );

  // ---- notifications ----
  String medNotifTitle(String name) => _x('Time for $name', 'ميعاد $name');
  String medNotifBody(String dose) => dose.trim().isEmpty
      ? _x('Open Qatra to mark it as taken', 'افتح قطرة وسجل إنك خدته')
      : _x('Dose: ${dose.trim()}', 'الجرعة: ${dose.trim()}');
  String get exactTitle => _x('Allow exact times', 'اسمح بالمواعيد الدقيقة');
  String get exactBody => _x(
    'Without this, Android may deliver reminders a few minutes late.',
    'من غيرها أندرويد ممكن يأخر التذكيرات كام دقيقة.',
  );
  String get allow => _x('Allow', 'سماح');
  String get remindersOffNote =>
      _x('Reminders are off for this medicine', 'التذكيرات مقفولة للدواء ده');
}
