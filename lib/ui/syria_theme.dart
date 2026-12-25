import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'colors.dart';

ThemeData syriaTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: kCream,
    colorScheme: const ColorScheme.light(
      primary: kGreen,
      onPrimary: Colors.white,
      secondary: kGoldAccent,
      onSecondary: kInk,
      surface: kPaper,
      onSurface: kInk,
      error: kRed,
      onError: Colors.white,
    ),
    fontFamily: 'IBM Plex Sans Arabic',
    fontFamilyFallback: const ['Cairo', 'Noto Kufi Arabic', 'sans-serif'],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: kInk,
      displayColor: kInk,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kCream,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: kPaper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kPaper,
      hintStyle: const TextStyle(color: kInkSoft),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: kLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: kLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: kGreen, width: 1.5),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: kInk,
      contentTextStyle: TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: kPaper,
      selectedItemColor: kGreen,
      unselectedItemColor: kInkSoft,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
  );
}

/// النجمة الثمانية الأموية — مربعان متداخلان بزاوية 45°.
class SyriaStar extends StatelessWidget {
  const SyriaStar({super.key, this.size = 64, this.color = kGreen});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _StarPainter(color),
    );
  }
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, size.width * 0.055)
      ..strokeJoin = StrokeJoin.round;

    for (final angle in [0.0, math.pi / 4]) {
      final path = Path();
      final rr = r * 0.92;
      for (var i = 0; i < 4; i++) {
        final a = angle + i * math.pi / 2;
        final p = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }

    canvas.drawCircle(c, r * 0.12, Paint()..color = kGoldAccent);
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.color != color;
}

/// فاصل رفيع بلمسة معينية ذهبية.
class SyriaRule extends StatelessWidget {
  const SyriaRule({super.key});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(height: 1, color: kLine)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(width: 7, height: 7, color: kGoldAccent),
          ),
        ),
        const Expanded(child: Divider(height: 1, color: kLine)),
      ],
    );
  }
}
