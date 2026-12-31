import 'package:material_ui/material_ui.dart';

/// Calm, warm wellness palette used across CycleNote.
class AppColors {
  const AppColors._();

  static const Color background = Color(0xFFFBF8F6);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFEFE6E2);

  // Rose — bleeding & primary accent
  static const Color rose = Color(0xFFB84A62);
  static const Color roseDark = Color(0xFF8F3449);
  static const Color roseSoft = Color(0xFFFBE7EC);

  // Sage — fertile window, ovulation & wellness nutrition
  static const Color sage = Color(0xFF3B7A6F);
  static const Color sageSoft = Color(0xFFE4F2EE);

  // Amber — symptoms & regularity cues
  static const Color amber = Color(0xFFC27C43);
  static const Color amberSoft = Color(0xFFFAF0E4);

  // Plum — mood & personal notes
  static const Color plum = Color(0xFF6F5A74);
  static const Color plumSoft = Color(0xFFEFEAF2);

  static const Color ink = Color(0xFF2B2224);
  static const Color mutedInk = Color(0xFF706165);
}

ThemeData buildAppTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.rose,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.rose,
    onPrimary: Colors.white,
    primaryContainer: AppColors.roseSoft,
    onPrimaryContainer: AppColors.roseDark,
    secondary: AppColors.sage,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.sageSoft,
    onSecondaryContainer: AppColors.sage,
    tertiary: AppColors.plum,
    surface: AppColors.background,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.mutedInk,
    outlineVariant: AppColors.border,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColors.ink,
        fontSize: 21,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      side: const BorderSide(color: AppColors.border),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.roseSoft,
      checkmarkColor: AppColors.roseDark,
      labelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      secondaryLabelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.roseDark,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.rose,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.roseSoft,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppColors.roseDark : AppColors.mutedInk,
        );
      }),
    ),
  );
}
