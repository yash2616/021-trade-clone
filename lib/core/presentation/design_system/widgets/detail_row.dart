import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';

/// A label on the left and a figure on the right.
class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {this.color, super.key});
  final String label, value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: FittedBox(
            alignment: Alignment.centerRight,
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: digits.copyWith(color: color, fontSize: 16),
            ),
          ),
        ),
      ],
    ),
  );
}
