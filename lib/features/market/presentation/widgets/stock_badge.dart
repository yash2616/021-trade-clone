import 'package:flutter/material.dart';

import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

/// A sector icon that identifies a stock at a glance.
class StockBadge extends StatelessWidget {
  const StockBadge(this.stock, {super.key, this.size = 40});
  final Stock stock;
  final double size;
  @override
  Widget build(BuildContext context) {
    final (icon, color) = const [
      (Icons.local_fire_department_rounded, Color(0xffac6c12)),
      (Icons.code_rounded, Color(0xff834acd)),
      (Icons.layers_rounded, Color(0xff236cbb)),
      (Icons.account_balance_rounded, Color(0xff30549b)),
      (Icons.account_balance_rounded, Color(0xffb55422)),
      (Icons.key_rounded, Color(0xff087aa9)),
      (Icons.eco_rounded, Color(0xff187053)),
      (Icons.apartment_rounded, Color(0xff275cb7)),
      (Icons.cell_tower_rounded, Color(0xffc12d44)),
      (Icons.account_balance_rounded, Color(0xff9a305c)),
    ][stock.index];
    final dark = context.colors.brightness == Brightness.dark;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: dark ? .24 : .095),
          borderRadius: BorderRadius.circular(size * .33),
        ),
        child: Icon(
          icon,
          size: size * .57,
          color: dark ? Color.lerp(color, Colors.white, .5) : color,
        ),
      ),
    );
  }
}
