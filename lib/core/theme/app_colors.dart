import 'package:material_ui/material_ui.dart';

/// Palette reprise du client Tauri (styles/variables.scss).
class AppColors {
  const AppColors._();

  static const prussianBlue = Color(0xFF0D1B32);
  static const alabasterGrey = Color(0xFFDBE3E7);
  static const oceanMist = Color(0xFF55C2AE);
  static const goldenSand = Color(0xFFDBC858);
  static const brownRed = Color(0xFF9B3431);
  static const jungleTeal = Color(0xFF228872);
  static const sandyBrown = Color(0xFFFCA657);
  static const balticBlue = Color(0xFF26619C);
  static const cinnamonWood = Color(0xFFBF734A);

  // Rôles « à la Bootstrap ».
  static const primary = balticBlue;
  static const secondary = cinnamonWood;
  static const success = jungleTeal;
  static const info = oceanMist;
  static const warning = goldenSand;
  static const danger = brownRed;
  static const light = alabasterGrey;
  static const dark = prussianBlue;
}
