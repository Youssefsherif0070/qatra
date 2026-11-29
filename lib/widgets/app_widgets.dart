import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'common.dart';

/// Primary action button (brand gradient, press animation, loading state).
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });
  @override
  Widget build(BuildContext context) => GradButton(
    onPressed: onPressed,
    icon: icon,
    loading: loading,
    child: Text(label),
  );
}

/// Flat card with the app's hairline border and padding on the 4/8 grid.
class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(Space.lg),
  });
  @override
  Widget build(BuildContext context) => PressCard(
    onTap: onTap,
    child: Padding(padding: padding, child: child),
  );
}

/// Text field with the app's look. Label always visible (no placeholder-only fields).
class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final String? Function(String?)? validator;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.icon,
    this.validator,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
  });
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    validator: validator,
    maxLines: maxLines,
    maxLength: maxLength,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      counterText: '',
    ),
  );
}

/// Status badge. The meaning is always carried by an icon AND a word, never by color alone.
class StatusChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const StatusChip({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.xs + 2,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(Radii.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: Space.xs + 2),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Section title with an optional action on the end side.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xs, Space.lg, Space.xs, Space.sm),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    ),
  );
}

/// Something went wrong and the user can act on it.
class ErrorState extends StatelessWidget {
  final String title;
  final String body;
  final String retryLabel;
  final VoidCallback onRetry;
  const ErrorState({
    super.key,
    required this.title,
    required this.body,
    required this.retryLabel,
    required this.onRetry,
  });
  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.error_outline_rounded,
    title: title,
    body: body,
    actionLabel: retryLabel,
    onAction: onRetry,
  );
}

/// Loading placeholder (shimmer). Same widget as [Skeleton], named for the design system.
class LoadingShimmer extends StatelessWidget {
  final double height;
  final double? width;
  const LoadingShimmer({super.key, this.height = 64, this.width});
  @override
  Widget build(BuildContext context) => Skeleton(height: height, width: width);
}

/// Pick one of a few options. Options wrap onto new lines and long labels wrap inside the option, so
/// nothing overflows at 200% text size. The selected option shows a check mark, not only a color.
class ChoiceRow<T> extends StatelessWidget {
  final List<({T value, String label, IconData? icon})> options;
  final T selected;
  final ValueChanged<T> onChanged;
  const ChoiceRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) => Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          for (final o in options)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: box.maxWidth,
                minHeight: kMinTarget,
              ),
              child: Semantics(
                button: true,
                selected: o.value == selected,
                label: o.label,
                child: ExcludeSemantics(
                  child: Material(
                    key: ValueKey('choice_${o.value}'),
                    color: o.value == selected
                        ? cs.primary.withValues(alpha: 0.14)
                        : Colors.transparent,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: o.value == selected
                            ? cs.primary
                            : cs.outlineVariant,
                      ),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => onChanged(o.value),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.lg,
                          vertical: Space.sm,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (o.value == selected) ...[
                              Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: cs.primary,
                              ),
                              const SizedBox(width: Space.xs + 2),
                            ] else if (o.icon != null) ...[
                              Icon(
                                o.icon,
                                size: 18,
                                color: cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: Space.xs + 2),
                            ],
                            Flexible(
                              child: Text(
                                o.label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: cs.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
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
