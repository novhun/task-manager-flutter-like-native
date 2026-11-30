/// Recorded focus/Pomodoro session persisted locally in SQLite.
class FocusSession {
  const FocusSession({
    required this.id,
    required this.durationMinutes,
    required this.completedAt,
    this.taskId,
  });

  final String id;
  final String? taskId;
  final int durationMinutes;
  final DateTime completedAt;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'task_id': taskId,
      'duration_minutes': durationMinutes,
      'completed_at': completedAt.millisecondsSinceEpoch,
    };
  }

  factory FocusSession.fromMap(Map<String, Object?> map) {
    return FocusSession(
      id: map['id'] as String,
      taskId: map['task_id'] as String?,
      durationMinutes: (map['duration_minutes'] as num).toInt(),
      completedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['completed_at'] as num).toInt(),
      ),
    );
  }
}
