// Flutter port of React Bits "Glass Surface" (reactbits.dev/components/glass-surface, MIT + Commons Clause,
// © David Haz). Same recipe as its CSS: backdrop blur(12px) saturate(1.4) brightness(1.04), a light tint,
// a specular top edge, soft inner highlight/shade (its inset box-shadows), and a faint red/blue rim standing in
// for its SVG displacement map's R/G/B channel offsets (Flutter has no backdrop displacement filter).
//
// LiquidGlassNav is Eri's tab bar built from it: a glass bar with a glass thumb you drag between tabs.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/motion.dart';

List<double> _saturate(double s, double b) {
  // luminance-preserving saturation (same weights as CSS saturate()), then brightness
  const r = 0.2126, g = 0.7152, bl = 0.0722;
  final i = 1 - s;
  return [
    (r * i + s) * b, g * i * b, bl * i * b, 0, 0, //
    r * i * b, (g * i + s) * b, bl * i * b, 0, 0,
    r * i * b, g * i * b, (bl * i + s) * b, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = EriRadius.pill,
    this.blur = 12,
    this.saturation = 1.4,
    this.brightness = 1.04,
    this.tint = const Color(0x8CFFFFFF), // white at 55%
    this.shadow = true,
  });

  final Widget child;
  final double radius, blur, saturation, brightness;
  final Color tint;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: shadow
            ? const [
                BoxShadow(color: Color(0x0F11111A), blurRadius: 24, offset: Offset(0, 8)),
                BoxShadow(color: Color(0x0D11111A), blurRadius: 56, offset: Offset(0, 16)),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.compose(
            outer: ColorFilter.matrix(_saturate(saturation, brightness)),
            inner: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          ),
          child: CustomPaint(
            foregroundPainter: _Sheen(radius),
            child: ColoredBox(color: tint, child: child),
          ),
        ),
      ),
    );
  }
}

/// Specular top edge, inner highlight and shade, and the faint chromatic rim.
class _Sheen extends CustomPainter {
  _Sheen(this.radius);
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(math.min(radius, size.height / 2)));
    // inner highlight from the top, inner shade at the bottom (the source's inset shadows)
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x40FFFFFF), Color(0x00FFFFFF), Color(0x0011111A)],
          stops: [0, 0.45, 1],
        ).createShader(rect),
    );
    // specular edge: bright along the top, gone by the middle
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xE6FFFFFF), Color(0x33FFFFFF), Color(0x14FFFFFF)],
          stops: [0, 0.5, 1],
        ).createShader(rect),
    );
    // dispersion hint: blue on the left rim, red on the right (the R/G/B offsets)
    canvas.drawRRect(
      rr.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..shader = const LinearGradient(
          colors: [Color(0x223B5BFF), Color(0x00FFFFFF), Color(0x22FF5A5A)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Sheen old) => old.radius != radius;
}

class EriTab {
  const EriTab(this.icon, this.activeIcon, this.label);
  final IconData icon, activeIcon;
  final String label;
}

/// A frosted glass bar with a glass thumb. Tap a tab to jump; or grab the thumb (or anywhere on the bar) and
/// slide it: it follows the finger 1:1, rubber-bands past the ends, and on release springs to the nearest tab
/// (velocity-projected), with a light haptic when it lands on a new tab. Any new touch catches it mid-spring.
/// Reduced motion: no spring, it jumps.
class LiquidGlassNav extends StatefulWidget {
  const LiquidGlassNav({super.key, required this.tabs, required this.index, required this.onSelect});
  final List<EriTab> tabs;
  final int index;
  final ValueChanged<int> onSelect;

  static const height = 64.0;

  @override
  State<LiquidGlassNav> createState() => _LiquidGlassNavState();
}

class _LiquidGlassNavState extends State<LiquidGlassNav> with SingleTickerProviderStateMixin {
  // thumb position in tab units: 0 = first tab, 1.5 = halfway between the 2nd and 3rd
  late final AnimationController _x = AnimationController.unbounded(vsync: this, value: widget.index.toDouble());
  double _tabW = 1;
  bool _dragging = false;

  // stiff and nearly critically damped: lands fast with the smallest overshoot (it's a tab bar, used all day)
  static const _spring = SpringDescription(mass: 1, stiffness: 520, damping: 40);

  int get _last => widget.tabs.length - 1;

  @override
  void didUpdateWidget(LiquidGlassNav old) {
    super.didUpdateWidget(old);
    if (!_dragging && widget.index != old.index && (_x.value - widget.index).abs() > 0.01) _settle(widget.index);
  }

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  void _settle(int to, {double velocity = 0}) {
    if (reduceMotion(context)) {
      _x.value = to.toDouble();
      return;
    }
    _x.animateWith(SpringSimulation(_spring, _x.value, to.toDouble(), velocity));
  }

  void _select(int to, {double velocity = 0}) {
    if (to != widget.index) {
      HapticFeedback.selectionClick();
      widget.onSelect(to);
    }
    _settle(to, velocity: velocity);
  }

  // past either end the thumb moves at a third of the finger's speed, and never more than half a tab
  double _band(double v) {
    // 0.5·(1 − e^(−o/1.5)): slope 1/3 at the edge, approaching half a tab
    if (v < 0) return -0.5 * (1 - math.exp(v / 1.5));
    if (v > _last) return _last + 0.5 * (1 - math.exp(-(v - _last) / 1.5));
    return v;
  }

  double _raw = 0; // unbanded finger position

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          height: LiquidGlassNav.height,
          child: GlassSurface(
            child: LayoutBuilder(
              builder: (context, c) {
                const pad = 5.0;
                _tabW = (c.maxWidth - pad * 2) / widget.tabs.length;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // count the movement from touch-down, so the thumb doesn't lag the finger by the slop distance
                  dragStartBehavior: DragStartBehavior.down,
                  onHorizontalDragStart: (d) {
                    _x.stop(); // catch it mid-spring
                    _dragging = true;
                    _raw = _x.value;
                  },
                  onHorizontalDragUpdate: (d) {
                    _raw += d.delta.dx / _tabW;
                    _x.value = _band(_raw);
                  },
                  onHorizontalDragEnd: (d) {
                    _dragging = false;
                    final v = d.velocity.pixelsPerSecond.dx / _tabW;
                    // where a flick would carry it, then the nearest tab
                    final target = (_x.value + v * 0.12).round().clamp(0, _last);
                    _select(target, velocity: v);
                  },
                  onHorizontalDragCancel: () {
                    _dragging = false;
                    _settle(widget.index);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(pad),
                    child: AnimatedBuilder(
                      animation: _x,
                      builder: (context, _) {
                        final x = _x.value;
                        // squash-and-stretch while moving: wider and flatter with speed (transform only)
                        final stretch = (_x.velocity.abs() / 12).clamp(0.0, 0.12);
                        final live = x.round().clamp(0, _last); // the label under the thumb lights up live
                        return Stack(
                          fit: StackFit.expand, // labels centre in the bar; the thumb matches its height
                          children: [
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              width: _tabW,
                              child: Transform.translate(
                                offset: Offset(x * _tabW, 0),
                                child: Transform.scale(
                                  scaleX: 1 + stretch,
                                  scaleY: 1 - stretch / 2,
                                  child: const GlassSurface(
                                    key: ValueKey('nav-thumb'),
                                    tint: Color(0xE6132334), // dark navy glass (EriColors.navy at 90%)
                                    blur: 4,
                                    saturation: 1.6,
                                    shadow: false,
                                    child: SizedBox.expand(),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                for (final (i, t) in widget.tabs.indexed)
                                  Expanded(
                                    child: _Tab(tab: t, selected: i == live, onTap: () => _select(i)),
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.tab, required this.selected, required this.onTap});
  final EriTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // the selected tab sits on the dark thumb, so it reads white
    final color = selected ? Colors.white : EriColors.foreground.withValues(alpha: 0.55);
    return Semantics(
      selected: selected,
      button: true,
      label: tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? tab.activeIcon : tab.icon, color: color, size: 20),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                tab.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
