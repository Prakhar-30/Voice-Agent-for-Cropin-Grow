import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'grow_colors.dart';

class GrowTheme {
  GrowTheme._();

  static const overlay = SystemUiOverlayStyle(
    statusBarColor: GrowColors.primaryDark,
    statusBarIconBrightness: Brightness.light,
  );

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: false,
      fontFamily: 'Roboto',
      primaryColor: GrowColors.primary,
      scaffoldBackgroundColor: GrowColors.background,
      colorScheme: const ColorScheme.light(
        primary: GrowColors.primary,
        secondary: GrowColors.green,
        surface: GrowColors.background,
        error: GrowColors.required,
      ),
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: GrowColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        centerTitle: true,
        systemOverlayStyle: overlay,
        titleTextStyle: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 16.5,
            fontWeight: FontWeight.w500,
            color: Colors.white),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.all(GrowColors.primary),
      ),
      checkboxTheme: CheckboxThemeData(
        side: const BorderSide(color: GrowColors.primary, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        fillColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? GrowColors.greenButton : null),
      ),
      dividerColor: GrowColors.divider,
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
        hintStyle: const TextStyle(color: GrowColors.textHint, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: GrowColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: GrowColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: GrowColors.primary, width: 1.4),
        ),
      ),
      // Grow's text runs smaller than Material defaults (inputs read ~13sp).
      textTheme: base.textTheme
          .copyWith(
            bodyLarge: const TextStyle(fontSize: 14),
            bodyMedium: const TextStyle(fontSize: 13),
            titleMedium: const TextStyle(fontSize: 14),
            labelLarge: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          )
          .apply(bodyColor: GrowColors.textPrimary, displayColor: GrowColors.textPrimary),
    );
  }
}
