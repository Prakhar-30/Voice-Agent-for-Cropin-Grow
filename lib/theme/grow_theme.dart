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
            fontSize: 22,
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
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: const TextStyle(color: GrowColors.textHint, fontSize: 15),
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
      textTheme: base.textTheme.apply(
        bodyColor: GrowColors.textPrimary,
        displayColor: GrowColors.textPrimary,
      ),
    );
  }
}
