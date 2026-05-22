import 'package:flutter/material.dart';
import '../responsive_helper.dart';

class SheetTabs extends StatelessWidget {
  final List<String> sheets;
  final int activeSheet;
  final Function(int) onSheetSelected;
  final VoidCallback onAddSheet;

  const SheetTabs({
    super.key,
    required this.sheets,
    required this.activeSheet,
    required this.onSheetSelected,
    required this.onAddSheet,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1F1B2A) : Colors.white;
    final inactive = isDark ? const Color(0xFF1F1B2A) : const Color(0xfff1f3f4);
    final activeBg = isDark ? const Color(0xFF2A1F41) : Colors.white;
    final textActive = isDark ? const Color(0xFFF4EEFF) : Colors.black87;
    final textInactive = isDark ? const Color(0xFFC1B2DE) : Colors.black87;

    final isCompact = ResponsiveHelper.isCompactLayout(context);
    final tabHeight = ResponsiveHelper.getSheetsTabHeight(context);
    final tabPadding = isCompact ? 12.0 : 18.0;
    final borderWidth = isCompact ? 2.0 : 3.0;
    final fontSize = isCompact ? 12.0 : 13.0;

    return Container(
      height: tabHeight,
      color: bg,
      child: Row(
        children: [

          SizedBox(width: isCompact ? 4 : 8),

          /// SCROLLABLE SHEET TABS
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: sheets.length,
              itemBuilder: (context, index) {
                final isActive = index == activeSheet;

                return GestureDetector(
                  onTap: () => onSheetSelected(index),

                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: isCompact ? 2 : 4, vertical: isCompact ? 4 : 6),
                    padding: EdgeInsets.symmetric(horizontal: tabPadding),
                    alignment: Alignment.center,

                    decoration: BoxDecoration(
                      color: isActive ? activeBg : inactive,
                      borderRadius: BorderRadius.circular(6),
                      border: Border(
                        bottom: BorderSide(
                          color: isActive ? Theme.of(context).colorScheme.primary : Colors.transparent,
                          width: borderWidth,
                        ),
                      ),
                    ),

                    child: Text(
                      sheets[index],
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight:
                            isActive ? FontWeight.w600 : FontWeight.normal,
                        color: isActive ? textActive : textInactive,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          /// ADD NEW SHEET TAB ICON
          GestureDetector(
            onTap: onAddSheet,
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: isCompact ? 2 : 4, vertical: isCompact ? 4 : 6),
              padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: inactive,
                borderRadius: BorderRadius.circular(6),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.transparent,
                    width: borderWidth,
                  ),
                ),
              ),
              child: Icon(
                Icons.add,
                size: isCompact ? 18 : 20,
                color: isDark ? const Color(0xFFD8C2FF) : const Color(0xff5f6368),
              ),
            ),
          ),

          SizedBox(width: isCompact ? 3 : 6),
        ],
      ),
    );
  }
}