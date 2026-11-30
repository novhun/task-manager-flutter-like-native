import 'package:flutter/material.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/task_item.dart';
import '../../state/task_manager_controller.dart';
import 'task_row.dart';

/// Groups a list of tasks using native platform container styling:
/// - iOS: Apple insetGrouped card with hairline dividers indented past checkbox.
/// - Android: Material 3 vertical spaced card list.
class TaskListSection extends StatelessWidget {
  const TaskListSection({
    super.key,
    required this.isIOS,
    required this.controller,
    required this.tasks,
    required this.onOpenTask,
    required this.onStartFocus,
    this.showListBadge = true,
  });

  final bool isIOS;
  final TaskManagerController controller;
  final List<TaskItem> tasks;
  final ValueChanged<TaskItem> onOpenTask;
  final ValueChanged<TaskItem> onStartFocus;
  final bool showListBadge;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();

    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);

    Widget buildRow(TaskItem task) {
      return TaskRow(
        isIOS: isIOS,
        task: task,
        taskList: controller.findList(task.listId),
        tags: controller.tagsForTask(task),
        showListBadge: showListBadge,
        selectionMode: controller.selectionMode,
        isSelected: controller.selectedTaskIds.contains(task.id),
        onToggleComplete: () {
          AdaptivePlatform.lightHaptic(controller);
          controller.toggleTaskCompletion(task);
        },
        onToggleFlag: () {
          AdaptivePlatform.selectionHaptic(controller);
          controller.toggleTaskFlag(task);
        },
        onToggleSubtask: (subtask) {
          AdaptivePlatform.selectionHaptic(controller);
          controller.toggleSubtask(task, subtask);
        },
        onDelete: () {
          AdaptivePlatform.mediumHaptic(controller);
          controller.deleteTask(task);
        },
        onStartFocus: () => onStartFocus(task),
        onLongPress: () {
          AdaptivePlatform.mediumHaptic(controller);
          controller.toggleTaskSelection(task.id);
        },
        onTap: () {
          if (controller.selectionMode) {
            AdaptivePlatform.selectionHaptic(controller);
            controller.toggleTaskSelection(task.id);
          } else {
            onOpenTask(task);
          }
        },
      );
    }

    if (isIOS) {
      final groupColumn = Column(
        children: [
          for (var i = 0; i < tasks.length; i++) ...[
            buildRow(tasks[i]),
            if (i < tasks.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 49),
                child: Container(
                  height: 0.5,
                  color: tokens.divider,
                ),
              ),
          ],
        ],
      );

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: tokens.isLiquidGlass
            ? LiquidGlassSurface(
                borderRadius: BorderRadius.circular(18),
                blurSigma: 20,
                tintOpacity: tokens.isDark ? 0.40 : 0.62,
                child: groupColumn,
              )
            : Container(
                decoration: BoxDecoration(
                  color: tokens.cardSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                clipBehavior: Clip.antiAlias,
                child: groupColumn,
              ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (var i = 0; i < tasks.length; i++) ...[
            buildRow(tasks[i]),
            if (i < tasks.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
