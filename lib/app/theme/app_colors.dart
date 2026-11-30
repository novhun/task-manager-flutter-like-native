import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../platform_adaptive.dart';
import 'liquid_glass.dart';

/// Curated palette swatch entry for custom lists and tags.
class AccentSwatch {
  const AccentSwatch(this.name, this.colorValue);

  final String name;
  final int colorValue;
}

/// Native color tokens harmonizing iOS HIG and Android Material 3.
class AppColors {
  const AppColors._();

  static const List<AccentSwatch> listSwatches = [
    AccentSwatch('Blue', 0xFF007AFF),
    AccentSwatch('Indigo', 0xFF5856D6),
    AccentSwatch('Purple', 0xFFAF52DE),
    AccentSwatch('Pink', 0xFFFF2D55),
    AccentSwatch('Red', 0xFFFF3B30),
    AccentSwatch('Orange', 0xFFFF9500),
    AccentSwatch('Amber', 0xFFFFCC00),
    AccentSwatch('Green', 0xFF34C759),
    AccentSwatch('Teal', 0xFF00C7BE),
    AccentSwatch('Slate', 0xFF64748B),
  ];

  static const Color iosBlueLight = Color(0xFF007AFF);
  static const Color iosBlueDark = Color(0xFF0A84FF);

  static const Color androidSeedBlue = Color(0xFF1A73E8);

  static const Color windowsBlueLight = Color(0xFF0067C0);
  static const Color windowsBlueDark = Color(0xFF4CC2FF);
  static const Color windowsMicaBgLight = Color(0xFFF3F3F3);
  static const Color windowsMicaBgDark = Color(0xFF202020);
  static const Color windowsCardLight = Color(0xFFFFFFFF);
  static const Color windowsCardDark = Color(0xFF2B2B2B);

  static const Color iosGroupedBgLight = Color(0xFFF2F2F7);
  static const Color iosGroupedBgDark = Color(0xFF000000);

  static const Color iosCardLight = Color(0xFFFFFFFF);
  static const Color iosCardDark = Color(0xFF1C1C1E);

  static const Color iosElevatedDark = Color(0xFF2C2C2E);
  static const Color iosElevatedLight = Color(0xFFE5E5EA);

  static const Color successLight = Color(0xFF34C759);
  static const Color successDark = Color(0xFF30D158);

  static const Color warningLight = Color(0xFFFF9500);
  static const Color warningDark = Color(0xFFFF9F0A);

  static const Color dangerLight = Color(0xFFFF3B30);
  static const Color dangerDark = Color(0xFFFF453A);
}

/// Resolved semantic surface & foreground tokens for the active platform & brightness.
class AdaptiveColorTokens {
  const AdaptiveColorTokens({
    required this.isDark,
    required this.isIOS,
    required this.isDesktop,
    required this.isMacOS,
    required this.isWindows,
    required this.isLiquidGlass,
    required this.background,
    required this.cardSurface,
    required this.elevatedSurface,
    required this.primary,
    required this.onPrimary,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.divider,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final bool isDark;
  final bool isIOS;
  final bool isDesktop;
  final bool isMacOS;
  final bool isWindows;
  final bool isLiquidGlass;
  final Color background;
  final Color cardSurface;
  final Color elevatedSurface;
  final Color primary;
  final Color onPrimary;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color divider;
  final Color success;
  final Color warning;
  final Color danger;

  factory AdaptiveColorTokens.of(BuildContext context, {required bool isIOS}) {
    final brightness = isIOS
        ? CupertinoTheme.brightnessOf(context)
        : Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final isGlass = LiquidGlassScope.isEnabled(context);
    final desktopScope = DesktopUiScope.maybeOf(context);
    final isDesktop = desktopScope?.isDesktop ?? false;
    final isMacOS = desktopScope?.isMacOS ?? false;
    final isWindows = desktopScope?.isWindows ?? false;

    if (isIOS) {
      return AdaptiveColorTokens(
        isDark: isDark,
        isIOS: true,
        isDesktop: isDesktop,
        isMacOS: isMacOS,
        isWindows: false,
        isLiquidGlass: isGlass,
        background: isGlass
            ? Colors.transparent
            : (isDark
                  ? AppColors.iosGroupedBgDark
                  : AppColors.iosGroupedBgLight),
        cardSurface: isGlass
            ? (isDark ? const Color(0x8A1B2132) : const Color(0xAEFFFFFF))
            : (isDark ? AppColors.iosCardDark : AppColors.iosCardLight),
        elevatedSurface: isGlass
            ? (isDark ? const Color(0x9E273046) : const Color(0xCCF7F9FE))
            : (isDark ? AppColors.iosElevatedDark : AppColors.iosElevatedLight),
        primary: isDark ? AppColors.iosBlueDark : AppColors.iosBlueLight,
        onPrimary: Colors.white,
        textPrimary: CupertinoColors.label.resolveFrom(context),
        textSecondary: CupertinoColors.secondaryLabel.resolveFrom(context),
        textTertiary: CupertinoColors.tertiaryLabel.resolveFrom(context),
        divider: isGlass
            ? Colors.white.withValues(alpha: isDark ? 0.22 : 0.45)
            : CupertinoColors.separator.resolveFrom(context),
        success: isDark ? AppColors.successDark : AppColors.successLight,
        warning: isDark ? AppColors.warningDark : AppColors.warningLight,
        danger: isDark ? AppColors.dangerDark : AppColors.dangerLight,
      );
    }

    final scheme = Theme.of(context).colorScheme;
    if (isWindows) {
      return AdaptiveColorTokens(
        isDark: isDark,
        isIOS: false,
        isDesktop: true,
        isMacOS: false,
        isWindows: true,
        isLiquidGlass: isGlass,
        background: isGlass
            ? Colors.transparent
            : (isDark
                  ? AppColors.windowsMicaBgDark
                  : AppColors.windowsMicaBgLight),
        cardSurface: isGlass
            ? (isDark ? const Color(0x96272B36) : Colors.white.withValues(alpha: 0.78))
            : (isDark ? AppColors.windowsCardDark : AppColors.windowsCardLight),
        elevatedSurface: isGlass
            ? (isDark ? const Color(0xB0323746) : Colors.white.withValues(alpha: 0.90))
            : (isDark ? const Color(0xFF343434) : const Color(0xFFF6F6F6)),
        primary: isDark ? AppColors.windowsBlueDark : AppColors.windowsBlueLight,
        onPrimary: isDark ? const Color(0xFF00203A) : Colors.white,
        textPrimary: scheme.onSurface,
        textSecondary: scheme.onSurfaceVariant,
        textTertiary: scheme.outline,
        divider: isGlass
            ? Colors.white.withValues(alpha: isDark ? 0.18 : 0.52)
            : (isDark ? const Color(0xFF3A3A3A) : const Color(0xFFE5E5E5)),
        success: isDark ? const Color(0xFF6CCB5F) : const Color(0xFF0F7B0F),
        warning: isDark ? const Color(0xFFFCE100) : const Color(0xFF9D5D00),
        danger: isDark ? const Color(0xFFFF99A4) : const Color(0xFFC42B1C),
      );
    }

    return AdaptiveColorTokens(
      isDark: isDark,
      isIOS: false,
      isDesktop: isDesktop,
      isMacOS: false,
      isWindows: false,
      isLiquidGlass: isGlass,
      background: isGlass ? Colors.transparent : scheme.surface,
      cardSurface: isGlass
          ? (isDark
              ? scheme.surfaceContainerLow.withValues(alpha: 0.62)
              : Colors.white.withValues(alpha: 0.70))
          : scheme.surfaceContainerLow,
      elevatedSurface: isGlass
          ? (isDark
              ? scheme.surfaceContainerHigh.withValues(alpha: 0.72)
              : Colors.white.withValues(alpha: 0.85))
          : scheme.surfaceContainerHigh,
      primary: scheme.primary,
      onPrimary: scheme.onPrimary,
      textPrimary: scheme.onSurface,
      textSecondary: scheme.onSurfaceVariant,
      textTertiary: scheme.outline,
      divider: isGlass
          ? Colors.white.withValues(alpha: isDark ? 0.20 : 0.55)
          : scheme.outlineVariant,
      success: isDark ? const Color(0xFF6DD58C) : const Color(0xFF146C2E),
      warning: isDark ? const Color(0xFFFFB74D) : const Color(0xFFEF6C00),
      danger: scheme.error,
    );
  }
}
