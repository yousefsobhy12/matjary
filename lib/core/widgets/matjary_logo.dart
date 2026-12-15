import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The Matjary brand mark: a bold rounded white "M" (drawn in the
/// spirit of the Fredoka letterform Yousef picked) under an amber
/// shopping-bag handle, on the brand indigo tile.
///
/// It is painted, not an image asset, so it stays crisp at every
/// size and needs no binary file in the repo. The launcher icon
/// and the OTP email header use the same artwork.
class MatjaryLogo extends StatelessWidget {
  const new({super.key, this.size = 40});

  final double size;

  static const indigo = Color(0xFF5B4BD6);
  static const amber = Color(0xFFF2A93B);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Matjary',
      child: CustomPaint(
        size: Size.square(size),
        painter: const _MatjaryLogoPainter(),
      ),
    );
  }
}

class _MatjaryLogoPainter extends CustomPainter {
  const new();

  @override
  void paint(Canvas canvas, Size size) {
    // Everything is placed on the 460-unit grid the mark was
    // designed on, then scaled to the requested size.
    final tile = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 460, 460),
      const Radius.circular(460 * 0.21),
    );
    // The rounded M: one thick polyline with round caps and joins.
    final m = Path()
      ..moveTo(165, 385)
      ..lineTo(165, 225)
      ..lineTo(230, 320)
      ..lineTo(295, 225)
      ..lineTo(295, 385);
    canvas
      ..scale(size.width / 460)
      ..drawRRect(tile, Paint()..color = MatjaryLogo.indigo)
      // The shopping-bag handle.
      ..drawArc(
        const Rect.fromLTWH(150, 78, 160, 180),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = MatjaryLogo.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 30,
      )
      ..drawPath(
        m,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 52
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_MatjaryLogoPainter oldDelegate) => false;
}
