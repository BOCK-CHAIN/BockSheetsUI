import 'package:flutter/material.dart';
class MenuItemModel {
  final String title;
  final IconData? icon;
  final VoidCallback? action;

  MenuItemModel(
    this.title, {
    this.icon,
    this.action,
  });
}

class MenuSection {
  final String title;
  final List<MenuItemModel> items;

  MenuSection(this.title, this.items);
}