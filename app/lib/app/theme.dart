import 'package:flutter/material.dart';

/// One accent and its steps. White labels sit only on [face], which is deep
/// enough to keep them readable.
@immutable
class KiyoTone {
  const KiyoTone({
    required this.color,
    required this.face,
    required this.edge,
    required this.ink,
    required this.tint,
    required this.pale,
  });

  /// The accent itself: fills, rings, sparkles.
  final Color color;

  /// A raised face that carries a white label.
  final Color face;

  /// The ledge under [face].
  final Color edge;

  /// Text on [tint] or on the page.
  final Color ink;

  /// A light wash behind answers and panels.
  final Color tint;

  /// A soft step for drawings: trail stones, the flame's core, confetti.
  final Color pale;

  static KiyoTone lerp(KiyoTone a, KiyoTone b, double t) => KiyoTone(
    color: Color.lerp(a.color, b.color, t)!,
    face: Color.lerp(a.face, b.face, t)!,
    edge: Color.lerp(a.edge, b.edge, t)!,
    ink: Color.lerp(a.ink, b.ink, t)!,
    tint: Color.lerp(a.tint, b.tint, t)!,
    pale: Color.lerp(a.pale, b.pale, t)!,
  );
}

/// Kiyo's look, "Bright and bouncy": cream and white surfaces, teal for
/// progress and actions, coral for the current lesson, mango for rewards.
@immutable
class KiyoColors extends ThemeExtension<KiyoColors> {
  const KiyoColors({
    required this.teal,
    required this.coral,
    required this.mango,
    required this.page,
    required this.surface,
    required this.sunken,
    required this.ledge,
    required this.line,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.shadow,
  });

  static const light = KiyoColors(
    teal: KiyoTone(
      color: Color(0xFF14A89A),
      face: Color(0xFF0E9A8C),
      edge: Color(0xFF0B7A70),
      ink: Color(0xFF0A6158),
      tint: Color(0xFFE3F6F3),
      pale: Color(0xFFC4ECE5),
    ),
    coral: KiyoTone(
      color: Color(0xFFFF6B57),
      face: Color(0xFFEE5944),
      edge: Color(0xFFC9442F),
      ink: Color(0xFFB23A28),
      tint: Color(0xFFFFE8E3),
      pale: Color(0xFFFF9A8A),
    ),
    mango: KiyoTone(
      color: Color(0xFFFFB020),
      face: Color(0xFFFFB020),
      edge: Color(0xFFE29400),
      ink: Color(0xFF8A5A00),
      tint: Color(0xFFFFF1D6),
      pale: Color(0xFFFFE08A),
    ),
    page: Color(0xFFFFF8EE),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFF3EADB),
    ledge: Color(0xFFE3D6C0),
    line: Color(0xFFEFE5D4),
    ink: Color(0xFF1B2E35),
    inkSoft: Color(0xFF52646B),
    muted: Color(0xFFA99B84),
    shadow: Color(0x245A3A1A),
  );

  // Night: the ink becomes the page, faces keep their colours, ledges go deep.
  static const dark = KiyoColors(
    teal: KiyoTone(
      color: Color(0xFF2BBFAF),
      face: Color(0xFF0E9A8C),
      edge: Color(0xFF075F57),
      ink: Color(0xFF8FE6DA),
      tint: Color(0xFF163F3D),
      pale: Color(0xFF2E7D76),
    ),
    coral: KiyoTone(
      color: Color(0xFFFF7A66),
      face: Color(0xFFEE5944),
      edge: Color(0xFFA93725),
      ink: Color(0xFFFFB4A7),
      tint: Color(0xFF45282A),
      pale: Color(0xFFFF9A8A),
    ),
    mango: KiyoTone(
      color: Color(0xFFFFB020),
      face: Color(0xFFFFB020),
      edge: Color(0xFFB57900),
      ink: Color(0xFFFFD27A),
      tint: Color(0xFF3B3018),
      pale: Color(0xFFFFE08A),
    ),
    page: Color(0xFF12222A),
    surface: Color(0xFF1C3038),
    sunken: Color(0xFF243A43),
    ledge: Color(0xFF0B171C),
    line: Color(0xFF2A414A),
    ink: Color(0xFFFFF8EE),
    inkSoft: Color(0xFFA7B7BC),
    muted: Color(0xFF6E8288),
    shadow: Color(0x59000000),
  );

  static KiyoColors of(BuildContext context) => Theme.of(context).extension<KiyoColors>() ?? light;

  /// Progress and actions.
  final KiyoTone teal;

  /// The current lesson, and wrong answers.
  final KiyoTone coral;

  /// Rewards: streak, goal, sparkles.
  final KiyoTone mango;

  /// The screen behind everything.
  final Color page;

  /// Cards, answers and plain buttons.
  final Color surface;

  /// Tracks and locked things.
  final Color sunken;

  /// The ledge under [surface] and [sunken] faces.
  final Color ledge;

  /// Hairlines and borders.
  final Color line;
  final Color ink;
  final Color inkSoft;

  /// Glyphs on [sunken] faces, such as the lock.
  final Color muted;

  /// The soft warm shadow under raised things.
  final Color shadow;

  @override
  KiyoColors copyWith({
    KiyoTone? teal,
    KiyoTone? coral,
    KiyoTone? mango,
    Color? page,
    Color? surface,
    Color? sunken,
    Color? ledge,
    Color? line,
    Color? ink,
    Color? inkSoft,
    Color? muted,
    Color? shadow,
  }) => KiyoColors(
    teal: teal ?? this.teal,
    coral: coral ?? this.coral,
    mango: mango ?? this.mango,
    page: page ?? this.page,
    surface: surface ?? this.surface,
    sunken: sunken ?? this.sunken,
    ledge: ledge ?? this.ledge,
    line: line ?? this.line,
    ink: ink ?? this.ink,
    inkSoft: inkSoft ?? this.inkSoft,
    muted: muted ?? this.muted,
    shadow: shadow ?? this.shadow,
  );

  @override
  KiyoColors lerp(KiyoColors? other, double t) {
    if (other == null) return this;
    return KiyoColors(
      teal: KiyoTone.lerp(teal, other.teal, t),
      coral: KiyoTone.lerp(coral, other.coral, t),
      mango: KiyoTone.lerp(mango, other.mango, t),
      page: Color.lerp(page, other.page, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      sunken: Color.lerp(sunken, other.sunken, t)!,
      ledge: Color.lerp(ledge, other.ledge, t)!,
      line: Color.lerp(line, other.line, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

/// Rounding and spacing steps.
abstract final class KiyoShape {
  /// Cards, answers, buttons.
  static const radius = 20.0;

  /// Banners and sheets.
  static const radiusLarge = 24.0;

  /// Small buttons, chips and pills.
  static const radiusSmall = 18.0;

  /// The screen's side margin.
  static const gutter = 20.0;
}

abstract final class KiyoTheme {
  static const _latin = 'Nunito';

  // Text in Tamil or Sinhala uses the bundled fonts, so every phone shapes it the same.
  static const _scripts = ['NotoSansTamil', 'NotoSansSinhala'];

  // Built once: a new ThemeData never equals the last (its state resolvers
  // are closures), so the app would cross-fade themes on every rebuild.
  static final ThemeData _light = _build(Brightness.light, KiyoColors.light);
  static final ThemeData _dark = _build(Brightness.dark, KiyoColors.dark);

  static ThemeData light() => _light;

  static ThemeData dark() => _dark;

  /// Nunito, heavy and rounded, with line heights roomy enough for Tamil's
  /// tall letters. Every size is set, so the Tamil locale's type geometry
  /// changes nothing.
  static TextTheme textTheme(KiyoColors c) {
    TextStyle style(double size, FontWeight weight, double height, {Color? color, double spacing = 0}) => TextStyle(
      fontFamily: _latin,
      fontFamilyFallback: _scripts,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color ?? c.ink,
    );
    return TextTheme(
      displayLarge: style(52, FontWeight.w900, 1.12, spacing: -0.5),
      displayMedium: style(42, FontWeight.w900, 1.15, spacing: -0.3),
      displaySmall: style(34, FontWeight.w900, 1.2),
      headlineLarge: style(30, FontWeight.w900, 1.25),
      headlineMedium: style(27, FontWeight.w900, 1.28),
      headlineSmall: style(24, FontWeight.w900, 1.3),
      titleLarge: style(21, FontWeight.w900, 1.32),
      titleMedium: style(17, FontWeight.w800, 1.38),
      titleSmall: style(15, FontWeight.w800, 1.38),
      bodyLarge: style(17, FontWeight.w600, 1.45),
      bodyMedium: style(15, FontWeight.w600, 1.45),
      bodySmall: style(13, FontWeight.w600, 1.4, color: c.inkSoft),
      labelLarge: style(16, FontWeight.w800, 1.3),
      labelMedium: style(13, FontWeight.w800, 1.3),
      labelSmall: style(12, FontWeight.w800, 1.3, spacing: 0.2),
    );
  }

  static ThemeData _build(Brightness brightness, KiyoColors c) {
    final light = brightness == Brightness.light;
    // Rings on checkboxes and radios need more contrast than the ledge gives.
    final outline = light ? const Color(0xFF8F806A) : const Color(0xFF7F9399);
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.teal.face,
      onPrimary: Colors.white,
      primaryContainer: c.teal.tint,
      onPrimaryContainer: c.teal.ink,
      secondary: c.coral.face,
      onSecondary: Colors.white,
      secondaryContainer: c.coral.tint,
      onSecondaryContainer: c.coral.ink,
      tertiary: c.mango.color,
      onTertiary: const Color(0xFF1B2E35),
      tertiaryContainer: c.mango.tint,
      onTertiaryContainer: c.mango.ink,
      error: c.coral.edge,
      onError: Colors.white,
      errorContainer: c.coral.tint,
      onErrorContainer: c.coral.ink,
      surface: c.page,
      onSurface: c.ink,
      onSurfaceVariant: c.inkSoft,
      surfaceDim: light ? const Color(0xFFEFE6D7) : const Color(0xFF0D1A20),
      surfaceBright: light ? Colors.white : const Color(0xFF2A4049),
      surfaceContainerLowest: light ? Colors.white : const Color(0xFF0D1A20),
      surfaceContainerLow: light ? const Color(0xFFFFFCF7) : const Color(0xFF172930),
      surfaceContainer: light ? const Color(0xFFFBF3E7) : c.surface,
      surfaceContainerHigh: light ? const Color(0xFFF7EEE1) : const Color(0xFF203540),
      surfaceContainerHighest: c.sunken,
      outline: outline,
      outlineVariant: c.line,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: light ? c.ink : const Color(0xFFFFF8EE),
      onInverseSurface: light ? c.page : const Color(0xFF1B2E35),
      inversePrimary: light ? const Color(0xFF8FE6DA) : c.teal.face,
      // Surfaces keep their own colours instead of a tint by elevation.
      surfaceTint: Colors.transparent,
    );
    final text = textTheme(c);
    final label = text.labelLarge!;
    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(KiyoShape.radiusSmall));
    // Large bold labels, so white on the deeper teal keeps its contrast.
    final buttonLabel = label.copyWith(fontSize: 19, height: 1.25);

    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: _latin,
      fontFamilyFallback: _scripts,
      textTheme: text,
      primaryTextTheme: text.apply(bodyColor: Colors.white, displayColor: Colors.white),
      scaffoldBackgroundColor: c.page,
      canvasColor: c.page,
      dividerColor: c.line,
      extensions: [c],
      iconTheme: IconThemeData(color: c.ink),
      appBarTheme: AppBarThemeData(
        backgroundColor: c.page,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(color: c.inkSoft),
        actionsIconTheme: IconThemeData(color: c.inkSoft),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KiyoShape.radius),
          side: BorderSide(color: c.line, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.teal.face,
          foregroundColor: Colors.white,
          disabledBackgroundColor: c.sunken,
          disabledForegroundColor: c.muted,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          textStyle: buttonLabel,
          shape: rounded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.teal.ink,
          disabledForegroundColor: c.muted,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          side: BorderSide(color: c.ledge, width: 2),
          textStyle: label,
          shape: rounded,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.teal.ink,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          textStyle: label,
          shape: rounded,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.teal.ink,
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          side: BorderSide(color: c.line, width: 2),
          textStyle: label,
          shape: rounded,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: c.inkSoft)),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? c.teal.tint : c.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? c.teal.ink : c.ink,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: c.ledge, width: 2)),
          textStyle: WidgetStatePropertyAll(label),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
          shape: WidgetStatePropertyAll(rounded),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : c.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? c.teal.face : c.sunken,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.transparent : c.ledge,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? c.teal.face : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: BorderSide(color: outline, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? c.teal.face : outline,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.inkSoft,
        textColor: c.ink,
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodyMedium?.copyWith(color: c.inkSoft),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(KiyoShape.radiusSmall)),
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1.5, space: 24),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.teal.color,
        linearTrackColor: c.sunken,
        circularTrackColor: c.sunken,
        linearMinHeight: 8,
        borderRadius: BorderRadius.circular(4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(KiyoShape.radiusLarge)),
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        dragHandleColor: c.ledge,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(KiyoShape.radiusLarge + 4)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface, fontWeight: FontWeight.w700),
        actionTextColor: scheme.inversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(KiyoShape.radiusSmall)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: scheme.inverseSurface, borderRadius: BorderRadius.circular(10)),
        textStyle: text.labelMedium?.copyWith(color: scheme.onInverseSurface),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KiyoShape.radiusSmall),
          borderSide: BorderSide(color: c.ledge, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KiyoShape.radiusSmall),
          borderSide: BorderSide(color: c.ledge, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KiyoShape.radiusSmall),
          borderSide: BorderSide(color: c.teal.color, width: 2),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.teal.color,
        selectionColor: c.teal.pale,
        selectionHandleColor: c.teal.color,
      ),
    );
  }
}
