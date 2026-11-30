import '../../models/focus_session.dart';
import '../../models/recurrence_rule.dart';
import '../../models/subtask_item.dart';
import '../../models/task_item.dart';
import '../../models/task_list.dart';
import '../../models/task_priority.dart';
import '../../models/task_tag.dart';
import 'app_database.dart';

/// Builds starter projects, tags, tasks, subtasks, and focus history
/// so a fresh local install immediately showcases every feature cleanly.
class DatabaseSeed {
  const DatabaseSeed._();

  static DatabaseSnapshot buildStarterSnapshot([DateTime? clock]) {
    final now = clock ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final tomorrow = today.add(const Duration(days: 1));
    final inTwoDays = today.add(const Duration(days: 2));
    final inFourDays = today.add(const Duration(days: 4));

    const workListId = 'list-work';
    const personalListId = 'list-personal';
    const healthListId = 'list-health';
    const shoppingListId = 'list-shopping';
    const learningListId = 'list-learning';

    final lists = [
      TaskList(
        id: workListId,
        name: 'Work & Projects',
        iconKey: 'briefcase',
        colorValue: 0xFF007AFF,
        sortOrder: 0,
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now,
      ),
      TaskList(
        id: personalListId,
        name: 'Personal',
        iconKey: 'person',
        colorValue: 0xFF5856D6,
        sortOrder: 1,
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now,
      ),
      TaskList(
        id: healthListId,
        name: 'Health & Fitness',
        iconKey: 'heart',
        colorValue: 0xFFFF2D55,
        sortOrder: 2,
        createdAt: now.subtract(const Duration(days: 9)),
        updatedAt: now,
      ),
      TaskList(
        id: shoppingListId,
        name: 'Shopping',
        iconKey: 'cart',
        colorValue: 0xFFFF9500,
        sortOrder: 3,
        createdAt: now.subtract(const Duration(days: 8)),
        updatedAt: now,
      ),
      TaskList(
        id: learningListId,
        name: 'Learning',
        iconKey: 'book',
        colorValue: 0xFF34C759,
        sortOrder: 4,
        createdAt: now.subtract(const Duration(days: 7)),
        updatedAt: now,
      ),
    ];

    final tags = [
      TaskTag(
        id: 'tag-deep-work',
        name: 'Deep Work',
        colorValue: 0xFF5856D6,
        createdAt: now,
      ),
      TaskTag(
        id: 'tag-quick-win',
        name: 'Quick Win',
        colorValue: 0xFF34C759,
        createdAt: now,
      ),
      TaskTag(
        id: 'tag-meeting',
        name: 'Meeting',
        colorValue: 0xFF007AFF,
        createdAt: now,
      ),
      TaskTag(
        id: 'tag-errand',
        name: 'Errand',
        colorValue: 0xFFFF9500,
        createdAt: now,
      ),
      TaskTag(
        id: 'tag-priority',
        name: 'Must Do',
        colorValue: 0xFFFF3B30,
        createdAt: now,
      ),
    ];

    final tasks = [
      TaskItem(
        id: 'task-1',
        listId: workListId,
        title: 'Finalize Q4 product roadmap & milestone review',
        notes:
            'Share engineering capacity estimates and highlight top 3 customer priorities.',
        isFlagged: true,
        priority: TaskPriority.high,
        dueAt: DateTime(today.year, today.month, today.day, 14, 0),
        hasDueTime: true,
        recurrence: RecurrenceRule.none,
        estimatedMinutes: 45,
        actualMinutes: 25,
        sortOrder: 0,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now,
        tagIds: const ['tag-deep-work', 'tag-priority'],
        subtasks: [
          SubtaskItem(
            id: 'sub-1a',
            taskId: 'task-1',
            title: 'Audit backlog items from sprint retro',
            isCompleted: true,
            sortOrder: 0,
            createdAt: now,
          ),
          SubtaskItem(
            id: 'sub-1b',
            taskId: 'task-1',
            title: 'Confirm release dates with design & QA',
            isCompleted: true,
            sortOrder: 1,
            createdAt: now,
          ),
          SubtaskItem(
            id: 'sub-1c',
            taskId: 'task-1',
            title: 'Export summary deck for leadership sync',
            isCompleted: false,
            sortOrder: 2,
            createdAt: now,
          ),
        ],
      ),
      TaskItem(
        id: 'task-2',
        listId: workListId,
        title: '1:1 design feedback sync with mobile team',
        notes: 'Verify native iOS sheet transitions and Android M3 spacing.',
        priority: TaskPriority.medium,
        dueAt: DateTime(today.year, today.month, today.day, 16, 30),
        hasDueTime: true,
        estimatedMinutes: 30,
        sortOrder: 1,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now,
        tagIds: const ['tag-meeting'],
      ),
      TaskItem(
        id: 'task-3',
        listId: healthListId,
        title: 'Evening 5km run & mobility stretching',
        notes: 'Keep pace steady in zone 2 and log recovery metrics.',
        isFlagged: true,
        priority: TaskPriority.medium,
        dueAt: DateTime(today.year, today.month, today.day, 18, 30),
        hasDueTime: true,
        recurrence: RecurrenceRule.daily,
        estimatedMinutes: 40,
        sortOrder: 2,
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now,
        tagIds: const ['tag-quick-win'],
      ),
      TaskItem(
        id: 'task-4',
        listId: personalListId,
        title: 'Renew passport & check travel insurance coverage',
        notes: 'Bring printed confirmation and two passport photos.',
        isFlagged: true,
        priority: TaskPriority.urgent,
        dueAt: yesterday,
        hasDueTime: false,
        estimatedMinutes: 30,
        sortOrder: 3,
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now,
        tagIds: const ['tag-errand', 'tag-priority'],
      ),
      TaskItem(
        id: 'task-5',
        listId: shoppingListId,
        title: 'Weekly fresh groceries & espresso beans',
        notes: 'Don’t forget oat milk, avocados, and sparkling water.',
        priority: TaskPriority.low,
        dueAt: tomorrow,
        hasDueTime: false,
        recurrence: RecurrenceRule.weekly,
        estimatedMinutes: 25,
        sortOrder: 4,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now,
        tagIds: const ['tag-errand'],
        subtasks: [
          SubtaskItem(
            id: 'sub-5a',
            taskId: 'task-5',
            title: 'Single-origin espresso roast',
            isCompleted: false,
            sortOrder: 0,
            createdAt: now,
          ),
          SubtaskItem(
            id: 'sub-5b',
            taskId: 'task-5',
            title: 'Fresh berries, spinach & Greek yogurt',
            isCompleted: false,
            sortOrder: 1,
            createdAt: now,
          ),
        ],
      ),
      TaskItem(
        id: 'task-6',
        listId: learningListId,
        title: 'Practice SQLite indexing & query optimization',
        notes: 'Review composite indices and write benchmark tests.',
        priority: TaskPriority.medium,
        dueAt: inTwoDays,
        hasDueTime: false,
        estimatedMinutes: 50,
        sortOrder: 5,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now,
        tagIds: const ['tag-deep-work'],
      ),
      TaskItem(
        id: 'task-7',
        listId: personalListId,
        title: 'Pay monthly utilities & internet bill',
        priority: TaskPriority.high,
        dueAt: inFourDays,
        hasDueTime: false,
        recurrence: RecurrenceRule.monthly,
        estimatedMinutes: 10,
        sortOrder: 6,
        createdAt: now.subtract(const Duration(days: 6)),
        updatedAt: now,
        tagIds: const ['tag-quick-win'],
      ),
      TaskItem(
        id: 'task-8',
        listId: null,
        title: 'Organize workspace desk & backup photos to SSD',
        notes: 'Quick weekend reset task sitting in Inbox.',
        priority: TaskPriority.none,
        estimatedMinutes: 20,
        sortOrder: 7,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now,
      ),
      // Historical completed tasks so Insights shows live activity immediately
      TaskItem(
        id: 'task-done-1',
        listId: workListId,
        title: 'Ship dark mode palette refinements',
        isCompleted: true,
        priority: TaskPriority.high,
        dueAt: today,
        completedAt: now.subtract(const Duration(hours: 2)),
        actualMinutes: 25,
        sortOrder: 8,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        tagIds: const ['tag-deep-work'],
      ),
      TaskItem(
        id: 'task-done-2',
        listId: healthListId,
        title: 'Morning hydration & 20-minute walk',
        isCompleted: true,
        priority: TaskPriority.low,
        dueAt: yesterday,
        completedAt: yesterday.add(const Duration(hours: 9)),
        actualMinutes: 20,
        sortOrder: 9,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: yesterday.add(const Duration(hours: 9)),
      ),
      TaskItem(
        id: 'task-done-3',
        listId: learningListId,
        title: 'Read Human Interface Guidelines: Modality',
        isCompleted: true,
        priority: TaskPriority.medium,
        dueAt: today.subtract(const Duration(days: 2)),
        completedAt: today.subtract(const Duration(days: 2, hours: -15)),
        actualMinutes: 30,
        sortOrder: 10,
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: today.subtract(const Duration(days: 2, hours: -15)),
      ),
    ];

    final focusSessions = [
      FocusSession(
        id: 'focus-1',
        taskId: 'task-1',
        durationMinutes: 25,
        completedAt: now.subtract(const Duration(hours: 3)),
      ),
      FocusSession(
        id: 'focus-2',
        taskId: 'task-done-1',
        durationMinutes: 25,
        completedAt: yesterday.add(const Duration(hours: 15)),
      ),
      FocusSession(
        id: 'focus-3',
        taskId: 'task-done-3',
        durationMinutes: 30,
        completedAt: today.subtract(const Duration(days: 2, hours: -16)),
      ),
    ];

    return DatabaseSnapshot(
      lists: lists,
      tasks: tasks,
      tags: tags,
      focusSessions: focusSessions,
    );
  }
}
