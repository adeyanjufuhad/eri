// Flutter port of React Bits "Magic Bento" (reactbits.dev/components/magic-bento, MIT + Commons Clause,
// © David Haz). Kept: the grid of unequal tiles, the spotlight that follows the pointer across the WHOLE grid,
// and each tile's 1px border lighting up when the pointer is within 75% of the spotlight radius (its
// --mb-border-size). Dropped: particles, tilt, magnetism and click ripples (decoration on a money screen).
// On a phone the "pointer" is the finger: the glow appears on touch and fades on release.

import 'package:flutter/material.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/motion.dart';

class BentoScope extends StatefulWidget {
  const BentoScope({super.key, required this.child, this.spotlightRadius = 300, this.glow = EriColors.primary});
  final Widget child;
  final double spotlightRadius;
  final Color glow;

  @override
  State<BentoScope> createState() => _BentoScopeState();
}

class _BentoScopeState extends State<BentoScope> {
  final _at = ValueNotifier<Offset?>(null); // global position of the finger, or null

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) => _at.value = e.position,
    onPointerMove: (e) => _at.value = e.position,
    onPointerUp: (_) => _at.value = null,
    onPointerCancel: (_) => _at.value = null,
    child: _Bento(at: _at, radius: widget.spotlightRadius, glow: widget.glow, child: widget.child),
  );
}

class _Bento extends InheritedWidget {
  const _Bento({required this.at, required this.radius, required this.glow, required super.child});
  final ValueNotifier<Offset?> at;
  final double radius;
  final Color glow;

  @override
  bool updateShouldNotify(_Bento old) => old.at != at || old.radius != radius || old.glow != glow;
}

/// One tile. [dark] tiles (the money-in tile on Eri blue) get a white glow instead of a blue one.
class BentoTile extends StatelessWidget {
  const BentoTile({
    super.key,
    required this.child,
    this.color = EriColors.card,
    this.dark = false,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.semanticLabel,
    this.background,
  });

  /// Painted behind the content and clipped to the tile (e.g. the adire texture on the money tile).
  final Widget? background;

  final Widget child;
  final Color color;
  final bool dark;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_Bento>();
    final r = BorderRadius.circular(EriRadius.lg);
    Widget tile = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(color: color, borderRadius: r),
        child: background == null
            ? Padding(padding: padding, child: child)
            : Stack(
                fit: StackFit.passthrough,
                children: [
                  Positioned.fill(
                    child: ClipRRect(borderRadius: r, child: background),
                  ),
                  Padding(padding: padding, child: child),
                ],
              ),
      ),
    );
    if (onTap != null) tile = PressScale(child: Semantics(button: true, child: tile));
    if (scope != null) {
      final glow = dark ? Colors.white : scope.glow;
      tile = ValueListenableBuilder<Offset?>(
        valueListenable: scope.at,
        child: tile,
        builder: (context, at, child) {
          final box = context.findRenderObject() as RenderBox?;
          final local = at == null || box == null || !box.hasSize ? null : box.globalToLocal(at);
          return CustomPaint(foregroundPainter: _Glow(local, scope.radius, glow, EriRadius.lg), child: child);
        },
      );
    }
    if (onTap != null) tile = PressScale(child: tile);
    return semanticLabel == null ? tile : Semantics(label: semanticLabel, button: onTap != null, child: tile);
  }
}

class _Glow extends CustomPainter {
  _Glow(this.at, this.radius, this.color, this.corner);
  final Offset? at;
  final double radius, corner;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = at;
    if (p == null) return;
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect.deflate(0.75), Radius.circular(corner));
    // soft spotlight fill under the finger
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.10), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: p, radius: radius / 2)),
    );
    canvas.restore();
    // the border lights up within reach (radius × 0.75), brightest nearest the finger
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.85), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: p, radius: radius * 0.75)),
    );
  }

  @override
  bool shouldRepaint(_Glow old) => old.at != at || old.color != color;
}
