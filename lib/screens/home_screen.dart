import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/med_strings.dart';
import '../l10n/strings.dart';
import '../l10n/today_strings.dart';
import '../providers/app_state.dart';
import '../widgets/brand.dart';
import '../widgets/nav.dart';
import 'add_reading_screen.dart';
import 'medicines_page.dart';
import 'readings_page.dart';
import 'reminders_screen.dart';
import 'settings_screen.dart';
import 'stats_page.dart';
import 'today_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0; // 0 Today, 1 Medicines, 2 Readings, 3 Settings
  int _care = 0; // inside Medicines: 0 = medicines, 1 = glucose reminders
  int _read = 0; // inside Readings: 0 = readings, 1 = statistics

  void _goto(int i, [int? sub]) => setState(() {
    _tab = i;
    if (sub != null) {
      if (i == 1) _care = sub;
      if (i == 2) _read = sub;
    }
  });

  void _quickAdd(T t) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (sheet) {
        Widget row(
          Key k,
          IconData icon,
          String title,
          String sub,
          VoidCallback go,
        ) => ListTile(
          key: k,
          minTileHeight: 64,
          leading: CircleAvatar(
            backgroundColor: Theme.of(sheet).colorScheme.primary
                .withValues(alpha: 0.12),
            child: Icon(icon, color: Theme.of(sheet).colorScheme.primary),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(sub),
          onTap: () {
            Navigator.pop(sheet);
            go();
          },
        );
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Glucose logging is the main job of the app, so it is first.
                  row(
                    const Key('qaReading'),
                    Icons.water_drop_rounded,
                    t.addReading,
                    t.addReadingSub,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddReadingScreen(),
                      ),
                    ),
                  ),
                  row(
                    const Key('qaMedicine'),
                    Icons.medication_rounded,
                    t.addMedicine,
                    t.addMedicineSub,
                    () => openMedicineForm(context),
                  ),
                  row(
                    const Key('qaReminder'),
                    Icons.notifications_active_rounded,
                    t.addGlucoseReminder,
                    t.addGlucoseReminderSub,
                    () => showReminderSheet(context),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = T(context.watch<AppState>().settings.arabic);
    final titles = [t.appTitle, t.medicines, t.readings, t.settings];
    final pages = [
      TodayPage(onGoto: _goto),
      MedicinesPage(
        segment: _care,
        onSegment: (v) => setState(() => _care = v),
      ),
      ReadingsHub(
        tab: _read,
        onTab: (v) => setState(() => _read = v),
        readings: const ReadingsPage(),
        stats: const StatsPage(),
      ),
      const SettingsScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (_tab == 0) ...[
              const QatraMark(size: 30),
              const SizedBox(width: 10),
            ],
            Text(titles[_tab]),
          ],
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
      ),
      bottomNavigationBar: QNavBar(
        index: _tab,
        onTap: _goto,
        onAdd: () => _quickAdd(t),
        addLabel: t.quickAdd,
        items: [
          QNavItem(Icons.home_outlined, Icons.home_rounded, t.today),
          QNavItem(
            Icons.medication_outlined,
            Icons.medication_rounded,
            t.medicines,
          ),
          QNavItem(
            Icons.water_drop_outlined,
            Icons.water_drop_rounded,
            t.readings,
          ),
          QNavItem(Icons.settings_outlined, Icons.settings_rounded, t.settings),
        ],
      ),
    );
  }
}

/// Readings with Statistics as a second tab (all features kept).
class ReadingsHub extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onTab;
  final Widget readings, stats;
  const ReadingsHub({
    super.key,
    required this.tab,
    required this.onTab,
    required this.readings,
    required this.stats,
  });
  @override
  Widget build(BuildContext context) {
    final t = T(context.watch<AppState>().settings.arabic);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: UnderlineTabs(
            labels: [t.readings, t.stats],
            selected: tab,
            onChanged: onTab,
          ),
        ),
        Expanded(child: tab == 0 ? readings : stats),
      ],
    );
  }
}
