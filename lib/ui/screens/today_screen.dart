import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/task_item.dart';
import '../../state/task_manager_controller.dart';
import '../widgets/adaptive_controls.dart';
import '../widgets/desktop_chrome.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/task_list_section.dart';

/// Flagship Today dashboard featuring greeting, daily goal progress,
/// instant global search, overdue rescue action, and today's tasks.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.isIOS,
    required this.onOpenQuickAdd,
    required this.onOpenTaskEditor,
    required this.onOpenFocusTimer,
    required this.onOpenSettings,
  });

  final bool isIOS;
  final VoidCallback onOpenQuickAdd;
  final ValueChanged<TaskItem> onOpenTaskEditor;
  final ValueChanged<TaskItem?> onOpenFocusTimer;
  final VoidCallback onOpenSettings;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good Morning';
    if (now.hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Future<void> _rescheduleAllOverdue(
    TaskManagerController controller,
    List<TaskItem> overdueTasks,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    AdaptivePlatform.mediumHaptic(controller);
    for (final task in overdueTasks) {
      final updatedDue = task.hasDueTime && task.dueAt != null
          ? DateTime(
              today.year,
              today.month,
              today.day,
              task.dueAt!.hour,
              task.dueAt!.minute,
            )
          : today;
      await controller.rescheduleTask(
        task,
        updatedDue,
        hasDueTime: task.hasDueTime,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TaskManagerController>();
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final now = DateTime.now();
    final isSearching = _query.trim().isNotEmpty;

    final allTasks = controller.tasks;
    final overdueTasks = controller.sortTasks(
      allTasks.where((t) => t.isOverdue(now)).toList(),
      controller.settings.sortOption,
    );
    final dueTodayTasks = controller.sortTasks(
      allTasks
          .where((t) => !t.isCompleted && t.isDueToday(now) && !t.isOverdue(now))
          .toList(),
      controller.settings.sortOption,
    );
    final completedTodayTasks = controller.sortTasks(
      allTasks
          .where(
            (t) =>
                t.isCompleted &&
                t.completedAt != null &&
                t.completedAt!.year == now.year &&
                t.completedAt!.month == now.month &&
                t.completedAt!.day == now.day,
          )
          .toList(),
      controller.settings.sortOption,
    );

    final searchResults =
        isSearching ? controller.searchAllTasks(_query) : const <TaskItem>[];

    final doneToday = controller.completedTodayCount;
    final goal = controller.settings.dailyGoalCount;
    final progress = goal <= 0 ? 0.0 : (doneToday / goal).clamp(0.0, 1.0);
    final useDesktopToolbar = ResponsiveLayout.useDesktopToolbar(context);
    final hPad = ResponsiveLayout.horizontalPadding(context);

    Widget wrapWidth(Widget child) => wrapDesktopSliverWidth(
      context: context,
      maxWidth: 1080,
      child: child,
    );

    return CustomScrollView(
      physics: widget.isIOS
          ? const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())
          : null,
      slivers: [
        if (useDesktopToolbar)
          DesktopSliverToolbar(
            isIOS: widget.isIOS,
            title: 'Today',
            subtitle:
                '${overdueTasks.length + dueTodayTasks.length} remaining',
            actions: [
              LiquidGlassIconButton(
                isIOS: widget.isIOS,
                icon: widget.isIOS
                    ? CupertinoIcons.timer
                    : Icons.timer_outlined,
                tooltip: 'Focus Timer',
                onTap: () => widget.onOpenFocusTimer(null),
              ),
              LiquidGlassIconButton(
                isIOS: widget.isIOS,
                icon: widget.isIOS ? CupertinoIcons.plus : Icons.add_rounded,
                tooltip: 'New Task',
                onTap: widget.onOpenQuickAdd,
              ),
              LiquidGlassIconButton(
                isIOS: widget.isIOS,
                icon: widget.isIOS
                    ? CupertinoIcons.gear_alt
                    : Icons.settings_outlined,
                tooltip: 'Settings',
                onTap: widget.onOpenSettings,
              ),
            ],
          )
        else if (widget.isIOS)
          CupertinoSliverNavigationBar(
            largeTitle: const Text('Today'),
            backgroundColor: tokens.isLiquidGlass
                ? (tokens.isDark
                    ? const Color(0x880D1220)
                    : const Color(0x99F3F6FC))
                : null,
            border: null,
            leading: LiquidGlassIconButton(
              isIOS: true,
              icon: CupertinoIcons.timer,
              tooltip: 'Focus Timer',
              onTap: () => widget.onOpenFocusTimer(null),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LiquidGlassIconButton(
                  isIOS: true,
                  icon: CupertinoIcons.plus,
                  tooltip: 'New Task',
                  onTap: widget.onOpenQuickAdd,
                ),
                const SizedBox(width: 8),
                LiquidGlassIconButton(
                  isIOS: true,
                  icon: CupertinoIcons.gear_alt,
                  tooltip: 'Settings',
                  onTap: widget.onOpenSettings,
                ),
              ],
            ),
          )
        else
          SliverAppBar.large(
            backgroundColor: tokens.isLiquidGlass ? Colors.transparent : null,
            surfaceTintColor: tokens.isLiquidGlass ? Colors.transparent : null,
            title: const Text('Today'),
            actions: [
              LiquidGlassIconButton(
                isIOS: false,
                icon: Icons.timer_outlined,
                tooltip: 'Focus Timer',
                onTap: () => widget.onOpenFocusTimer(null),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: LiquidGlassIconButton(
                  isIOS: false,
                  icon: Icons.settings_outlined,
                  tooltip: 'Settings',
                  onTap: widget.onOpenSettings,
                ),
              ),
            ],
          ),

        // Date, Search & Daily Summary Card
        SliverToBoxAdapter(
          child: wrapWidth(
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 6),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wideHero = constraints.maxWidth >= 720;
                  final heroCard = _DailyHeroCard(
                    isIOS: widget.isIOS,
                    greeting: _greeting(now),
                    dateLabel: DateFormat('EEEE, MMM d').format(now),
                    completedToday: doneToday,
                    dailyGoal: goal,
                    openTodayCount:
                        overdueTasks.length + dueTodayTasks.length,
                    streakDays: controller.currentStreakDays,
                    progress: progress,
                    onStartFocus: () => widget.onOpenFocusTimer(null),
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AdaptiveSearchInput(
                        isIOS: widget.isIOS,
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      const SizedBox(height: 12),
                      if (!isSearching)
                        wideHero
                            ? IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(flex: 3, child: heroCard),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 2,
                                      child: _TodayOverviewMetricsCard(
                                        isIOS: widget.isIOS,
                                        overdueCount: overdueTasks.length,
                                        dueTodayCount: dueTodayTasks.length,
                                        flaggedCount: controller.flaggedCount,
                                        focusMinutesWeek:
                                            controller.totalFocusMinutesThisWeek,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : heroCard,
                    ],
                  );
                },
              ),
            ),
          ),
        ),

        if (controller.isLoading)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CupertinoActivityIndicator()),
          )
        else if (isSearching) ...[
          SliverToBoxAdapter(
            child: wrapWidth(
              AdaptiveSectionHeader(
                isIOS: widget.isIOS,
                title: 'Search Results (${searchResults.length})',
              ),
            ),
          ),
          if (searchResults.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateView(
                isIOS: widget.isIOS,
                icon: widget.isIOS
                    ? CupertinoIcons.search
                    : Icons.search_off_rounded,
                title: 'No matching tasks',
                subtitle: 'No tasks, notes, or tags matched "$_query".',
              ),
            )
          else
            SliverToBoxAdapter(
              child: wrapWidth(
                TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: searchResults,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: (t) => widget.onOpenFocusTimer(t),
                ),
              ),
            ),
        ] else if (overdueTasks.isEmpty &&
            dueTodayTasks.isEmpty &&
            completedTodayTasks.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyStateView(
              isIOS: widget.isIOS,
              icon: widget.isIOS
                  ? CupertinoIcons.sun_max_fill
                  : Icons.wb_sunny_rounded,
              title: 'All clear for Today',
              subtitle:
                  'Plan your top priorities or enjoy a distraction-free focus session.',
              actionLabel: 'Add Today Task',
              onAction: widget.onOpenQuickAdd,
            ),
          )
        else ...[
          if (overdueTasks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: wrapWidth(
                AdaptiveSectionHeader(
                  isIOS: widget.isIOS,
                  title: 'Overdue (${overdueTasks.length})',
                  accentColor: tokens.danger,
                  trailing: GestureDetector(
                    onTap: () =>
                        _rescheduleAllOverdue(controller, overdueTasks),
                    child: Text(
                      'Move to Today',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.primary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: wrapWidth(
                TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: overdueTasks,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: (t) => widget.onOpenFocusTimer(t),
                ),
              ),
            ),
          ],

          if (dueTodayTasks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: wrapWidth(
                AdaptiveSectionHeader(
                  isIOS: widget.isIOS,
                  title: 'Today (${dueTodayTasks.length})',
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: wrapWidth(
                TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: dueTodayTasks,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: (t) => widget.onOpenFocusTimer(t),
                ),
              ),
            ),
          ],

          if (completedTodayTasks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: wrapWidth(
                AdaptiveSectionHeader(
                  isIOS: widget.isIOS,
                  title: 'Completed Today (${completedTodayTasks.length})',
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: wrapWidth(
                TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: completedTodayTasks,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: (t) => widget.onOpenFocusTimer(t),
                ),
              ),
            ),
          ],
        ],

        SliverToBoxAdapter(child: SizedBox(height: useDesktopToolbar ? 36 : 110)),
      ],
    );
  }
}

class _DailyHeroCard extends StatelessWidget {
  const _DailyHeroCard({
    required this.isIOS,
    required this.greeting,
    required this.dateLabel,
    required this.completedToday,
    required this.dailyGoal,
    required this.openTodayCount,
    required this.streakDays,
    required this.progress,
    required this.onStartFocus,
  });

  final bool isIOS;
  final String greeting;
  final String dateLabel;
  final int completedToday;
  final int dailyGoal;
  final int openTodayCount;
  final int streakDays;
  final double progress;
  final VoidCallback onStartFocus;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final innerColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateLabel.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: tokens.primary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    greeting,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: tokens.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isIOS
                        ? CupertinoIcons.flame_fill
                        : Icons.local_fire_department_rounded,
                    size: 15,
                    color: tokens.warning,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${streakDays}d streak',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.warning,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 7,
            child: Stack(
              children: [
                Container(color: tokens.elevatedSurface),
                FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      color: completedToday >= dailyGoal
                          ? tokens.success
                          : tokens.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                '$completedToday of $dailyGoal daily goal · $openTodayCount remaining',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: tokens.textSecondary,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            GestureDetector(
              onTap: onStartFocus,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isIOS
                        ? CupertinoIcons.play_circle_fill
                        : Icons.play_circle_filled_rounded,
                    size: 16,
                    color: tokens.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Focus',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tokens.primary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );

    if (tokens.isLiquidGlass) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(22),
        blurSigma: 22,
        tintOpacity: tokens.isDark ? 0.44 : 0.66,
        padding: const EdgeInsets.all(16),
        child: innerColumn,
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isIOS
            ? tokens.cardSurface
            : Theme.of(context).colorScheme.primaryContainer.withValues(
                  alpha: tokens.isDark ? 0.35 : 0.45,
                ),
        borderRadius: BorderRadius.circular(isIOS ? 14 : 20),
        border: isIOS
            ? null
            : Border.all(
                color: tokens.primary.withValues(alpha: 0.16),
              ),
      ),
      child: innerColumn,
    );
  }
}

class _TodayOverviewMetricsCard extends StatelessWidget {
  const _TodayOverviewMetricsCard({
    required this.isIOS,
    required this.overdueCount,
    required this.dueTodayCount,
    required this.flaggedCount,
    required this.focusMinutesWeek,
  });

  final bool isIOS;
  final int overdueCount;
  final int dueTodayCount;
  final int flaggedCount;
  final int focusMinutesWeek;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final items = [
      (
        label: 'Due Today',
        value: '$dueTodayCount',
        color: tokens.primary,
      ),
      (
        label: 'Overdue',
        value: '$overdueCount',
        color: overdueCount > 0 ? tokens.danger : tokens.textSecondary,
      ),
      (
        label: 'Flagged',
        value: '$flaggedCount',
        color: tokens.warning,
      ),
      (
        label: '7d Focus',
        value: TaskFormatters.formatDurationMinutes(focusMinutesWeek),
        color: tokens.success,
      ),
    ];

    final grid = Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Expanded(child: _metricCell(tokens, items[0])),
            const SizedBox(width: 10),
            Expanded(child: _metricCell(tokens, items[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _metricCell(tokens, items[2])),
            const SizedBox(width: 10),
            Expanded(child: _metricCell(tokens, items[3])),
          ],
        ),
      ],
    );

    if (tokens.isLiquidGlass) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(22),
        blurSigma: 22,
        tintOpacity: tokens.isDark ? 0.44 : 0.66,
        padding: const EdgeInsets.all(14),
        child: grid,
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.cardSurface,
        borderRadius: BorderRadius.circular(
          tokens.isWindows ? 12 : (isIOS ? 14 : 20),
        ),
        border: Border.all(
          color: tokens.divider.withValues(alpha: 0.4),
          width: 0.8,
        ),
      ),
      child: grid,
    );
  }

  Widget _metricCell(
    AdaptiveColorTokens tokens,
    ({String label, String value, Color color}) item,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: item.color.withValues(alpha: tokens.isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            item.value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: item.color,
              fontFeatures: const [FontFeature.tabularFigures()],
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}
