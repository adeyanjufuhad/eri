import 'package:flutter/material.dart';

// African texture, drawn in-house (the same motifs as the website's web/components/african.tsx):
// Adire, the Yoruba indigo resist-dye cloth from Abeokuta and Ibadan. Its hand-drawn motifs repeat in a grid:
// concentric circles (like Olokun), a cross with a dot in each quarter, a ladder, and a running wave over dots.
// Eri's navy is already the colour of indigo adire, so the pattern sits on it naturally.
// Decoration only: no semantics, no motion, painted once.

/// A faint adire panel that fills its parent and fades out toward [fadeTo], so text on that side stays clear.
class AdireTexture extends StatelessWidget {
  const AdireTexture({
    super.key,
    this.color = const Color(0x24FFFFFF),
    this.tile = 72,
    this.fadeFrom = Alignment.topRight,
    this.fadeTo = Alignment.bottomLeft,
  });

  final Color color;

  /// Size of one repeat of the pattern, in logical pixels.
  final double tile;
  final Alignment fadeFrom, fadeTo;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => LinearGradient(
            begin: fadeFrom,
            end: fadeTo,
            colors: const [Colors.white, Color(0x55FFFFFF), Colors.transparent],
            stops: const [0, 0.45, 0.85],
          ).createShader(r),
          child: CustomPaint(
            painter: AdirePainter(color: color, tile: tile),
            size: Size.infinite,
          ),
        ),
      ),
    ),
  );
}

/// Paints the adire motifs in a [tile]-sized grid (drawn on a 96-unit tile, then scaled).
class AdirePainter extends CustomPainter {
  const AdirePainter({required this.color, this.tile = 72});
  final Color color;
  final double tile;

  @override
  void paint(Canvas canvas, Size size) {
    final s = tile / 96;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = color;

    for (var y = 0.0; y < size.height; y += tile) {
      for (var x = 0.0; x < size.width; x += tile) {
        canvas.save();
        canvas.translate(x, y);
        canvas.scale(s);
        // top left: concentric circles with a seed in the middle
        canvas.drawCircle(const Offset(24, 24), 15, line);
        canvas.drawCircle(const Offset(24, 24), 9, line);
        canvas.drawCircle(const Offset(24, 24), 2.5, dot);
        // top right: a cross of lines with a dot in each quarter
        canvas.drawLine(const Offset(60, 24), const Offset(84, 24), line);
        canvas.drawLine(const Offset(72, 12), const Offset(72, 36), line);
        for (final o in const [Offset(65, 17), Offset(79, 17), Offset(65, 31), Offset(79, 31)]) {
          canvas.drawCircle(o, 1.6, dot);
        }
        // bottom left: a ladder (rungs between two rails)
        canvas.drawLine(const Offset(10, 58), const Offset(10, 86), line);
        canvas.drawLine(const Offset(38, 58), const Offset(38, 86), line);
        for (final ry in const [64.0, 72.0, 80.0]) {
          canvas.drawLine(Offset(10, ry), Offset(38, ry), line);
        }
        // bottom right: a running wave, twice, over a row of dots
        for (final wy in const [66.0, 76.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(56, wy)
              ..quadraticBezierTo(62, wy - 7, 68, wy)
              ..quadraticBezierTo(74, wy + 7, 80, wy)
              ..quadraticBezierTo(86, wy - 7, 92, wy),
            line,
          );
        }
        for (final dx in const [58.0, 66.0, 74.0, 82.0, 90.0]) {
          canvas.drawCircle(Offset(dx, 86), 1.4, dot);
        }
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(AdirePainter old) => old.color != color || old.tile != tile;
}
