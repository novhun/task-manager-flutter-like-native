import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/task_item.dart';
import '../../state/task_manager_controller.dart';
import '../widgets/adaptive_controls.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/task_list_section.dart';

enum _ScheduleMode { agenda, day }

/// Interactive Calendar strip + Chronological Upcoming Agenda screen.
class UpcomingScreen extends StatefulWidget {
  const UpcomingScreen({
    super.key,
    required this.isIOS,
    required this.onOpenQuickAddForDate,
    required this.onOpenTaskEditor,
    required this.onOpenFocusTimer,
  });

  final bool isIOS;
  final ValueChanged<DateTime> onOpenQuickAddForDate;
  final ValueChanged<TaskItem> onOpenTaskEditor;
  final ValueChanged<TaskItem> onOpenFocusTimer;

  @override
  State<UpcomingScreen> createState() => _UpcomingScreenState();
}

class _UpcomingScreenState extends State<UpcomingScreen> {
  late DateTime _selectedDate;
  _ScheduleMode _mode = _ScheduleMode.agenda;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TaskManagerController>();
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final weekEnd = today.add(const Duration(days: 7));

    final stripDays = List.generate(
      14,
      (i) => today.add(Duration(days: i)),
    );

    final allOpen = controller.sortTasks(
      controller.tasks.where((t) => !t.isCompleted).toList(),
      controller.settings.sortOption,
    );

    final overdue = allOpen.where((t) => t.isOverdue(now)).toList();
    final dueToday = allOpen
        .where((t) => t.isDueToday(now) && !t.isOverdue(now))
        .toList();
    final dueTomorrow = allOpen.where((t) => t.isDueTomorrow(now)).toList();
    final dueThisWeek = allOpen.where((t) {
      if (t.dueAt == null) return false;
      final day = DateTime(t.dueAt!.year, t.dueAt!.month, t.dueAt!.day);
      return day.isAfter(tomorrow) && !day.isAfter(weekEnd);
    }).toList();
    final dueLater = allOpen.where((t) {
      if (t.dueAt == null) return false;
      final day = DateTime(t.dueAt!.year, t.dueAt!.month, t.dueAt!.day);
      return day.isAfter(weekEnd);
    }).toList();
    final unscheduled = allOpen.where((t) => t.dueAt == null).toList();

    final dayTasks = controller.tasksForDate(_selectedDate);

    return CustomScrollView(
      physics: widget.isIOS
          ? const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())
          : null,
      slivers: [
        if (widget.isIOS)
          CupertinoSliverNavigationBar(
            largeTitle: const Text('Upcoming'),
            backgroundColor: tokens.isLiquidGlass
                ? (tokens.isDark
                    ? const Color(0x880D1220)
                    : const Color(0x99F3F6FC))
                : null,
            border: null,
            trailing: LiquidGlassIconButton(
              isIOS: true,
              icon: CupertinoIcons.plus,
              tooltip: 'Schedule Task',
              onTap: () => widget.onOpenQuickAddForDate(_selectedDate),
            ),
          )
        else
          SliverAppBar.large(
            backgroundColor: tokens.isLiquidGlass ? Colors.transparent : null,
            surfaceTintColor: tokens.isLiquidGlass ? Colors.transparent : null,
            title: const Text('Upcoming'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: LiquidGlassIconButton(
                  isIOS: false,
                  icon: Icons.add_rounded,
                  tooltip: 'Schedule Task',
                  onTap: () => widget.onOpenQuickAddForDate(_selectedDate),
                ),
              ),
            ],
          ),

        // Mode Switch + 14-day Calendar Strip
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdaptiveSegmentedControl<_ScheduleMode>(
                  isIOS: widget.isIOS,
                  value: _mode,
                  segments: const {
                    _ScheduleMode.agenda: 'Agenda',
                    _ScheduleMode.day: 'Calendar Day',
                  },
                  onChanged: (val) => setState(() => _mode = val),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: stripDays.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final day = stripDays[index];
                      final isSelected = _isSameDay(day, _selectedDate);
                      final isToday = _isSameDay(day, today);
                      final hasTasks = controller.tasks.any(
                        (t) => !t.isCompleted && t.isDueOnDate(day),
                      );
                      final dayColumn = SizedBox(
                        width: 52,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                DateFormat('E').format(day).substring(0, 3),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white.withValues(alpha: 0.9)
                                      : tokens.textSecondary,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white
                                      : tokens.textPrimary,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: hasTasks
                                      ? (isSelected
                                          ? Colors.white
                                          : tokens.primary)
                                      : Colors.transparent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );

                      return GestureDetector(
                        onTap: () => setState(() {
                          _selectedDate = day;
                          _mode = _ScheduleMode.day;
                        }),
                        child: tokens.isLiquidGlass
                            ? LiquidGlassSurface(
                                borderRadius: BorderRadius.circular(16),
                                blurSigma: 18,
                                tintColor: isSelected
                                    ? tokens.primary
                                    : (isToday ? tokens.primary : null),
                                tintOpacity: isSelected
                                    ? (tokens.isDark ? 0.78 : 0.88)
                                    : (isToday
                                          ? (tokens.isDark ? 0.24 : 0.16)
                                          : (tokens.isDark ? 0.38 : 0.60)),
                                child: dayColumn,
                              )
                            : AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 52,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? tokens.primary
                                      : tokens.cardSurface,
                                  borderRadius: BorderRadius.circular(
                                    widget.isIOS ? 12 : 16,
                                  ),
                                  border: isToday && !isSelected
                                      ? Border.all(
                                          color: tokens.primary,
                                          width: 1.4,
                                        )
                                      : null,
                                ),
                                child: dayColumn,
                              ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        if (_mode == _ScheduleMode.day) ...[
          SliverToBoxAdapter(
            child: AdaptiveSectionHeader(
              isIOS: widget.isIOS,
              title: DateFormat('EEEE, MMM d').format(_selectedDate),
              trailing: GestureDetector(
                onTap: () => widget.onOpenQuickAddForDate(_selectedDate),
                child: Text(
                  '+ Add for day',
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
          if (dayTasks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateView(
                isIOS: widget.isIOS,
                icon: widget.isIOS
                    ? CupertinoIcons.calendar
                    : Icons.event_available_rounded,
                title: 'No tasks on ${DateFormat('MMM d').format(_selectedDate)}',
                subtitle: 'Schedule a task for this day to plan ahead.',
                actionLabel: 'Schedule Task',
                onAction: () => widget.onOpenQuickAddForDate(_selectedDate),
              ),
            )
          else
            SliverToBoxAdapter(
              child: TaskListSection(
                isIOS: widget.isIOS,
                controller: controller,
                tasks: dayTasks,
                onOpenTask: widget.onOpenTaskEditor,
                onStartFocus: widget.onOpenFocusTimer,
              ),
            ),
        ] else ...[
          if (overdue.isEmpty &&
              dueToday.isEmpty &&
              dueTomorrow.isEmpty &&
              dueThisWeek.isEmpty &&
              dueLater.isEmpty &&
              unscheduled.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateView(
                isIOS: widget.isIOS,
                icon: widget.isIOS
                    ? CupertinoIcons.calendar_badge_plus
                    : Icons.calendar_month_rounded,
                title: 'Your schedule is wide open',
                subtitle: 'Add tasks with due dates to organize your week.',
                actionLabel: 'Add Scheduled Task',
                onAction: () => widget.onOpenQuickAddForDate(today),
              ),
            )
          else ...[
            if (overdue.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: AdaptiveSectionHeader(
                  isIOS: widget.isIOS,
                  title: 'Overdue (${overdue.length})',
                  accentColor: tokens.danger,
                ),
              ),
              SliverToBoxAdapter(
                child: TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: overdue,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: widget.onOpenFocusTimer,
                ),
              ),
            ],
            if (dueToday.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: AdaptiveSectionHeader(
                  isIOS: widget.isIOS,
                  title: 'Today (${dueToday.length})',
                ),
              ),
              SliverToBoxAdapter(
                child: TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: dueToday,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: widget.onOpenFocusTimer,
                ),
              ),
            ],
            if (dueTomorrow.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: AdaptiveSectionHeader(
                  isIOS: widget.isIOS,
                  title: 'Tomorrow (${dueTomorrow.length})',
                ),
              ),
              SliverToBoxAdapter(
                child: TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: dueTomorrow,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: widget.onOpenFocusTimer,
                ),
              ),
            ],
            if (dueThisWeek.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: AdaptiveSectionHeader(
                  isIOS: widget.isIOS,
                  title: 'Next 7 Days (${dueThisWeek.length})',
                ),
              ),
              SliverToBoxAdapter(
                child: TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: dueThisWeek,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: widget.onOpenFocusTimer,
                ),
              ),
            ],
            if (dueLater.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: AdaptiveSectionHeader(
                  isIOS: widget.isIOS,
                  title: 'Later (${dueLater.length})',
                ),
              ),
              SliverToBoxAdapter(
                child: TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: dueLater,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: widget.onOpenFocusTimer,
                ),
              ),
            ],
            if (unscheduled.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: AdaptiveSectionHeader(
                  isIOS: widget.isIOS,
                  title: 'No Due Date (${unscheduled.length})',
                ),
              ),
              SliverToBoxAdapter(
                child: TaskListSection(
                  isIOS: widget.isIOS,
                  controller: controller,
                  tasks: unscheduled,
                  onOpenTask: widget.onOpenTaskEditor,
                  onStartFocus: widget.onOpenFocusTimer,
                ),
              ),
            ],
          ],
        ],

        const SliverToBoxAdapter(child: SizedBox(height: 110)),
      ],
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
