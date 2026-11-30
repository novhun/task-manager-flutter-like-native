import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Native Android Material 3 theme using Google Tasks / Material You aesthetics.
ThemeData buildMaterialTheme(
  Brightness brightness, {
  TargetPlatform? platformOverride,
  Color? seedColor,
}) {
  final isWindows = platformOverride == TargetPlatform.windows;
  final colorScheme = ColorScheme.fromSeed(
    seedColor: seedColor ??
        (isWindows ? AppColors.windowsBlueLight : AppColors.androidSeedBlue),
    brightness: brightness,
  );
  final isDark = brightness == Brightness.dark;

  return ThemeData(
    useMaterial3: true,
    platform: platformOverride ?? TargetPlatform.android,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: isWindows
        ? (isDark ? AppColors.windowsMicaBgDark : AppColors.windowsMicaBgLight)
        : colorScheme.surface,
    scrollbarTheme: ScrollbarThemeData(
      radius: const Radius.circular(6),
      thickness: WidgetStateProperty.all(isWindows ? 6.0 : 4.0),
      thumbVisibility: WidgetStateProperty.all(
        isWindows || platformOverride == TargetPlatform.macOS,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isWindows ? 10 : 14),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 2,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: colorScheme.surfaceContainerLow,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colorScheme.surfaceContainer,
      indicatorColor: colorScheme.secondaryContainer,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      height: 72,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colorScheme.primaryContainer,
      foregroundColor: colorScheme.onPrimaryContainer,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colorScheme.surfaceContainerLow,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: isDark
          ? colorScheme.outlineVariant.withValues(alpha: 0.4)
          : colorScheme.outlineVariant.withValues(alpha: 0.7),
      thickness: 0.8,
      space: 1,
    ),
  );
}
