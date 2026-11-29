import '../models/reading.dart';
import '../models/reminder.dart';

/// Tiny Arabic / English string table (no code generation, easy to read).
class T {
  final bool ar;
  const T(this.ar);

  String _(String en, String arabic) => ar ? arabic : en;

  String get appTitle => _('Qatra', 'قطرة');
  String get readings => _('Readings', 'القراءات');
  String get stats => _('Statistics', 'الإحصائيات');
  String get reports => _('Reports', 'التقارير');
  String get settings => _('Settings', 'الإعدادات');
  String get addReading => _('Add reading', 'إضافة قراءة');
  String get editReading => _('Edit reading', 'تعديل القراءة');
  String get value => _('Glucose value', 'قيمة السكر');
  String get dateTime => _('Date & time', 'التاريخ والوقت');
  String get note => _('Note (optional)', 'ملاحظة (اختياري)');
  String get save => _('Save', 'حفظ');
  String get cancel => _('Cancel', 'إلغاء');
  String get delete => _('Delete', 'حذف');
  String get deleted => _('Reading deleted', 'تم حذف القراءة');
  String get undo => _('Undo', 'تراجع');
  String get noReadings => _(
    'No readings yet. Tap + to add one.',
    'لا توجد قراءات بعد. اضغط + للإضافة.',
  );
  String get invalidValue => _('Enter a valid value', 'أدخل قيمة صحيحة');
  String get unusualValue => _(
    'Value looks outside the possible range',
    'القيمة تبدو خارج النطاق المعقول',
  );
  String get filter => _('Filter', 'تصفية');
  String get all => _('All', 'الكل');
  String get days7 => _('Last 7 days', 'آخر 7 أيام');
  String get days30 => _('Last 30 days', 'آخر 30 يوم');
  String get days90 => _('Last 90 days', 'آخر 90 يوم');
  String get rollingNote => _(
    '"Last N days" = rolling window ending today (today + the N-1 days before it), not a calendar week or month. Use Custom range for exact dates.',
    '"آخر N يوم" = فترة متحركة تنتهي النهاردة (النهاردة + الأيام اللي قبله)، مش أسبوع أو شهر تقويمي. استخدم "فترة مخصصة" لتواريخ محددة.',
  );
  String get noTargetsHint => _(
    'No target range set, so readings are not labelled low/high. Add your doctor\'s range in Settings if you want that.',
    'لم يتم تحديد نطاق مستهدف، فلا يتم تصنيف القراءات منخفض/مرتفع. أضف النطاق الذي حدده طبيبك من الإعدادات إن أردت.',
  );
  String get bothOrNone => _(
    'Enter both limits, or leave both empty',
    'أدخل الحدين معًا أو اتركهما فارغين',
  );
  String get demoNotice => _(
    'Learning / demo project. Data is stored unencrypted on this device with no security hardening or backup. Do not use it for real patient data or as a medical record.',
    'مشروع تعليمي / تجريبي. البيانات محفوظة بدون تشفير على الجهاز ولا يوجد تأمين أو نسخ احتياطي. لا تستخدمه لبيانات مرضى حقيقية أو كسجل طبي.',
  );
  String get average => _('Average', 'المتوسط');
  String get lowest => _('Lowest', 'الأقل');
  String get highest => _('Highest', 'الأعلى');
  String get count => _('Readings', 'عدد القراءات');
  String get inRange => _('In range', 'ضمن النطاق');
  String get low => _('Low', 'منخفض');
  String get high => _('High', 'مرتفع');
  String get inRangePct => _('Time in range', 'نسبة ضمن النطاق');
  String get targetRange => _(
    'Your target range (optional, from your doctor; the app suggests none)',
    'نطاقك المستهدف (اختياري، من طبيبك؛ التطبيق لا يقترح نطاقًا)',
  );
  String get lowLimit => _('Low below', 'منخفض أقل من');
  String get highLimit => _('High above', 'مرتفع أعلى من');
  String get unit => _('Unit', 'الوحدة');
  String get language => _('Arabic interface', 'الواجهة بالعربية');
  String get darkMode => _('Dark mode', 'الوضع الداكن');
  String get patientName =>
      _('Name on reports (optional)', 'الاسم في التقارير (اختياري)');
  String get invalidRange =>
      _('Low must be smaller than high', 'الحد الأدنى لازم يكون أقل من الأعلى');
  String get clearData => _('Delete all readings', 'حذف كل القراءات');
  String get clearConfirm => _(
    'Delete ALL readings from this device? This cannot be undone.',
    'حذف كل القراءات من الجهاز؟ لا يمكن التراجع.',
  );
  String get privacy =>
      _('Data stays on this device only.', 'البيانات محفوظة على جهازك فقط.');
  String get notConfigured => _('Target not set', 'النطاق غير محدد');
  String get disclaimer => _(
    'This app only records and summarizes readings. It does not give medical advice or insulin doses. Follow your doctor.',
    'التطبيق بيسجل ويلخص القراءات فقط. لا يقدم نصائح طبية أو جرعات إنسولين. اتبع تعليمات طبيبك.',
  );
  String get weekly => _('Last 7 days', 'آخر 7 أيام');
  String get monthly => _('Last 30 days', 'آخر 30 يوم');
  String get custom => _('Custom range', 'فترة مخصصة');
  String get from => _('From', 'من');
  String get to => _('To', 'إلى');
  String get pickRange => _('Pick dates', 'اختر التواريخ');
  String get preview => _('Report preview', 'معاينة التقرير');
  String get exportPdf => _('Share / Save PDF', 'مشاركة / حفظ PDF');
  String get printPdf => _('Print', 'طباعة');
  String get noDataInRange =>
      _('No readings in this period.', 'لا توجد قراءات في هذه الفترة.');
  String get includeNotes => _('Include notes', 'تضمين الملاحظات');
  String get includeChart => _('Include chart', 'تضمين الرسم البياني');
  String get includeStats => _('Include summary', 'تضمين الملخص');
  String get groupByDay => _('Daily averages table', 'جدول متوسط اليوم');
  String get report => _('Glucose report', 'تقرير السكر');
  String get period => _('Period', 'الفترة');
  String get generated => _('Generated', 'تاريخ الإنشاء');
  String get patient => _('Name', 'الاسم');
  String get date => _('Date', 'التاريخ');
  String get time => _('Time', 'الوقت');
  String get status => _('Status', 'الحالة');
  String get when => _('When', 'التوقيت');
  String get daily => _('Daily average', 'متوسط اليوم');
  String get target => _('Target', 'الهدف');
  String get chart => _('Chart', 'الرسم البياني');
  String get log => _('Readings log', 'سجل القراءات');
  String get sampleData => _('Add sample data (demo)', 'إضافة بيانات تجريبية');
  String get sampleDone => _('Sample data added', 'تمت إضافة بيانات تجريبية');

  // ---- brand / splash / onboarding / profile ----
  String get tagline => _('Log your sugar, calmly.', 'سجّل سكرك بهدوء.');
  String get skip => _('Skip', 'تخطي');
  String get next => _('Next', 'التالي');
  String get back => _('Back', 'رجوع');
  String get getStarted => _('Get started', 'يلا نبدأ');
  String get finish => _('Finish', 'إنهاء');
  String get ob1Title => _('Log a reading in seconds', 'سجّل القراءة في ثواني');
  String get ob1Body => _(
    'Type the number from your meter, pick when you measured, done. Everything is saved on your phone.',
    'اكتب الرقم من الجهاز، اختار وقت القياس، وخلاص. كل حاجة بتتحفظ على موبايلك.',
  );
  String get ob2Title => _('Gentle daily reminders', 'تذكيرات يومية هادية');
  String get ob2Body => _(
    'Choose the times you usually measure. Qatra reminds you to record a reading. Nothing more.',
    'اختار المواعيد اللي بتقيس فيها. قطرة بتفكّرك تسجّل القراءة. وبس.',
  );
  String get ob3Title =>
      _('Clear reports for your doctor', 'تقارير واضحة لطبيبك');
  String get ob3Body => _(
    'See your averages and make a PDF for the last 7 or 30 days, or any dates you choose.',
    'شوف المتوسطات واعمل PDF لآخر 7 أو 30 يوم، أو أي تواريخ تختارها.',
  );
  String get safetyShort => _(
    'Qatra records and summarizes. It never gives medical advice or insulin doses.',
    'قطرة بتسجّل وتلخّص بس. مفيش نصايح طبية ولا جرعات إنسولين.',
  );
  String get setupTitle => _('Set up your profile', 'جهّز ملفك');
  String stepOf(int a, int b) => _('Step $a of $b', 'خطوة $a من $b');
  String get whatsYourName => _('What should we call you?', 'نناديك بإيه؟');
  String get nameHint => _('Your name (optional)', 'اسمك (اختياري)');
  String get nameExplain => _(
    'Used for the greeting and on your PDF reports.',
    'بيظهر في الترحيب وفي تقارير الـ PDF.',
  );
  String get langPick => _('Language', 'اللغة');
  String get arabicLabel => _('العربية', 'العربية');
  String get englishLabel => _('English', 'English');
  String get yourUnit =>
      _('Which unit does your meter use?', 'جهازك بيعرض بأنهي وحدة؟');
  String get unitExplain => _(
    'Most meters in Egypt show mg/dL. Check your meter screen.',
    'أغلب الأجهزة في مصر بتعرض mg/dL. بص على شاشة جهازك.',
  );
  String get diabetesTypeQ => _('Type (optional)', 'النوع (اختياري)');
  String get type1 => _('Type 1', 'النوع الأول');
  String get type2 => _('Type 2', 'النوع الثاني');
  String get gestational => _('Gestational', 'سكر الحمل');
  String get otherType => _('Other', 'آخر');
  String get preferNot => _('Prefer not to say', 'أفضّل عدم القول');
  String get typeExplain => _(
    'Only a label on your profile. It changes nothing in the app.',
    'مجرد عنوان في ملفك. مش بيغيّر أي حاجة في التطبيق.',
  );
  String get targetStepTitle =>
      _('Target range (optional)', 'النطاق المستهدف (اختياري)');
  String get targetStepBody => _(
    'If your doctor gave you a range, enter it. Qatra never suggests one. You can skip and add it later.',
    'لو طبيبك حدد لك نطاق اكتبه. قطرة مش بتقترح نطاق. ممكن تتخطى وتضيفه بعدين.',
  );
  String get remindersStepTitle => _('Reminders', 'التذكيرات');
  String get remindersStepBody => _(
    'Pick the times you want a reminder to record a reading. You can change them any time.',
    'اختار المواعيد اللي عاوز تفكير فيها بتسجيل القراءة. تقدر تغيرها في أي وقت.',
  );
  String get allowNotifications =>
      _('Allow notifications', 'السماح بالإشعارات');
  String get notifAllowed => _('Notifications are on', 'الإشعارات شغالة');
  String get notifDeniedShort => _(
    'Notifications are off. Reminders will not show until you allow them in phone settings.',
    'الإشعارات مقفولة. التذكيرات مش هتظهر إلا لما تسمح بيها من إعدادات الموبايل.',
  );
  String get notifUnsupported => _(
    'This device (web/desktop) cannot show phone reminders. They work in the Android app.',
    'الجهاز ده (ويب/كمبيوتر) مش بيعرض تذكيرات الموبايل. هي شغالة في تطبيق الأندرويد.',
  );
  String get allSet => _('You are all set', 'كله جاهز');
  String allSetBody(String n) => n.isEmpty
      ? _('Your profile is ready.', 'ملفك جاهز.')
      : _('Welcome, $n. Your profile is ready.', 'أهلاً يا $n. ملفك جاهز.');
  String get openApp => _('Open Qatra', 'افتح قطرة');
  // ---- reminders ----
  String get reminders => _('Reminders', 'التذكيرات');
  String get addReminder => _('Add reminder', 'إضافة تذكير');
  String get editReminder => _('Edit reminder', 'تعديل التذكير');
  String get noReminders => _('No reminders yet', 'لسه مفيش تذكيرات');
  String get noRemindersBody => _(
    'Add the times you usually measure and Qatra will remind you every day.',
    'ضيف مواعيد القياس المعتادة وقطرة هتفكّرك كل يوم.',
  );
  String get reminderFor => _('Reminder for', 'التذكير لـ');
  String get remindAt => _('Time', 'الوقت');
  String get reminderDeleted => _('Reminder deleted', 'تم حذف التذكير');
  String get everyDay => _('Every day', 'كل يوم');
  String nextReminder(String time) =>
      _('Next reminder at $time', 'التذكير الجاي الساعة $time');
  String get noNextReminder => _('No reminder is on', 'مفيش تذكير شغال');
  String get sendTest => _('Send a test notification', 'ابعت إشعار تجريبي');
  String get testSent => _(
    'Test sent. Check your notification bar.',
    'اتبعت إشعار تجريبي. بص على شريط الإشعارات.',
  );
  String get notifBody =>
      _('Time to record your glucose reading.', 'وقت تسجيل قراءة السكر.');
  String get reminderNote => _(
    'Reminders only ask you to record a reading. They never contain readings, advice or doses. On some phones Android may delay them a few minutes to save battery.',
    'التذكيرات بتطلب منك تسجيل القراءة بس. مفيهاش قراءات ولا نصايح ولا جرعات. في بعض الموبايلات أندرويد ممكن يأخرها كام دقيقة لتوفير البطارية.',
  );
  String get scheduleError => _(
    'Could not schedule reminders on this device.',
    'مقدرناش نجدول التذكيرات على الجهاز.',
  );
  String get retry => _('Try again', 'حاول تاني');
  String get saving => _('Saving...', 'جاري الحفظ...');
  String get saveFailed =>
      _('Could not save. Please try again.', 'مقدرناش نحفظ. حاول تاني.');
  // ---- today ----
  String hello(String n) =>
      n.isEmpty ? _('Hello', 'أهلاً') : _('Hello, $n', 'أهلاً يا $n');
  String get today => _('Today', 'اليوم');
  String get lastReading => _('Last reading', 'آخر قراءة');
  String get noReadingYetTitle => _('Your log is empty', 'سجلك فاضي');
  String get noReadingYetBody => _(
    'Add your first reading. It takes a few seconds.',
    'ضيف أول قراءة. بتاخد ثواني.',
  );
  String get todayCount => _('Readings today', 'قراءات النهاردة');
  String get avg7 => _('7-day average', 'متوسط 7 أيام');
  String get makeReport => _('Make a report', 'اعمل تقرير');
  String get makeReportBody => _('PDF for your doctor', 'PDF لطبيبك');
  String get ago => _('ago', 'من');
  String agoText(Duration d) {
    if (d.inMinutes < 1) return _('just now', 'دلوقتي');
    if (d.inMinutes < 60) {
      return _('${d.inMinutes} min ago', 'من ${d.inMinutes} دقيقة');
    }
    if (d.inHours < 24) return _('${d.inHours} h ago', 'من ${d.inHours} ساعة');
    return _('${d.inDays} d ago', 'من ${d.inDays} يوم');
  }

  String get more => _('More', 'المزيد');
  String get profile => _('Profile', 'الملف الشخصي');
  String get appearance => _('Appearance & language', 'المظهر واللغة');
  String get data => _('Data', 'البيانات');
  String get about => _('About Qatra', 'عن قطرة');
  // ---- error state ----
  String get loadErrorTitle =>
      _('We could not read your saved log', 'مقدرناش نقرأ السجل المحفوظ');
  String get loadErrorBody => _(
    'Your data may be damaged. You can try again, or start a fresh log. A copy of the damaged data is kept on the device.',
    'ممكن البيانات تكون تالفة. جرب تاني، أو ابدأ سجل جديد. نسخة من البيانات التالفة بتفضل محفوظة على الجهاز.',
  );
  String get startFresh => _('Start a fresh log', 'ابدأ سجل جديد');
  String get appVersionNote =>
      _('Version 2.0 (learning MVP)', 'الإصدار 2.0 (نسخة تعليمية)');

  String ctx(MealContext c) => switch (c) {
    MealContext.fasting => _('Fasting', 'صائم'),
    MealContext.beforeMeal => _('Before meal', 'قبل الأكل'),
    MealContext.afterMeal => _('After meal', 'بعد الأكل'),
    MealContext.bedtime => _('Bedtime', 'قبل النوم'),
    MealContext.other => _('Other', 'أخرى'),
  };

  String kind(ReminderKind k) => switch (k) {
    ReminderKind.fasting => _('Fasting', 'صائم'),
    ReminderKind.beforeMeal => _('Before meal', 'قبل الأكل'),
    ReminderKind.afterMeal => _('After meal', 'بعد الأكل'),
    ReminderKind.bedtime => _('Bedtime', 'قبل النوم'),
    ReminderKind.custom => _('Check', 'قياس'),
  };

  String statusLabel(GlucoseStatus s) => switch (s) {
    GlucoseStatus.low => low,
    GlucoseStatus.inRange => inRange,
    GlucoseStatus.high => high,
  };
}
