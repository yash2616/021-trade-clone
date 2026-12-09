import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';

/// A signed change, tinted green, red or grey by [delta]'s sign.
class ChangeTag extends StatelessWidget {
  const ChangeTag(this.text, this.delta, {super.key});
  final String text;
  final int delta;
  @override
  Widget build(BuildContext context) {
    final color = context.move(delta);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .095),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: digits.copyWith(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
