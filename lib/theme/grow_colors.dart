import 'package:flutter/material.dart';

/// Colour tokens sampled directly from the Cropin Grow app screenshots.
/// Every widget in this project must take its colours from here so the
/// voice agent stays visually identical to the host app.
class GrowColors {
  GrowColors._();

  // Brand
  static const primary = Color(0xFF254554); // app bar, primary buttons, radios
  static const primaryDark = Color(0xFF1C323D); // status bar
  static const green = Color(0xFF78BA32); // active bottom-nav, tab underline
  static const greenButton = Color(0xFF76BC21); // "Raise alert" CTA
  static const greenSearch = Color(0xFF578D1E); // search button on list pages
  static const greenInfo = Color(0xFF74B72E); // (i) info icons

  // Surfaces
  static const background = Color(0xFFFFFFFF);
  static const sectionGap = Color(0xFFF4F6F5); // grey band between sections
  static const inputFill = Color(0xFFEEEEEE); // search bars
  static const inputBorder = Color(0xFFC6CACD); // text fields / cards
  static const divider = Color(0xFFE0E0E0);
  static const disabled = Color(0xFFE0E0E0);
  static const disabledText = Color(0xFFFFFFFF);
  static const filterSide = Color(0xFF636E74); // filter category rail
  static const filterGroup = Color(0xFFEBEFF2); // filter group row
  static const avatarGrey = Color(0xFFE6E6E6); // alert-type letter avatar

  // Text
  static const textPrimary = Color(0xFF1E2A30);
  static const textSecondary = Color(0xFF505153);
  static const textHint = Color(0xFF8A8F92);
  static const sectionTitle = Color(0xFF254554);
  static const required = Color(0xFFE53935);

  // Status chips
  static const chipGreen = Color(0xFF117247);
  static const chipGreenBg = Color(0xFFE8F5EE);
  static const accentOrange = Color(0xFFD2522B); // "Enter Date Of Sowing" prompt

  // Farm Intelligence & Advisory cards
  static const weatherStart = Color(0xFF0A4295);
  static const weatherEnd = Color(0xFFB9DCF8);
  static const weatherLink = Color(0xFF2F6DB5);
  static const healthTint = Color(0xFF5556B0);
  static const healthIcon = Color(0xFF2D2E6F);
  static const healthBorder = Color(0xFFA9ABD1);
  static const yieldTint = Color(0xFF5785DD);
  static const yieldIcon = Color(0xFF0E3070);
  static const advisoryTint = Color(0xFF4EC6DF);
  static const advisoryIcon = Color(0xFF136273);

  // Empty-state illustration
  static const leafCircle = Color(0xFFE5F4D7);

  // Voice agent states (re-using brand colours only)
  static const voiceListening = green;
  static const voiceDoubtful = accentOrange;
  static const voiceFilled = chipGreen;
  static const agentBubble = sectionGap;
}
