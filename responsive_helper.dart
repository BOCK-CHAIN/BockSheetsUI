import 'package:flutter/material.dart';

/// Responsive helper for adaptive sizing based on device dimensions
class ResponsiveHelper {
  /// Get toolbar height based on screen width
  static double getToolbarHeight(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return 36;
    return 40;
  }

  /// Get formula bar height based on screen width
  static double getFormulaBarHeight(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return 32;
    return 36;
  }

  /// Get sheets tab height based on screen width
  static double getSheetsTabHeight(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return 36;
    return 42;
  }

  /// Get menu bar height based on screen width
  static double getMenuBarHeight(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return 32;
    return 36;
  }

  /// Get search bar width - responsive
  static double getSearchBarWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return 140;
    if (width < 1200) return 180;
    return 220;
  }

  /// Get toolbar horizontal padding
  static EdgeInsets getToolbarMargin(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return const EdgeInsets.symmetric(horizontal: 8, vertical: 6);
    if (width < 1200) return const EdgeInsets.symmetric(horizontal: 12, vertical: 6);
    return const EdgeInsets.symmetric(horizontal: 16, vertical: 6);
  }

  /// Get grid horizontal padding
  static EdgeInsets getGridPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return const EdgeInsets.symmetric(horizontal: 2);
    if (width < 1200) return const EdgeInsets.symmetric(horizontal: 4);
    return const EdgeInsets.symmetric(horizontal: 6);
  }

  /// Get formula bar margins
  static EdgeInsets getFormulaBarMargin(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return const EdgeInsets.symmetric(horizontal: 4, vertical: 4);
    if (width < 1200) return const EdgeInsets.symmetric(horizontal: 6, vertical: 6);
    return const EdgeInsets.symmetric(horizontal: 8, vertical: 6);
  }

  /// Get dropdown container width - responsive
  static double getDropdownWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return 50;
    if (width < 1200) return 55;
    return 60;
  }

  /// Get font size dropdown width - responsive
  static double getFontSizeDropdownWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return 45;
    if (width < 1200) return 52;
    return 60;
  }

  /// Get icon button padding - responsive
  static EdgeInsets getIconButtonPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return const EdgeInsets.all(4);
    return const EdgeInsets.all(6);
  }

  /// Check if it's a compact layout (mobile)
  static bool isCompactLayout(BuildContext context) {
    return MediaQuery.of(context).size.width < 600;
  }

  /// Check if it's a tablet layout
  static bool isTabletLayout(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= 600 && width < 1200;
  }

  /// Check if it's a desktop layout
  static bool isDesktopLayout(BuildContext context) {
    return MediaQuery.of(context).size.width >= 1200;
  }

  /// Get divider spacing - responsive
  static double getDividerSpacing(BuildContext context) {
    if (isCompactLayout(context)) return 6;
    if (isTabletLayout(context)) return 8;
    return 10;
  }

  /// Get spacing between toolbar items - responsive
  static double getItemSpacing(BuildContext context) {
    if (isCompactLayout(context)) return 4;
    if (isTabletLayout(context)) return 6;
    return 10;
  }
}
