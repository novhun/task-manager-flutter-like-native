import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/recurrence_rule.dart';
import '../../models/subtask_item.dart';
import '../../models/task_item.dart';
import '../../models/task_list.dart';
import '../../models/task_priority.dart';
import '../../models/task_tag.dart';
import 'adaptive_controls.dart';

/// Platform-native task row:
/// - On iOS: Apple Reminders / Things style row with crisp completion ring,
///   grouped hairline feel, flag indicator, and clean metadata pills.
/// - On Android: Material 3 filled/outlined card with tactile ripple,
///   M3 chips, and multi-select checkbox state.
class TaskRow extends StatefulWidget {
  const TaskRow({
    super.key,
    required this.isIOS,
    required this.task,
    required this.onToggleComplete,
    required this.onTap,
    required this.onToggleFlag,
    required this.onDelete,
    this.onLongPress,
    this.onToggleSubtask,
    this.onStartFocus,
    this.taskList,
    this.tags = const [],
    this.showListBadge = true,
    this.selectionMode = false,
    this.isSelected = false,
  });

  final bool isIOS;
  final TaskItem task;
  final VoidCallback onToggleComplete;
  final VoidCallback onTap;
  final VoidCallback onToggleFlag;
  final VoidCallback onDelete;
  final VoidCallback? onLongPress;
  final ValueChanged<SubtaskItem>? onToggleSubtask;
  final VoidCallback? onStartFocus;
  final TaskList? taskList;
  final List<TaskTag> tags;
  final bool showListBadge;
  final bool selectionMode;
  final bool isSelected;

  @override
  State<TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends State<TaskRow> {
  bool _subtasksExpanded = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final task = widget.task;
    final listColor = widget.taskList != null
        ? Color(widget.taskList!.colorValue)
        : tokens.primary;
    final ringColor = task.priority != TaskPriority.none
        ? task.priority.color(isDark: tokens.isDark)
        : listColor;

    final rowContent = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.isIOS ? 14 : 14,
        vertical: widget.isIOS ? 11 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Completion Ring / Multi-select checkbox
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.selectionMode
                    ? widget.onTap
                    : widget.onToggleComplete,
                child: Padding(
                  padding: const EdgeInsets.only(top: 1, right: 12),
                  child: _CompletionIndicator(
                    isIOS: widget.isIOS,
                    isCompleted: widget.selectionMode
                        ? widget.isSelected
                        : task.isCompleted,
                    selectionMode: widget.selectionMode,
                    color: widget.selectionMode ? tokens.primary : ringColor,
                  ),
                ),
              ),

              // Main Title + Notes + Metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (task.priority != TaskPriority.none &&
                            !task.isCompleted)
                          Padding(
                            padding: const EdgeInsets.only(right: 5, top: 1),
                            child: Text(
                              task.priority.shortSymbol,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color:
                                    task.priority.color(isDark: tokens.isDark),
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        Expanded(
                          child: Text(
                            task.title,
                            style: TextStyle(
                              fontSize: widget.isIOS ? 16 : 15.5,
                              fontWeight: FontWeight.w500,
                              height: 1.28,
                              color: task.isCompleted
                                  ? tokens.textTertiary
                                  : tokens.textPrimary,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              decorationColor: tokens.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (task.notes.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        task.notes.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.3,
                          color: tokens.textSecondary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                    if (_hasMetadata(task)) ...[
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (task.dueAt != null)
                            _MetaPill(
                              isIOS: widget.isIOS,
                              icon: widget.isIOS
                                  ? CupertinoIcons.calendar
                                  : Icons.schedule_rounded,
                              label: TaskFormatters.formatDueBadge(task),
                              color: task.isOverdue()
                                  ? tokens.danger
                                  : (task.isDueToday()
                                      ? tokens.primary
                                      : tokens.textSecondary),
                              tinted: task.isOverdue() || task.isDueToday(),
                            ),
                          if (task.recurrence != RecurrenceRule.none)
                            _MetaPill(
                              isIOS: widget.isIOS,
                              icon: widget.isIOS
                                  ? CupertinoIcons.repeat
                                  : Icons.repeat_rounded,
                              label: task.recurrence.shortLabel,
                              color: tokens.textSecondary,
                            ),
                          if (task.hasSubtasks)
                            GestureDetector(
                              onTap: () => setState(
                                () => _subtasksExpanded = !_subtasksExpanded,
                              ),
                              child: _MetaPill(
                                isIOS: widget.isIOS,
                                icon: widget.isIOS
                                    ? CupertinoIcons.list_bullet
                                    : Icons.checklist_rounded,
                                label:
                                    '${task.completedSubtaskCount}/${task.subtasks.length}',
                                color: task.completedSubtaskCount ==
                                        task.subtasks.length
                                    ? tokens.success
                                    : tokens.textSecondary,
                                trailingIcon: _subtasksExpanded
                                    ? (widget.isIOS
                                        ? CupertinoIcons.chevron_up
                                        : Icons.expand_less_rounded)
                                    : (widget.isIOS
                                        ? CupertinoIcons.chevron_down
                                        : Icons.expand_more_rounded),
                              ),
                            ),
                          if (task.estimatedMinutes != null ||
                              task.actualMinutes > 0)
                            GestureDetector(
                              onTap: widget.onStartFocus,
                              child: _MetaPill(
                                isIOS: widget.isIOS,
                                icon: widget.isIOS
                                    ? CupertinoIcons.timer
                                    : Icons.timer_outlined,
                                label: task.actualMinutes > 0
                                    ? '${task.actualMinutes}m focused'
                                    : TaskFormatters.formatDurationMinutes(
                                        task.estimatedMinutes!,
                                      ),
                                color: tokens.primary,
                              ),
                            ),
                          if (widget.showListBadge && widget.taskList != null)
                            _MetaPill(
                              isIOS: widget.isIOS,
                              dotColor: Color(widget.taskList!.colorValue),
                              label: widget.taskList!.name,
                              color: tokens.textSecondary,
                            ),
                          for (final tag in widget.tags.take(3))
                            _MetaPill(
                              isIOS: widget.isIOS,
                              label: '#${tag.name}',
                              color: Color(tag.colorValue),
                              tinted: true,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // Trailing Desktop Hover Actions + Flag / Star Toggle
              if (!widget.selectionMode) ...[
                if (tokens.isDesktop && _hovered) ...[
                  if (widget.onStartFocus != null)
                    Tooltip(
                      message: 'Start Focus',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.onStartFocus,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 6, top: 2),
                          child: Icon(
                            widget.isIOS
                                ? CupertinoIcons.timer
                                : Icons.timer_outlined,
                            size: 18,
                            color: tokens.primary,
                          ),
                        ),
                      ),
                    ),
                  Tooltip(
                    message: 'Delete Task',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onDelete,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8, top: 2),
                        child: Icon(
                          widget.isIOS
                              ? CupertinoIcons.delete
                              : Icons.delete_outline_rounded,
                          size: 18,
                          color: tokens.danger.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ),
                ],
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onToggleFlag,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, top: 2),
                    child: Icon(
                      widget.isIOS
                          ? (task.isFlagged
                              ? CupertinoIcons.flag_fill
                              : CupertinoIcons.flag)
                          : (task.isFlagged
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded),
                      size: 19,
                      color: task.isFlagged
                          ? tokens.warning
                          : tokens.textTertiary.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ],
            ],
          ),

          // Expandable Inline Subtask Checklist
          if (_subtasksExpanded && task.subtasks.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: Column(
                children: [
                  for (final sub in task.subtasks)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onToggleSubtask == null
                          ? null
                          : () => widget.onToggleSubtask!(sub),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(
                              widget.isIOS
                                  ? (sub.isCompleted
                                      ? CupertinoIcons.checkmark_circle_fill
                                      : CupertinoIcons.circle)
                                  : (sub.isCompleted
                                      ? Icons.check_box_rounded
                                      : Icons.check_box_outline_blank_rounded),
                              size: 17,
                              color: sub.isCompleted
                                  ? tokens.success
                                  : tokens.textTertiary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                sub.title,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: sub.isCompleted
                                      ? tokens.textTertiary
                                      : tokens.textSecondary,
                                  decoration: sub.isCompleted
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    final interactive = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: widget.isIOS
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              onLongPress: widget.onLongPress,
              child: Container(
                color: widget.isSelected
                    ? tokens.primary.withValues(alpha: 0.1)
                    : (_hovered
                        ? tokens.textPrimary.withValues(alpha: 0.035)
                        : Colors.transparent),
                child: rowContent,
              ),
            )
          : (tokens.isLiquidGlass
              ? GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onTap,
                  onLongPress: widget.onLongPress,
                  child: LiquidGlassSurface(
                    borderRadius: BorderRadius.circular(18),
                    blurSigma: 18,
                    tintColor: widget.isSelected ? tokens.primary : null,
                    tintOpacity: widget.isSelected
                        ? (tokens.isDark ? 0.35 : 0.25)
                        : (_hovered
                            ? (tokens.isDark ? 0.48 : 0.74)
                            : (tokens.isDark ? 0.40 : 0.64)),
                    child: rowContent,
                  ),
                )
              : Card(
                  color: widget.isSelected
                      ? Theme.of(context).colorScheme.primaryContainer.withValues(
                            alpha: 0.45,
                          )
                      : tokens.cardSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: widget.isSelected
                        ? BorderSide(color: tokens.primary, width: 1.5)
                        : BorderSide(
                            color: tokens.divider.withValues(alpha: 0.35),
                            width: 0.6,
                          ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: widget.onTap,
                    onLongPress: widget.onLongPress,
                    child: rowContent,
                  ),
                )),
    );

    if (widget.selectionMode) {
      return interactive;
    }

    return Dismissible(
      key: ValueKey('dismiss-${task.id}'),
      background: _SwipeActionBackground(
        isIOS: widget.isIOS,
        alignment: Alignment.centerLeft,
        color: tokens.warning,
        icon: widget.isIOS ? CupertinoIcons.flag_fill : Icons.star_rounded,
        label: task.isFlagged ? 'Unflag' : 'Flag',
      ),
      secondaryBackground: _SwipeActionBackground(
        isIOS: widget.isIOS,
        alignment: Alignment.centerRight,
        color: tokens.danger,
        icon: widget.isIOS ? CupertinoIcons.delete : Icons.delete_rounded,
        label: 'Delete',
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          widget.onToggleFlag();
          return false;
        }
        return true;
      },
      onDismissed: (_) => widget.onDelete(),
      child: interactive,
    );
  }

  bool _hasMetadata(TaskItem task) {
    return task.dueAt != null ||
        task.recurrence != RecurrenceRule.none ||
        task.hasSubtasks ||
        task.estimatedMinutes != null ||
        task.actualMinutes > 0 ||
        (widget.showListBadge && widget.taskList != null) ||
        widget.tags.isNotEmpty;
  }
}

class _CompletionIndicator extends StatelessWidget {
  const _CompletionIndicator({
    required this.isIOS,
    required this.isCompleted,
    required this.selectionMode,
    required this.color,
  });

  final bool isIOS;
  final bool isCompleted;
  final bool selectionMode;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final radius = (!isIOS && selectionMode) ? 6.0 : 12.0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 23,
      height: 23,
      decoration: BoxDecoration(
        color: isCompleted ? color : Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: isCompleted ? color : color.withValues(alpha: 0.78),
          width: isCompleted ? 2.0 : 1.8,
        ),
      ),
      child: isCompleted
          ? Icon(
              isIOS ? CupertinoIcons.checkmark : Icons.check_rounded,
              size: 14,
              color: Colors.white,
            )
          : null,
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.isIOS,
    required this.label,
    required this.color,
    this.icon,
    this.trailingIcon,
    this.dotColor,
    this.tinted = false,
  });

  final bool isIOS;
  final IconData? icon;
  final IconData? trailingIcon;
  final Color? dotColor;
  final String label;
  final Color color;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: tinted ? 7 : 3,
        vertical: tinted ? 2.5 : 1,
      ),
      decoration: tinted
          ? BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(isIOS ? 6 : 8),
            )
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
          ],
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: tinted ? FontWeight.w600 : FontWeight.w500,
              color: color,
              decoration: TextDecoration.none,
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 2),
            Icon(trailingIcon, size: 12.5, color: color),
          ],
        ],
      ),
    );
  }
}

class _SwipeActionBackground extends StatelessWidget {
  const _SwipeActionBackground({
    required this.isIOS,
    required this.alignment,
    required this.color,
    required this.icon,
    required this.label,
  });

  final bool isIOS;
  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isLeft = alignment == Alignment.centerLeft;
    return Container(
      margin: isIOS ? EdgeInsets.zero : const EdgeInsets.symmetric(vertical: 1),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: alignment,
      decoration: BoxDecoration(
        color: color,
        borderRadius: isIOS ? BorderRadius.zero : BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isLeft) ...[
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Icon(icon, color: Colors.white, size: 20),
          if (isLeft) ...[
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
