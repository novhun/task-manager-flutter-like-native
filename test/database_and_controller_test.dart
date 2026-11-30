import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:task_manager/data/database/app_database.dart';
import 'package:task_manager/data/preferences/settings_repository.dart';
import 'package:task_manager/models/app_settings.dart';
import 'package:task_manager/models/recurrence_rule.dart';
import 'package:task_manager/models/task_priority.dart';
import 'package:task_manager/state/task_manager_controller.dart';

void main() {
  sqfliteFfiInit();

  Future<TaskManagerController> createTestController() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      overridePath: inMemoryDatabasePath,
    );
    final controller = TaskManagerController(
      database: db,
      settingsRepository: SettingsRepository(preferences: prefs),
    );
    await controller.initialize();
    return controller;
  }

  test('initializes local SQLite database with starter data once', () async {
    final controller = await createTestController();
    addTearDown(controller.dispose);

    expect(controller.isLoading, isFalse);
    expect(controller.lists.length, greaterThanOrEqualTo(5));
    expect(controller.tags.length, greaterThanOrEqualTo(4));
    expect(controller.tasks.length, greaterThanOrEqualTo(8));
    expect(controller.overdueCount, greaterThanOrEqualTo(1));
  });

  test('creates, updates, toggles subtasks, and deletes tasks with undo', () async {
    final controller = await createTestController();
    addTearDown(controller.dispose);

    final initialCount = controller.tasks.length;
    final workList = controller.lists.first;
    final tag = controller.tags.first;

    final created = await controller.createQuickTask(
      title: 'Write integration tests',
      notes: 'Cover SQLite persistence',
      listId: workList.id,
      priority: TaskPriority.high,
      isFlagged: true,
      tagIds: [tag.id],
      subtaskTitles: ['Setup ffi', 'Verify cascade delete'],
      estimatedMinutes: 30,
    );

    expect(controller.tasks.length, initialCount + 1);
    final loaded = controller.findTask(created.id);
    expect(loaded, isNotNull);
    expect(loaded!.subtasks.length, 2);
    expect(loaded.tagIds, contains(tag.id));

    await controller.toggleSubtask(loaded, loaded.subtasks.first);
    expect(controller.findTask(created.id)!.completedSubtaskCount, 1);

    await controller.deleteTask(controller.findTask(created.id)!);
    expect(controller.findTask(created.id), isNull);
    expect(controller.pendingUndo, isNotNull);

    await controller.performUndo();
    expect(controller.findTask(created.id), isNotNull);
    expect(controller.findTask(created.id)!.subtasks.length, 2);
  });

  test('completing recurring task schedules next occurrence with reset subtasks', () async {
    final controller = await createTestController();
    addTearDown(controller.dispose);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9, 0);

    final habit = await controller.createQuickTask(
      title: 'Daily standup prep',
      dueAt: today,
      hasDueTime: true,
      recurrence: RecurrenceRule.daily,
      subtaskTitles: ['Check PRs'],
    );
    final withDoneSub = habit.copyWith(
      subtasks: [habit.subtasks.first.copyWith(isCompleted: true)],
    );
    await controller.saveTask(withDoneSub);

    await controller.toggleTaskCompletion(controller.findTask(habit.id)!);

    final completedHabit = controller.findTask(habit.id)!;
    expect(completedHabit.isCompleted, isTrue);

    final nextInstances = controller.tasks
        .where((t) => t.title == 'Daily standup prep' && !t.isCompleted)
        .toList();
    expect(nextInstances.length, 1);
    expect(nextInstances.first.dueAt!.day, today.add(const Duration(days: 1)).day);
    expect(nextInstances.first.subtasks.first.isCompleted, isFalse);

    await controller.performUndo();
    expect(controller.findTask(habit.id)!.isCompleted, isFalse);
    expect(
      controller.tasks
          .where((t) => t.title == 'Daily standup prep' && !t.isCompleted)
          .length,
      1,
    );
  });

  test('monthly recurrence clamps month-end dates properly', () {
    final jan31 = DateTime(2026, 1, 31, 10, 30);
    final next = RecurrenceRule.monthly.nextOccurrence(
      jan31,
      now: DateTime(2026, 1, 31),
    );
    expect(next, DateTime(2026, 2, 28, 10, 30));

    final friday = DateTime(2026, 11, 27, 8, 0); // Friday
    final nextWeekday = RecurrenceRule.weekdays.nextOccurrence(
      friday,
      now: DateTime(2026, 11, 27),
    );
    expect(nextWeekday!.weekday, DateTime.monday);
  });

  test('records focus sessions and exports/imports JSON backup cleanly', () async {
    final controller = await createTestController();
    addTearDown(controller.dispose);

    final targetTask = controller.tasks.firstWhere((t) => !t.isCompleted);
    final prevMinutes = targetTask.actualMinutes;

    await controller.recordFocusSession(
      taskId: targetTask.id,
      durationMinutes: 25,
    );

    expect(
      controller.findTask(targetTask.id)!.actualMinutes,
      prevMinutes + 25,
    );

    final json = await controller.exportBackupJson();
    final expectedTaskCount = controller.tasks.length;

    await controller.resetAllData();
    expect(controller.tasks, isEmpty);
    expect(controller.lists, isEmpty);

    await controller.importBackupJson(json);
    expect(controller.tasks.length, expectedTaskCount);
    expect(controller.lists, isNotEmpty);
  });

  test('persists Apple Liquid Glass and platform style preferences', () async {
    final controller = await createTestController();
    addTearDown(controller.dispose);

    expect(controller.settings.liquidGlassStyle, LiquidGlassStyle.auto);
    await controller.updateSettings(
      controller.settings.copyWith(
        liquidGlassStyle: LiquidGlassStyle.on,
        platformStyle: AppPlatformStyle.ios,
      ),
    );
    expect(controller.settings.liquidGlassStyle, LiquidGlassStyle.on);
    expect(controller.settings.platformStyle, AppPlatformStyle.ios);
  });
}
