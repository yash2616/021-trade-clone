import 'package:flutter/material.dart';

import '../features/market/domain/entity/stock.dart';

const mint = Color(0xff6bf1c1);
const ink = Color(0xff211e4a);
const digits = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
  fontWeight: FontWeight.w600,
);
const section = TextStyle(
  fontSize: 11,
  letterSpacing: 1.2,
  fontWeight: FontWeight.w700,
);
const title = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.w700,
  letterSpacing: -.3,
);

ThemeData tradeTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: ink, brightness: brightness)
      .copyWith(
        primary: dark ? const Color(0xffbeb4ff) : const Color(0xff5343d9),
        onPrimary: dark ? ink : Colors.white,
        surface: dark ? const Color(0xff10111b) : Colors.white,
        onSurface: dark ? const Color(0xfff5f5ff) : const Color(0xff171828),
        onSurfaceVariant: dark
            ? const Color(0xffb1b4cc)
            : const Color(0xff656a81),
        outlineVariant: dark
            ? const Color(0xff292b3b)
            : const Color(0xffe9eaf2),
      );
  return ThemeData(
    fontFamily: 'Inter',
    colorScheme: scheme,
    chipTheme: ChipThemeData(
      side: BorderSide.none,
      shape: const StadiumBorder(),
      selectedColor: scheme.primary,
      backgroundColor: scheme.surfaceContainerLow,
      labelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(backgroundColor: scheme.surface),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: scheme.surface),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),

    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarThemeData(
      centerTitle: false,
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 26,
        letterSpacing: -1.0,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 66,
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary.withValues(alpha: .1),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
          size: 23,
        ),
      ),
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

extension Palette on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  Color get quiet => colors.brightness == Brightness.dark
      ? const Color(0xff1b1d2c)
      : const Color(0xfff5f6fb);
  Color move(int delta) => delta == 0
      ? colors.onSurfaceVariant
      : delta > 0
      ? (colors.brightness == Brightness.dark ? mint : const Color(0xff007353))
      : (colors.brightness == Brightness.dark
            ? const Color(0xffff998d)
            : const Color(0xffc2384c));
}

class BadgeMark extends StatelessWidget {
  const BadgeMark(this.stock, {super.key, this.size = 40});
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

class Panel extends StatelessWidget {
  const Panel(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xff1b193c), Color(0xff30295f), Color(0xff413382)],
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    padding: const EdgeInsets.all(18),
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: Colors.white),
      child: child,
    ),
  );
}

class Detail extends StatelessWidget {
  const Detail(this.label, this.value, {this.color, super.key});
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

class Empty extends StatelessWidget {
  const Empty(this.icon, this.heading, this.message, {this.action, super.key});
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

Future<bool> confirm(
  BuildContext context,
  String heading,
  String body,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(heading),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
