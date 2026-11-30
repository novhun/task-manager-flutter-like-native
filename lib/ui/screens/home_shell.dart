import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/task_item.dart';
import '../../state/task_manager_controller.dart';
import '../widgets/adaptive_action_pill.dart';
import '../widgets/quick_add_sheet.dart';
import 'focus_timer_sheet.dart';
import 'insights_screen.dart';
import 'lists_screen.dart';
import 'settings_screen.dart';
import 'task_editor_sheet.dart';
import 'today_screen.dart';
import 'upcoming_screen.dart';

/// Root 4-tab navigation shell adapting natively between:
/// - iOS: `CupertinoTabScaffold` with translucent `CupertinoTabBar`
/// - Android: Material 3 `Scaffold` with `NavigationBar` and `FloatingActionButton.extended`
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.isIOS,
  });

  final bool isIOS;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  void _openQuickAdd(
    TaskManagerController controller, {
    DateTime? initialDueAt,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    AdaptivePlatform.showModalSheet<void>(
      context: context,
      isIOS: widget.isIOS,
      builder: (_) => QuickAddSheet(
        isIOS: widget.isIOS,
        controller: controller,
        initialDueAt: initialDueAt ?? (_selectedIndex == 0 ? today : null),
        onOpenFullEditor: (draft) => _openTaskEditor(controller, draft),
      ),
    );
  }

  void _openTaskEditor(TaskManagerController controller, [TaskItem? task]) {
    AdaptivePlatform.showModalSheet<void>(
      context: context,
      isIOS: widget.isIOS,
      fullHeight: true,
      builder: (_) => TaskEditorSheet(
        isIOS: widget.isIOS,
        controller: controller,
        initialTask: task,
        onStartFocus: (t) => _openFocusTimer(controller, t),
      ),
    );
  }

  void _openFocusTimer(TaskManagerController controller, [TaskItem? task]) {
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

  void _openSettings() {
    if (widget.isIOS) {
      AdaptivePlatform.showModalSheet<void>(
        context: context,
        isIOS: true,
        fullHeight: true,
        builder: (_) => const SettingsScreen(isIOS: true),
      );
    } else {
      AdaptivePlatform.pushPage<void>(
        context: context,
        isIOS: false,
        builder: (_) => const SettingsScreen(isIOS: false),
      );
    }
  }

  Widget _buildTab(int index, TaskManagerController controller) {
    switch (index) {
      case 0:
        return TodayScreen(
          isIOS: widget.isIOS,
          onOpenQuickAdd: () => _openQuickAdd(controller),
          onOpenTaskEditor: (t) => _openTaskEditor(controller, t),
          onOpenFocusTimer: (t) => _openFocusTimer(controller, t),
          onOpenSettings: _openSettings,
        );
      case 1:
        return ListsScreen(
          isIOS: widget.isIOS,
          onOpenQuickAdd: () => _openQuickAdd(controller),
          onOpenSettings: _openSettings,
        );
      case 2:
        return UpcomingScreen(
          isIOS: widget.isIOS,
          onOpenQuickAddForDate: (d) =>
              _openQuickAdd(controller, initialDueAt: d),
          onOpenTaskEditor: (t) => _openTaskEditor(controller, t),
          onOpenFocusTimer: (t) => _openFocusTimer(controller, t),
        );
      case 3:
      default:
        return InsightsScreen(
          isIOS: widget.isIOS,
          onStartFocus: () => _openFocusTimer(controller),
          onOpenSettings: _openSettings,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TaskManagerController>();
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);

    if (controller.errorMessage != null) {
      final errorBody = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.isIOS
                    ? CupertinoIcons.exclamationmark_triangle_fill
                    : Icons.error_outline_rounded,
                size: 44,
                color: tokens.danger,
              ),
              const SizedBox(height: 12),
              Text(
                controller.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.textPrimary),
              ),
              const SizedBox(height: 16),
              if (widget.isIOS)
                CupertinoButton.filled(
                  onPressed: controller.initialize,
                  child: const Text('Retry'),
                )
              else
                FilledButton(
                  onPressed: controller.initialize,
                  child: const Text('Retry'),
                ),
            ],
          ),
        ),
      );
      return widget.isIOS
          ? CupertinoPageScaffold(child: errorBody)
          : Scaffold(body: errorBody);
    }

    final isGlass = tokens.isLiquidGlass;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 80;
    final dockItems = [
      LiquidGlassTabItem(
        label: 'Today',
        icon: widget.isIOS ? CupertinoIcons.calendar_today : Icons.today_outlined,
        activeIcon:
            widget.isIOS ? CupertinoIcons.calendar_today : Icons.today_rounded,
        badgeCount: controller.todayCount + controller.overdueCount,
      ),
      LiquidGlassTabItem(
        label: 'Lists',
        icon: widget.isIOS ? CupertinoIcons.list_bullet : Icons.view_list_outlined,
        activeIcon:
            widget.isIOS ? CupertinoIcons.list_bullet : Icons.view_list_rounded,
      ),
      LiquidGlassTabItem(
        label: 'Upcoming',
        icon: widget.isIOS
            ? CupertinoIcons.calendar
            : Icons.calendar_month_outlined,
        activeIcon: widget.isIOS
            ? CupertinoIcons.calendar
            : Icons.calendar_month_rounded,
      ),
      LiquidGlassTabItem(
        label: 'Insights',
        icon: widget.isIOS
            ? CupertinoIcons.chart_bar
            : Icons.insights_outlined,
        activeIcon: widget.isIOS
            ? CupertinoIcons.chart_bar_fill
            : Icons.insights_rounded,
      ),
    ];

    if (widget.isIOS && isGlass) {
      return Stack(
        children: [
          LiquidGlassBackdrop(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                for (var i = 0; i < 4; i++)
                  CupertinoTabView(
                    builder: (context) => CupertinoPageScaffold(
                      backgroundColor: Colors.transparent,
                      child: _buildTab(i, controller),
                    ),
                  ),
              ],
            ),
          ),
          if (!keyboardVisible)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LiquidGlassTabDock(
                items: dockItems,
                selectedIndex: _selectedIndex,
                accentColor: tokens.primary,
                inactiveColor: tokens.textSecondary,
                badgeColor: tokens.danger,
                isIOS: true,
                onSelect: (index) {
                  AdaptivePlatform.selectionHaptic(controller);
                  setState(() => _selectedIndex = index);
                },
                onCreateTap: () => _openQuickAdd(controller),
              ),
            ),
          if (controller.pendingUndo != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 84 + MediaQuery.paddingOf(context).bottom,
              child: AdaptiveUndoBanner(
                isIOS: true,
                undoAction: controller.pendingUndo,
                onUndo: controller.performUndo,
                onDismiss: controller.dismissUndo,
              ),
            ),
        ],
      );
    }

    if (widget.isIOS) {
      return Stack(
        children: [
          CupertinoTabScaffold(
            tabBar: CupertinoTabBar(
              currentIndex: _selectedIndex,
              onTap: (index) {
                AdaptivePlatform.selectionHaptic(controller);
                setState(() => _selectedIndex = index);
              },
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.calendar_today),
                  label: 'Today',
                ),
                BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.list_bullet),
                  label: 'Lists',
                ),
                BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.calendar),
                  label: 'Upcoming',
                ),
                BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.chart_bar_fill),
                  label: 'Insights',
                ),
              ],
            ),
            tabBuilder: (context, index) {
              return CupertinoTabView(
                builder: (context) => CupertinoPageScaffold(
                  backgroundColor: tokens.background,
                  child: _buildTab(index, controller),
                ),
              );
            },
          ),
          if (controller.pendingUndo != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 62 + MediaQuery.paddingOf(context).bottom,
              child: AdaptiveUndoBanner(
                isIOS: true,
                undoAction: controller.pendingUndo,
                onUndo: controller.performUndo,
                onDismiss: controller.dismissUndo,
              ),
            ),
        ],
      );
    }

    if (isGlass) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: LiquidGlassBackdrop(
          child: Stack(
            children: [
              IndexedStack(
                index: _selectedIndex,
                children: [
                  for (var i = 0; i < 4; i++) _buildTab(i, controller),
                ],
              ),
              if (!keyboardVisible)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: LiquidGlassTabDock(
                    items: dockItems,
                    selectedIndex: _selectedIndex,
                    accentColor: tokens.primary,
                    inactiveColor: tokens.textSecondary,
                    badgeColor: tokens.danger,
                    isIOS: false,
                    onSelect: (index) {
                      AdaptivePlatform.selectionHaptic(controller);
                      setState(() => _selectedIndex = index);
                    },
                    onCreateTap: () => _openQuickAdd(controller),
                  ),
                ),
              if (controller.pendingUndo != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 84 + MediaQuery.paddingOf(context).bottom,
                  child: AdaptiveUndoBanner(
                    isIOS: false,
                    undoAction: controller.pendingUndo,
                    onUndo: controller.performUndo,
                    onDismiss: controller.dismissUndo,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: tokens.background,
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: [
              for (var i = 0; i < 4; i++) _buildTab(i, controller),
            ],
          ),
          if (controller.pendingUndo != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 84,
              child: AdaptiveUndoBanner(
                isIOS: false,
                undoAction: controller.pendingUndo,
                onUndo: controller.performUndo,
                onDismiss: controller.dismissUndo,
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openQuickAdd(controller),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Task'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          AdaptivePlatform.selectionHaptic(controller);
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_list_outlined),
            selectedIcon: Icon(Icons.view_list_rounded),
            label: 'Lists',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Upcoming',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Insights',
          ),
        ],
      ),
    );
  }
}
