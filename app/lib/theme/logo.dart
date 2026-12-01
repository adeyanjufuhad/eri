// Eri logo, drawn from the same paths as web/components/logo.tsx (8-unit grid, rectangles and quarter-circles).
// The "e" is a block with a half-round top, a half-dome eye and a slot opening right; the slot runs on through
// the r and i as one cut: the scan line that checks receipts. Drawn natively, so no SVG package is needed.

import 'package:flutter/material.dart';
import 'package:eri/theme/eri_theme.dart';

/// e: 48×48 units. Even-odd, so the eye is a hole.
Path _e() => Path()
  ..fillType = PathFillType.evenOdd
  ..moveTo(0, 48)
  ..lineTo(0, 24)
  ..arcToPoint(const Offset(48, 24), radius: const Radius.circular(24))
  ..lineTo(48, 31)
  ..lineTo(22, 31)
  ..lineTo(22, 36)
  ..lineTo(48, 36)
  ..lineTo(48, 48)
  ..close()
  ..moveTo(14, 24)
  ..arcToPoint(const Offset(34, 24), radius: const Radius.circular(10))
  ..close();

/// r: 34×48, square stem + quarter-circle shoulder.
Path _r() => Path()
  ..moveTo(0, 0)
  ..lineTo(14, 0)
  ..arcToPoint(const Offset(34, 20), radius: const Radius.circular(20))
  ..lineTo(14, 20)
  ..lineTo(14, 31)
  ..lineTo(0, 31)
  ..close()
  ..addRect(const Rect.fromLTWH(0, 36, 14, 12));

/// i: 14×48, square dot + stem (cut by the same slot).
Path _i() => Path()
  ..addRect(const Rect.fromLTWH(0, 0, 14, 12))
  ..addRect(const Rect.fromLTWH(0, 18, 14, 13))
  ..addRect(const Rect.fromLTWH(0, 36, 14, 12));

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.color, {required this.word});
  final Color color;
  final bool word;

  @override
  void paint(Canvas canvas, Size size) {
    final w = word ? 112.0 : 48.0;
    canvas.scale(size.width / w, size.height / 48);
    final p = Paint()..color = color;
    canvas.drawPath(_e(), p);
    if (!word) return;
    canvas.drawPath(_r().shift(const Offset(56, 0)), p);
    canvas.drawPath(_i().shift(const Offset(98, 0)), p);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.color != color || old.word != word;
}

/// "eri" in the brand wordmark. [height] sets the size (the width follows, 112:48).
class EriWordmark extends StatelessWidget {
  const EriWordmark({super.key, this.height = 24, this.color = EriColors.foreground});
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Eri',
    image: true,
    child: CustomPaint(size: Size(height * 112 / 48, height), painter: _LogoPainter(color, word: true)),
  );
}

/// The "e" mark on its own.
class EriMark extends StatelessWidget {
  const EriMark({super.key, this.size = 24, this.color = EriColors.foreground});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Eri',
    image: true,
    child: CustomPaint(size: Size.square(size), painter: _LogoPainter(color, word: false)),
  );
}
