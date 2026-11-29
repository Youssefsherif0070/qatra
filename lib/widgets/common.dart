import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'drop.dart';

/// Fades and slides a child in once. No timers: the delay is part of the animation curve.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final double dy;
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.dy = 18,
  });
  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    final total = widget.delayMs + 450;
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    )..forward();
    _a = CurvedAnimation(
      parent: _c,
      curve: Interval(widget.delayMs / total, 1, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (_, child) => Opacity(
      opacity: _a.value,
      child: Transform.translate(
        offset: Offset(0, (1 - _a.value) * widget.dy),
        child: child,
      ),
    ),
    child: widget.child,
  );
}

/// Grey shimmering block shown while something loads.
class Skeleton extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;
  const Skeleton({super.key, this.height = 16, this.width, this.radius = 12});
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.outlineVariant;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: base.withValues(alpha: 0.25 + 0.3 * _c.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Friendly empty state: round icon, title, text, optional button.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: FadeSlideIn(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QatraMascot(
                key: const Key('emptyMascot'),
                mood: MascotMood.sleepy,
                size: 84,
                color: cs.primary,
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: cs.onSurfaceVariant, height: 1.5),
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.add),
                  label: Text(actionLabel!),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(200, 52),
                  ),
                ),
              ],
              if (secondaryLabel != null) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: onSecondary,
                  child: Text(secondaryLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Card that scales down slightly while pressed.
class PressCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final EdgeInsets padding;
  const PressCard({
    super.key,
    required this.child,
    this.onTap,
    this.gradient,
    this.padding = const EdgeInsets.all(16),
  });
  @override
  State<PressCard> createState() => _PressCardState();
}

class _PressCardState extends State<PressCard> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: _down ? 0.98 : 1,
      duration: const Duration(milliseconds: 110),
      child: Material(
        color: widget.gradient == null ? cs.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(22),
            border: widget.gradient == null
                ? Border.all(color: cs.outlineVariant.withValues(alpha: 0.5))
                : null,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _down = v),
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// Small colored pill.
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final bool onDark;
  const Pill(this.text, {super.key, required this.color, this.onDark = false});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: onDark
          ? Colors.white.withValues(alpha: 0.2)
          : color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: onDark ? Colors.white : color,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Section label used in settings and lists.
class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Brand gradient background used on splash and onboarding.
class BrandBackground extends StatelessWidget {
  final Widget child;
  const BrandBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF2E8B6B), Color(0xFF1F6F5C), Color(0xFF14503F)],
      ),
    ),
    child: child,
  );
}

/// Primary button with the brand gradient and a press animation.
class GradButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final IconData? icon;
  final bool loading;
  final double? width;
  const GradButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
    this.loading = false,
    this.width,
  });
  @override
  State<GradButton> createState() => _GradButtonState();
}

class _GradButtonState extends State<GradButton> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final on = widget.onPressed != null && !widget.loading;
    return AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: const Duration(milliseconds: 100),
      child: AnimatedOpacity(
        opacity: widget.onPressed == null && !widget.loading ? 0.5 : 1,
        duration: const Duration(milliseconds: 200),
        child: Container(
          width: widget.width,
          height: 56,
          decoration: BoxDecoration(
            gradient: Brand.gradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Brand.teal.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: on ? widget.onPressed : null,
              onHighlightChanged: (v) => setState(() => _down = v),
              child: Center(
                child: DefaultTextStyle.merge(
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  child: widget.loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.icon != null) ...[
                              Icon(widget.icon, color: Colors.white, size: 22),
                              const SizedBox(width: 8),
                            ],
                            Flexible(child: widget.child),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating action button with gradient and glow.
class GradFab extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final String label;
  const GradFab({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
  });
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width - 32,
    ),
    child: IntrinsicWidth(
      child: GradButton(
        key: const Key('fab'),
        onPressed: onPressed,
        icon: icon,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(label, maxLines: 2, textAlign: TextAlign.center),
        ),
      ),
    ),
  );
}

/// Bottom navigation with gradient pill and bouncing icons.
class NavItemData {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  const NavItemData(this.icon, this.selectedIcon, this.label);
}

class GradNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<NavItemData> items;
  const GradNavBar({
    super.key,
    required this.index,
    required this.onTap,
    required this.items,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Brand.teal.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavItem(
                    data: items[i],
                    selected: i == index,
                    onTap: () => onTap(i),
                    bell: false,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final NavItemData data;
  final bool selected;
  final bool bell;
  final VoidCallback onTap;
  const _NavItem({
    required this.data,
    required this.selected,
    required this.onTap,
    this.bell = false,
  });
  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didUpdateWidget(covariant _NavItem old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sel = widget.selected;
    return Semantics(
      button: true,
      selected: sel,
      label: widget.data.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: widget.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              width: sel ? 56 : 40,
              height: 34,
              decoration: BoxDecoration(
                gradient: sel ? Brand.gradient : null,
                borderRadius: BorderRadius.circular(17),
                boxShadow: sel
                    ? [
                        BoxShadow(
                          color: Brand.teal.withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, child) {
                  final t = _c.value;
                  final bounce = sel
                      ? 1 + 0.35 * (1 - (t * 2 - 1).abs()) * (1 - t)
                      : 1.0;
                  final sway = sel && widget.bell
                      ? 0.35 *
                            (1 - t) *
                            (t < 1
                                ? Curves.linear.transform(t) * 0 +
                                      (1 - t) * 0 +
                                      (t * 14 % 2 < 1 ? 1 : -1)
                                : 0)
                      : 0.0;
                  return Transform.rotate(
                    angle: sway,
                    child: Transform.scale(scale: bounce, child: child),
                  );
                },
                child: Icon(
                  sel ? widget.data.selectedIcon : widget.data.icon,
                  size: 22,
                  color: sel ? Colors.white : cs.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontFamily: 'PlexArabic',
                fontFamilyFallback: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.fontFamilyFallback,
                fontSize: 11.5,
                fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                color: sel ? cs.primary : cs.onSurfaceVariant,
              ),
              child: Text(
                widget.data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
