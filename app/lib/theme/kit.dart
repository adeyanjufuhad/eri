import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/motion.dart';

// Eri's own components (30 Nov 2026): every button, bar, chip, row, divider and dialog in the app comes from
// here instead of Material's stock widgets, so the app looks and behaves like one product. Rules (apple-design +
// emil-design-eng skills): feedback on pointer-down (PressScale), pill shapes, no ripples, 44px+ touch targets,
// one accent per screen, dialogs scale in from 0.96 (never from 0), reduced motion respected.

enum EriButtonKind {
  /// The one main action on a screen: Eri blue.
  primary,

  /// A second choice next to the main one: white with a hairline.
  secondary,

  /// Low-emphasis text action (Back, Cancel, Not a sale).
  ghost,

  /// Ghost, in the "not received" red (Cancel order).
  danger,
}

class EriButton extends StatelessWidget {
  const EriButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = EriButtonKind.primary,
    this.icon,
    this.expand = false,
    this.small = false,
    this.foreground,
  });
  final String label;
  final VoidCallback? onPressed;
  final EriButtonKind kind;
  final IconData? icon;

  /// Full width (form submit buttons).
  final bool expand;
  final bool small;

  /// Override the text colour (e.g. a ghost button on a dark surface).
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final (bg, fg, border) = switch (kind) {
      EriButtonKind.primary => (EriColors.primary, Colors.white, null),
      EriButtonKind.secondary => (EriColors.card, EriColors.foreground, EriColors.border),
      EriButtonKind.ghost => (Colors.transparent, EriColors.foreground, null),
      EriButtonKind.danger => (Colors.transparent, EriColors.notReceived, null),
    };
    final color = foreground ?? fg;
    final h = small ? 40.0 : 52.0;
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: small ? 18 : 20, color: color), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: small ? 14 : 15, letterSpacing: 0.1),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: PressScale(
        enabled: enabled,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onPressed!();
                }
              : null,
          child: AnimatedOpacity(
            opacity: enabled ? 1 : 0.4,
            duration: EriDurations.swap,
            child: Container(
              height: h,
              constraints: BoxConstraints(minWidth: small ? 0 : 88),
              padding: EdgeInsets.symmetric(
                horizontal: kind == EriButtonKind.ghost || kind == EriButtonKind.danger ? 12 : 22,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(EriRadius.pill),
                border: border == null ? null : Border.all(color: border),
                boxShadow: kind == EriButtonKind.primary && enabled
                    ? const [BoxShadow(color: Color(0x40132334), blurRadius: 16, offset: Offset(0, 6))]
                    : null,
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Round white icon button (header utilities, close, back, +/-). 44px: a comfortable thumb target.
class EriIconButton extends StatelessWidget {
  const EriIconButton({super.key, required this.icon, required this.label, required this.onPressed, this.size = 44});
  final IconData icon;

  /// Read by screen readers (there's no visible text).
  final String label;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    enabled: onPressed != null,
    excludeSemantics: true,
    child: PressScale(
      enabled: onPressed != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: AnimatedOpacity(
          opacity: onPressed == null ? 0.4 : 1,
          duration: EriDurations.swap,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              color: EriColors.card,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x140F141D), blurRadius: 10, offset: Offset(0, 3))],
            ),
            child: Icon(icon, size: size * 0.45, color: EriColors.foreground),
          ),
        ),
      ),
    ),
  );
}

/// The top of a pushed screen: a round back button (when there's somewhere to go back to), the title, actions.
class EriTopBar extends StatelessWidget implements PreferredSizeWidget {
  const EriTopBar({super.key, required this.title, this.actions = const []});
  final String title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: preferredSize.height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              if (canPop) ...[
                EriIconButton(
                  icon: Icons.chevron_left_rounded,
                  label: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: display(22), overflow: TextOverflow.ellipsis),
                ),
              ),
              for (final a in actions) ...[const SizedBox(width: 8), a],
            ],
          ),
        ),
      ),
    );
  }
}

/// A pill you pick (expense category) or tap (a suggested sale). Selected = solid navy.
class EriChip extends StatelessWidget {
  const EriChip({super.key, required this.label, required this.onTap, this.selected = false, this.icon});
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: PressScale(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        child: AnimatedContainer(
          duration: reduceMotion(context) ? Duration.zero : EriDurations.swap,
          curve: EriCurves.out,
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? EriColors.navy : EriColors.card,
            borderRadius: BorderRadius.circular(EriRadius.pill),
            border: Border.all(color: selected ? EriColors.navy : EriColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: selected ? Colors.white : EriColors.foreground),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: selected ? Colors.white : EriColors.foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A list row: optional leading, title, subtitle, trailing; tappable with press feedback.
class EriRow extends StatelessWidget {
  const EriRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });
  final Widget title;
  final Widget? subtitle, leading, trailing;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: padding,
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle.merge(
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: EriColors.foreground),
                  child: title,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  DefaultTextStyle.merge(
                    style: const TextStyle(color: EriColors.mutedForeground, fontSize: 13, height: 1.35),
                    child: subtitle!,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
    if (onTap == null) return row;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: PressScale(
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: row),
        ),
      ),
    );
  }
}

/// Hairline between rows.
class EriDivider extends StatelessWidget {
  const EriDivider({super.key, this.indent = 0, this.space = 1});
  final double indent;

  /// Total height the divider takes (the line sits in the middle).
  final double space;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: indent, vertical: (space - 1) / 2),
    child: const SizedBox(
      height: 1,
      width: double.infinity,
      child: ColoredBox(color: EriColors.border),
    ),
  );
}

/// The main action floating above the glass tab bar (Add product, New order).
class EriFab extends StatelessWidget {
  const EriFab({super.key, required this.label, required this.icon, required this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => EriButton(label: label, icon: icon, onPressed: onPressed);
}

/// A yes/no question in Eri's own card: scales in from 0.96 with a dim scrim (a modal decision), and taps
/// outside count as the safe answer. Returns true only for [confirm].
Future<bool> showEriConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  String cancel = 'Cancel',
}) async {
  final reduce = reduceMotion(context);
  final ok = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: cancel,
    barrierColor: const Color(0x660F141D),
    transitionDuration: reduce ? Duration.zero : EriDurations.enter,
    pageBuilder: (ctx, _, _) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
            decoration: BoxDecoration(
              color: EriColors.card,
              borderRadius: BorderRadius.circular(EriRadius.lg),
              boxShadow: const [BoxShadow(color: Color(0x330F141D), blurRadius: 40, offset: Offset(0, 16))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: display(20)),
                const SizedBox(height: 8),
                Text(body, style: const TextStyle(color: EriColors.mutedForeground, height: 1.45)),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    EriButton(
                      label: cancel,
                      kind: EriButtonKind.ghost,
                      small: true,
                      onPressed: () => Navigator.pop(ctx, false),
                    ),
                    const SizedBox(width: 8),
                    EriButton(label: confirm, small: true, onPressed: () => Navigator.pop(ctx, true)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, a, _, child) {
      final t = CurvedAnimation(parent: a, curve: EriCurves.out);
      return FadeTransition(
        opacity: t,
        child: reduce ? child : ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(t), child: child),
      );
    },
  );
  return ok ?? false;
}
