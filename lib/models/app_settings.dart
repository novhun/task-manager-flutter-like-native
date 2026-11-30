import 'package:flutter/material.dart';
import 'task_priority.dart';

/// Determines which native platform UI style is rendered.
enum AppPlatformStyle {
  device('device'),
  ios('ios'),
  android('android'),
  macos('macos'),
  windows('windows');

  const AppPlatformStyle(this.storageKey);

  final String storageKey;

  static AppPlatformStyle fromKey(String? key) {
    return AppPlatformStyle.values.firstWhere(
      (s) => s.storageKey == key,
      orElse: () => AppPlatformStyle.device,
    );
  }

  String get label {
    switch (this) {
      case AppPlatformStyle.device:
        return 'Auto (Device Native)';
      case AppPlatformStyle.ios:
        return 'iOS (Cupertino)';
      case AppPlatformStyle.android:
        return 'Android (Material 3)';
      case AppPlatformStyle.macos:
        return 'macOS (Desktop)';
      case AppPlatformStyle.windows:
        return 'Windows (Fluent)';
    }
  }

  String get shortLabel {
    switch (this) {
      case AppPlatformStyle.device:
        return 'Auto';
      case AppPlatformStyle.ios:
        return 'iOS';
      case AppPlatformStyle.android:
        return 'Android';
      case AppPlatformStyle.macos:
        return 'macOS';
      case AppPlatformStyle.windows:
        return 'Windows';
    }
  }
}

/// Controls Apple iOS 26 Liquid Glass translucent surfaces and floating dock.
enum LiquidGlassStyle {
  auto('auto'),
  on('on'),
  off('off');

  const LiquidGlassStyle(this.storageKey);

  final String storageKey;

  static LiquidGlassStyle fromKey(String? key) {
    return LiquidGlassStyle.values.firstWhere(
      (s) => s.storageKey == key,
      orElse: () => LiquidGlassStyle.auto,
    );
  }

  String get label {
    switch (this) {
      case LiquidGlassStyle.auto:
        return 'Auto (Apple)';
      case LiquidGlassStyle.on:
        return 'Always On';
      case LiquidGlassStyle.off:
        return 'Off';
    }
  }
}

/// Built-in smart views for filtering tasks.
enum SmartViewType {
  today,
  upcoming,
  flagged,
  overdue,
  all,
  completed,
  inbox;

  String get title {
    switch (this) {
      case SmartViewType.today:
        return 'Today';
      case SmartViewType.upcoming:
        return 'Scheduled';
      case SmartViewType.flagged:
        return 'Flagged';
      case SmartViewType.overdue:
        return 'Overdue';
      case SmartViewType.all:
        return 'All Tasks';
      case SmartViewType.completed:
        return 'Completed';
      case SmartViewType.inbox:
        return 'Inbox';
    }
  }
}

/// Sort strategies for task lists.
enum TaskSortOption {
  smart('smart'),
  dueDate('due_date'),
  priority('priority'),
  title('title'),
  createdAt('created_at');

  const TaskSortOption(this.storageKey);

  final String storageKey;

  static TaskSortOption fromKey(String? key) {
    return TaskSortOption.values.firstWhere(
      (o) => o.storageKey == key,
      orElse: () => TaskSortOption.smart,
    );
  }

  String get label {
    switch (this) {
      case TaskSortOption.smart:
        return 'Smart Order';
      case TaskSortOption.dueDate:
        return 'Due Date';
      case TaskSortOption.priority:
        return 'Priority';
      case TaskSortOption.title:
        return 'Title (A–Z)';
      case TaskSortOption.createdAt:
        return 'Newest Created';
    }
  }
}

/// Persisted user preferences.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.platformStyle = AppPlatformStyle.device,
    this.liquidGlassStyle = LiquidGlassStyle.auto,
    this.defaultListId,
    this.defaultPriority = TaskPriority.none,
    this.showCompletedByDefault = false,
    this.confirmBeforeDelete = true,
    this.hapticsEnabled = true,
    this.pomodoroMinutes = 25,
    this.sortOption = TaskSortOption.smart,
    this.dailyGoalCount = 5,
  });

  final ThemeMode themeMode;
  final AppPlatformStyle platformStyle;
  final LiquidGlassStyle liquidGlassStyle;
  final String? defaultListId;
  final TaskPriority defaultPriority;
  final bool showCompletedByDefault;
  final bool confirmBeforeDelete;
  final bool hapticsEnabled;
  final int pomodoroMinutes;
  final TaskSortOption sortOption;
  final int dailyGoalCount;

  AppSettings copyWith({
    ThemeMode? themeMode,
    AppPlatformStyle? platformStyle,
    LiquidGlassStyle? liquidGlassStyle,
    Object? defaultListId = _settingsSentinel,
    TaskPriority? defaultPriority,
    bool? showCompletedByDefault,
    bool? confirmBeforeDelete,
    bool? hapticsEnabled,
    int? pomodoroMinutes,
    TaskSortOption? sortOption,
    int? dailyGoalCount,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      platformStyle: platformStyle ?? this.platformStyle,
      liquidGlassStyle: liquidGlassStyle ?? this.liquidGlassStyle,
      defaultListId: identical(defaultListId, _settingsSentinel)
          ? this.defaultListId
          : defaultListId as String?,
      defaultPriority: defaultPriority ?? this.defaultPriority,
      showCompletedByDefault:
          showCompletedByDefault ?? this.showCompletedByDefault,
      confirmBeforeDelete: confirmBeforeDelete ?? this.confirmBeforeDelete,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      pomodoroMinutes: pomodoroMinutes ?? this.pomodoroMinutes,
      sortOption: sortOption ?? this.sortOption,
      dailyGoalCount: dailyGoalCount ?? this.dailyGoalCount,
    );
  }
}

const Object _settingsSentinel = Object();
