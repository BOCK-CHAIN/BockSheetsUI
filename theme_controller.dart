import 'package:flutter/material.dart';

class ThemeController extends ChangeNotifier {

  bool isDark = false;

  void toggleTheme() {
    isDark = !isDark;
    notifyListeners();
  }

  ThemeMode get themeMode {
    return isDark ? ThemeMode.dark : ThemeMode.light;
  }
}

class CircleRevealClipper extends CustomClipper<Path> {

  final double progress;
  final Size screenSize;

  CircleRevealClipper(this.progress, this.screenSize);

  @override
  Path getClip(Size size) {

    final radius = screenSize.longestSide * 1.5 * progress;

    return Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(
            screenSize.width - 40,
            40,
          ),
          radius: radius,
        ),
      );
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => true;
}