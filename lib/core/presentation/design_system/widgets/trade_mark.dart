import 'package:flutter/material.dart';

/// Shared geometry for the launcher, page headers and order receipts.
class TradeMark extends StatelessWidget {
  const TradeMark({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: const MarkPainter()),
  );
}

class MarkPainter extends CustomPainter {
  const MarkPainter({this.square = false});
  final bool square;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 100, 100),
        Radius.circular(square ? 0 : 28),
      ),
      Paint()..color = const Color(0xff242054),
    );
    canvas.translate(12, 0);
    canvas.skew(-.24, 0);
    for (var i = 0; i < 3; i++) {
      final h = 25.0 + i * 16;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(23 + i * 20, 76 - h, 14, h),
          const Radius.circular(4),
        ),
        Paint()
          ..color = const [
            Color(0xff8e82ff),
            Color(0xffd4cdff),
            Color(0xff68ebbe),
          ][i],
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MarkPainter oldDelegate) => oldDelegate.square != square;
}
