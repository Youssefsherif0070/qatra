import 'package:flutter/material.dart';

import '../theme/theme.dart';

class QNavItem {
  final IconData icon, activeIcon;
  final String label;
  const QNavItem(this.icon, this.activeIcon, this.label);
}

/// Bottom bar: Today, Medicines, (+), Readings, Settings. The centre button
/// opens quick-add; it sits inside the bar so it never covers content.
class QNavBar extends StatelessWidget {
  /// 0..3 for the four tabs (the + button has no selected state).
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onAdd;
  final String addLabel;
  final List<QNavItem> items; // exactly 4
  const QNavBar({
    super.key,
    required this.index,
    required this.onTap,
    required this.onAdd,
    required this.addLabel,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget slot(int i) {
      final sel = i == index;
      final it = items[i];
      final c = sel ? cs.primary : cs.onSurfaceVariant;
      return Expanded(
        child: Semantics(
          button: true,
          selected: sel,
          label: it.label,
          excludeSemantics: true,
          child: InkWell(
            key: Key('nav$i'),
            onTap: () => onTap(i),
            borderRadius: BorderRadius.circular(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: sel
                          ? cs.primary.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(sel ? it.activeIcon : it.icon, color: c),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    it.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                      color: c,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
          top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          child: IntrinsicHeight(
            child: Row(
              children: [
                slot(0),
                slot(1),
                Expanded(
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: addLabel,
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: const Key('navAdd'),
                        onTap: onAdd,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: Brand.gradient,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Brand.teal.withValues(alpha: 0.35),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                slot(2),
                slot(3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lightweight underline tabs (replaces the heavy segmented button).
class UnderlineTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  const UnderlineTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selected,
                excludeSemantics: true,
                label: labels[i],
                child: InkWell(
                  key: Key('tab$i'),
                  onTap: () => onChanged(i),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 3,
                          color: i == selected
                              ? cs.primary
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: i == selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: i == selected ? cs.primary : cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
