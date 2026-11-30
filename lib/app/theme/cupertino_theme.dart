import 'package:flutter/cupertino.dart';

import 'app_colors.dart';

/// Native iOS Cupertino theme following Apple Human Interface Guidelines.
CupertinoThemeData buildCupertinoTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final primary = isDark ? AppColors.iosBlueDark : AppColors.iosBlueLight;
  final scaffoldBg =
      isDark ? AppColors.iosGroupedBgDark : AppColors.iosGroupedBgLight;

  return CupertinoThemeData(
    brightness: brightness,
    primaryColor: primary,
    primaryContrastingColor: CupertinoColors.white,
    scaffoldBackgroundColor: scaffoldBg,
    barBackgroundColor: isDark
        ? const Color(0xCC1C1C1E)
        : const Color(0xCCF9F9FB),
    textTheme: CupertinoTextThemeData(
      primaryColor: primary,
      navTitleTextStyle: TextStyle(
        inherit: false,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        color: isDark ? CupertinoColors.white : CupertinoColors.black,
      ),
      navLargeTitleTextStyle: TextStyle(
        inherit: false,
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.35,
        color: isDark ? CupertinoColors.white : CupertinoColors.black,
      ),
    ),
  );
}
