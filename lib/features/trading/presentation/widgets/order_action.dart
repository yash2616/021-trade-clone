import 'package:flutter/material.dart';

import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';

class OrderAction extends StatelessWidget {
  const OrderAction({
    required this.buy,
    required this.symbol,
    required this.busy,
    required this.onSubmit,
    super.key,
  });
  final bool buy, busy;
  final String symbol;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('submit'),
                  style: FilledButton.styleFrom(
                    backgroundColor: buy ? null : context.colors.error,
                    foregroundColor: buy ? null : context.colors.onError,
                  ),
                  onPressed: onSubmit,
                  child: busy
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.colors.onSurfaceVariant,
                          ),
                        )
                      : Text('${buy ? 'Buy' : 'Sell'} $symbol'),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
