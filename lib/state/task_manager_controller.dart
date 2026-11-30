import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/database/app_database.dart';
import '../data/database/database_seed.dart';
import '../data/preferences/settings_repository.dart';
import '../models/app_settings.dart';
import '../models/focus_session.dart';
import '../models/recurrence_rule.dart';
import '../models/subtask_item.dart';
import '../models/task_item.dart';
import '../models/task_list.dart';
import '../models/task_priority.dart';
import '../models/task_tag.dart';

/// Represents a reversible user action for Undo toast/pill feedback.
class UndoAction {
  const UndoAction({
    required this.id,
    required this.message,
    required this.onUndo,
  });

  final String id;
  final String message;
  final Future<void> Function() onUndo;
}

/// Breakdown of tasks per project list for Analytics.
class ProjectBreakdownStat {
  const ProjectBreakdownStat({
    required this.label,
    required this.colorValue,
    required this.openCount,
    required this.completedCount,
  });

  final String label;
  final int colorValue;
  final int openCount;
  final int completedCount;

  int get total => openCount + completedCount;
  double get progress => total == 0 ? 0 : completedCount / total;
}

/// Daily completion count for the 7-day insights chart.
class DailyCompletionStat {
  const DailyCompletionStat({
    required this.date,
    required this.completedCount,
    required this.focusMinutes,
  });

  final DateTime date;
  final int completedCount;
  final int focusMinutes;
}

/// Central application state controller backed by [AppDatabase] and [SettingsRepository].
class TaskManagerController extends ChangeNotifier {
  TaskManagerController({
    AppDatabase? database,
    SettingsRepository? settingsRepository,
    Uuid? uuid,
  })  : _db = database ?? AppDatabase(),
        _settingsRepo = settingsRepository ?? SettingsRepository(),
        _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final SettingsRepository _settingsRepo;
  final Uuid _uuid;

  bool _isLoading = true;
  String? _errorMessage;

  List<TaskList> _lists = [];
  List<TaskItem> _tasks = [];
  List<TaskTag> _tags = [];
  List<FocusSession> _focusSessions = [];
  AppSettings _settings = const AppSettings();

  bool _selectionMode = false;
  final Set<String> _selectedTaskIds = {};

  UndoAction? _pendingUndo;
  String _searchQuery = '';
  TaskPriority? _filterPriority;
  String? _filterTagId;
  bool _showCompletedOverride = false;
  bool _hasCustomShowCompleted = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  UnmodifiableListView<TaskList> get lists => UnmodifiableListView(_lists);
  UnmodifiableListView<TaskItem> get tasks => UnmodifiableListView(_tasks);
  UnmodifiableListView<TaskTag> get tags => UnmodifiableListView(_tags);
  UnmodifiableListView<FocusSession> get focusSessions =>
      UnmodifiableListView(_focusSessions);
  AppSettings get settings => _settings;

  bool get selectionMode => _selectionMode;
  Set<String> get selectedTaskIds => UnmodifiableSetView(_selectedTaskIds);
  int get selectedCount => _selectedTaskIds.length;

  UndoAction? get pendingUndo => _pendingUndo;
  String get searchQuery => _searchQuery;
  TaskPriority? get filterPriority => _filterPriority;
  String? get filterTagId => _filterTagId;
  bool get showCompleted => _hasCustomShowCompleted
      ? _showCompletedOverride
      : _settings.showCompletedByDefault;

  /// Initializes settings, seeds starter data on first launch, and loads SQLite state.
  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _settings = await _settingsRepo.loadSettings();
      final seeded = await _settingsRepo.hasSeededInitialData();
      var snapshot = await _db.fetchSnapshot();

      if (!seeded && snapshot.lists.isEmpty && snapshot.tasks.isEmpty) {
        final starter = DatabaseSeed.buildStarterSnapshot();
        await _db.seedInitialData(starter);
        await _settingsRepo.markSeededInitialData(true);
        snapshot = await _db.fetchSnapshot();
      } else if (!seeded) {
        await _settingsRepo.markSeededInitialData(true);
      }

      _applySnapshot(snapshot);
    } catch (err) {
      _errorMessage = 'Failed to open local database: $err';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> reload() async {
    try {
      final snapshot = await _db.fetchSnapshot();
      _applySnapshot(snapshot);
      _errorMessage = null;
    } catch (err) {
      _errorMessage = 'Failed to refresh tasks: $err';
    }
    notifyListeners();
  }

  void _applySnapshot(DatabaseSnapshot snapshot) {
    _lists = List.of(snapshot.lists);
    _tasks = List.of(snapshot.tasks);
    _tags = List.of(snapshot.tags);
    _focusSessions = List.of(snapshot.focusSessions);
    _selectedTaskIds.removeWhere(
      (id) => !_tasks.any((task) => task.id == id),
    );
    if (_selectedTaskIds.isEmpty) {
      _selectionMode = false;
    }
  }

  String newId() => _uuid.v4();

  TaskList? findList(String? id) {
    if (id == null) return null;
    for (final list in _lists) {
      if (list.id == id) return list;
    }
    return null;
  }

  TaskTag? findTag(String id) {
    for (final tag in _tags) {
      if (tag.id == id) return tag;
    }
    return null;
  }

  TaskItem? findTask(String id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  List<TaskTag> tagsForTask(TaskItem task) {
    return task.tagIds
        .map(findTag)
        .whereType<TaskTag>()
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Counts & Smart Filtering
  // ---------------------------------------------------------------------------

  int get todayCount {
    final now = DateTime.now();
    return _tasks
        .where((t) => !t.isCompleted && (t.isDueToday(now) || t.isOverdue(now)))
        .length;
  }

  int get scheduledCount =>
      _tasks.where((t) => !t.isCompleted && t.dueAt != null).length;

  int get flaggedCount =>
      _tasks.where((t) => !t.isCompleted && t.isFlagged).length;

  int get overdueCount {
    final now = DateTime.now();
    return _tasks.where((t) => t.isOverdue(now)).length;
  }

  int get allOpenCount => _tasks.where((t) => !t.isCompleted).length;

  int get completedCount => _tasks.where((t) => t.isCompleted).length;

  int get inboxCount =>
      _tasks.where((t) => !t.isCompleted && t.listId == null).length;

  int openCountForList(String? listId) =>
      _tasks.where((t) => !t.isCompleted && t.listId == listId).length;

  int totalCountForList(String? listId) =>
      _tasks.where((t) => t.listId == listId).length;

  int openCountForTag(String tagId) =>
      _tasks.where((t) => !t.isCompleted && t.tagIds.contains(tagId)).length;

  int countForSmartView(SmartViewType view) {
    switch (view) {
      case SmartViewType.today:
        return todayCount;
      case SmartViewType.upcoming:
        return scheduledCount;
      case SmartViewType.flagged:
        return flaggedCount;
      case SmartViewType.overdue:
        return overdueCount;
      case SmartViewType.all:
        return allOpenCount;
      case SmartViewType.completed:
        return completedCount;
      case SmartViewType.inbox:
        return inboxCount;
    }
  }

  List<TaskItem> tasksForSmartView(
    SmartViewType view, {
    bool? includeCompleted,
    TaskSortOption? sortOption,
    String? query,
    TaskPriority? priorityFilter,
    String? tagFilterId,
  }) {
    final now = DateTime.now();
    final showDone = includeCompleted ?? showCompleted;

    Iterable<TaskItem> filtered = _tasks.where((task) {
      switch (view) {
        case SmartViewType.today:
          final isTodayOrOverdue = task.isDueToday(now) || task.isOverdue(now);
          final completedToday = task.isCompleted &&
              task.completedAt != null &&
              _isSameDay(task.completedAt!, now);
          if (task.isCompleted) {
            return showDone && (isTodayOrOverdue || completedToday);
          }
          return isTodayOrOverdue;
        case SmartViewType.upcoming:
          if (task.isCompleted && !showDone) return false;
          return task.dueAt != null;
        case SmartViewType.flagged:
          if (task.isCompleted && !showDone) return false;
          return task.isFlagged;
        case SmartViewType.overdue:
          return task.isOverdue(now);
        case SmartViewType.all:
          return showDone || !task.isCompleted;
        case SmartViewType.completed:
          return task.isCompleted;
        case SmartViewType.inbox:
          if (task.isCompleted && !showDone) return false;
          return task.listId == null;
      }
    });

    filtered = _applySearchAndFilters(
      filtered,
      query: query,
      priorityFilter: priorityFilter,
      tagFilterId: tagFilterId,
    );

    return sortTasks(
      filtered.toList(),
      sortOption ?? _settings.sortOption,
    );
  }

  List<TaskItem> tasksForList(
    String? listId, {
    bool? includeCompleted,
    TaskSortOption? sortOption,
    String? query,
    TaskPriority? priorityFilter,
    String? tagFilterId,
  }) {
    final showDone = includeCompleted ?? showCompleted;
    final filtered = _applySearchAndFilters(
      _tasks.where((task) {
        if (task.listId != listId) return false;
        return showDone || !task.isCompleted;
      }),
      query: query,
      priorityFilter: priorityFilter,
      tagFilterId: tagFilterId,
    );
    return sortTasks(filtered.toList(), sortOption ?? _settings.sortOption);
  }

  List<TaskItem> tasksForTag(
    String tagId, {
    bool? includeCompleted,
    TaskSortOption? sortOption,
    String? query,
  }) {
    final showDone = includeCompleted ?? showCompleted;
    final filtered = _applySearchAndFilters(
      _tasks.where((task) {
        if (!task.tagIds.contains(tagId)) return false;
        return showDone || !task.isCompleted;
      }),
      query: query,
    );
    return sortTasks(filtered.toList(), sortOption ?? _settings.sortOption);
  }

  List<TaskItem> tasksForDate(DateTime date, {bool includeCompleted = true}) {
    final filtered = _tasks.where((task) {
      if (!task.isDueOnDate(date)) return false;
      return includeCompleted || !task.isCompleted;
    }).toList();
    return sortTasks(filtered, _settings.sortOption);
  }

  List<TaskItem> searchAllTasks(String query) {
    final filtered = _applySearchAndFilters(_tasks, query: query);
    return sortTasks(filtered.toList(), _settings.sortOption);
  }

  Iterable<TaskItem> _applySearchAndFilters(
    Iterable<TaskItem> source, {
    String? query,
    TaskPriority? priorityFilter,
    String? tagFilterId,
  }) {
    final effectiveQuery = (query ?? _searchQuery).trim().toLowerCase();
    final effectivePriority = priorityFilter ?? _filterPriority;
    final effectiveTagId = tagFilterId ?? _filterTagId;

    return source.where((task) {
      if (effectivePriority != null && task.priority != effectivePriority) {
        return false;
      }
      if (effectiveTagId != null && !task.tagIds.contains(effectiveTagId)) {
        return false;
      }
      if (effectiveQuery.isNotEmpty) {
        final inTitle = task.title.toLowerCase().contains(effectiveQuery);
        final inNotes = task.notes.toLowerCase().contains(effectiveQuery);
        final inSubtasks = task.subtasks.any(
          (s) => s.title.toLowerCase().contains(effectiveQuery),
        );
        final inList =
            (findList(task.listId)?.name.toLowerCase() ?? 'inbox').contains(
          effectiveQuery,
        );
        final inTags = tagsForTask(task).any(
          (tag) => tag.name.toLowerCase().contains(effectiveQuery),
        );
        if (!inTitle && !inNotes && !inSubtasks && !inList && !inTags) {
          return false;
        }
      }
      return true;
    });
  }

  List<TaskItem> sortTasks(List<TaskItem> items, TaskSortOption option) {
    final now = DateTime.now();
    final sorted = List<TaskItem>.of(items);
    sorted.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      if (a.isCompleted && b.isCompleted) {
        final aDone = a.completedAt ?? a.updatedAt;
        final bDone = b.completedAt ?? b.updatedAt;
        return bDone.compareTo(aDone);
      }

      switch (option) {
        case TaskSortOption.smart:
          final aOverdue = a.isOverdue(now);
          final bOverdue = b.isOverdue(now);
          if (aOverdue != bOverdue) return aOverdue ? -1 : 1;

          final dueCmp = _compareNullableDate(a.dueAt, b.dueAt);
          if (dueCmp != 0) return dueCmp;

          final prioCmp = b.priority.value.compareTo(a.priority.value);
          if (prioCmp != 0) return prioCmp;

          if (a.isFlagged != b.isFlagged) return a.isFlagged ? -1 : 1;
          return a.sortOrder.compareTo(b.sortOrder);

        case TaskSortOption.dueDate:
          final dueCmp = _compareNullableDate(a.dueAt, b.dueAt);
          if (dueCmp != 0) return dueCmp;
          return b.priority.value.compareTo(a.priority.value);

        case TaskSortOption.priority:
          final prioCmp = b.priority.value.compareTo(a.priority.value);
          if (prioCmp != 0) return prioCmp;
          return _compareNullableDate(a.dueAt, b.dueAt);

        case TaskSortOption.title:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());

        case TaskSortOption.createdAt:
          return b.createdAt.compareTo(a.createdAt);
      }
    });
    return sorted;
  }

  static int _compareNullableDate(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return a.compareTo(b);
  }

  // ---------------------------------------------------------------------------
  // Search, Filters & Selection Mode
  // ---------------------------------------------------------------------------

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterPriority(TaskPriority? priority) {
    _filterPriority = priority;
    notifyListeners();
  }

  void setFilterTag(String? tagId) {
    _filterTagId = tagId;
    notifyListeners();
  }

  void setShowCompleted(bool value) {
    _hasCustomShowCompleted = true;
    _showCompletedOverride = value;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _filterPriority = null;
    _filterTagId = null;
    notifyListeners();
  }

  void enterSelectionMode([String? initialTaskId]) {
    _selectionMode = true;
    if (initialTaskId != null) {
      _selectedTaskIds.add(initialTaskId);
    }
    notifyListeners();
  }

  void exitSelectionMode() {
    _selectionMode = false;
    _selectedTaskIds.clear();
    notifyListeners();
  }

  void toggleTaskSelection(String taskId) {
    if (_selectedTaskIds.contains(taskId)) {
      _selectedTaskIds.remove(taskId);
      if (_selectedTaskIds.isEmpty) {
        _selectionMode = false;
      }
    } else {
      _selectionMode = true;
      _selectedTaskIds.add(taskId);
    }
    notifyListeners();
  }

  void selectAllVisible(List<TaskItem> visibleTasks) {
    _selectionMode = true;
    _selectedTaskIds.addAll(visibleTasks.map((t) => t.id));
    notifyListeners();
  }

  void dismissUndo() {
    if (_pendingUndo == null) return;
    _pendingUndo = null;
    notifyListeners();
  }

  Future<void> performUndo() async {
    final action = _pendingUndo;
    if (action == null) return;
    _pendingUndo = null;
    notifyListeners();
    await action.onUndo();
  }

  // ---------------------------------------------------------------------------
  // Task CRUD & Recurrence
  // ---------------------------------------------------------------------------

  Future<TaskItem> saveTask(TaskItem task) async {
    final now = DateTime.now();
    final exists = _tasks.any((t) => t.id == task.id);
    final normalized = task.copyWith(
      sortOrder: exists ? task.sortOrder : _tasks.length,
      updatedAt: now,
    );
    await _db.upsertTask(normalized);
    await reload();
    return normalized;
  }

  Future<TaskItem> createQuickTask({
    required String title,
    String notes = '',
    String? listId,
    DateTime? dueAt,
    bool hasDueTime = false,
    TaskPriority? priority,
    bool isFlagged = false,
    RecurrenceRule recurrence = RecurrenceRule.none,
    List<String> tagIds = const [],
    List<String> subtaskTitles = const [],
    int? estimatedMinutes,
  }) async {
    final now = DateTime.now();
    final taskId = newId();
    final subtasks = [
      for (var i = 0; i < subtaskTitles.length; i++)
        if (subtaskTitles[i].trim().isNotEmpty)
          SubtaskItem(
            id: newId(),
            taskId: taskId,
            title: subtaskTitles[i].trim(),
            sortOrder: i,
            createdAt: now,
          ),
    ];

    final task = TaskItem(
      id: taskId,
      listId: listId ?? _settings.defaultListId,
      title: title.trim(),
      notes: notes.trim(),
      isFlagged: isFlagged,
      priority: priority ?? _settings.defaultPriority,
      dueAt: dueAt,
      hasDueTime: hasDueTime && dueAt != null,
      recurrence: recurrence,
      estimatedMinutes: estimatedMinutes,
      sortOrder: _tasks.length,
      createdAt: now,
      updatedAt: now,
      subtasks: subtasks,
      tagIds: tagIds,
    );

    return saveTask(task);
  }

  Future<void> toggleTaskCompletion(TaskItem task) async {
    final now = DateTime.now();
    final completing = !task.isCompleted;
    final previousTask = task;

    final updated = task.copyWith(
      isCompleted: completing,
      completedAt: completing ? now : null,
      updatedAt: now,
    );
    await _db.upsertTask(updated);

    TaskItem? generatedNextTask;
    if (completing && task.recurrence != RecurrenceRule.none) {
      final nextDue = task.recurrence.nextOccurrence(task.dueAt, now: now);
      if (nextDue != null) {
        final nextId = newId();
        final resetSubtasks = [
          for (var i = 0; i < task.subtasks.length; i++)
            SubtaskItem(
              id: newId(),
              taskId: nextId,
              title: task.subtasks[i].title,
              isCompleted: false,
              sortOrder: i,
              createdAt: now,
            ),
        ];

        DateTime? nextReminder;
        if (task.reminderAt != null && task.dueAt != null) {
          final offset = task.dueAt!.difference(task.reminderAt!);
          nextReminder = nextDue.subtract(offset);
        }

        generatedNextTask = TaskItem(
          id: nextId,
          listId: task.listId,
          title: task.title,
          notes: task.notes,
          isFlagged: task.isFlagged,
          priority: task.priority,
          dueAt: nextDue,
          hasDueTime: task.hasDueTime,
          reminderAt: nextReminder,
          recurrence: task.recurrence,
          estimatedMinutes: task.estimatedMinutes,
          sortOrder: _tasks.length + 1,
          createdAt: now,
          updatedAt: now,
          subtasks: resetSubtasks,
          tagIds: task.tagIds,
        );
        await _db.upsertTask(generatedNextTask);
      }
    }

    _pendingUndo = UndoAction(
      id: newId(),
      message: completing
          ? (generatedNextTask != null
              ? 'Completed & scheduled next occurrence'
              : 'Completed "${task.title}"')
          : 'Reopened "${task.title}"',
      onUndo: () async {
        await _db.upsertTask(previousTask);
        if (generatedNextTask != null) {
          await _db.deleteTask(generatedNextTask.id);
        }
        await reload();
      },
    );

    await reload();
  }

  Future<void> toggleTaskFlag(TaskItem task) async {
    final updated = task.copyWith(
      isFlagged: !task.isFlagged,
      updatedAt: DateTime.now(),
    );
    await _db.upsertTask(updated);
    await reload();
  }

  Future<void> rescheduleTask(TaskItem task, DateTime? dueAt,
      {bool hasDueTime = false}) async {
    final updated = task.copyWith(
      dueAt: dueAt,
      hasDueTime: dueAt != null && hasDueTime,
      updatedAt: DateTime.now(),
    );
    await _db.upsertTask(updated);
    await reload();
  }

  Future<void> toggleSubtask(TaskItem task, SubtaskItem subtask) async {
    final updatedSubtasks = task.subtasks
        .map(
          (item) => item.id == subtask.id
              ? item.copyWith(isCompleted: !item.isCompleted)
              : item,
        )
        .toList();
    final updated = task.copyWith(
      subtasks: updatedSubtasks,
      updatedAt: DateTime.now(),
    );
    await _db.upsertTask(updated);
    await reload();
  }

  Future<void> deleteTask(TaskItem task) async {
    await _db.deleteTask(task.id);
    _pendingUndo = UndoAction(
      id: newId(),
      message: 'Deleted "${task.title}"',
      onUndo: () async {
        await _db.upsertTask(task);
        await reload();
      },
    );
    await reload();
  }

  Future<void> duplicateTask(TaskItem task) async {
    final now = DateTime.now();
    final copyId = newId();
    final copySubtasks = [
      for (var i = 0; i < task.subtasks.length; i++)
        SubtaskItem(
          id: newId(),
          taskId: copyId,
          title: task.subtasks[i].title,
          isCompleted: false,
          sortOrder: i,
          createdAt: now,
        ),
    ];
    final duplicated = TaskItem(
      id: copyId,
      listId: task.listId,
      title: '${task.title} (Copy)',
      notes: task.notes,
      isFlagged: task.isFlagged,
      priority: task.priority,
      dueAt: task.dueAt,
      hasDueTime: task.hasDueTime,
      recurrence: task.recurrence,
      estimatedMinutes: task.estimatedMinutes,
      sortOrder: _tasks.length,
      createdAt: now,
      updatedAt: now,
      subtasks: copySubtasks,
      tagIds: task.tagIds,
    );
    await saveTask(duplicated);
  }

  Future<void> clearCompletedTasks() async {
    final removed = _tasks.where((t) => t.isCompleted).toList();
    if (removed.isEmpty) return;

    await _db.clearCompletedTasks();
    _pendingUndo = UndoAction(
      id: newId(),
      message: 'Cleared ${removed.length} completed tasks',
      onUndo: () async {
        for (final item in removed) {
          await _db.upsertTask(item);
        }
        await reload();
      },
    );
    await reload();
  }

  // ---------------------------------------------------------------------------
  // Batch Operations (Multi-select)
  // ---------------------------------------------------------------------------

  Future<void> completeSelectedTasks() async {
    final selected = _tasks
        .where((t) => _selectedTaskIds.contains(t.id) && !t.isCompleted)
        .toList();
    if (selected.isEmpty) {
      exitSelectionMode();
      return;
    }
    final now = DateTime.now();
    for (final task in selected) {
      await _db.upsertTask(
        task.copyWith(
          isCompleted: true,
          completedAt: now,
          updatedAt: now,
        ),
      );
    }
    exitSelectionMode();
    await reload();
  }

  Future<void> deleteSelectedTasks() async {
    final removed =
        _tasks.where((t) => _selectedTaskIds.contains(t.id)).toList();
    if (removed.isEmpty) {
      exitSelectionMode();
      return;
    }
    await _db.deleteTasks(removed.map((e) => e.id).toList());
    exitSelectionMode();
    _pendingUndo = UndoAction(
      id: newId(),
      message: 'Deleted ${removed.length} tasks',
      onUndo: () async {
        for (final item in removed) {
          await _db.upsertTask(item);
        }
        await reload();
      },
    );
    await reload();
  }

  Future<void> moveSelectedTasksToList(String? listId) async {
    final now = DateTime.now();
    final selected = _tasks.where((t) => _selectedTaskIds.contains(t.id));
    for (final task in selected) {
      await _db.upsertTask(task.copyWith(listId: listId, updatedAt: now));
    }
    exitSelectionMode();
    await reload();
  }

  Future<void> rescheduleSelectedTasks(DateTime? dueAt) async {
    final now = DateTime.now();
    final selected = _tasks.where((t) => _selectedTaskIds.contains(t.id));
    for (final task in selected) {
      await _db.upsertTask(
        task.copyWith(
          dueAt: dueAt,
          hasDueTime: false,
          updatedAt: now,
        ),
      );
    }
    exitSelectionMode();
    await reload();
  }

  Future<void> setSelectedTasksPriority(TaskPriority priority) async {
    final now = DateTime.now();
    final selected = _tasks.where((t) => _selectedTaskIds.contains(t.id));
    for (final task in selected) {
      await _db.upsertTask(task.copyWith(priority: priority, updatedAt: now));
    }
    exitSelectionMode();
    await reload();
  }

  // ---------------------------------------------------------------------------
  // Lists & Tags CRUD
  // ---------------------------------------------------------------------------

  Future<TaskList> saveList({
    String? id,
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final now = DateTime.now();
    final existing = id == null ? null : findList(id);
    final list = TaskList(
      id: existing?.id ?? newId(),
      name: name.trim(),
      iconKey: iconKey,
      colorValue: colorValue,
      sortOrder: existing?.sortOrder ?? _lists.length,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _db.upsertList(list);
    await reload();
    return list;
  }

  Future<void> deleteList(TaskList list) async {
    await _db.deleteList(list.id);
    if (_settings.defaultListId == list.id) {
      await updateSettings(_settings.copyWith(defaultListId: null));
    }
    await reload();
  }

  Future<TaskTag> saveTag({
    String? id,
    required String name,
    required int colorValue,
  }) async {
    final existing = id == null ? null : findTag(id);
    final tag = TaskTag(
      id: existing?.id ?? newId(),
      name: name.trim(),
      colorValue: colorValue,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    await _db.upsertTag(tag);
    await reload();
    return tag;
  }

  Future<void> deleteTag(TaskTag tag) async {
    if (_filterTagId == tag.id) {
      _filterTagId = null;
    }
    await _db.deleteTag(tag.id);
    await reload();
  }

  // ---------------------------------------------------------------------------
  // Focus Timer Sessions
  // ---------------------------------------------------------------------------

  Future<void> recordFocusSession({
    String? taskId,
    required int durationMinutes,
  }) async {
    if (durationMinutes <= 0) return;
    final session = FocusSession(
      id: newId(),
      taskId: taskId,
      durationMinutes: durationMinutes,
      completedAt: DateTime.now(),
    );
    await _db.recordFocusSession(session);
    await reload();
  }

  // ---------------------------------------------------------------------------
  // Settings & Local Database Tools
  // ---------------------------------------------------------------------------

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    await _settingsRepo.saveSettings(updated);
    notifyListeners();
  }

  Future<DatabaseStats> getDatabaseStats() => _db.getDatabaseStats();

  Future<String> exportBackupJson() => _db.exportBackupJson();

  Future<void> importBackupJson(String json) async {
    await _db.importBackupJson(json);
    await reload();
  }

  Future<void> loadStarterSampleData() async {
    await _db.resetAllData();
    await _db.seedInitialData(DatabaseSeed.buildStarterSnapshot());
    await _settingsRepo.markSeededInitialData(true);
    await reload();
  }

  Future<void> resetAllData() async {
    await _db.resetAllData();
    await _settingsRepo.markSeededInitialData(true);
    await reload();
  }

  // ---------------------------------------------------------------------------
  // Productivity Analytics (Computed from SQLite timestamps)
  // ---------------------------------------------------------------------------

  int get completedTodayCount {
    final now = DateTime.now();
    return _tasks
        .where(
          (t) =>
              t.isCompleted &&
              t.completedAt != null &&
              _isSameDay(t.completedAt!, now),
        )
        .length;
  }

  int get completedThisWeekCount {
    final now = DateTime.now();
    final weekAgo = DateTime(now.year, now.month, now.day - 6);
    return _tasks
        .where(
          (t) =>
              t.isCompleted &&
              t.completedAt != null &&
              !t.completedAt!.isBefore(weekAgo),
        )
        .length;
  }

  double get overallCompletionRate {
    if (_tasks.isEmpty) return 0;
    return completedCount / _tasks.length;
  }

  int get totalFocusMinutesThisWeek {
    final now = DateTime.now();
    final weekAgo = DateTime(now.year, now.month, now.day - 6);
    var total = 0;
    for (final session in _focusSessions) {
      if (!session.completedAt.isBefore(weekAgo)) {
        total += session.durationMinutes;
      }
    }
    return total;
  }

  int get totalFocusMinutesAllTime {
    var total = 0;
    for (final session in _focusSessions) {
      total += session.durationMinutes;
    }
    return total;
  }

  int get currentStreakDays {
    final completedDays = <DateTime>{};
    for (final task in _tasks) {
      if (task.isCompleted && task.completedAt != null) {
        final d = task.completedAt!;
        completedDays.add(DateTime(d.year, d.month, d.day));
      }
    }
    if (completedDays.isEmpty) return 0;

    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!completedDays.contains(cursor)) {
      final yesterday = cursor.subtract(const Duration(days: 1));
      if (!completedDays.contains(yesterday)) return 0;
      cursor = yesterday;
    }

    var streak = 0;
    while (completedDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  List<DailyCompletionStat> dailyCompletionsLast7Days() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));
      final done = _tasks
          .where(
            (t) =>
                t.isCompleted &&
                t.completedAt != null &&
                _isSameDay(t.completedAt!, date),
          )
          .length;
      var focusMins = 0;
      for (final session in _focusSessions) {
        if (_isSameDay(session.completedAt, date)) {
          focusMins += session.durationMinutes;
        }
      }
      return DailyCompletionStat(
        date: date,
        completedCount: done,
        focusMinutes: focusMins,
      );
    });
  }

  List<ProjectBreakdownStat> projectBreakdown() {
    final stats = <ProjectBreakdownStat>[];
    for (final list in _lists) {
      final listTasks = _tasks.where((t) => t.listId == list.id).toList();
      final open = listTasks.where((t) => !t.isCompleted).length;
      final done = listTasks.where((t) => t.isCompleted).length;
      stats.add(
        ProjectBreakdownStat(
          label: list.name,
          colorValue: list.colorValue,
          openCount: open,
          completedCount: done,
        ),
      );
    }
    final inboxTasks = _tasks.where((t) => t.listId == null).toList();
    if (inboxTasks.isNotEmpty) {
      stats.add(
        ProjectBreakdownStat(
          label: 'Inbox',
          colorValue: 0xFF8E8E93,
          openCount: inboxTasks.where((t) => !t.isCompleted).length,
          completedCount: inboxTasks.where((t) => t.isCompleted).length,
        ),
      );
    }
    return stats;
  }

  Map<TaskPriority, int> openPriorityBreakdown() {
    final counts = <TaskPriority, int>{
      for (final p in TaskPriority.values) p: 0,
    };
    for (final task in _tasks) {
      if (!task.isCompleted) {
        counts[task.priority] = (counts[task.priority] ?? 0) + 1;
      }
    }
    return counts;
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  void dispose() {
    _db.close();
    super.dispose();
  }
}
