import 'dart:math';

import 'package:flutter/material.dart';

/// Miniature line for a rolling window of samples. Values are never
/// interpolated beyond the measured extrema.
class TrendLine extends StatelessWidget {
  const TrendLine(
    this.values,
    this.color, {
    super.key,
    this.expanded = false,
    this.reference,
  });
  final List<int> values;
  final Color color;
  final bool expanded;
  final int? reference;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _Plot(values, color, expanded, reference),
      size: Size.infinite,
    ),
  );
}

class _Plot extends CustomPainter {
  _Plot(this.values, this.color, this.expanded, this.reference);
  final List<int> values;
  final Color color;
  final bool expanded;
  final int? reference;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;
    final low = values.reduce(min), high = values.reduce(max);
    final pad = expanded ? 7.0 : 2.0;
    final width = size.width - pad * 2;
    final minRange = max(2.0, high * .001);
    final range = max(minRange, (high - low).toDouble());
    double y(int v) =>
        size.height / 2 -
        ((v - (high + low) / 2) / range) * (size.height - pad * 2);
    final ref = reference;
    if (ref != null && y(ref) >= 0 && y(ref) <= size.height) {
      final dash = Paint()
        ..color = color.withValues(alpha: .35)
        ..strokeWidth = 1;
      for (double x = 0; x < size.width - 3; x += 6) {
        canvas.drawLine(Offset(x, y(ref)), Offset(x + 3, y(ref)), dash);
      }
    }
    final path = Path()..moveTo(pad, y(values.first));
    if (values.length == 1) {
      path.lineTo(width + pad, y(values.first));
    } else {
      for (var i = 1; i < values.length; i++) {
        path.lineTo(pad + width * i / (values.length - 1), y(values[i]));
      }
    }
    final fill = Path.from(path)
      ..lineTo(pad + width, size.height)
      ..lineTo(pad, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: expanded ? .24 : .14),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = color
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..strokeWidth = expanded ? 2.1 : 1.45,
    );
    if (expanded) {
      final end = Offset(pad + width, y(values.last));
      canvas.drawCircle(
        end,
        6.5,
        Paint()..color = color.withValues(alpha: .18),
      );
      canvas.drawCircle(end, 3.3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_Plot old) =>
      old.values != values ||
      old.color != color ||
      old.reference != reference ||
      old.expanded != expanded;
}
