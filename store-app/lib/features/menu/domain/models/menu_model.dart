import 'package:flutter/material.dart';

class MenuModel {
  String icon;
  String title;
  String route;
  bool isBlocked;
  bool isNotSubscribe;
  bool isLanguage;
  Color? iconColor;
  /// A material icon drawn instead of [icon], for entries with no image asset.
  IconData? iconData;
  /// Leaves the store for the provider home, where every store is listed.
  bool isBackToBusiness;
  /// Dimmed and not tappable, e.g. while the store is still under review.
  bool isDisabled;

  MenuModel({required this.icon, required this.title, required this.route, this.isBlocked = false, this.isNotSubscribe = false, this.iconColor, this.isLanguage = false, this.iconData, this.isBackToBusiness = false, this.isDisabled = false});
}