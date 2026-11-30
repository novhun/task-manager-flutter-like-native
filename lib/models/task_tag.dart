/// Label/tag attachable to any number of tasks.
class TaskTag {
  const TaskTag({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.createdAt,
  });

  final String id;
  final String name;
  final int colorValue;
  final DateTime createdAt;

  TaskTag copyWith({
    String? id,
    String? name,
    int? colorValue,
    DateTime? createdAt,
  }) {
    return TaskTag(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'color_value': colorValue,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory TaskTag.fromMap(Map<String, Object?> map) {
    return TaskTag(
      id: map['id'] as String,
      name: map['name'] as String,
      colorValue: (map['color_value'] as num).toInt(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as num).toInt(),
      ),
    );
  }
}
