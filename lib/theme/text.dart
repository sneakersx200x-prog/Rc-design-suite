import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../state/app_state.dart';

/// Text style factory. Uses Inter (English) / IBM Plex Sans Arabic (Arabic)
/// from google_fonts with the exact weight requested, so w500/w600/w700 are
/// real font files and not synthesised bold. Falls back to the theme font.
TextStyle ts(
  BuildContext context, {
  double size = 13,
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? height,
  double? spacing,
  bool tnum = false,
}) {
  final AppState app = context.app;
  final TextStyle base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
  final TextStyle style = base.copyWith(
    fontSize: size,
    color: color ?? context.tokens.text,
    height: height,
    letterSpacing: spacing,
    fontFeatures: tnum ? const <FontFeature>[FontFeature.tabularFigures()] : null,
  );
  if (app.webFonts) {
    try {
      return GoogleFonts.getFont(
        app.isAr ? 'IBM Plex Sans Arabic' : 'Inter',
        textStyle: style,
        fontWeight: weight,
      );
    } catch (_) {
      // Family unknown to this google_fonts version: use the theme font.
    }
  }
  return style.copyWith(fontWeight: weight);
}
