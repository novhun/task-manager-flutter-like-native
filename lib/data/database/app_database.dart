import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../models/focus_session.dart';
import '../../models/subtask_item.dart';
import '../../models/task_item.dart';
import '../../models/task_list.dart';
import '../../models/task_tag.dart';
import 'desktop_sqlite_init.dart';

/// Snapshot returned from [AppDatabase.fetchSnapshot].
class DatabaseSnapshot {
  const DatabaseSnapshot({
    required this.lists,
    required this.tasks,
    required this.tags,
    required this.focusSessions,
  });

  final List<TaskList> lists;
  final List<TaskItem> tasks;
  final List<TaskTag> tags;
  final List<FocusSession> focusSessions;
}

/// Summary statistics for the local SQLite database.
class DatabaseStats {
  const DatabaseStats({
    required this.listCount,
    required this.taskCount,
    required this.subtaskCount,
    required this.tagCount,
    required this.focusSessionCount,
    required this.databasePath,
    required this.fileSizeBytes,
  });

  final int listCount;
  final int taskCount;
  final int subtaskCount;
  final int tagCount;
  final int focusSessionCount;
  final String databasePath;
  final int fileSizeBytes;
}

/// Local SQLite database powered by `sqflite`.
class AppDatabase {
  AppDatabase({
    DatabaseFactory? databaseFactoryOverride,
    this.overridePath,
  }) : _databaseFactoryOverride = databaseFactoryOverride;

  static const int _schemaVersion = 1;
  static const String _dbFileName = 'task_manager_v1.db';

  final DatabaseFactory? _databaseFactoryOverride;
  final String? overridePath;

  Database? _db;
  String? _resolvedPath;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    return _open();
  }

  Future<Database> _open() async {
    if (_databaseFactoryOverride == null) {
      await ensureDesktopSqliteInitialized();
    }
    final factory = _databaseFactoryOverride ?? databaseFactory;
    final dbPath = overridePath ?? await resolveLocalDatabasePath(_dbFileName);
    _resolvedPath = dbPath;

    _db = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON;');
        },
        onCreate: _onCreate,
      ),
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE task_lists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        list_id TEXT REFERENCES task_lists(id) ON DELETE SET NULL,
        title TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        is_completed INTEGER NOT NULL DEFAULT 0,
        is_flagged INTEGER NOT NULL DEFAULT 0,
        priority INTEGER NOT NULL DEFAULT 0,
        due_at INTEGER,
        has_due_time INTEGER NOT NULL DEFAULT 0,
        reminder_at INTEGER,
        recurrence_rule TEXT NOT NULL DEFAULT 'none',
        estimated_minutes INTEGER,
        actual_minutes INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        completed_at INTEGER,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE subtasks (
        id TEXT PRIMARY KEY,
        task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        color_value INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE task_tags (
        task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
        tag_id TEXT NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
        PRIMARY KEY (task_id, tag_id)
      );
    ''');

    await db.execute('''
      CREATE TABLE focus_sessions (
        id TEXT PRIMARY KEY,
        task_id TEXT REFERENCES tasks(id) ON DELETE SET NULL,
        duration_minutes INTEGER NOT NULL,
        completed_at INTEGER NOT NULL
      );
    ''');

    await db.execute('CREATE INDEX idx_tasks_list_id ON tasks(list_id);');
    await db.execute('CREATE INDEX idx_tasks_due_at ON tasks(due_at);');
    await db.execute(
      'CREATE INDEX idx_tasks_is_completed ON tasks(is_completed);',
    );
    await db.execute(
      'CREATE INDEX idx_subtasks_task_id ON subtasks(task_id);',
    );
    await db.execute(
      'CREATE INDEX idx_focus_completed_at ON focus_sessions(completed_at);',
    );
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  Future<DatabaseSnapshot> fetchSnapshot() async {
    final db = await database;
    final listRows = await db.query(
      'task_lists',
      orderBy: 'sort_order ASC, created_at ASC',
    );
    final taskRows = await db.query(
      'tasks',
      orderBy: 'sort_order ASC, created_at DESC',
    );
    final subtaskRows = await db.query(
      'subtasks',
      orderBy: 'sort_order ASC, created_at ASC',
    );
    final tagRows = await db.query('tags', orderBy: 'name COLLATE NOCASE ASC');
    final taskTagRows = await db.query('task_tags');
    final focusRows = await db.query(
      'focus_sessions',
      orderBy: 'completed_at DESC',
    );

    final subtasksByTask = <String, List<SubtaskItem>>{};
    for (final row in subtaskRows) {
      final item = SubtaskItem.fromMap(row);
      subtasksByTask.putIfAbsent(item.taskId, () => []).add(item);
    }

    final tagsByTask = <String, List<String>>{};
    for (final row in taskTagRows) {
      final taskId = row['task_id'] as String;
      final tagId = row['tag_id'] as String;
      tagsByTask.putIfAbsent(taskId, () => []).add(tagId);
    }

    final lists = listRows.map(TaskList.fromMap).toList();
    final tasks = taskRows.map((row) {
      final taskId = row['id'] as String;
      return TaskItem.fromMap(
        row,
        subtasks: List.unmodifiable(subtasksByTask[taskId] ?? const []),
        tagIds: List.unmodifiable(tagsByTask[taskId] ?? const []),
      );
    }).toList();
    final tags = tagRows.map(TaskTag.fromMap).toList();
    final focusSessions = focusRows.map(FocusSession.fromMap).toList();

    return DatabaseSnapshot(
      lists: lists,
      tasks: tasks,
      tags: tags,
      focusSessions: focusSessions,
    );
  }

  Future<void> upsertList(TaskList list) async {
    final db = await database;
    await db.insert(
      'task_lists',
      list.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteList(String listId) async {
    final db = await database;
    await db.delete('task_lists', where: 'id = ?', whereArgs: [listId]);
  }

  Future<void> upsertTask(TaskItem task) async {
    final db = await database;
    await db.transaction((txn) async {
      await _upsertTaskInTxn(txn, task);
    });
  }

  Future<void> _upsertTaskInTxn(Transaction txn, TaskItem task) async {
    await txn.insert(
      'tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await txn.delete('subtasks', where: 'task_id = ?', whereArgs: [task.id]);
    for (var i = 0; i < task.subtasks.length; i++) {
      final subtask = task.subtasks[i].copyWith(
        taskId: task.id,
        sortOrder: i,
      );
      await txn.insert(
        'subtasks',
        subtask.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await txn.delete('task_tags', where: 'task_id = ?', whereArgs: [task.id]);
    for (final tagId in task.tagIds.toSet()) {
      await txn.insert(
        'task_tags',
        {'task_id': task.id, 'tag_id': tagId},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<void> deleteTask(String taskId) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [taskId]);
  }

  Future<void> deleteTasks(List<String> taskIds) async {
    if (taskIds.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final id in taskIds) {
        await txn.delete('tasks', where: 'id = ?', whereArgs: [id]);
      }
    });
  }

  Future<void> toggleSubtask(String subtaskId, bool isCompleted) async {
    final db = await database;
    await db.update(
      'subtasks',
      {'is_completed': isCompleted ? 1 : 0},
      where: 'id = ?',
      whereArgs: [subtaskId],
    );
  }

  Future<void> upsertTag(TaskTag tag) async {
    final db = await database;
    await db.insert(
      'tags',
      tag.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTag(String tagId) async {
    final db = await database;
    await db.delete('tags', where: 'id = ?', whereArgs: [tagId]);
  }

  Future<void> recordFocusSession(FocusSession session) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'focus_sessions',
        session.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (session.taskId != null) {
        await txn.rawUpdate(
          'UPDATE tasks SET actual_minutes = actual_minutes + ?, updated_at = ? WHERE id = ?',
          [
            session.durationMinutes,
            session.completedAt.millisecondsSinceEpoch,
            session.taskId,
          ],
        );
      }
    });
  }

  Future<void> clearCompletedTasks() async {
    final db = await database;
    await db.delete('tasks', where: 'is_completed = 1');
  }

  Future<void> resetAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('task_tags');
      await txn.delete('subtasks');
      await txn.delete('focus_sessions');
      await txn.delete('tasks');
      await txn.delete('tags');
      await txn.delete('task_lists');
    });
  }

  Future<void> seedInitialData(DatabaseSnapshot snapshot) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final list in snapshot.lists) {
        await txn.insert(
          'task_lists',
          list.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final tag in snapshot.tags) {
        await txn.insert(
          'tags',
          tag.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final task in snapshot.tasks) {
        await _upsertTaskInTxn(txn, task);
      }
      for (final session in snapshot.focusSessions) {
        await txn.insert(
          'focus_sessions',
          session.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<String> exportBackupJson() async {
    final snapshot = await fetchSnapshot();
    final payload = {
      'schemaVersion': _schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'lists': snapshot.lists.map((e) => e.toMap()).toList(),
      'tags': snapshot.tags.map((e) => e.toMap()).toList(),
      'tasks': snapshot.tasks.map((task) {
        return {
          ...task.toMap(),
          'subtasks': task.subtasks.map((s) => s.toMap()).toList(),
          'tag_ids': task.tagIds,
        };
      }).toList(),
      'focusSessions': snapshot.focusSessions.map((e) => e.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup JSON object.');
    }

    final listsRaw = decoded['lists'];
    final tagsRaw = decoded['tags'];
    final tasksRaw = decoded['tasks'];
    final focusRaw = decoded['focusSessions'];

    if (listsRaw is! List || tagsRaw is! List || tasksRaw is! List) {
      throw const FormatException(
        'Backup JSON is missing required lists, tags, or tasks arrays.',
      );
    }

    final lists = listsRaw
        .map((e) => TaskList.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
    final tags = tagsRaw
        .map((e) => TaskTag.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
    final tasks = tasksRaw.map((raw) {
      final map = Map<String, Object?>.from(raw as Map);
      final subtasksList = (map['subtasks'] as List? ?? const [])
          .map((s) => SubtaskItem.fromMap(Map<String, Object?>.from(s as Map)))
          .toList();
      final tagIdsList = (map['tag_ids'] as List? ?? const [])
          .map((id) => id.toString())
          .toList();
      return TaskItem.fromMap(map, subtasks: subtasksList, tagIds: tagIdsList);
    }).toList();
    final focusSessions = (focusRaw is List ? focusRaw : const [])
        .map((e) => FocusSession.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();

    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('task_tags');
      await txn.delete('subtasks');
      await txn.delete('focus_sessions');
      await txn.delete('tasks');
      await txn.delete('tags');
      await txn.delete('task_lists');

      for (final list in lists) {
        await txn.insert('task_lists', list.toMap());
      }
      for (final tag in tags) {
        await txn.insert('tags', tag.toMap());
      }
      for (final task in tasks) {
        await _upsertTaskInTxn(txn, task);
      }
      for (final session in focusSessions) {
        await txn.insert('focus_sessions', session.toMap());
      }
    });
  }

  Future<DatabaseStats> getDatabaseStats() async {
    final db = await database;
    final listCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM task_lists'),
        ) ??
        0;
    final taskCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM tasks'),
        ) ??
        0;
    final subtaskCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM subtasks'),
        ) ??
        0;
    final tagCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM tags'),
        ) ??
        0;
    final focusCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM focus_sessions'),
        ) ??
        0;

    var sizeBytes = 0;
    final path = _resolvedPath ?? '';
    if (path.isNotEmpty && path != inMemoryDatabasePath) {
      final file = File(path);
      if (await file.exists()) {
        sizeBytes = await file.length();
      }
    }

    return DatabaseStats(
      listCount: listCount,
      taskCount: taskCount,
      subtaskCount: subtaskCount,
      tagCount: tagCount,
      focusSessionCount: focusCount,
      databasePath: path,
      fileSizeBytes: sizeBytes,
    );
  }
}
