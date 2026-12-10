import 'package:flutter/material.dart';

abstract final class Brand {
  static const emerald = Color(0xFF10B86D);
  static const deep = Color(0xFF087254);
  static const ink = Color(0xFF0F181D);
  static const mint = Color(0xFF6FEAB1);
  static const pale = Color(0xFFE8F9F0);
  static const background = Color(0xFFF7F9FA);
  static const border = Color(0xFFE1E7EA);
  static const error = Color(0xFFB42318);
  static const warning = Color(0xFF8A5300);

  static ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final foreground = dark ? const Color(0xFFF0F4F6) : ink;
    final muted = dark ? const Color(0xFFAFBBC1) : const Color(0xFF46535B);
    final surface = dark ? const Color(0xFF19222B) : Colors.white;
    final primary = dark ? mint : deep;
    final scheme = ColorScheme.fromSeed(seedColor: deep, brightness: brightness)
        .copyWith(
          primary: primary,
          onPrimary: dark ? ink : Colors.white,
          surface: surface,
          onSurface: foreground,
          onSurfaceVariant: muted,
          outline: dark ? const Color(0xFF46535B) : const Color(0xFF94A1A8),
          outlineVariant: dark ? const Color(0xFF2A353D) : border,
          error: dark ? const Color(0xFFFFB4AB) : error,
        );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: dark ? ink : background,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
    final texts = base.textTheme
        .apply(bodyColor: foreground, displayColor: foreground)
        .copyWith(
          headlineLarge: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 40,
            height: 1.2,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: foreground,
          ),
          headlineMedium: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 32,
            height: 1.25,
            fontWeight: FontWeight.w700,
            letterSpacing: -.64,
            color: foreground,
          ),
          headlineSmall: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 24,
            height: 1.33,
            fontWeight: FontWeight.w700,
            letterSpacing: -.48,
            color: foreground,
          ),
          titleLarge: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 20,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
          titleMedium: TextStyle(
            fontSize: 16,
            height: 1.5,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
          bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: foreground),
          bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: muted),
          bodySmall: TextStyle(fontSize: 14, height: 1.43, color: muted),
          labelLarge: TextStyle(
            fontSize: 14,
            height: 1.43,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
          labelMedium: TextStyle(
            fontSize: 14,
            height: 1.43,
            fontWeight: FontWeight.w500,
            color: muted,
          ),
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return base.copyWith(
      textTheme: texts,
      iconTheme: IconThemeData(size: 24, color: foreground),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? ink : background,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: texts.titleMedium,
        toolbarHeight: 64,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: shape,
          textStyle: texts.labelLarge,
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: shape,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: texts.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: texts.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.all(16),
        hintStyle: texts.bodyMedium,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorMaxLines: 3,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFFF0F4F6) : ink,
        contentTextStyle: TextStyle(
          color: dark ? ink : Colors.white,
          fontFamily: 'Inter',
          fontSize: 14,
        ),
      ),
    );
  }
}

extension DesignContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => theme.colorScheme;
  TextTheme get text => theme.textTheme;
  bool get dark => theme.brightness == Brightness.dark;
  Color get tint => dark ? const Color(0xFF12392F) : Brand.pale;
  void go(String route, [Object? arguments]) =>
      Navigator.of(this).pushNamed(route, arguments: arguments);
  void message(String text) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
