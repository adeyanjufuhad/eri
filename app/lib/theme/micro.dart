import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/motion.dart';

// Micro-interactions, 30 Nov 2026. Recipes from React Bits "micro" (reactbits.dev/c/micro: Rubber Segment,
// Squish Switch, Swipe Toast + Fuse Button, Status Mark), rebuilt in Flutter and tuned with Apple's fluid-interface
// rules (.claude/skills/apple-design) and Emil Kowalski's (.claude/skills/emil-design-eng, gestures):
//  - feedback on pointer DOWN, continuous while dragging, 1:1 with the finger
//  - springs, not fixed curves, for anything the finger touches: they start from the live value and keep velocity,
//    so every one of these can be grabbed and reversed mid-flight
//  - critically damped by default; a little bounce only after a flick (the gesture carried momentum)
//  - a flick lands where it was going (momentum projection), not where the finger let go
//  - one haptic, on the causal frame (the switch flipping, the thumb landing, undo), never decoration
//  - reduced motion: no stretch, no bounce, no slide; state still changes and fades
// React Bits is MIT + Commons Clause © David Haz (github.com/DavidHDev/react-bits). See docs/COMPONENTS.md.

/// Apple's spring parameters (WWDC "Designing Fluid Interfaces"): [damping] ratio (1 = no overshoot, < 1 bounces)
/// and [response] in seconds (how quickly it gets there). Converted to Flutter's mass/stiffness/damping.
SpringDescription appleSpring({double damping = 1, double response = 0.35}) {
  final stiffness = math.pow(2 * math.pi / response, 2).toDouble();
  return SpringDescription(mass: 1, stiffness: stiffness, damping: 4 * math.pi * damping / response);
}

/// Where a flick would come to rest (Apple's projection, deceleration 0.998), in the same units as [velocity]/s.
double projectFlick(double velocity, {double deceleration = 0.998}) =>
    (velocity / 1000) * deceleration / (1 - deceleration);

/// Past an edge, follow less and less (rubber-banding) instead of stopping dead.
double rubberband(double overshoot, double dimension, {double c = 0.55}) =>
    (overshoot * dimension * c) / (dimension + c * overshoot.abs());

// ── Rubber Segment ───────────────────────────────────────────────────────────────────────────────────────────

/// Segmented control whose thumb is a spring: tap a segment and the thumb stretches across the gap, then
/// squashes into place; drag it and it follows the finger (rubber-banding past the ends), and a flick carries it.
class RubberSegment<T> extends StatefulWidget {
  const RubberSegment({super.key, required this.segments, required this.value, required this.onChanged});
  final List<(T, String)> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  State<RubberSegment<T>> createState() => _RubberSegmentState<T>();
}

class _RubberSegmentState<T> extends State<RubberSegment<T>> with SingleTickerProviderStateMixin {
  late final AnimationController _x = AnimationController.unbounded(vsync: this, value: _indexOf(widget.value));
  double _width = 0; // one segment's width, from layout
  double? _dragFrom;

  double _indexOf(T v) => widget.segments.indexWhere((s) => s.$1 == v).toDouble().clamp(0, 999);

  @override
  void didUpdateWidget(RubberSegment<T> old) {
    super.didUpdateWidget(old);
    final target = _indexOf(widget.value);
    if (_dragFrom == null && (_x.value - target).abs() > 0.001 && !_x.isAnimating) _settle(target, 0);
  }

  void _settle(double target, double velocity, {double damping = 1}) {
    if (reduceMotion(context)) {
      _x.value = target;
      return;
    }
    // from the live value, carrying velocity: grabbing it mid-flight never jumps
    _x.animateWith(SpringSimulation(appleSpring(damping: damping, response: 0.3), _x.value, target, velocity));
  }

  void _select(int i, {double velocity = 0, double damping = 1}) {
    final changed = widget.segments[i].$1 != widget.value;
    _settle(i.toDouble(), velocity, damping: damping);
    if (changed) {
      HapticFeedback.selectionClick(); // same frame as the change
      widget.onChanged(widget.segments[i].$1);
    }
  }

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.segments.length;
    final reduce = reduceMotion(context);
    return LayoutBuilder(
      builder: (context, box) {
        _width = (box.maxWidth - 8) / n;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down, // 1:1 from where the finger landed
          onHorizontalDragStart: (_) {
            _x.stop();
            _dragFrom = _x.value;
          },
          onHorizontalDragUpdate: (d) {
            final raw = _x.value + d.delta.dx / _width;
            final max = n - 1.0;
            // past either end: resist, don't stop
            _x.value = raw < 0
                ? -rubberband(-raw * _width, _width) / _width
                : raw > max
                ? max + rubberband((raw - max) * _width, _width) / _width
                : raw;
          },
          onHorizontalDragEnd: (d) {
            _dragFrom = null;
            final v = d.velocity.pixelsPerSecond.dx / _width; // segments per second
            final projected = _x.value + projectFlick(v * _width) / _width;
            final i = projected.round().clamp(0, n - 1);
            _select(i, velocity: v, damping: v.abs() > 2 ? 0.8 : 1); // bounce only after a flick
          },
          child: Container(
            height: 44,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: EriColors.muted, borderRadius: BorderRadius.circular(EriRadius.pill)),
            child: AnimatedBuilder(
              animation: _x,
              builder: (context, _) {
                final speed = _x.velocity.abs();
                // stretch with speed, along the direction of travel (React Bits' rubber thumb)
                final double stretch = reduce ? 1.0 : 1 + math.min(speed * 0.06, 0.22);
                return Stack(
                  children: [
                    Positioned(
                      left: _x.value * _width,
                      top: 0,
                      bottom: 0,
                      width: _width,
                      child: Transform.scale(
                        scaleX: stretch,
                        scaleY: 1 / math.sqrt(stretch), // squash as it stretches: keeps its "volume"
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: EriColors.card,
                            borderRadius: BorderRadius.circular(EriRadius.pill),
                            boxShadow: const [BoxShadow(color: Color(0x1A0F141D), blurRadius: 8, offset: Offset(0, 2))],
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < n; i++)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: widget.segments[i].$1 == widget.value,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _select(i),
                                child: Center(
                                  child: Text(
                                    widget.segments[i].$2,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      // the label under the thumb reads darkest, by distance, as it slides
                                      color: Color.lerp(
                                        EriColors.foreground,
                                        EriColors.mutedForeground,
                                        (_x.value - i).abs().clamp(0, 1),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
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
    );
  }
}

// ── Squish Switch ────────────────────────────────────────────────────────────────────────────────────────────

/// A switch you can tap, drag or flick. The thumb widens the moment a finger lands (it's "held"), follows the
/// finger, stretches with speed and squashes as it lands; the flip ticks once. Disabled when [onChanged] is null.
class SquishSwitch extends StatefulWidget {
  const SquishSwitch({super.key, required this.value, required this.onChanged, this.semanticLabel});
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  static const width = 52.0, height = 32.0;

  @override
  State<SquishSwitch> createState() => _SquishSwitchState();
}

class _SquishSwitchState extends State<SquishSwitch> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: widget.value ? 1 : 0);
  bool _held = false;
  bool _dragging = false;
  static const _thumb = 26.0, _inset = 3.0;
  static const _travel = SquishSwitch.width - _thumb - 2 * _inset;

  bool get _enabled => widget.onChanged != null;

  @override
  void didUpdateWidget(SquishSwitch old) {
    super.didUpdateWidget(old);
    if (!_dragging && old.value != widget.value) _settle(widget.value ? 1 : 0, 0);
  }

  void _settle(double target, double velocity, {double damping = 1}) {
    if (reduceMotion(context)) {
      _t.value = target;
      return;
    }
    _t.animateWith(SpringSimulation(appleSpring(damping: damping, response: 0.3), _t.value, target, velocity));
  }

  void _commit(bool next, {double velocity = 0, double damping = 1}) {
    _settle(next ? 1 : 0, velocity, damping: damping);
    if (next != widget.value) {
      HapticFeedback.lightImpact(); // the flip, on the same frame the state changes
      widget.onChanged?.call(next);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotion(context);
    return Semantics(
      toggled: widget.value,
      enabled: _enabled,
      label: widget.semanticLabel,
      onTap: _enabled ? () => _commit(!widget.value) : null,
      child: Listener(
        // pressed state on pointer DOWN, not on release
        onPointerDown: _enabled ? (_) => setState(() => _held = true) : null,
        onPointerUp: (_) => setState(() => _held = false),
        onPointerCancel: (_) => setState(() => _held = false),
        child: GestureDetector(
          onTap: _enabled ? () => _commit(!widget.value) : null,
          dragStartBehavior: DragStartBehavior.down, // 1:1 from where the finger landed
          onHorizontalDragStart: _enabled
              ? (_) {
                  _t.stop();
                  _dragging = true;
                }
              : null,
          onHorizontalDragUpdate: _enabled
              ? (d) {
                  final raw = _t.value + d.delta.dx / _travel;
                  _t.value = raw < 0
                      ? -rubberband(-raw * _travel, _travel) / _travel
                      : raw > 1
                      ? 1 + rubberband((raw - 1) * _travel, _travel) / _travel
                      : raw;
                }
              : null,
          onHorizontalDragEnd: _enabled
              ? (d) {
                  _dragging = false;
                  final v = d.velocity.pixelsPerSecond.dx / _travel;
                  final landing = _t.value + projectFlick(v * _travel) / _travel;
                  _commit(landing > 0.5, velocity: v, damping: v.abs() > 3 ? 0.8 : 1);
                }
              : null,
          child: Opacity(
            opacity: _enabled ? 1 : 0.4,
            child: AnimatedBuilder(
              animation: _t,
              builder: (context, _) {
                final p = _t.value.clamp(0.0, 1.0);
                final speed = _t.velocity.abs();
                final grow = reduce ? 0.0 : (_held ? 6.0 : 0) + math.min(speed * 1.2, 8);
                final thumbW = _thumb + grow;
                // the thumb grows toward the middle, so it stays anchored to its edge
                final left = _inset + _t.value * _travel - grow * p;
                return SizedBox(
                  width: SquishSwitch.width,
                  height: SquishSwitch.height,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color.lerp(EriColors.border, EriColors.primary, p),
                      borderRadius: BorderRadius.circular(EriRadius.pill),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: left,
                          top: _inset,
                          width: thumbW,
                          height: _thumb,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: EriColors.card,
                              borderRadius: BorderRadius.circular(EriRadius.pill),
                              boxShadow: const [
                                BoxShadow(color: Color(0x330F141D), blurRadius: 4, offset: Offset(0, 1)),
                              ],
                            ),
                          ),
                        ),
                      ],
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

/// A settings row with a [SquishSwitch]: tapping anywhere on the row flips it (big target), like SwitchListTile.
class SquishSwitchTile extends StatelessWidget {
  const SquishSwitchTile({super.key, required this.title, this.subtitle, required this.value, required this.onChanged});
  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      borderRadius: BorderRadius.circular(EriRadius.sm),
      onTap: onChanged == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              onChanged!(!value);
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: DefaultTextStyle.merge(
                style: TextStyle(color: onChanged == null ? EriColors.mutedForeground : EriColors.foreground),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    if (subtitle != null)
                      DefaultTextStyle.merge(
                        style: const TextStyle(color: EriColors.mutedForeground, fontSize: 13),
                        child: subtitle!,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            SquishSwitch(value: value, onChanged: onChanged),
            const SizedBox(width: 8),
          ],
        ),
      ),
    ),
  );
}

// ── Swipe Toast with a fuse ──────────────────────────────────────────────────────────────────────────────────

OverlayEntry? _toast;

/// A toast that rises from the bottom (above the tab bar), swipes down to dismiss (it leaves the way it came),
/// and, when there's an [onUndo], burns a thin fuse showing how long Undo stays. The fuse pauses while a finger
/// is on the toast. A new toast replaces the old one.
void showEriToast(
  BuildContext context,
  String message, {
  VoidCallback? onUndo,
  Duration duration = const Duration(seconds: 5),
}) {
  _toast?.remove();
  _toast = null;
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _EriToast(
      message: message,
      onUndo: onUndo,
      duration: duration,
      onGone: () {
        if (_toast == entry) _toast = null;
        if (entry.mounted) entry.remove();
      },
    ),
  );
  _toast = entry;
  overlay.insert(entry);
}

class _EriToast extends StatefulWidget {
  const _EriToast({required this.message, required this.onUndo, required this.duration, required this.onGone});
  final String message;
  final VoidCallback? onUndo;
  final Duration duration;
  final VoidCallback onGone;

  @override
  State<_EriToast> createState() => _EriToastState();
}

class _EriToastState extends State<_EriToast> with TickerProviderStateMixin {
  // 0 = off-screen below, 1 = in place. Unbounded: a drag can pull it past either end.
  late final AnimationController _y = AnimationController.unbounded(vsync: this, value: 0);
  late final AnimationController _fuse = AnimationController(vsync: this, duration: widget.duration);
  double _height = 64;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (reduceMotion(context)) {
        _y.value = 1;
      } else {
        _y.animateWith(SpringSimulation(appleSpring(response: 0.4), 0, 1, 0)); // Sonner-like 400ms feel
      }
      _fuse.forward();
    });
    _fuse.addStatusListener((s) {
      if (s == AnimationStatus.completed) _leave();
    });
  }

  void _leave({double velocity = 0}) {
    if (_leaving) return;
    _leaving = true;
    _fuse.stop();
    if (reduceMotion(context)) {
      widget.onGone();
      return;
    }
    // out the way it came in: down
    _y.animateWith(SpringSimulation(appleSpring(response: 0.3), _y.value, -0.2, velocity)).whenComplete(widget.onGone);
  }

  @override
  void dispose() {
    _y.dispose();
    _fuse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + 64 + 20; // above the glass tab bar
    final reduce = reduceMotion(context);
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottom,
      child: GestureDetector(
        dragStartBehavior: DragStartBehavior.down, // 1:1 from where the finger landed
        onVerticalDragStart: (_) {
          _y.stop();
          _fuse.stop(); // hold the timer while the finger is on it
        },
        onVerticalDragUpdate: (d) {
          final next = _y.value - d.delta.dy / _height;
          // down follows 1:1; up resists (there's nowhere to go)
          _y.value = next > 1 ? 1 + rubberband((next - 1) * _height, _height) / _height : next;
        },
        onVerticalDragEnd: (d) {
          final v = -d.velocity.pixelsPerSecond.dy / _height;
          final landing = _y.value + projectFlick(v * _height) / _height;
          if (landing < 0.4) {
            _leave(velocity: v);
          } else {
            _y.animateWith(SpringSimulation(appleSpring(response: 0.3), _y.value, 1, v));
            _fuse.forward(); // carry on from where it paused
          }
        },
        child: AnimatedBuilder(
          animation: Listenable.merge([_y, _fuse]),
          builder: (context, child) {
            final y = _y.value;
            return Opacity(
              opacity: y.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, reduce ? 0 : (1 - y) * (_height + bottom * 0.5)),
                child: child,
              ),
            );
          },
          child: LayoutBuilder(
            builder: (context, _) => Material(
              color: EriColors.foreground,
              elevation: 8,
              shadowColor: const Color(0x660F141D),
              borderRadius: BorderRadius.circular(EriRadius.md),
              clipBehavior: Clip.antiAlias,
              child: _Measure(
                onHeight: (h) => _height = h,
                child: Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 12, widget.onUndo == null ? 16 : 6, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.message,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, height: 1.35),
                            ),
                          ),
                          if (widget.onUndo != null)
                            PressScale(
                              child: TextButton(
                                style: TextButton.styleFrom(foregroundColor: const Color(0xFF9DB0FF)),
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  widget.onUndo!();
                                  _leave();
                                },
                                child: const Text('Undo', style: TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // the fuse: how long Undo stays (React Bits Fuse Button / Swipe Toast)
                    if (widget.onUndo != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 3,
                        child: AnimatedBuilder(
                          animation: _fuse,
                          builder: (context, _) => FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: 1 - _fuse.value,
                            child: const ColoredBox(color: EriColors.primary),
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
    );
  }
}

/// Reports its child's height after layout (the toast's drag distance is relative to its own size).
class _Measure extends SingleChildRenderObjectWidget {
  const _Measure({required this.onHeight, super.child});
  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasure(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasure r) => r.onHeight = onHeight;
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onHeight);
  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    if (size.height > 0) onHeight(size.height);
  }
}

// ── Status Mark ──────────────────────────────────────────────────────────────────────────────────────────────

enum MarkState { working, good, bad, unsure }

/// One glyph for "checking → verdict": a spinning arc while working, which closes into a ring and draws a tick
/// (good), a cross (bad) or a dot (unsure). The haptic fires as the mark lands: success light, failure heavy.
class StatusMark extends StatefulWidget {
  const StatusMark({super.key, required this.state, required this.color, this.size = 44});
  final MarkState state;
  final Color color;
  final double size;

  @override
  State<StatusMark> createState() => _StatusMarkState();
}

class _StatusMarkState extends State<StatusMark> with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final AnimationController _land = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void initState() {
    super.initState();
    _apply(first: true);
  }

  @override
  void didUpdateWidget(StatusMark old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state) _apply();
  }

  void _apply({bool first = false}) {
    if (widget.state == MarkState.working) {
      _land.value = 0;
      _spin.repeat();
      return;
    }
    _spin.stop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (reduceMotion(context)) {
        _land.value = 1;
      } else {
        _land.forward(from: 0);
      }
      // the verdict arriving is the causal moment; a mark built already showing one stays quiet
      if (!first) widget.state == MarkState.good ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    });
  }

  @override
  void dispose() {
    _spin.dispose();
    _land.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: switch (widget.state) {
      MarkState.working => 'Checking',
      MarkState.good => 'Landed',
      MarkState.bad => 'Not received',
      MarkState.unsure => 'Can’t tell',
    },
    child: SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_spin, _land]),
        builder: (context, _) => CustomPaint(
          painter: _MarkPainter(
            state: widget.state,
            color: widget.color,
            spin: _spin.value,
            land: EriCurves.out.transform(_land.value),
          ),
        ),
      ),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({required this.state, required this.color, required this.spin, required this.land});
  final MarkState state;
  final Color color;
  final double spin, land;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.08;
    final ring = Rect.fromLTWH(stroke / 2, stroke / 2, s - stroke, s - stroke);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    if (state == MarkState.working) {
      canvas.drawArc(ring, spin * 2 * math.pi - math.pi / 2, math.pi * 1.2, false, p);
      return;
    }
    // the arc closes into a full ring (first 40%), then the glyph draws itself (the rest)
    final close = (land / 0.4).clamp(0.0, 1.0);
    canvas.drawArc(ring, -math.pi / 2, 2 * math.pi * (0.6 + 0.4 * close), false, p);
    final draw = ((land - 0.35) / 0.65).clamp(0.0, 1.0);
    if (draw == 0) return;

    Path partial(List<Offset> pts) {
      // a polyline drawn up to [draw] of its length
      var total = 0.0;
      for (var i = 1; i < pts.length; i++) {
        total += (pts[i] - pts[i - 1]).distance;
      }
      var left = total * draw;
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length && left > 0; i++) {
        final seg = pts[i] - pts[i - 1];
        final t = math.min(1.0, left / seg.distance);
        final end = pts[i - 1] + seg * t;
        path.lineTo(end.dx, end.dy);
        left -= seg.distance;
      }
      return path;
    }

    switch (state) {
      case MarkState.good:
        canvas.drawPath(partial([Offset(s * .3, s * .52), Offset(s * .44, s * .66), Offset(s * .71, s * .37)]), p);
      case MarkState.bad:
        final a = (draw * 2).clamp(0.0, 1.0), b = (draw * 2 - 1).clamp(0.0, 1.0);
        canvas.drawLine(Offset(s * .35, s * .35), Offset(s * (.35 + .3 * a), s * (.35 + .3 * a)), p);
        if (b > 0) canvas.drawLine(Offset(s * .65, s * .35), Offset(s * (.65 - .3 * b), s * (.35 + .3 * b)), p);
      case MarkState.unsure:
        canvas.drawCircle(Offset(s / 2, s / 2), stroke * 0.9 * draw, p..style = PaintingStyle.fill);
      case MarkState.working:
        break;
    }
  }

  @override
  bool shouldRepaint(_MarkPainter o) => o.spin != spin || o.land != land || o.state != state || o.color != color;
}
