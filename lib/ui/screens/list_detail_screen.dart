import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/app_settings.dart';
import '../../models/task_item.dart';
import '../../models/task_list.dart';
import '../../models/task_priority.dart';
import '../../models/task_tag.dart';
import '../../state/task_manager_controller.dart';
import '../widgets/adaptive_action_pill.dart';
import '../widgets/adaptive_controls.dart';
import '../widgets/desktop_chrome.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/quick_add_sheet.dart';
import '../widgets/task_list_section.dart';
import 'focus_timer_sheet.dart';
import 'list_editor_sheet.dart';
import 'task_editor_sheet.dart';

/// Detail view for any Smart List, custom Project List, or Tag,
/// complete with search, sort, priority filtering, show/hide completed, and multi-select batch actions.
class ListDetailScreen extends StatefulWidget {
  const ListDetailScreen({
    super.key,
    required this.isIOS,
    this.smartView,
    this.taskList,
    this.tag,
    this.embeddedDesktop = false,
    this.onCloseEmbedded,
  }) : assert(smartView != null || taskList != null || tag != null);

  final bool isIOS;
  final SmartViewType? smartView;
  final TaskList? taskList;
  final TaskTag? tag;
  final bool embeddedDesktop;
  final VoidCallback? onCloseEmbedded;

  @override
  State<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends State<ListDetailScreen> {
  final _searchController = TextEditingController();
  String _localQuery = '';
  TaskPriority? _priorityFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _title(TaskManagerController controller) {
    if (widget.smartView != null) return widget.smartView!.title;
    if (widget.taskList != null) {
      return controller.findList(widget.taskList!.id)?.name ??
          widget.taskList!.name;
    }
    return '#${widget.tag!.name}';
  }

  Color _accent(TaskManagerController controller, AdaptiveColorTokens tokens) {
    if (widget.smartView != null) {
      return AppIcons.colorForSmartView(
        widget.smartView!,
        isDark: tokens.isDark,
      );
    }
    if (widget.taskList != null) {
      final live = controller.findList(widget.taskList!.id) ?? widget.taskList!;
      return Color(live.colorValue);
    }
    return Color(widget.tag!.colorValue);
  }

  List<TaskItem> _resolveTasks(TaskManagerController controller) {
    if (widget.smartView != null) {
      return controller.tasksForSmartView(
        widget.smartView!,
        query: _localQuery,
        priorityFilter: _priorityFilter,
      );
    }
    if (widget.taskList != null) {
      return controller.tasksForList(
        widget.taskList!.id,
        query: _localQuery,
        priorityFilter: _priorityFilter,
      );
    }
    return controller
        .tasksForTag(widget.tag!.id, query: _localQuery)
        .where(
          (t) => _priorityFilter == null || t.priority == _priorityFilter,
        )
        .toList();
  }

  void _openQuickAdd(TaskManagerController controller) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    AdaptivePlatform.showModalSheet<void>(
      context: context,
      isIOS: widget.isIOS,
      builder: (_) => QuickAddSheet(
        isIOS: widget.isIOS,
        controller: controller,
        initialListId: widget.taskList?.id,
        initialDueAt: widget.smartView == SmartViewType.today ||
                widget.smartView == SmartViewType.upcoming
            ? today
            : null,
        initialFlagged: widget.smartView == SmartViewType.flagged,
        onOpenFullEditor: (draft) => _openFullEditor(controller, draft),
      ),
    );
  }

  void _openFullEditor(TaskManagerController controller, [TaskItem? task]) {
    AdaptivePlatform.showModalSheet<void>(
      context: context,
      isIOS: widget.isIOS,
      fullHeight: true,
      builder: (_) => TaskEditorSheet(
        isIOS: widget.isIOS,
        controller: controller,
        initialTask: task,
        defaultListId: widget.taskList?.id,
        onStartFocus: (t) => _openFocus(controller, t),
      ),
    );
  }

  void _openFocus(TaskManagerController controller, TaskItem task) {
    AdaptivePlatform.showModalSheet<void>(
      context: context,
      isIOS: widget.isIOS,
      fullHeight: true,
      builder: (_) => FocusTimerSheet(
        isIOS: widget.isIOS,
        controller: controller,
        initialTask: task,
      ),
    );
  }

  Future<void> _showSortAndActions(
    TaskManagerController controller,
    List<TaskItem> visibleTasks,
  ) async {
    final liveList = widget.taskList == null
        ? null
        : controller.findList(widget.taskList!.id);

    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'View Options',
      actions: [
        AdaptiveSheetAction(
          label: controller.showCompleted
              ? 'Hide Completed Tasks'
              : 'Show Completed Tasks',
          materialIcon: controller.showCompleted
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          onPressed: () =>
              controller.setShowCompleted(!controller.showCompleted),
        ),
        AdaptiveSheetAction(
          label: 'Sort: ${controller.settings.sortOption.label}',
          materialIcon: Icons.sort_rounded,
          onPressed: () => _pickSortOption(controller),
        ),
        if (visibleTasks.isNotEmpty)
          AdaptiveSheetAction(
            label: controller.selectionMode
                ? 'Exit Multi-Select'
                : 'Select Multiple Tasks',
            materialIcon: Icons.checklist_rounded,
            onPressed: () {
              if (controller.selectionMode) {
                controller.exitSelectionMode();
              } else {
                controller.enterSelectionMode();
              }
            },
          ),
        if (liveList != null)
          AdaptiveSheetAction(
            label: 'Edit List Details',
            materialIcon: Icons.edit_outlined,
            onPressed: () {
              AdaptivePlatform.showModalSheet<void>(
                context: context,
                isIOS: widget.isIOS,
                fullHeight: true,
                builder: (_) => ListEditorSheet(
                  isIOS: widget.isIOS,
                  controller: controller,
                  existingList: liveList,
                ),
              );
            },
          ),
        if (controller.completedCount > 0)
          AdaptiveSheetAction(
            label: 'Clear All Completed Tasks',
            materialIcon: Icons.cleaning_services_outlined,
            isDestructive: true,
            onPressed: controller.clearCompletedTasks,
          ),
      ],
    );
  }

  Future<void> _pickSortOption(TaskManagerController controller) async {
    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'Sort Tasks By',
      actions: [
        for (final opt in TaskSortOption.values)
          AdaptiveSheetAction(
            label: opt.label,
            materialIcon: controller.settings.sortOption == opt
                ? Icons.check_rounded
                : Icons.sort_rounded,
            onPressed: () => controller.updateSettings(
              controller.settings.copyWith(sortOption: opt),
            ),
          ),
      ],
    );
  }

  Future<void> _batchMove(TaskManagerController controller) async {
    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'Move ${controller.selectedCount} Tasks To',
      actions: [
        AdaptiveSheetAction(
          label: 'Inbox',
          materialIcon: Icons.inbox_rounded,
          onPressed: () => controller.moveSelectedTasksToList(null),
        ),
        for (final list in controller.lists)
          AdaptiveSheetAction(
            label: list.name,
            materialIcon: AppIcons.forListKey(list.iconKey, isIOS: false),
            onPressed: () => controller.moveSelectedTasksToList(list.id),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TaskManagerController>();
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final accent = _accent(controller, tokens);
    final title = _title(controller);
    final tasks = _resolveTasks(controller);
    final openTasks = tasks.where((t) => !t.isCompleted).toList();
    final doneTasks = tasks.where((t) => t.isCompleted).toList();
    final useDesktopToolbar =
        widget.embeddedDesktop || ResponsiveLayout.useDesktopToolbar(context);
    final hPad = ResponsiveLayout.horizontalPadding(context);

    Widget wrapWidth(Widget child) => wrapDesktopSliverWidth(
      context: context,
      maxWidth: 1080,
      child: child,
    );

    final bodyStack = Stack(
      children: [
        CustomScrollView(
          physics: widget.isIOS
              ? const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                )
              : null,
          slivers: [
            if (useDesktopToolbar)
              DesktopSliverToolbar(
                isIOS: widget.isIOS,
                title: title,
                subtitle: '${openTasks.length} open',
                accentColor: accent,
                leading: widget.onCloseEmbedded != null ||
                        (!widget.embeddedDesktop && Navigator.canPop(context))
                    ? LiquidGlassIconButton(
                        isIOS: widget.isIOS,
                        icon: widget.isIOS
                            ? CupertinoIcons.chevron_back
                            : Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onTap: widget.onCloseEmbedded ??
                            () => Navigator.of(context).pop(),
                      )
                    : null,
                actions: [
                  if (controller.selectionMode)
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      onPressed: controller.exitSelectionMode,
                      child: const Text('Done Selection'),
                    )
                  else ...[
                    LiquidGlassIconButton(
                      isIOS: widget.isIOS,
                      icon: controller.showCompleted
                          ? (widget.isIOS
                                ? CupertinoIcons.eye
                                : Icons.visibility_rounded)
                          : (widget.isIOS
                                ? CupertinoIcons.eye_slash
                                : Icons.visibility_off_outlined),
                      tooltip: controller.showCompleted
                          ? 'Hide completed'
                          : 'Show completed',
                      onTap: () => controller.setShowCompleted(
                        !controller.showCompleted,
                      ),
                    ),
                    LiquidGlassIconButton(
                      isIOS: widget.isIOS,
                      icon: widget.isIOS
                          ? CupertinoIcons.plus
                          : Icons.add_rounded,
                      iconColor: accent,
                      tooltip: 'New Task',
                      onTap: () => _openQuickAdd(controller),
                    ),
                    LiquidGlassIconButton(
                      isIOS: widget.isIOS,
                      icon: widget.isIOS
                          ? CupertinoIcons.ellipsis_circle
                          : Icons.more_vert_rounded,
                      tooltip: 'List Actions',
                      onTap: () => _showSortAndActions(controller, tasks),
                    ),
                  ],
                ],
              )
            else if (widget.isIOS)
              CupertinoSliverNavigationBar(
                largeTitle: Text(title, style: TextStyle(color: accent)),
                backgroundColor: tokens.isLiquidGlass
                    ? (tokens.isDark
                        ? const Color(0x880D1220)
                        : const Color(0x99F3F6FC))
                    : null,
                border: null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (controller.selectionMode)
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: controller.exitSelectionMode,
                        child: const Text('Done'),
                      )
                    else ...[
                      LiquidGlassIconButton(
                        isIOS: true,
                        icon: CupertinoIcons.plus,
                        iconColor: accent,
                        tooltip: 'New Task',
                        onTap: () => _openQuickAdd(controller),
                      ),
                      const SizedBox(width: 8),
                      LiquidGlassIconButton(
                        isIOS: true,
                        icon: CupertinoIcons.ellipsis_circle,
                        iconColor: accent,
                        tooltip: 'List Actions',
                        onTap: () => _showSortAndActions(controller, tasks),
                      ),
                    ],
                  ],
                ),
              )
            else
              SliverAppBar.large(
                backgroundColor:
                    tokens.isLiquidGlass ? Colors.transparent : null,
                surfaceTintColor:
                    tokens.isLiquidGlass ? Colors.transparent : null,
                title: Text(title),
                actions: [
                  if (controller.selectionMode)
                    TextButton(
                      onPressed: controller.exitSelectionMode,
                      child: const Text('Cancel'),
                    )
                  else ...[
                    LiquidGlassIconButton(
                      isIOS: false,
                      icon: controller.showCompleted
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_outlined,
                      tooltip: controller.showCompleted
                          ? 'Hide completed'
                          : 'Show completed',
                      onTap: () => controller.setShowCompleted(
                        !controller.showCompleted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: LiquidGlassIconButton(
                        isIOS: false,
                        icon: Icons.more_vert_rounded,
                        tooltip: 'List Actions',
                        onTap: () => _showSortAndActions(controller, tasks),
                      ),
                    ),
                  ],
                ],
              ),

            // Search & Priority Filter Bar
            SliverToBoxAdapter(
              child: wrapWidth(
                Padding(
                  padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AdaptiveSearchInput(
                        isIOS: widget.isIOS,
                        controller: _searchController,
                        onChanged: (q) => setState(() => _localQuery = q),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FilterPill(
                              isIOS: widget.isIOS,
                              label: 'All Priorities',
                              selected: _priorityFilter == null,
                              color: accent,
                              onTap: () =>
                                  setState(() => _priorityFilter = null),
                            ),
                            for (final p in [
                              TaskPriority.urgent,
                              TaskPriority.high,
                              TaskPriority.medium,
                              TaskPriority.low,
                            ]) ...[
                              const SizedBox(width: 8),
                              _FilterPill(
                                isIOS: widget.isIOS,
                                icon: AppIcons.forPriority(
                                  p,
                                  isIOS: widget.isIOS,
                                ),
                                label: p.label,
                                selected: _priorityFilter == p,
                                color: p.color(isDark: tokens.isDark),
                                onTap: () => setState(
                                  () => _priorityFilter =
                                      _priorityFilter == p ? null : p,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            if (tasks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateView(
                  isIOS: widget.isIOS,
                  icon: widget.smartView != null
                      ? AppIcons.forSmartView(
                          widget.smartView!,
                          isIOS: widget.isIOS,
                        )
                      : (widget.isIOS
                          ? CupertinoIcons.checkmark_seal
                          : Icons.task_alt_rounded),
                  title: _localQuery.isNotEmpty
                      ? 'No matching tasks'
                      : 'Nothing in $title',
                  subtitle: _localQuery.isNotEmpty
                      ? 'Try clearing your search or priority filter.'
                      : 'Add a task to get started and keep everything organized locally.',
                  accentColor: accent,
                  actionLabel: _localQuery.isNotEmpty ? null : 'New Task',
                  onAction: _localQuery.isNotEmpty
                      ? null
                      : () => _openQuickAdd(controller),
                ),
              )
            else ...[
              if (openTasks.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: wrapWidth(
                    AdaptiveSectionHeader(
                      isIOS: widget.isIOS,
                      title: 'Open (${openTasks.length})',
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: wrapWidth(
                    TaskListSection(
                      isIOS: widget.isIOS,
                      controller: controller,
                      tasks: openTasks,
                      showListBadge: widget.taskList == null,
                      onOpenTask: (t) => _openFullEditor(controller, t),
                      onStartFocus: (t) => _openFocus(controller, t),
                    ),
                  ),
                ),
              ],
              if (doneTasks.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: wrapWidth(
                    AdaptiveSectionHeader(
                      isIOS: widget.isIOS,
                      title: 'Completed (${doneTasks.length})',
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: wrapWidth(
                    TaskListSection(
                      isIOS: widget.isIOS,
                      controller: controller,
                      tasks: doneTasks,
                      showListBadge: widget.taskList == null,
                      onOpenTask: (t) => _openFullEditor(controller, t),
                      onStartFocus: (t) => _openFocus(controller, t),
                    ),
                  ),
                ),
              ],
            ],

            SliverToBoxAdapter(
              child: SizedBox(height: useDesktopToolbar ? 72 : 110),
            ),
          ],
        ),

        // Batch Selection Toolbar or Undo Banner
        Positioned(
          left: 0,
          right: 0,
          bottom: 16,
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: controller.selectionMode
                    ? _BatchActionBar(
                        isIOS: widget.isIOS,
                        selectedCount: controller.selectedCount,
                        onComplete: controller.completeSelectedTasks,
                        onMove: () => _batchMove(controller),
                        onRescheduleToday: () {
                          final now = DateTime.now();
                          controller.rescheduleSelectedTasks(
                            DateTime(now.year, now.month, now.day),
                          );
                        },
                        onDelete: controller.deleteSelectedTasks,
                      )
                    : AdaptiveUndoBanner(
                        isIOS: widget.isIOS,
                        undoAction: controller.pendingUndo,
                        onUndo: controller.performUndo,
                        onDismiss: controller.dismissUndo,
                      ),
              ),
            ),
          ),
        ),
      ],
    );

    if (widget.embeddedDesktop) {
      return bodyStack;
    }

    if (widget.isIOS) {
      return CupertinoPageScaffold(
        backgroundColor:
            tokens.isLiquidGlass ? Colors.transparent : tokens.background,
        child: tokens.isLiquidGlass
            ? LiquidGlassBackdrop(child: bodyStack)
            : bodyStack,
      );
    }

    return Scaffold(
      backgroundColor:
          tokens.isLiquidGlass ? Colors.transparent : tokens.background,
      body: tokens.isLiquidGlass
          ? LiquidGlassBackdrop(child: bodyStack)
          : bodyStack,
      floatingActionButton: controller.selectionMode
          ? null
          : (tokens.isLiquidGlass
              ? LiquidGlassIconButton(
                  isIOS: false,
                  icon: Icons.add_rounded,
                  iconColor: Colors.white,
                  tintColor: accent,
                  size: 58,
                  iconSize: 28,
                  floating: true,
                  tooltip: 'New Task',
                  onTap: () => _openQuickAdd(controller),
                )
              : FloatingActionButton.extended(
                  onPressed: () => _openQuickAdd(controller),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New Task'),
                )),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.isIOS,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
    this.icon,
  });

  final bool isIOS;
  final IconData? icon;
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final labelText = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 13.5,
            color: selected ? color : color.withValues(alpha: 0.85),
          ),
          const SizedBox(width: 5),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? color : tokens.textSecondary,
            decoration: TextDecoration.none,
          ),
        ),
      ],
    );
    if (tokens.isLiquidGlass) {
      return GestureDetector(
        onTap: onTap,
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(14),
          blurSigma: 16,
          tintColor: selected ? color : null,
          tintOpacity: selected
              ? (tokens.isDark ? 0.34 : 0.24)
              : (tokens.isDark ? 0.38 : 0.60),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: labelText,
        ),
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : tokens.cardSurface,
          borderRadius: BorderRadius.circular(isIOS ? 10 : 12),
          border: Border.all(
            color: selected ? color : tokens.divider.withValues(alpha: 0.5),
            width: selected ? 1.2 : 0.7,
          ),
        ),
        child: labelText,
      ),
    );
  }
}

class _BatchActionBar extends StatelessWidget {
  const _BatchActionBar({
    required this.isIOS,
    required this.selectedCount,
    required this.onComplete,
    required this.onMove,
    required this.onRescheduleToday,
    required this.onDelete,
  });

  final bool isIOS;
  final int selectedCount;
  final VoidCallback onComplete;
  final VoidCallback onMove;
  final VoidCallback onRescheduleToday;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final rowContent = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '$selectedCount selected',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: tokens.textPrimary,
            decoration: TextDecoration.none,
          ),
        ),
        Row(
          children: [
            _BatchIconButton(
              isIOS: isIOS,
              icon: isIOS
                  ? CupertinoIcons.checkmark_circle
                  : Icons.done_all_rounded,
              color: tokens.success,
              onTap: onComplete,
            ),
            const SizedBox(width: 6),
            _BatchIconButton(
              isIOS: isIOS,
              icon: isIOS
                  ? CupertinoIcons.calendar_today
                  : Icons.today_rounded,
              color: tokens.primary,
              onTap: onRescheduleToday,
            ),
            const SizedBox(width: 6),
            _BatchIconButton(
              isIOS: isIOS,
              icon: isIOS
                  ? CupertinoIcons.folder
                  : Icons.drive_file_move_outlined,
              color: tokens.textPrimary,
              onTap: onMove,
            ),
            const SizedBox(width: 6),
            _BatchIconButton(
              isIOS: isIOS,
              icon: isIOS
                  ? CupertinoIcons.delete
                  : Icons.delete_outline_rounded,
              color: tokens.danger,
              onTap: onDelete,
            ),
          ],
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: tokens.isLiquidGlass
          ? LiquidGlassSurface(
              borderRadius: BorderRadius.circular(24),
              blurSigma: 24,
              floating: true,
              tintOpacity: tokens.isDark ? 0.50 : 0.72,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: rowContent,
            )
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tokens.divider.withValues(alpha: 0.5)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: rowContent,
            ),
    );
  }
}

class _BatchIconButton extends StatelessWidget {
  const _BatchIconButton({
    required this.isIOS,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final bool isIOS;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    if (tokens.isLiquidGlass) {
      return LiquidGlassIconButton(
        isIOS: isIOS,
        icon: icon,
        iconColor: color,
        size: 36,
        iconSize: 18,
        onTap: onTap,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Icon(icon, size: 21, color: color),
      ),
    );
  }
}
