import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/app_settings.dart';
import '../../models/task_priority.dart';

/// Persists user preferences and first-run initialization state locally.
class SettingsRepository {
  SettingsRepository({SharedPreferences? preferences})
      : _injectedPreferences = preferences;

  static const _kThemeMode = 'settings.theme_mode';
  static const _kPlatformStyle = 'settings.platform_style';
  static const _kLiquidGlassStyle = 'settings.liquid_glass_style';
  static const _kDefaultListId = 'settings.default_list_id';
  static const _kDefaultPriority = 'settings.default_priority';
  static const _kShowCompleted = 'settings.show_completed';
  static const _kConfirmDelete = 'settings.confirm_delete';
  static const _kHapticsEnabled = 'settings.haptics_enabled';
  static const _kPomodoroMinutes = 'settings.pomodoro_minutes';
  static const _kSortOption = 'settings.sort_option';
  static const _kDailyGoal = 'settings.daily_goal';
  static const _kHasSeeded = 'app.has_seeded_v1';

  final SharedPreferences? _injectedPreferences;
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async {
    if (_injectedPreferences != null) return _injectedPreferences;
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<bool> hasSeededInitialData() async {
    final prefs = await _instance;
    return prefs.getBool(_kHasSeeded) ?? false;
  }

  Future<void> markSeededInitialData([bool value = true]) async {
    final prefs = await _instance;
    await prefs.setBool(_kHasSeeded, value);
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await _instance;
    final themeIndex = prefs.getInt(_kThemeMode) ?? ThemeMode.system.index;
    final themeMode = ThemeMode.values[themeIndex.clamp(0, 2)];

    return AppSettings(
      themeMode: themeMode,
      platformStyle: AppPlatformStyle.fromKey(prefs.getString(_kPlatformStyle)),
      liquidGlassStyle: LiquidGlassStyle.fromKey(
        prefs.getString(_kLiquidGlassStyle),
      ),
      defaultListId: prefs.getString(_kDefaultListId),
      defaultPriority: TaskPriority.fromValue(
        prefs.getInt(_kDefaultPriority) ?? TaskPriority.none.value,
      ),
      showCompletedByDefault: prefs.getBool(_kShowCompleted) ?? false,
      confirmBeforeDelete: prefs.getBool(_kConfirmDelete) ?? true,
      hapticsEnabled: prefs.getBool(_kHapticsEnabled) ?? true,
      pomodoroMinutes: prefs.getInt(_kPomodoroMinutes) ?? 25,
      sortOption: TaskSortOption.fromKey(prefs.getString(_kSortOption)),
      dailyGoalCount: prefs.getInt(_kDailyGoal) ?? 5,
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await _instance;
    await prefs.setInt(_kThemeMode, settings.themeMode.index);
    await prefs.setString(_kPlatformStyle, settings.platformStyle.storageKey);
    await prefs.setString(
      _kLiquidGlassStyle,
      settings.liquidGlassStyle.storageKey,
    );
    if (settings.defaultListId == null) {
      await prefs.remove(_kDefaultListId);
    } else {
      await prefs.setString(_kDefaultListId, settings.defaultListId!);
    }
    await prefs.setInt(_kDefaultPriority, settings.defaultPriority.value);
    await prefs.setBool(_kShowCompleted, settings.showCompletedByDefault);
    await prefs.setBool(_kConfirmDelete, settings.confirmBeforeDelete);
    await prefs.setBool(_kHapticsEnabled, settings.hapticsEnabled);
    await prefs.setInt(_kPomodoroMinutes, settings.pomodoroMinutes);
    await prefs.setString(_kSortOption, settings.sortOption.storageKey);
    await prefs.setInt(_kDailyGoal, settings.dailyGoalCount);
  }
}
