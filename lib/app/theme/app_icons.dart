import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/app_settings.dart';
import '../../models/task_priority.dart';

/// Dual-platform icon mapping so every list and view renders
/// SF-style CupertinoIcons on iOS and Material Rounded Icons on Android.
class AppIconOption {
  const AppIconOption({
    required this.key,
    required this.label,
    required this.cupertinoIcon,
    required this.materialIcon,
  });

  final String key;
  final String label;
  final IconData cupertinoIcon;
  final IconData materialIcon;

  IconData resolve({required bool isIOS}) =>
      isIOS ? cupertinoIcon : materialIcon;
}

class AppIcons {
  const AppIcons._();

  static const List<AppIconOption> listOptions = [
    AppIconOption(
      key: 'list',
      label: 'List',
      cupertinoIcon: CupertinoIcons.list_bullet,
      materialIcon: Icons.format_list_bulleted_rounded,
    ),
    AppIconOption(
      key: 'briefcase',
      label: 'Work',
      cupertinoIcon: CupertinoIcons.briefcase_fill,
      materialIcon: Icons.work_rounded,
    ),
    AppIconOption(
      key: 'person',
      label: 'Personal',
      cupertinoIcon: CupertinoIcons.person_fill,
      materialIcon: Icons.person_rounded,
    ),
    AppIconOption(
      key: 'heart',
      label: 'Health',
      cupertinoIcon: CupertinoIcons.heart_fill,
      materialIcon: Icons.favorite_rounded,
    ),
    AppIconOption(
      key: 'cart',
      label: 'Shopping',
      cupertinoIcon: CupertinoIcons.cart_fill,
      materialIcon: Icons.shopping_cart_rounded,
    ),
    AppIconOption(
      key: 'book',
      label: 'Learning',
      cupertinoIcon: CupertinoIcons.book_fill,
      materialIcon: Icons.menu_book_rounded,
    ),
    AppIconOption(
      key: 'home',
      label: 'Home',
      cupertinoIcon: CupertinoIcons.house_fill,
      materialIcon: Icons.home_rounded,
    ),
    AppIconOption(
      key: 'star',
      label: 'Goals',
      cupertinoIcon: CupertinoIcons.star_fill,
      materialIcon: Icons.star_rounded,
    ),
    AppIconOption(
      key: 'bolt',
      label: 'Quick',
      cupertinoIcon: CupertinoIcons.bolt_fill,
      materialIcon: Icons.bolt_rounded,
    ),
    AppIconOption(
      key: 'code',
      label: 'Dev',
      cupertinoIcon: CupertinoIcons.chevron_left_slash_chevron_right,
      materialIcon: Icons.code_rounded,
    ),
    AppIconOption(
      key: 'airplane',
      label: 'Travel',
      cupertinoIcon: CupertinoIcons.airplane,
      materialIcon: Icons.flight_rounded,
    ),
    AppIconOption(
      key: 'folder',
      label: 'Files',
      cupertinoIcon: CupertinoIcons.folder_fill,
      materialIcon: Icons.folder_rounded,
    ),
    AppIconOption(
      key: 'music',
      label: 'Creative',
      cupertinoIcon: CupertinoIcons.music_note_2,
      materialIcon: Icons.music_note_rounded,
    ),
    AppIconOption(
      key: 'gift',
      label: 'Events',
      cupertinoIcon: CupertinoIcons.gift_fill,
      materialIcon: Icons.card_giftcard_rounded,
    ),
    AppIconOption(
      key: 'graduation',
      label: 'Study',
      cupertinoIcon: CupertinoIcons.rosette,
      materialIcon: Icons.school_rounded,
    ),
    AppIconOption(
      key: 'calendar',
      label: 'Plan',
      cupertinoIcon: CupertinoIcons.calendar,
      materialIcon: Icons.event_note_rounded,
    ),
  ];

  static IconData forListKey(String key, {required bool isIOS}) {
    for (final option in listOptions) {
      if (option.key == key) {
        return option.resolve(isIOS: isIOS);
      }
    }
    return isIOS
        ? CupertinoIcons.list_bullet
        : Icons.format_list_bulleted_rounded;
  }

  static IconData forSmartView(SmartViewType view, {required bool isIOS}) {
    switch (view) {
      case SmartViewType.today:
        return isIOS ? CupertinoIcons.calendar_today : Icons.today_rounded;
      case SmartViewType.upcoming:
        return isIOS
            ? CupertinoIcons.calendar
            : Icons.calendar_month_rounded;
      case SmartViewType.flagged:
        return isIOS ? CupertinoIcons.flag_fill : Icons.star_rounded;
      case SmartViewType.overdue:
        return isIOS
            ? CupertinoIcons.exclamationmark_circle_fill
            : Icons.warning_amber_rounded;
      case SmartViewType.all:
        return isIOS ? CupertinoIcons.tray_full_fill : Icons.all_inbox_rounded;
      case SmartViewType.completed:
        return isIOS
            ? CupertinoIcons.checkmark_circle_fill
            : Icons.task_alt_rounded;
      case SmartViewType.inbox:
        return isIOS ? CupertinoIcons.tray_fill : Icons.inbox_rounded;
    }
  }

  static IconData forPriority(TaskPriority priority, {required bool isIOS}) {
    switch (priority) {
      case TaskPriority.none:
        return isIOS ? CupertinoIcons.minus : Icons.remove_rounded;
      case TaskPriority.low:
        return isIOS ? CupertinoIcons.arrow_down : Icons.arrow_downward_rounded;
      case TaskPriority.medium:
        return isIOS ? CupertinoIcons.equal : Icons.drag_handle_rounded;
      case TaskPriority.high:
        return isIOS ? CupertinoIcons.arrow_up : Icons.arrow_upward_rounded;
      case TaskPriority.urgent:
        return isIOS
            ? CupertinoIcons.exclamationmark_octagon_fill
            : Icons.priority_high_rounded;
    }
  }

  static Color colorForSmartView(SmartViewType view, {required bool isDark}) {
    switch (view) {
      case SmartViewType.today:
        return isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);
      case SmartViewType.upcoming:
        return isDark ? const Color(0xFFFF453A) : const Color(0xFFFF3B30);
      case SmartViewType.flagged:
        return isDark ? const Color(0xFFFF9F0A) : const Color(0xFFFF9500);
      case SmartViewType.overdue:
        return isDark ? const Color(0xFFFF375F) : const Color(0xFFD70015);
      case SmartViewType.all:
        return isDark ? const Color(0xFF98989D) : const Color(0xFF636366);
      case SmartViewType.completed:
        return isDark ? const Color(0xFF30D158) : const Color(0xFF34C759);
      case SmartViewType.inbox:
        return isDark ? const Color(0xFF5E5CE6) : const Color(0xFF5856D6);
    }
  }
}
