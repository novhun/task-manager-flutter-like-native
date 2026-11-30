import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/task_manager_controller.dart';
import '../ui/screens/home_shell.dart';
import 'platform_adaptive.dart';
import 'theme/app_colors.dart';
import 'theme/cupertino_theme.dart';
import 'theme/liquid_glass.dart';
import 'theme/material_theme.dart';

/// Root adaptive application rendering [CupertinoApp] on iOS and
/// Material 3 [MaterialApp] on Android.
class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({
    super.key,
    required this.controller,
  });

  final TaskManagerController controller;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<TaskManagerController>.value(
      value: controller,
      child: Consumer<TaskManagerController>(
        builder: (context, ctrl, _) {
          final isIOS = AdaptivePlatform.isIOS(
            context,
            overrideStyle: ctrl.settings.platformStyle,
          );
          final brightness = AdaptivePlatform.resolveBrightness(
            context,
            ctrl.settings.themeMode,
          );
          final isDark = brightness == Brightness.dark;
          final isGlass = AdaptivePlatform.isLiquidGlass(
            glassStyle: ctrl.settings.liquidGlassStyle,
            isIOS: isIOS,
          );
          final accentColor = isIOS
              ? (isDark ? AppColors.iosBlueDark : AppColors.iosBlueLight)
              : AppColors.androidSeedBlue;

          if (isIOS) {
            return LiquidGlassScope(
              enabled: isGlass,
              isDark: isDark,
              accentColor: accentColor,
              child: CupertinoApp(
                title: 'Task Manager',
                debugShowCheckedModeBanner: false,
                theme: buildCupertinoTheme(brightness),
                localizationsDelegates: const [
                  DefaultMaterialLocalizations.delegate,
                  DefaultCupertinoLocalizations.delegate,
                  DefaultWidgetsLocalizations.delegate,
                ],
                home: Theme(
                  data: buildMaterialTheme(
                    brightness,
                    platformOverride: TargetPlatform.iOS,
                  ),
                  child: const HomeShell(isIOS: true),
                ),
              ),
            );
          }

          return LiquidGlassScope(
            enabled: isGlass,
            isDark: isDark,
            accentColor: accentColor,
            child: MaterialApp(
              title: 'Task Manager',
              debugShowCheckedModeBanner: false,
              themeMode: ctrl.settings.themeMode,
              theme: buildMaterialTheme(
                Brightness.light,
                platformOverride: TargetPlatform.android,
              ),
              darkTheme: buildMaterialTheme(
                Brightness.dark,
                platformOverride: TargetPlatform.android,
              ),
              home: const HomeShell(isIOS: false),
            ),
          );
        },
      ),
    );
  }
}
