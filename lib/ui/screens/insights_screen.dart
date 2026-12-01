import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/task_priority.dart';
import '../../state/task_manager_controller.dart';
import '../widgets/adaptive_controls.dart';
import '../widgets/desktop_chrome.dart';

/// Productivity Analytics & Focus Insights computed live from SQLite history.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({
    super.key,
    required this.isIOS,
    required this.onStartFocus,
    required this.onOpenSettings,
  });

  final bool isIOS;
  final VoidCallback onStartFocus;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TaskManagerController>();
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final weeklyStats = controller.dailyCompletionsLast7Days();
    final breakdown = controller.projectBreakdown();
    final priorityCounts = controller.openPriorityBreakdown();

    final completionRatePct = (controller.overallCompletionRate * 100).round();
    final useDesktopToolbar = ResponsiveLayout.useDesktopToolbar(context);
    final hPad = ResponsiveLayout.horizontalPadding(context);

    Widget wrapWidth(Widget child) => wrapDesktopSliverWidth(
      context: context,
      maxWidth: 1120,
      child: child,
    );

    final kpiCards = [
      _KpiCard(
        isIOS: isIOS,
        icon: isIOS
            ? CupertinoIcons.flame_fill
            : Icons.local_fire_department_rounded,
        color: tokens.warning,
        label: 'Current Streak',
        value: '${controller.currentStreakDays} days',
      ),
      _KpiCard(
        isIOS: isIOS,
        icon: isIOS
            ? CupertinoIcons.checkmark_seal_fill
            : Icons.task_alt_rounded,
        color: tokens.success,
        label: 'Done This Week',
        value: '${controller.completedThisWeekCount}',
      ),
      _KpiCard(
        isIOS: isIOS,
        icon: isIOS ? CupertinoIcons.timer : Icons.timer_rounded,
        color: tokens.primary,
        label: 'Focus (7 Days)',
        value: TaskFormatters.formatDurationMinutes(
          controller.totalFocusMinutesThisWeek,
        ),
      ),
      _KpiCard(
        isIOS: isIOS,
        icon: isIOS
            ? CupertinoIcons.chart_pie_fill
            : Icons.pie_chart_rounded,
        color: const Color(0xFF5856D6),
        label: 'Completion Rate',
        value: '$completionRatePct%',
      ),
    ];

    Widget buildActivityAndFocusColumn() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdaptiveSectionHeader(
            isIOS: isIOS,
            title: 'Last 7 Days Activity',
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: _InsightsSurface(
              isIOS: isIOS,
              tokens: tokens,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 150,
                    child: CustomPaint(
                      painter: _WeeklyBarChartPainter(
                        stats: weeklyStats,
                        barColor: tokens.primary,
                        trackColor: tokens.elevatedSurface,
                        labelColor: tokens.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final day in weeklyStats)
                        Text(
                          DateFormat('E').format(day.date).substring(0, 1),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tokens.textSecondary,
                            decoration: TextDecoration.none,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 0),
            child: GestureDetector(
              onTap: onStartFocus,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: tokens.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(isIOS ? 14 : 18),
                  border: Border.all(
                    color: tokens.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: tokens.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isIOS ? CupertinoIcons.timer : Icons.timer_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Deep Focus Timer',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                              decoration: TextDecoration.none,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${TaskFormatters.formatDurationMinutes(controller.totalFocusMinutesAllTime)} total logged locally',
                            style: TextStyle(
                              fontSize: 13,
                              color: tokens.textSecondary,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isIOS
                          ? CupertinoIcons.chevron_forward
                          : Icons.arrow_forward_rounded,
                      color: tokens.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    Widget buildBreakdownAndPriorityColumn() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (breakdown.isNotEmpty) ...[
            AdaptiveSectionHeader(
              isIOS: isIOS,
              title: 'Progress by List',
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              child: _InsightsSurface(
                isIOS: isIOS,
                tokens: tokens,
                child: Column(
                  children: [
                    for (var i = 0; i < breakdown.length; i++) ...[
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Color(breakdown[i].colorValue),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              breakdown[i].label,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                          Text(
                            '${breakdown[i].completedCount}/${breakdown[i].total} done',
                            style: TextStyle(
                              fontSize: 13,
                              color: tokens.textSecondary,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: SizedBox(
                          height: 6,
                          child: Stack(
                            children: [
                              Container(color: tokens.elevatedSurface),
                              FractionallySizedBox(
                                widthFactor: breakdown[i].progress,
                                child: Container(
                                  color: Color(breakdown[i].colorValue),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (i < breakdown.length - 1) const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ),
          ],
          AdaptiveSectionHeader(
            isIOS: isIOS,
            title: 'Open Tasks by Priority',
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: _InsightsSurface(
              isIOS: isIOS,
              tokens: tokens,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (final prio in [
                    TaskPriority.urgent,
                    TaskPriority.high,
                    TaskPriority.medium,
                    TaskPriority.low,
                    TaskPriority.none,
                  ])
                    Expanded(
                      child: Column(
                        children: [
                        LiquidGlassIconBadge(
                          isIOS: isIOS,
                          icon: AppIcons.forPriority(prio, isIOS: isIOS),
                          color: prio == TaskPriority.none
                              ? tokens.textSecondary
                              : prio.color(isDark: tokens.isDark),
                          size: 28,
                          iconSize: 14,
                          filled: false,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${priorityCounts[prio] ?? 0}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: prio == TaskPriority.none
                                ? tokens.textSecondary
                                : prio.color(isDark: tokens.isDark),
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          prio.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textSecondary,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      physics: isIOS
          ? const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())
          : null,
      slivers: [
        if (useDesktopToolbar)
          DesktopSliverToolbar(
            isIOS: isIOS,
            title: 'Insights',
            subtitle: '$completionRatePct% completion',
            actions: [
              LiquidGlassIconButton(
                isIOS: isIOS,
                icon: isIOS ? CupertinoIcons.timer : Icons.timer_outlined,
                tooltip: 'Focus Timer',
                onTap: onStartFocus,
              ),
              LiquidGlassIconButton(
                isIOS: isIOS,
                icon: isIOS
                    ? CupertinoIcons.gear_alt
                    : Icons.settings_outlined,
                tooltip: 'Settings',
                onTap: onOpenSettings,
              ),
            ],
          )
        else if (isIOS)
          CupertinoSliverNavigationBar(
            largeTitle: const Text('Insights'),
            backgroundColor: tokens.isLiquidGlass
                ? (tokens.isDark
                    ? const Color(0x880D1220)
                    : const Color(0x99F3F6FC))
                : null,
            border: null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LiquidGlassIconButton(
                  isIOS: true,
                  icon: CupertinoIcons.timer,
                  tooltip: 'Focus Timer',
                  onTap: onStartFocus,
                ),
                const SizedBox(width: 8),
                LiquidGlassIconButton(
                  isIOS: true,
                  icon: CupertinoIcons.gear_alt,
                  tooltip: 'Settings',
                  onTap: onOpenSettings,
                ),
              ],
            ),
          )
        else
          SliverAppBar.large(
            backgroundColor: tokens.isLiquidGlass ? Colors.transparent : null,
            surfaceTintColor: tokens.isLiquidGlass ? Colors.transparent : null,
            title: const Text('Insights'),
            actions: [
              LiquidGlassIconButton(
                isIOS: false,
                icon: Icons.timer_outlined,
                tooltip: 'Focus Timer',
                onTap: onStartFocus,
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: LiquidGlassIconButton(
                  isIOS: false,
                  icon: Icons.settings_outlined,
                  tooltip: 'Settings',
                  onTap: onOpenSettings,
                ),
              ),
            ],
          ),

        SliverToBoxAdapter(
          child: wrapWidth(
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 740 ? 4 : 2;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: kpiCards.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: cols == 4 ? 1.55 : 1.68,
                    ),
                    itemBuilder: (_, index) => kpiCards[index],
                  );
                },
              ),
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: wrapWidth(
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 760) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: buildActivityAndFocusColumn()),
                      Expanded(child: buildBreakdownAndPriorityColumn()),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    buildActivityAndFocusColumn(),
                    buildBreakdownAndPriorityColumn(),
                  ],
                );
              },
            ),
          ),
        ),

        SliverToBoxAdapter(child: SizedBox(height: useDesktopToolbar ? 36 : 110)),
      ],
    );
  }
}

class _InsightsSurface extends StatelessWidget {
  const _InsightsSurface({
    required this.isIOS,
    required this.tokens,
    required this.child,
  });

  final bool isIOS;
  final AdaptiveColorTokens tokens;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (tokens.isLiquidGlass) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(18),
        blurSigma: 20,
        padding: const EdgeInsets.all(16),
        child: child,
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.cardSurface,
        borderRadius: BorderRadius.circular(isIOS ? 14 : 18),
        border: isIOS
            ? null
            : Border.all(
                color: tokens.divider.withValues(alpha: 0.35),
                width: 0.6,
              ),
      ),
      child: child,
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.isIOS,
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final bool isIOS;
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final inner = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            LiquidGlassIconBadge(
              isIOS: isIOS,
              icon: icon,
              color: color,
              size: 28,
              iconSize: 15,
              filled: false,
              borderRadius: BorderRadius.circular(9),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.textSecondary,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ],
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: tokens.textPrimary,
            decoration: TextDecoration.none,
          ),
        ),
      ],
    );

    if (tokens.isLiquidGlass) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(18),
        blurSigma: 20,
        padding: const EdgeInsets.all(14),
        child: inner,
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.cardSurface,
        borderRadius: BorderRadius.circular(isIOS ? 14 : 18),
        border: isIOS
            ? null
            : Border.all(
                color: tokens.divider.withValues(alpha: 0.35),
                width: 0.6,
              ),
      ),
      child: inner,
    );
  }
}

class _WeeklyBarChartPainter extends CustomPainter {
  const _WeeklyBarChartPainter({
    required this.stats,
    required this.barColor,
    required this.trackColor,
    required this.labelColor,
  });

  final List<DailyCompletionStat> stats;
  final Color barColor;
  final Color trackColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (stats.isEmpty) return;

    var maxVal = 1;
    for (final s in stats) {
      maxVal = math.max(maxVal, s.completedCount);
    }

    final slotWidth = size.width / stats.length;
    final barWidth = math.min(26.0, slotWidth * 0.48);
    const topLabelSpace = 22.0;
    final maxBarHeight = size.height - topLabelSpace;

    for (var i = 0; i < stats.length; i++) {
      final stat = stats[i];
      final x = slotWidth * i + (slotWidth - barWidth) / 2;
      final ratio = stat.completedCount / maxVal;
      final barHeight = stat.completedCount == 0
          ? 6.0
          : math.max(12.0, maxBarHeight * ratio);

      final trackRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, topLabelSpace, barWidth, maxBarHeight),
        const Radius.circular(8),
      );
      canvas.drawRRect(trackRect, Paint()..color = trackColor);

      final fillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x,
          size.height - barHeight,
          barWidth,
          barHeight,
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        fillRect,
        Paint()
          ..color = stat.completedCount == 0
              ? barColor.withValues(alpha: 0.25)
              : barColor,
      );

      if (stat.completedCount > 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${stat.completedCount}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: labelColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        tp.layout();
        tp.paint(
          canvas,
          Offset(x + (barWidth - tp.width) / 2, size.height - barHeight - 16),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WeeklyBarChartPainter oldDelegate) {
    return oldDelegate.stats != stats || oldDelegate.barColor != barColor;
  }
}
