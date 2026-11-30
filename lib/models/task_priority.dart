import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Priority levels supported for tasks, mapped across iOS and Android UI.
enum TaskPriority {
  none(0),
  low(1),
  medium(2),
  high(3),
  urgent(4);

  const TaskPriority(this.value);

  final int value;

  static TaskPriority fromValue(int value) {
    return TaskPriority.values.firstWhere(
      (p) => p.value == value,
      orElse: () => TaskPriority.none,
    );
  }

  String get label {
    switch (this) {
      case TaskPriority.none:
        return 'None';
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
      case TaskPriority.urgent:
        return 'Urgent';
    }
  }

  String get shortSymbol {
    switch (this) {
      case TaskPriority.none:
        return '';
      case TaskPriority.low:
        return '!';
      case TaskPriority.medium:
        return '!!';
      case TaskPriority.high:
        return '!!!';
      case TaskPriority.urgent:
        return '!!!!';
    }
  }

  Color color({required bool isDark}) {
    switch (this) {
      case TaskPriority.none:
        return isDark ? const Color(0xFF8E8E93) : const Color(0xFF8E8E93);
      case TaskPriority.low:
        return isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);
      case TaskPriority.medium:
        return isDark ? const Color(0xFFFF9F0A) : const Color(0xFFFF9500);
      case TaskPriority.high:
        return isDark ? const Color(0xFFFF453A) : const Color(0xFFFF3B30);
      case TaskPriority.urgent:
        return isDark ? const Color(0xFFFF375F) : const Color(0xFFD70015);
    }
  }

  IconData adaptiveIcon({required bool isIOS}) {
    switch (this) {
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
}
