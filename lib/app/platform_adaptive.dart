import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_settings.dart';
import '../state/task_manager_controller.dart';
import 'theme/app_colors.dart';
import 'theme/liquid_glass.dart';

/// Propagates resolved desktop/mobile platform UI metadata across routes & modals.
class DesktopUiScope extends InheritedWidget {
  const DesktopUiScope({
    super.key,
    required this.resolvedPlatform,
    required this.isDesktop,
    required this.isMacOS,
    required this.isWindows,
    required this.isApple,
    required super.child,
  });

  final TargetPlatform resolvedPlatform;
  final bool isDesktop;
  final bool isMacOS;
  final bool isWindows;
  final bool isApple;

  static DesktopUiScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DesktopUiScope>();

  static bool isDesktopOf(BuildContext context) =>
      maybeOf(context)?.isDesktop ?? false;

  static bool isMacOSOf(BuildContext context) =>
      maybeOf(context)?.isMacOS ?? false;

  static bool isWindowsOf(BuildContext context) =>
      maybeOf(context)?.isWindows ?? false;

  static bool isAppleOf(BuildContext context) =>
      maybeOf(context)?.isApple ?? false;

  @override
  bool updateShouldNotify(DesktopUiScope oldWidget) =>
      resolvedPlatform != oldWidget.resolvedPlatform ||
      isDesktop != oldWidget.isDesktop ||
      isMacOS != oldWidget.isMacOS ||
      isWindows != oldWidget.isWindows ||
      isApple != oldWidget.isApple;
}

/// An action item for native adaptive action sheets.
class AdaptiveSheetAction {
  const AdaptiveSheetAction({
    required this.label,
    required this.onPressed,
    this.cupertinoIcon,
    this.materialIcon,
    this.isDestructive = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? cupertinoIcon;
  final IconData? materialIcon;
  final bool isDestructive;
}

/// Platform detection & native OS UI primitives (Cupertino for iOS, Material 3 for Android).
class AdaptivePlatform {
  const AdaptivePlatform._();

  static TargetPlatform resolvedTargetPlatform(
    BuildContext context, {
    AppPlatformStyle? overrideStyle,
  }) {
    if (overrideStyle == AppPlatformStyle.ios) return TargetPlatform.iOS;
    if (overrideStyle == AppPlatformStyle.android) return TargetPlatform.android;
    if (overrideStyle == AppPlatformStyle.macos) return TargetPlatform.macOS;
    if (overrideStyle == AppPlatformStyle.windows) return TargetPlatform.windows;
    return defaultTargetPlatform;
  }

  static bool isApplePlatform(TargetPlatform platform) =>
      platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;

  static bool isDesktopPlatform(TargetPlatform platform) =>
      platform == TargetPlatform.macOS ||
      platform == TargetPlatform.windows ||
      platform == TargetPlatform.linux;

  static bool isIOS(
    BuildContext context, {
    AppPlatformStyle? overrideStyle,
  }) {
    if (overrideStyle != null) {
      return isApplePlatform(
        resolvedTargetPlatform(context, overrideStyle: overrideStyle),
      );
    }
    final scope = DesktopUiScope.maybeOf(context);
    if (scope != null) return scope.isApple;
    return isApplePlatform(defaultTargetPlatform);
  }

  static bool isDesktop(
    BuildContext context, {
    AppPlatformStyle? overrideStyle,
  }) {
    if (overrideStyle != null) {
      return isDesktopPlatform(
        resolvedTargetPlatform(context, overrideStyle: overrideStyle),
      );
    }
    return DesktopUiScope.isDesktopOf(context);
  }

  static bool isLiquidGlass({
    required LiquidGlassStyle glassStyle,
    required bool isIOS,
  }) {
    switch (glassStyle) {
      case LiquidGlassStyle.on:
        return true;
      case LiquidGlassStyle.off:
        return false;
      case LiquidGlassStyle.auto:
        return isIOS;
    }
  }

  static Brightness resolveBrightness(
    BuildContext context,
    ThemeMode mode,
  ) {
    switch (mode) {
      case ThemeMode.light:
        return Brightness.light;
      case ThemeMode.dark:
        return Brightness.dark;
      case ThemeMode.system:
        return MediaQuery.platformBrightnessOf(context);
    }
  }

  static void selectionHaptic(TaskManagerController controller) {
    if (!controller.settings.hapticsEnabled) return;
    HapticFeedback.selectionClick();
  }

  static void lightHaptic(TaskManagerController controller) {
    if (!controller.settings.hapticsEnabled) return;
    HapticFeedback.lightImpact();
  }

  static void mediumHaptic(TaskManagerController controller) {
    if (!controller.settings.hapticsEnabled) return;
    HapticFeedback.mediumImpact();
  }

  static Future<T?> pushPage<T>({
    required BuildContext context,
    required bool isIOS,
    required WidgetBuilder builder,
  }) {
    return Navigator.of(context).push<T>(
      isIOS
          ? CupertinoPageRoute<T>(builder: builder)
          : MaterialPageRoute<T>(builder: builder),
    );
  }

  static Future<T?> showModalSheet<T>({
    required BuildContext context,
    required bool isIOS,
    required WidgetBuilder builder,
    bool fullHeight = false,
  }) {
    final desktopScope = DesktopUiScope.maybeOf(context);
    final isDesktop = desktopScope?.isDesktop ?? false;
    final useCenteredModal =
        isDesktop || MediaQuery.sizeOf(context).width >= 640;
    final isWindows = desktopScope?.isWindows ?? false;
    final isGlass = LiquidGlassScope.isEnabled(context);

    if (useCenteredModal) {
      return showGeneralDialog<T>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Dismiss',
        barrierColor: Colors.black.withValues(alpha: 0.36),
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (ctx, animation, secondaryAnimation) {
          final tokens = AdaptiveColorTokens.of(ctx, isIOS: isIOS);
          final size = MediaQuery.sizeOf(ctx);
          final maxWidth = (size.width - 32).clamp(
            320.0,
            fullHeight ? 620.0 : 540.0,
          );
          final maxHeight =
              (size.height * (fullHeight ? 0.88 : 0.78)).clamp(360.0, 760.0);
          final radius = BorderRadius.circular(isWindows ? 12 : 20);

          final inner = SizedBox(
            width: maxWidth,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: builder(ctx),
            ),
          );

          Widget frame;
          if (isGlass) {
            frame = LiquidGlassSurface(
              borderRadius: radius,
              blurSigma: 28,
              floating: true,
              tintOpacity: tokens.isDark ? 0.78 : 0.88,
              child: ClipRRect(borderRadius: radius, child: inner),
            );
          } else {
            frame = DecoratedBox(
              decoration: BoxDecoration(
                color: isWindows && tokens.isDark
                    ? const Color(0xFF282828)
                    : (isWindows ? Colors.white : tokens.background),
                borderRadius: radius,
                border: Border.all(
                  color: tokens.divider.withValues(alpha: 0.75),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 32,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: ClipRRect(borderRadius: radius, child: inner),
            );
          }

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: isIOS
                  ? frame
                  : Material(type: MaterialType.transparency, child: frame),
            ),
          );
        },
        transitionBuilder: (ctx, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 4 * curved.value,
              sigmaY: 4 * curved.value,
            ),
            child: FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
                child: child,
              ),
            ),
          );
        },
      );
    }

    if (isIOS) {
      return showCupertinoModalPopup<T>(
        context: context,
        builder: (ctx) {
          final tokens = AdaptiveColorTokens.of(ctx, isIOS: true);
          final maxHeight =
              MediaQuery.sizeOf(ctx).height * (fullHeight ? 0.92 : 0.78);
          if (isGlass) {
            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: LiquidGlassSurface(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
                blurSigma: 28,
                floating: true,
                tintOpacity: tokens.isDark ? 0.72 : 0.82,
                child: builder(ctx),
              ),
            );
          }
          return Container(
            constraints: BoxConstraints(maxHeight: maxHeight),
            decoration: BoxDecoration(
              color: tokens.background,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              child: builder(ctx),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) {
        final maxHeight =
            MediaQuery.sizeOf(ctx).height * (fullHeight ? 0.92 : 0.85);
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: builder(ctx),
        );
      },
    );
  }

  static Future<bool> showConfirmDialog({
    required BuildContext context,
    required bool isIOS,
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
  }) async {
    if (isIOS) {
      final result = await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(cancelLabel),
            ),
            CupertinoDialogAction(
              isDestructiveAction: isDestructive,
              isDefaultAction: !isDestructive,
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      );
      return result ?? false;
    }

    final scheme = Theme.of(context).colorScheme;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<void> showActionSheet({
    required BuildContext context,
    required bool isIOS,
    String? title,
    String? message,
    required List<AdaptiveSheetAction> actions,
  }) async {
    final useCenteredModal = DesktopUiScope.isDesktopOf(context) ||
        MediaQuery.sizeOf(context).width >= 640;
    if (useCenteredModal) {
      await showModalSheet<void>(
        context: context,
        isIOS: isIOS,
        builder: (ctx) {
          final tokens = AdaptiveColorTokens.of(ctx, isIOS: isIOS);
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      message,
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.textSecondary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final action in actions)
                          _DesktopActionRow(
                            isIOS: isIOS,
                            action: action,
                            tokens: tokens,
                            onTap: () {
                              Navigator.of(ctx).pop();
                              action.onPressed();
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (isIOS)
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    color: tokens.elevatedSurface,
                    borderRadius: BorderRadius.circular(10),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  )
                else
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
              ],
            ),
          );
        },
      );
      return;
    }

    if (isIOS) {
      await showCupertinoModalPopup<void>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: title == null ? null : Text(title),
          message: message == null ? null : Text(message),
          actions: actions.map((action) {
            return CupertinoActionSheetAction(
              isDestructiveAction: action.isDestructive,
              onPressed: () {
                Navigator.of(ctx).pop();
                action.onPressed();
              },
              child: Text(action.label),
            );
          }).toList(),
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    title,
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
              for (final action in actions)
                ListTile(
                  leading: action.materialIcon == null
                      ? null
                      : Icon(
                          action.materialIcon,
                          color: action.isDestructive
                              ? scheme.error
                              : scheme.onSurface,
                        ),
                  title: Text(
                    action.label,
                    style: TextStyle(
                      color: action.isDestructive ? scheme.error : null,
                      fontWeight:
                          action.isDestructive ? FontWeight.w600 : null,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    action.onPressed();
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  static Future<DateTime?> pickDate({
    required BuildContext context,
    required bool isIOS,
    required DateTime initialDate,
    DateTime? minimumDate,
    DateTime? maximumDate,
  }) async {
    final min = minimumDate ?? DateTime(2020);
    final max = maximumDate ?? DateTime(2035, 12, 31);
    final clampedInitial = initialDate.isBefore(min)
        ? min
        : (initialDate.isAfter(max) ? max : initialDate);

    if (!isIOS) {
      return showDatePicker(
        context: context,
        initialDate: clampedInitial,
        firstDate: min,
        lastDate: max,
      );
    }

    var selected = clampedInitial;
    final useCenteredModal = DesktopUiScope.isDesktopOf(context) ||
        MediaQuery.sizeOf(context).width >= 640;
    Widget buildCupertinoPicker(BuildContext ctx) {
      final tokens = AdaptiveColorTokens.of(ctx, isIOS: true);
      return SizedBox(
        height: 320,
        child: Container(
          color: tokens.cardSurface,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: tokens.divider, width: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Cancel'),
                      ),
                      Text(
                        'Select Date',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      CupertinoButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text(
                          'Done',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: clampedInitial,
                    minimumDate: min,
                    maximumDate: max,
                    onDateTimeChanged: (date) => selected = date,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final confirmed = useCenteredModal
        ? await showModalSheet<bool>(
            context: context,
            isIOS: true,
            builder: buildCupertinoPicker,
          )
        : await showCupertinoModalPopup<bool>(
            context: context,
            builder: buildCupertinoPicker,
          );

    if (confirmed == true) {
      return DateTime(selected.year, selected.month, selected.day);
    }
    return null;
  }

  static Future<TimeOfDay?> pickTime({
    required BuildContext context,
    required bool isIOS,
    required TimeOfDay initialTime,
  }) async {
    if (!isIOS) {
      return showTimePicker(
        context: context,
        initialTime: initialTime,
      );
    }

    final now = DateTime.now();
    var selected = DateTime(
      now.year,
      now.month,
      now.day,
      initialTime.hour,
      initialTime.minute,
    );

    final useCenteredModal = DesktopUiScope.isDesktopOf(context) ||
        MediaQuery.sizeOf(context).width >= 640;
    Widget buildTimePicker(BuildContext ctx) {
      final tokens = AdaptiveColorTokens.of(ctx, isIOS: true);
      return SizedBox(
        height: 300,
        child: Container(
          color: tokens.cardSurface,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: tokens.divider, width: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Cancel'),
                      ),
                      Text(
                        'Select Time',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      CupertinoButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text(
                          'Done',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    initialDateTime: selected,
                    onDateTimeChanged: (date) => selected = date,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final confirmed = useCenteredModal
        ? await showModalSheet<bool>(
            context: context,
            isIOS: true,
            builder: buildTimePicker,
          )
        : await showCupertinoModalPopup<bool>(
            context: context,
            builder: buildTimePicker,
          );

    if (confirmed == true) {
      return TimeOfDay(hour: selected.hour, minute: selected.minute);
    }
    return null;
  }
}

class _DesktopActionRow extends StatefulWidget {
  const _DesktopActionRow({
    required this.isIOS,
    required this.action,
    required this.tokens,
    required this.onTap,
  });

  final bool isIOS;
  final AdaptiveSheetAction action;
  final AdaptiveColorTokens tokens;
  final VoidCallback onTap;

  @override
  State<_DesktopActionRow> createState() => _DesktopActionRowState();
}

class _DesktopActionRowState extends State<_DesktopActionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final icon = widget.isIOS
        ? (widget.action.cupertinoIcon ?? widget.action.materialIcon)
        : (widget.action.materialIcon ?? widget.action.cupertinoIcon);
    final fg = widget.action.isDestructive
        ? widget.tokens.danger
        : widget.tokens.textPrimary;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: _hovered
                ? widget.tokens.textPrimary.withValues(alpha: 0.07)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(widget.isIOS ? 10 : 8),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  widget.action.label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: widget.action.isDestructive
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: fg,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
