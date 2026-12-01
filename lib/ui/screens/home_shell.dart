import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/app_settings.dart';
import '../../models/task_item.dart';
import '../../models/task_list.dart';
import '../../state/task_manager_controller.dart';
import '../widgets/adaptive_action_pill.dart';
import '../widgets/desktop_chrome.dart';
import '../widgets/quick_add_sheet.dart';
import 'focus_timer_sheet.dart';
import 'insights_screen.dart';
import 'list_detail_screen.dart';
import 'lists_screen.dart';
import 'settings_screen.dart';
import 'task_editor_sheet.dart';
import 'today_screen.dart';
import 'upcoming_screen.dart';

/// Root responsive navigation shell adapting natively between:
/// - Desktop & Tablet (>= 720px / macOS / Windows): collapsible sidebar + master-detail pane
/// - iOS Phone: `CupertinoTabScaffold` or Liquid Glass capsule dock
/// - Android Phone: Material 3 `Scaffold` with `NavigationBar` + FAB or Liquid Glass dock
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
  SmartViewType? _activeSmartView;
  TaskList? _activeList;
  bool? _userCollapsedSidebar;

  void _selectTab(int index, TaskManagerController controller) {
    AdaptivePlatform.selectionHaptic(controller);
    setState(() {
      _selectedIndex = index;
      _activeSmartView = null;
      _activeList = null;
    });
  }

  void _openSmartViewDesktop(
    SmartViewType view,
    TaskManagerController controller,
  ) {
    AdaptivePlatform.selectionHaptic(controller);
    setState(() {
      _activeSmartView = view;
      _activeList = null;
    });
  }

  void _openListDesktop(TaskList list, TaskManagerController controller) {
    AdaptivePlatform.selectionHaptic(controller);
    setState(() {
      _activeList = list;
      _activeSmartView = null;
    });
  }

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
        initialListId: _activeList?.id,
        initialDueAt: initialDueAt ?? (_selectedIndex == 0 ? today : null),
        initialFlagged: _activeSmartView == SmartViewType.flagged,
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
    if (widget.isIOS || DesktopUiScope.isDesktopOf(context)) {
      AdaptivePlatform.showModalSheet<void>(
        context: context,
        isIOS: widget.isIOS,
        fullHeight: true,
        builder: (_) => SettingsScreen(isIOS: widget.isIOS),
      );
    } else {
      AdaptivePlatform.pushPage<void>(
        context: context,
        isIOS: false,
        builder: (_) => const SettingsScreen(isIOS: false),
      );
    }
  }

  Widget _buildTab(
    int index,
    TaskManagerController controller, {
    bool useSidebar = false,
  }) {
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
          onSelectSmartView: useSidebar
              ? (v) => _openSmartViewDesktop(v, controller)
              : null,
          onSelectList: useSidebar
              ? (l) => _openListDesktop(l, controller)
              : null,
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

    if (ResponsiveLayout.useSidebar(context)) {
      final liveActiveList = _activeList == null
          ? null
          : controller.findList(_activeList!.id);
      final activeSmartView = _activeSmartView;
      final hasDetailView = activeSmartView != null || liveActiveList != null;
      final autoCompact = ResponsiveLayout.isCompactSidebarWidth(context);
      final collapsed = _userCollapsedSidebar ?? autoCompact;
      final useMeta = widget.isIOS;

      final sidebarDestinations = [
        for (final item in dockItems)
          DesktopNavDestination(
            label: item.label,
            icon: item.icon,
            activeIcon: item.activeIcon,
            badgeCount: item.badgeCount,
          ),
      ];

      final splitContent = DesktopBackdrop(
        isIOS: widget.isIOS,
        child: Row(
          children: [
            DesktopNavigationSidebar(
              isIOS: widget.isIOS,
              destinations: sidebarDestinations,
              selectedIndex: _selectedIndex,
              selectedSmartView: activeSmartView,
              selectedListId: liveActiveList?.id,
              lists: controller.lists,
              countForSmartView: controller.countForSmartView,
              openCountForList: controller.openCountForList,
              collapsed: collapsed,
              onToggleCollapse: () => setState(() {
                _userCollapsedSidebar = !collapsed;
              }),
              onSelectTab: (idx) => _selectTab(idx, controller),
              onCreateTask: () => _openQuickAdd(controller),
              onOpenSmartView: (v) => _openSmartViewDesktop(v, controller),
              onOpenList: (l) => _openListDesktop(l, controller),
              onOpenFocusTimer: () => _openFocusTimer(controller),
              onOpenSettings: _openSettings,
            ),
            Expanded(
              child: Stack(
                children: [
                  if (hasDetailView)
                    ListDetailScreen(
                      key: ValueKey(
                        activeSmartView?.name ?? liveActiveList?.id,
                      ),
                      isIOS: widget.isIOS,
                      smartView: activeSmartView,
                      taskList: liveActiveList,
                      embeddedDesktop: true,
                      onCloseEmbedded: () => setState(() {
                        _activeSmartView = null;
                        _activeList = null;
                      }),
                    )
                  else
                    IndexedStack(
                      index: _selectedIndex,
                      children: [
                        for (var i = 0; i < 4; i++)
                          _buildTab(i, controller, useSidebar: true),
                      ],
                    ),
                  if (!hasDetailView && controller.pendingUndo != null)
                    Positioned(
                      left: 24,
                      right: 24,
                      bottom: 18,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: AdaptiveUndoBanner(
                            isIOS: widget.isIOS,
                            undoAction: controller.pendingUndo,
                            onUndo: controller.performUndo,
                            onDismiss: controller.dismissUndo,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );

      final shellBody = widget.isIOS
          ? CupertinoPageScaffold(
              backgroundColor: Colors.transparent,
              child: Material(
                type: MaterialType.transparency,
                child: splitContent,
              ),
            )
          : Scaffold(
              backgroundColor: Colors.transparent,
              body: splitContent,
            );

      final isDesktopHost = DesktopUiScope.isDesktopOf(context);
      if (!isDesktopHost) {
        return shellBody;
      }

      return CallbackShortcuts(
        bindings: {
          SingleActivator(
            LogicalKeyboardKey.keyN,
            meta: useMeta,
            control: !useMeta,
          ): () => _openQuickAdd(controller),
          SingleActivator(
            LogicalKeyboardKey.digit1,
            meta: useMeta,
            control: !useMeta,
          ): () => _selectTab(0, controller),
          SingleActivator(
            LogicalKeyboardKey.digit2,
            meta: useMeta,
            control: !useMeta,
          ): () => _selectTab(1, controller),
          SingleActivator(
            LogicalKeyboardKey.digit3,
            meta: useMeta,
            control: !useMeta,
          ): () => _selectTab(2, controller),
          SingleActivator(
            LogicalKeyboardKey.digit4,
            meta: useMeta,
            control: !useMeta,
          ): () => _selectTab(3, controller),
          SingleActivator(
            LogicalKeyboardKey.keyT,
            meta: useMeta,
            control: !useMeta,
          ): () => _openFocusTimer(controller),
          SingleActivator(
            LogicalKeyboardKey.comma,
            meta: useMeta,
            control: !useMeta,
          ): _openSettings,
          SingleActivator(
            LogicalKeyboardKey.keyB,
            meta: useMeta,
            control: !useMeta,
          ): () => setState(() {
                _userCollapsedSidebar = !collapsed;
              }),
        },
        child: Focus(
          autofocus: true,
          child: shellBody,
        ),
      );
    }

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
