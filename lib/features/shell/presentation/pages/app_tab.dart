import 'package:flutter/material.dart';

enum AppTab {
  plans('Plans', Icons.event_note_outlined, Icons.event_note),
  sites('Sites', Icons.place_outlined, Icons.place),
  settings('Settings', Icons.settings_outlined, Icons.settings);

  const AppTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
