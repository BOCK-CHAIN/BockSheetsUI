import 'package:flutter/material.dart';
import 'responsive_helper.dart';
import 'menu_models.dart';

class SheetsMenuBar extends StatelessWidget {
  final List<MenuSection> menus;

  const SheetsMenuBar({super.key, required this.menus});

  @override
  Widget build(BuildContext context) {
    final menuHeight = ResponsiveHelper.getMenuBarHeight(context);
    final isCompact = ResponsiveHelper.isCompactLayout(context);
    
    return Container(
      height: menuHeight,
      color: Colors.transparent,
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 8 : 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: menus.map((menu) {
            return _MenuButton(menu: menu);
          }).toList(),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final MenuSection menu;

  const _MenuButton({required this.menu});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1F1B2A) : Colors.white;
    final fg = isDark ? const Color(0xFFF4EEFF) : const Color(0xff202124);
    final icon = isDark ? const Color(0xFFBDA8E5) : const Color(0xff5f6368);
    final isCompact = ResponsiveHelper.isCompactLayout(context);
    final menuItemHeight = isCompact ? 28.0 : 32.0;
    final fontSize = isCompact ? 12.0 : 13.0;
    final itemPadding = isCompact ? 12.0 : 16.0;

    return PopupMenuButton(
      tooltip: '',
      position: PopupMenuPosition.under,
      elevation: 3,
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          menu.title,
          style: TextStyle(fontSize: isCompact ? 12 : 14, fontWeight: FontWeight.w500, color: fg),
        ),
      ),
      itemBuilder: (context) {
        return menu.items.map((item) {
          return PopupMenuItem(
            onTap: item.action,
            height: menuItemHeight,
            padding: EdgeInsets.symmetric(horizontal: itemPadding),
            child: Row(
              children: [

                /// MENU ICON
                if (item.icon != null)
                  Icon(
                    item.icon,
                    size: isCompact ? 14 : 16,
                    color: icon,
                  ),

                if (item.icon != null)
                  SizedBox(width: isCompact ? 8 : 12),

                /// MENU TEXT
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(fontSize: fontSize, color: fg),
                  ),
                ),
              ],
            ),
          );
        }).toList();
      },
    );
  }
}