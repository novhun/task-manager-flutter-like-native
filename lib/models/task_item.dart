import 'recurrence_rule.dart';
import 'subtask_item.dart';
import 'task_priority.dart';

/// Core Task entity with hydrated subtasks and tag IDs.
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.listId,
    this.notes = '',
    this.isCompleted = false,
    this.isFlagged = false,
    this.priority = TaskPriority.none,
    this.dueAt,
    this.hasDueTime = false,
    this.reminderAt,
    this.recurrence = RecurrenceRule.none,
    this.estimatedMinutes,
    this.actualMinutes = 0,
    this.sortOrder = 0,
    this.completedAt,
    this.subtasks = const [],
    this.tagIds = const [],
  });

  final String id;
  final String? listId;
  final String title;
  final String notes;
  final bool isCompleted;
  final bool isFlagged;
  final TaskPriority priority;
  final DateTime? dueAt;
  final bool hasDueTime;
  final DateTime? reminderAt;
  final RecurrenceRule recurrence;
  final int? estimatedMinutes;
  final int actualMinutes;
  final int sortOrder;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<SubtaskItem> subtasks;
  final List<String> tagIds;

  int get completedSubtaskCount =>
      subtasks.where((item) => item.isCompleted).length;

  double get subtaskProgress =>
      subtasks.isEmpty ? 0 : completedSubtaskCount / subtasks.length;

  bool get hasSubtasks => subtasks.isNotEmpty;

  bool isOverdue([DateTime? reference]) {
    if (isCompleted || dueAt == null) return false;
    final now = reference ?? DateTime.now();
    if (hasDueTime) {
      return dueAt!.isBefore(now);
    }
    final todayStart = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueAt!.year, dueAt!.month, dueAt!.day);
    return dueDay.isBefore(todayStart);
  }

  bool isDueOnDate(DateTime date) {
    if (dueAt == null) return false;
    return dueAt!.year == date.year &&
        dueAt!.month == date.month &&
        dueAt!.day == date.day;
  }

  bool isDueToday([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    return isDueOnDate(now);
  }

  bool isDueTomorrow([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return isDueOnDate(tomorrow);
  }

  bool isDueWithinNextDays(int days, [DateTime? reference]) {
    if (dueAt == null) return false;
    final now = reference ?? DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + days + 1);
    final dueDay = DateTime(dueAt!.year, dueAt!.month, dueAt!.day);
    return !dueDay.isBefore(start) && dueDay.isBefore(end);
  }

  TaskItem copyWith({
    String? id,
    Object? listId = _sentinel,
    String? title,
    String? notes,
    bool? isCompleted,
    bool? isFlagged,
    TaskPriority? priority,
    Object? dueAt = _sentinel,
    bool? hasDueTime,
    Object? reminderAt = _sentinel,
    RecurrenceRule? recurrence,
    Object? estimatedMinutes = _sentinel,
    int? actualMinutes,
    int? sortOrder,
    Object? completedAt = _sentinel,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<SubtaskItem>? subtasks,
    List<String>? tagIds,
  }) {
    return TaskItem(
      id: id ?? this.id,
      listId: identical(listId, _sentinel) ? this.listId : listId as String?,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
      isFlagged: isFlagged ?? this.isFlagged,
      priority: priority ?? this.priority,
      dueAt: identical(dueAt, _sentinel) ? this.dueAt : dueAt as DateTime?,
      hasDueTime: hasDueTime ?? this.hasDueTime,
      reminderAt: identical(reminderAt, _sentinel)
          ? this.reminderAt
          : reminderAt as DateTime?,
      recurrence: recurrence ?? this.recurrence,
      estimatedMinutes: identical(estimatedMinutes, _sentinel)
          ? this.estimatedMinutes
          : estimatedMinutes as int?,
      actualMinutes: actualMinutes ?? this.actualMinutes,
      sortOrder: sortOrder ?? this.sortOrder,
      completedAt: identical(completedAt, _sentinel)
          ? this.completedAt
          : completedAt as DateTime?,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      subtasks: subtasks ?? this.subtasks,
      tagIds: tagIds ?? this.tagIds,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'list_id': listId,
      'title': title,
      'notes': notes,
      'is_completed': isCompleted ? 1 : 0,
      'is_flagged': isFlagged ? 1 : 0,
      'priority': priority.value,
      'due_at': dueAt?.millisecondsSinceEpoch,
      'has_due_time': hasDueTime ? 1 : 0,
      'reminder_at': reminderAt?.millisecondsSinceEpoch,
      'recurrence_rule': recurrence.storageKey,
      'estimated_minutes': estimatedMinutes,
      'actual_minutes': actualMinutes,
      'sort_order': sortOrder,
      'completed_at': completedAt?.millisecondsSinceEpoch,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory TaskItem.fromMap(
    Map<String, Object?> map, {
    List<SubtaskItem> subtasks = const [],
    List<String> tagIds = const [],
  }) {
    final dueAtMs = map['due_at'] as num?;
    final reminderAtMs = map['reminder_at'] as num?;
    final completedAtMs = map['completed_at'] as num?;

    return TaskItem(
      id: map['id'] as String,
      listId: map['list_id'] as String?,
      title: map['title'] as String,
      notes: (map['notes'] as String?) ?? '',
      isCompleted: ((map['is_completed'] as num?)?.toInt() ?? 0) == 1,
      isFlagged: ((map['is_flagged'] as num?)?.toInt() ?? 0) == 1,
      priority: TaskPriority.fromValue(
        (map['priority'] as num?)?.toInt() ?? 0,
      ),
      dueAt: dueAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(dueAtMs.toInt())
          : null,
      hasDueTime: ((map['has_due_time'] as num?)?.toInt() ?? 0) == 1,
      reminderAt: reminderAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(reminderAtMs.toInt())
          : null,
      recurrence: RecurrenceRule.fromKey(map['recurrence_rule'] as String?),
      estimatedMinutes: (map['estimated_minutes'] as num?)?.toInt(),
      actualMinutes: (map['actual_minutes'] as num?)?.toInt() ?? 0,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      completedAt: completedAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(completedAtMs.toInt())
          : null,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as num).toInt(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['updated_at'] as num).toInt(),
      ),
      subtasks: subtasks,
      tagIds: tagIds,
    );
  }
}

const Object _sentinel = Object();
