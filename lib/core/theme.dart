import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class Brand {
  static const emerald = Color(0xFF10B86D);
  static const deep = Color(0xFF087254);
  static const deeper = Color(0xFF06573F);
  static const ink = Color(0xFF0F181D);
  static const mint = Color(0xFF6FEAB1);
  static const pale = Color(0xFFE8F9F0);
  static const background = Color(0xFFF7F9FA);
  static const canvas = Color(0xFFF3F6F5);
  static const fieldFill = Color(0xFFF1F4F3);
  static const border = Color(0xFFE1E7EA);
  static const error = Color(0xFFB42318);
  static const warning = Color(0xFF8A5300);
  static const cardShadow = [
    BoxShadow(color: Color(0x140F181D), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scaffold = dark ? ink : canvas;
    final foreground = dark ? const Color(0xFFF0F4F6) : ink;
    final muted = dark ? const Color(0xFFAFBBC1) : const Color(0xFF46535B);
    final surface = dark ? const Color(0xFF19222B) : Colors.white;
    final inputFill = dark ? const Color(0xFF1F2A33) : fieldFill;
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
      scaffoldBackgroundColor: scaffold,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
    final texts = base.textTheme
        .apply(bodyColor: foreground, displayColor: foreground)
        .copyWith(
          headlineLarge: TextStyle(
            fontFamily: 'Outfit',
            fontFamilyFallback: const ['Inter'],
            fontSize: 40,
            height: 1.2,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: foreground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          headlineMedium: TextStyle(
            fontFamily: 'Outfit',
            fontFamilyFallback: const ['Inter'],
            fontSize: 32,
            height: 1.25,
            fontWeight: FontWeight.w700,
            letterSpacing: -.64,
            color: foreground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          headlineSmall: TextStyle(
            fontFamily: 'Outfit',
            fontFamilyFallback: const ['Inter'],
            fontSize: 24,
            height: 1.33,
            fontWeight: FontWeight.w700,
            letterSpacing: -.48,
            color: foreground,
          ),
          titleLarge: TextStyle(
            fontFamily: 'Outfit',
            fontFamilyFallback: const ['Inter'],
            fontSize: 20,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
          titleMedium: TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            height: 1.5,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
          bodyLarge: TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            height: 1.5,
            color: foreground,
          ),
          bodyMedium: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            height: 1.5,
            color: muted,
          ),
          bodySmall: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            height: 1.43,
            color: muted,
          ),
          labelLarge: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            height: 1.43,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
          labelMedium: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            height: 1.43,
            fontWeight: FontWeight.w500,
            color: muted,
          ),
        );
    final buttonLabel = texts.titleMedium?.copyWith(
      fontFamily: 'Inter',
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );
    return base.copyWith(
      textTheme: texts,
      iconTheme: IconThemeData(size: 24, color: foreground),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 18,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
        toolbarHeight: 64,
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: scheme.outlineVariant,
        dragHandleSize: const Size(40, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 54),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: buttonLabel,
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 54),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: const StadiumBorder(),
          side: BorderSide(color: primary.withValues(alpha: 0.4)),
          textStyle: buttonLabel,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: texts.labelLarge,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: surface,
        selectedColor: dark ? const Color(0xFF12392F) : pale,
        labelStyle: texts.labelLarge?.copyWith(fontSize: 14),
        secondaryLabelStyle: texts.labelLarge?.copyWith(
          fontSize: 14,
          color: primary,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        showCheckmark: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : scheme.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : scheme.outlineVariant,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        hintStyle: texts.bodyMedium,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        errorMaxLines: 3,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFFF0F4F6) : ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
  List<BoxShadow> get cardShadow => dark ? const [] : Brand.cardShadow;
  void go(String route, [Object? arguments]) =>
      Navigator.of(this).pushNamed(route, arguments: arguments);
  void message(String text) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
