import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';

class EmptyState extends StatelessWidget {
  const EmptyState(
    this.icon,
    this.heading,
    this.message, {
    this.action,
    super.key,
  });
  final IconData icon;
  final String heading, message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.primary.withValues(alpha: .09),
            ),
            child: Icon(icon, size: 38, color: context.colors.primary),
          ),
          const SizedBox(height: 16),
          Text(heading, style: title, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            message,
            style: TextStyle(color: context.colors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    ),
  );
}
