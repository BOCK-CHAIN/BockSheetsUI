import 'package:flutter/material.dart';
import '../responsive_helper.dart';

class SpreadsheetToolbar extends StatelessWidget {
  final String fontFamily;
  final double fontSize;

  final bool bold;
  final bool italic;
  final bool underline;
  final double zoomLevel;

  final Function(double) onZoomChange;
  final Function(String) onFontChange;
  final Function(double) onSizeChange;

  final VoidCallback onBold;
  final VoidCallback onItalic;
  final VoidCallback onUnderline;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onSearch;
  final VoidCallback onPrint;
  final VoidCallback onToggleBorders;
  final VoidCallback onTextColor;
  final VoidCallback onFillColor;
  final VoidCallback onFormatPainter;
  final VoidCallback onAlignLeft;
  final VoidCallback onAlignCenter;
  final VoidCallback onAlignRight;

  final bool paintActive;
  final bool bordersActive;
  final TextAlign currentAlignment;
  final Color currentTextColor;
  final Color currentFillColor;

  const SpreadsheetToolbar({
    super.key,
    required this.fontFamily,
    required this.fontSize,
    required this.bold,
    required this.italic,
    required this.underline,
    required this.onFontChange,
    required this.onSizeChange,
    required this.onBold,
    required this.onItalic,
    required this.onUnderline,
    required this.onUndo,
    required this.onRedo,
    required this.onSearch,
    required this.onPrint,
    required this.onToggleBorders,
    required this.onTextColor,
    required this.onFillColor,
    required this.onFormatPainter,
    required this.onAlignLeft,
    required this.onAlignCenter,
    required this.onAlignRight,
    required this.paintActive,
    required this.bordersActive,
    required this.currentAlignment,
    required this.currentTextColor,
    required this.currentFillColor,
    required this.zoomLevel,
    required this.onZoomChange,
  });

  Widget divider(BuildContext context, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: VerticalDivider(
        width: 1,
        thickness: 1,
        color: color,
      ),
    );
  }

  Widget iconButton(
  BuildContext context,
  IconData icon, {
  String tooltip = "",
  VoidCallback? onTap,
  bool active = false,
  Color? iconColor,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Tooltip(
    message: tooltip,
    textStyle: const TextStyle(
      fontSize: 12,
      color: Colors.white,
    ),
    decoration: BoxDecoration(
      color: Colors.black87,
      borderRadius: BorderRadius.circular(4),
    ),
    waitDuration: const Duration(milliseconds: 400),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      hoverColor: isDark ? const Color(0xFF312544) : const Color(0xffe1e5ea),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: active
              ? (isDark ? const Color(0xFF3C2D56) : const Color(0xffd3e3fd))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(
          icon,
          size: 18,
          color: iconColor ??
              (active
                  ? (isDark ? const Color(0xFFF4EEFF) : const Color(0xff041e49))
                  : (isDark ? const Color(0xFFC7B8E6) : const Color(0xff444746))),
        ),
      ),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chrome = isDark ? const Color(0xFF1E1730) : const Color(0xffedf2fa);
    final field = isDark ? const Color(0xFF281D3D) : Colors.white;
    final border = isDark ? const Color(0xFF3E315A) : const Color(0xffe0e0e0);
    final dropIcon = isDark ? const Color(0xFFD8C2FF) : const Color(0xff5f6368);
    final itemText = isDark ? const Color(0xFFF4EEFF) : const Color(0xff202124);
    final hint = isDark ? const Color(0xFFB9A7DD) : const Color(0xff5f6368);

    return Container(
      height: ResponsiveHelper.getToolbarHeight(context),
      margin: ResponsiveHelper.getToolbarMargin(context),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: chrome,
        borderRadius: BorderRadius.circular(24),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [

            /// UNDO REDO
            iconButton(context, Icons.undo, tooltip: "Undo", onTap: onUndo),
            iconButton(context, Icons.redo, tooltip: "Redo", onTap: onRedo),

            SizedBox(width: ResponsiveHelper.getItemSpacing(context)),

            /// SEARCH BAR
            InkWell(
              onTap: onSearch,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 32,
                width: ResponsiveHelper.getSearchBarWidth(context),
                decoration: BoxDecoration(
                  color: field,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 10),
                    Icon(Icons.search, size: 18, color: hint),
                    const SizedBox(width: 6),
                    Text(
                      "Search in sheet",
                      style: TextStyle(
                        color: hint,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            divider(context, border),

            /// PRINT
            iconButton(context, Icons.print, tooltip: "Print", onTap: onPrint),

            /// FORMAT PAINTER
            iconButton(
              context,
              Icons.format_paint,
              tooltip: "Format Painter",
              onTap: onFormatPainter,
              active: paintActive,
            ),

            divider(context, border),

            /// ZOOM
            Container(
  height: 32,
  padding: const EdgeInsets.symmetric(horizontal: 8),
  decoration: BoxDecoration(
    border: Border.all(color: border),
    borderRadius: BorderRadius.circular(4),
  ),
  child: DropdownButton<double>(
    value: zoomLevel,
    underline: const SizedBox(),
    icon: Icon(Icons.arrow_drop_down, color: dropIcon),
    items: const [
      DropdownMenuItem(value: 50, child: Text("50%")),
      DropdownMenuItem(value: 75, child: Text("75%")),
      DropdownMenuItem(value: 90, child: Text("90%")),
      DropdownMenuItem(value: 100, child: Text("100%")),
      DropdownMenuItem(value: 125, child: Text("125%")),
      DropdownMenuItem(value: 150, child: Text("150%")),
      DropdownMenuItem(value: 200, child: Text("200%")),
    ],
    onChanged: (value) {
      if (value != null) {
        onZoomChange(value);
      }
    },
  ),
),

            divider(context, border),

            /// FONT FAMILY
            Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButton<String>(
                value: fontFamily,
                underline: const SizedBox(),
                icon: Icon(Icons.arrow_drop_down, color: dropIcon),
                dropdownColor: chrome,
                style: TextStyle(color: itemText, fontSize: 13),
                items: const [
                  DropdownMenuItem(value: "Arial", child: Text("Arial")),
                  DropdownMenuItem(value: "Roboto", child: Text("Roboto")),
                  DropdownMenuItem(value: "Times New Roman", child: Text("Times")),
                  DropdownMenuItem(value: "Courier", child: Text("Courier")),
                ],
                onChanged: (v) {
                  if (v != null) onFontChange(v);
                },
              ),
            ),

            SizedBox(width: ResponsiveHelper.getItemSpacing(context)),

            /// FONT SIZE
            Container(
              width: ResponsiveHelper.getFontSizeDropdownWidth(context),
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButton<double>(
                value: fontSize,
                underline: const SizedBox(),
                icon: Icon(Icons.arrow_drop_down, color: dropIcon),
                dropdownColor: chrome,
                style: TextStyle(color: itemText, fontSize: 13),
                items: const [
                  DropdownMenuItem(value: 10, child: Text("10")),
                  DropdownMenuItem(value: 12, child: Text("12")),
                  DropdownMenuItem(value: 14, child: Text("14")),
                  DropdownMenuItem(value: 16, child: Text("16")),
                  DropdownMenuItem(value: 18, child: Text("18")),
                  DropdownMenuItem(value: 24, child: Text("24")),
                ],
                onChanged: (v) {
                  if (v != null) onSizeChange(v);
                },
              ),
            ),

            divider(context, border),

            /// BOLD ITALIC UNDERLINE
            iconButton(context, Icons.format_bold, tooltip: "Bold", onTap: onBold, active: bold),
            iconButton(context, Icons.format_italic, tooltip: "Italic" , onTap: onItalic, active: italic),
            iconButton(context, Icons.format_underline, tooltip: "Underline" , onTap: onUnderline, active: underline),

            divider(context, border),

            /// TEXT COLOR
            iconButton(
              context,
              Icons.format_color_text,
              tooltip: "Text Color",
              onTap: onTextColor,
              iconColor: currentTextColor,
            ),

            /// FILL COLOR
            iconButton(
              context,
              Icons.format_color_fill,
              tooltip: "Fill Color",
              onTap: onFillColor,
              iconColor: currentFillColor,
            ),

            divider(context, border),

            /// BORDERS
            iconButton(
              context,
              Icons.border_all,
              tooltip: "Borders",
              onTap: onToggleBorders,
              active: bordersActive,
            ),

            divider(context, border),

            /// ALIGNMENT
            iconButton(
              context,
              Icons.format_align_left,
              tooltip: "Align Left",
              onTap: onAlignLeft,
              active: currentAlignment == TextAlign.left,
            ),
            iconButton(
              context,
              Icons.format_align_center,
              tooltip: "Align Center",
              onTap: onAlignCenter,
              active: currentAlignment == TextAlign.center,
            ),
            iconButton(
              context,
              Icons.format_align_right,
              tooltip: "Align Right",
              onTap: onAlignRight,
              active: currentAlignment == TextAlign.right,
            ),
            divider(context, border),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}