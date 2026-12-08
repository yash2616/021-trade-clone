import 'package:flutter/material.dart';

import '../features/market/domain/market.dart';

const mint = Color(0xff98f5c6);
const ink = Color(0xff073e37);
const digits = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
  fontWeight: FontWeight.w600,
);
const section = TextStyle(
  fontSize: 12,
  letterSpacing: 1.15,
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
        primary: dark ? mint : const Color(0xff006354),
        onPrimary: dark ? ink : Colors.white,
        surface: dark ? const Color(0xff111b1b) : Colors.white,
        onSurface: dark ? const Color(0xffedf6f3) : const Color(0xff142827),
        onSurfaceVariant: dark
            ? const Color(0xffb1c3c1)
            : const Color(0xff566b69),
        outlineVariant: dark
            ? const Color(0xff2a3937)
            : const Color(0xffe3ebe9),
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarThemeData(
      centerTitle: false,
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 24,
        letterSpacing: -.7,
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
      height: 70,
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary.withValues(alpha: .14),
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

extension Palette on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  Color move(int delta) => delta == 0
      ? colors.onSurfaceVariant
      : delta > 0
      ? (colors.brightness == Brightness.dark ? mint : const Color(0xff00744c))
      : (colors.brightness == Brightness.dark
            ? const Color(0xffff998d)
            : const Color(0xffbc343c));
}

class BadgeMark extends StatelessWidget {
  const BadgeMark(this.stock, {super.key});
  final Stock stock;
  @override
  Widget build(BuildContext context) {
    final color = const [
      Color(0xff2756bb),
      Color(0xff7a3bc4),
      Color(0xff007783),
      Color(0xffa73738),
      Color(0xffa35412),
    ][stock.index % 5];
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: .12), Colors.white),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        stock.symbol.substring(0, 2),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: color,
          fontSize: 14,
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
      color: ink,
      borderRadius: BorderRadius.circular(20),
    ),
    padding: const EdgeInsets.all(20),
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
        Flexible(
          child: FittedBox(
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
          Icon(icon, size: 44, color: context.colors.primary),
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
