import 'package:flutter/material.dart';

import 'palette.dart';

/// Font family names bundled directly in `neolabs_flutter`.
const String kNeoFontSans = 'Geist';
const String kNeoFontMono = 'GeistMono';
const String kNeoFontPackage = 'neolabs_flutter';

TextStyle _geist({
  Color? color,
  double? fontSize,
  FontWeight? fontWeight,
  double? letterSpacing,
  double? height,
}) => TextStyle(
  fontFamily: kNeoFontSans,
  package: kNeoFontPackage,
  color: color,
  fontSize: fontSize,
  fontWeight: fontWeight,
  letterSpacing: letterSpacing,
  height: height,
);

/// Canonical NeoLabs spacing scale.
abstract final class NeoSpacing {
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
}

/// Canonical NeoLabs responsive breakpoints.
abstract final class NeoBreakpoints {
  static const double mobile = 640.0;
  static const double tablet = 980.0;
  static const double desktop = 1320.0;
}

/// Canonical NeoLabs border radius scale ("Control Surface" flat scale).
abstract final class NeoRadius {
  static const double tag = 8.0;
  static const double control = 10.0;
  static const double input = 10.0;
  static const double card = 14.0;
  static const double panel = 18.0;
  static const double pill = 999.0;
}

/// Widest the content of a page grows; wider windows center it.
const double kNeoContentMaxWidth = 1120.0;

/// Raised panel ambient shadow (sign-in card, popovers, floating sheets).
List<BoxShadow> neoSoftPanelShadow(NeoLabsPalette palette) => <BoxShadow>[
  BoxShadow(
    color: palette.shadow,
    blurRadius: 32,
    offset: const Offset(0, 12),
  ),
];

/// Display heading style for page titles.
TextStyle neoDisplayTitleStyle(NeoLabsPalette palette, [double size = 28]) =>
    _geist(
      color: palette.textPrimary,
      fontWeight: FontWeight.w700,
      fontSize: size,
      letterSpacing: size >= 24 ? -0.7 : -0.3,
      height: 1.15,
    );

/// Small muted eyebrow label above a group of controls or fields.
TextStyle neoSectionEyebrowStyle(NeoLabsPalette palette) => _geist(
  color: palette.textMuted,
  fontWeight: FontWeight.w600,
  fontSize: 11.5,
  letterSpacing: 0.8,
);

/// Section or card heading style.
TextStyle neoSectionTitleStyle(NeoLabsPalette palette) => _geist(
  color: palette.textPrimary,
  fontWeight: FontWeight.w600,
  fontSize: 15,
  letterSpacing: -0.15,
);

/// Parses a persisted theme mode string (`"light"`, `"dark"`, `"system"`).
ThemeMode parseNeoThemeMode(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
}

/// Encodes a [ThemeMode] into a stable preference value.
String encodeNeoThemeMode(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.light:
      return 'light';
    case ThemeMode.dark:
      return 'dark';
    case ThemeMode.system:
      return 'system';
  }
}

/// Lightweight [ChangeNotifier] holding the active [ThemeMode], decoupled from
/// any specific storage backend so apps can persist via `SharedPreferences` or
/// in-memory tests.
class NeoThemeModeController extends ChangeNotifier {
  NeoThemeModeController({
    ThemeMode initial = ThemeMode.system,
    Future<void> Function(String encoded)? onPersist,
  }) : _mode = initial,
       _onPersist = onPersist;

  ThemeMode _mode;
  final Future<void> Function(String encoded)? _onPersist;

  ThemeMode get mode => _mode;

  Future<void> setMode(ThemeMode next) async {
    if (_mode == next) return;
    _mode = next;
    notifyListeners();
    final persist = _onPersist;
    if (persist != null) {
      await persist(encodeNeoThemeMode(next));
    }
  }
}

/// Canonical NeoLabs Material 3 [ThemeData] builder shared across all apps.
abstract final class NeoLabsTheme {
  static ThemeData build(Brightness brightness, {NeoLabsPalette? palette}) {
    final p = palette ?? paletteFor(brightness);
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: kNeoFontSans,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.accent,
        brightness: brightness,
      ),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(NeoRadius.control),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(NeoRadius.input),
      borderSide: BorderSide(color: p.borderLight),
    );

    return base.copyWith(
      scaffoldBackgroundColor: p.bgPrimary,
      colorScheme: base.colorScheme.copyWith(
        primary: p.accent,
        onPrimary: p.onAccent,
        secondary: p.textSecondary,
        tertiary: p.textSecondary,
        surface: p.bgSecondary,
        onSurface: p.textPrimary,
        surfaceContainerHighest: p.bgTertiary,
        outline: p.borderLight,
        outlineVariant: p.border,
        error: p.danger,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: kNeoFontSans,
        bodyColor: p.textPrimary,
        displayColor: p.textPrimary,
      ),
      splashFactory: InkRipple.splashFactory,
      hoverColor: p.textPrimary.withValues(alpha: 0.04),
      highlightColor: Colors.transparent,
      cardTheme: CardThemeData(
        color: p.bgCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeoRadius.card),
          side: BorderSide(color: p.border),
        ),
      ),
      dividerColor: p.border,
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: p.bgSecondary,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeoRadius.panel),
          side: BorderSide(color: p.border),
        ),
        titleTextStyle: _geist(
          color: p.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.bgSecondary,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeoRadius.control),
          side: BorderSide(color: p.border),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll<Color>(p.bgSecondary),
          surfaceTintColor: const WidgetStatePropertyAll<Color>(
            Colors.transparent,
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NeoRadius.control),
              side: BorderSide(color: p.border),
            ),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.textPrimary,
        contentTextStyle: _geist(color: p.bgPrimary, fontSize: 13.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeoRadius.control),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.bgSecondary,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        labelStyle: TextStyle(color: p.textMuted, fontSize: 13.5),
        floatingLabelStyle: TextStyle(color: p.textSecondary, fontSize: 13),
        hintStyle: TextStyle(color: p.textMuted),
        helperStyle: TextStyle(color: p.textMuted, fontSize: 12),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.accent, width: 1.2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.danger),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          disabledBackgroundColor: p.bgTertiary,
          disabledForegroundColor: p.textMuted,
          elevation: 0,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: buttonShape,
          textStyle: _geist(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          side: BorderSide(color: p.borderLight),
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: buttonShape,
          textStyle: _geist(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.textSecondary,
          minimumSize: const Size(0, 36),
          shape: buttonShape,
          textStyle: _geist(
            fontWeight: FontWeight.w500,
            fontSize: 13.5,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.textSecondary,
          shape: buttonShape,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: p.bgTertiary,
          selectedForegroundColor: p.textPrimary,
          foregroundColor: p.textSecondary,
          side: BorderSide(color: p.borderLight),
          visualDensity: VisualDensity.compact,
          shape: buttonShape,
          textStyle: _geist(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      iconTheme: IconThemeData(color: p.textSecondary),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.accent
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll<Color>(p.onAccent),
        side: BorderSide(color: p.borderLight, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: p.bgSecondary,
        selectedColor: p.bgTertiary,
        checkmarkColor: p.textPrimary,
        side: BorderSide(color: p.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeoRadius.pill),
        ),
        labelStyle: _geist(
          color: p.textSecondary,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        showCheckmark: false,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.textPrimary,
          borderRadius: BorderRadius.circular(NeoRadius.tag),
        ),
        textStyle: _geist(color: p.bgPrimary, fontSize: 12),
        waitDuration: const Duration(milliseconds: 400),
      ),
      switchTheme: SwitchThemeData(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.bgPrimary
              : p.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.textPrimary.withValues(alpha: 0.85)
              : p.bgTertiary,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : p.borderLight,
        ),
        thumbIcon: const WidgetStatePropertyAll<Icon?>(null),
      ),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: p.accent,
        inactiveTrackColor: p.bgTertiary,
        thumbColor: p.accent,
        overlayColor: p.accentMuted,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.bgTertiary,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.textPrimary,
        unselectedLabelColor: p.textMuted,
        indicatorColor: p.textPrimary,
        dividerColor: p.border,
        labelStyle: _geist(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: _geist(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bgPrimary,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }
}
