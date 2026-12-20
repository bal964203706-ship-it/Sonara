
import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData build(Brightness brightness, Color seed) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorSchemeSeed: seed,
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
      ),
      sliderTheme: base.sliderTheme.copyWith(trackHeight: 4),
    );
  }
}
