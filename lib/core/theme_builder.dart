import 'package:flutter/material.dart';

import 'settings.dart';

/// Колір верху градієнтного фону (збігається з кольором AppBar).
Color gradientTop(ColorScheme cs) => Color.alphaBlend(cs.primary.withValues(alpha: 0.18), cs.surface);

ThemeData buildTheme(SettingsController s, Brightness brightness) {
  var scheme = ColorScheme.fromSeed(seedColor: Color(s.accent), brightness: brightness);
  if (brightness == Brightness.dark && s.amoled) {
    scheme = scheme.copyWith(surface: Colors.black);
  }

  final density = switch (s.density) {
    0 => -2.0,
    2 => 1.0,
    _ => 0.0,
  };

  final String? family = switch (s.fontFamily) {
    1 => 'serif',
    2 => 'monospace',
    _ => null,
  };

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: family,
    visualDensity: VisualDensity(horizontal: density, vertical: density),
    appBarTheme: AppBarTheme(
      backgroundColor: s.gradient ? gradientTop(scheme) : scheme.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
  );
}
