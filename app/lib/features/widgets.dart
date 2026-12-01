import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:eri/core/money.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/kit.dart';
import 'package:eri/theme/motion.dart';

/// White rounded surface: the one container style the app uses.
class EriCard extends StatelessWidget {
  const EriCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.radius = EriRadius.lg});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(color: EriColors.card, borderRadius: BorderRadius.circular(radius)),
    child: child,
  );
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.color, this.textColor});
  final String label;
  final Color? color, textColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: color ?? EriColors.muted, borderRadius: BorderRadius.circular(EriRadius.pill)),
    child: Text(
      label,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, fontFeatures: tabular, color: textColor),
    ),
  );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w600, color: EriColors.mutedForeground),
    ),
  );
}

/// Rounded text field used in every form sheet.
InputDecoration field(String label, {String? hint, String? prefix}) => InputDecoration(
  labelText: label,
  hintText: hint,
  prefixText: prefix,
  filled: true,
  fillColor: EriColors.card,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(EriRadius.md),
    borderSide: const BorderSide(color: EriColors.border),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(EriRadius.md),
    borderSide: const BorderSide(color: EriColors.border),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(EriRadius.md),
    borderSide: const BorderSide(color: EriColors.primary, width: 2),
  ),
);

/// Naira field: the vendor types "25000" or "25,000"; the form reads kobo with [readKobo].
TextFormField nairaField(TextEditingController c, String label, {bool required = true}) => TextFormField(
  controller: c,
  keyboardType: const TextInputType.numberWithOptions(decimal: true),
  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
  decoration: field(label, prefix: '₦ '),
  validator: (v) {
    if ((v ?? '').trim().isEmpty) return required ? 'Enter an amount' : null;
    return parseKobo(v!) == null ? 'Like 25,000' : null;
  },
);

int readKobo(TextEditingController c) => parseKobo(c.text) ?? 0;

TextFormField countField(TextEditingController c, String label) => TextFormField(
  controller: c,
  keyboardType: TextInputType.number,
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  decoration: field(label),
  validator: (v) => int.tryParse(v ?? '') == null ? 'Enter a number' : null,
);

/// Bottom sheet with Eri's rounded top and room for the keyboard.
Future<T?> showEriSheet<T>(BuildContext context, Widget Function(BuildContext) builder) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true, // a tall sheet (Settings, with every bank) stops below the status bar
  backgroundColor: EriColors.background,
  // a grabber you can always see (it sits outside the scrolling content): drag it down to close
  showDragHandle: true,
  enableDrag: true,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(EriRadius.xl))),
  // drawer curve; leaving is quicker than arriving (the vendor already decided)
  sheetAnimationStyle: reduceMotion(context)
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          duration: EriDurations.sheetIn,
          reverseDuration: EriDurations.sheetOut,
          curve: EriCurves.drawer,
          reverseCurve: EriCurves.drawer,
        ),
  builder: (ctx) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
    child: SafeArea(
      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: builder(ctx)),
    ),
  ),
);

/// A sheet's title with a round close button, so there's always a visible way out (besides dragging the
/// handle down or tapping outside).
class SheetHeader extends StatelessWidget {
  const SheetHeader(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: display(22))),
      EriIconButton(icon: Icons.close_rounded, label: 'Close', onPressed: () => Navigator.of(context).maybePop()),
    ],
  );
}

/// What the buyer typed as the transfer's description ("ankara gown"), shown on every alert. When the bank alert
/// carries none, it says so, so the vendor knows Eri didn't just hide it.
class BuyerNote extends StatelessWidget {
  const BuyerNote(this.note, {super.key, this.maxLines = 2});
  final String? note;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final text = note?.trim();
    final has = text != null && text.isNotEmpty;
    return Semantics(
      label: has ? 'Description: $text' : 'No description from the sender',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.format_quote_rounded,
              size: 15,
              color: has ? EriColors.primary : EriColors.mutedForeground.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              has ? text : 'No description from the sender',
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: has
                  ? const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: EriColors.foreground,
                      height: 1.35,
                    )
                  : const TextStyle(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: EriColors.mutedForeground,
                      height: 1.35,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// − count + for picking quantities. No motion on the number: it's tapped many times per sale.
class QtyStepper extends StatelessWidget {
  const QtyStepper({super.key, required this.name, required this.value, required this.onChanged});
  final String name;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      EriIconButton(
        icon: Icons.remove_rounded,
        label: 'One less $name',
        size: 36,
        onPressed: value == 0 ? null : () => onChanged(value - 1),
      ),
      SizedBox(
        width: 32,
        child: Text(
          '$value',
          textAlign: TextAlign.center,
          style: const TextStyle(fontFeatures: tabular, fontWeight: FontWeight.w600),
        ),
      ),
      EriIconButton(icon: Icons.add_rounded, label: 'One more $name', size: 36, onPressed: () => onChanged(value + 1)),
    ],
  );
}
