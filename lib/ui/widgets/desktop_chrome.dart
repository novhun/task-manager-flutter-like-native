import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/app_settings.dart';
import '../../models/task_list.dart';

/// Atmospheric desktop background adapter rendering Liquid Glass on macOS/Glass
/// or Windows 11 Mica subtle cool-surface depth on Windows Fluent.
class DesktopBackdrop extends StatelessWidget {
  const DesktopBackdrop({
    super.key,
    required this.isIOS,
    required this.child,
  });

  final bool isIOS;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    if (tokens.isLiquidGlass) {
      return LiquidGlassBackdrop(child: child);
    }

    if (tokens.isWindows) {
      return Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: tokens.isDark
                    ? const [
                        Color(0xFF1A1D24),
                        Color(0xFF202020),
                        Color(0xFF191C22),
                      ]
                    : const [
                        Color(0xFFEFF4FA),
                        Color(0xFFF3F3F3),
                        Color(0xFFEAF1F9),
                      ],
              ),
            ),
          ),
          Positioned(
            top: -120,
            left: -80,
            child: IgnorePointer(
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      tokens.primary.withValues(alpha: tokens.isDark ? 0.14 : 0.08),
                      tokens.primary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      );
    }

    return ColoredBox(color: tokens.background, child: child);
  }
}

/// Responsive layout helpers for phone, foldable (e.g. iPhone Duo), tablet,
/// and desktop screens.
class ResponsiveLayout {
  const ResponsiveLayout._();

  static bool hasFoldOrHinge(BuildContext context) {
    final features = MediaQuery.displayFeaturesOf(context);
    return features.any(
      (f) =>
          f.type == DisplayFeatureType.fold ||
          f.type == DisplayFeatureType.hinge,
    );
  }

  static bool isUnfoldedDuo(BuildContext context) {
    if (DesktopUiScope.isDesktopOf(context)) return false;
    final width = MediaQuery.sizeOf(context).width;
    return width >= 640 || (hasFoldOrHinge(context) && width >= 580);
  }

  static bool useSidebar(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = DesktopUiScope.isDesktopOf(context);
    if (isDesktop) return width >= 620;
    return width >= 640 || (hasFoldOrHinge(context) && width >= 580);
  }

  static bool useDesktopToolbar(BuildContext context) => useSidebar(context);

  static bool isCompactSidebarWidth(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 920;

  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1120) return 28;
    if (width >= 640) return 22;
    return 16;
  }
}

/// Destination metadata for [DesktopNavigationSidebar].
class DesktopNavDestination {
  const DesktopNavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;
}

/// Authentic macOS frosted sidebar (`NavigationSplitView` feel) or Windows 11
/// Fluent `NavigationView` expandable pane with keyboard-shortcut hints.
class DesktopNavigationSidebar extends StatelessWidget {
  const DesktopNavigationSidebar({
    super.key,
    required this.isIOS,
    required this.destinations,
    required this.selectedIndex,
    required this.lists,
    required this.countForSmartView,
    required this.openCountForList,
    required this.onSelectTab,
    required this.onCreateTask,
    required this.onOpenSmartView,
    required this.onOpenList,
    required this.onOpenFocusTimer,
    required this.onOpenSettings,
    this.selectedSmartView,
    this.selectedListId,
    this.collapsed = false,
    this.onToggleCollapse,
  });

  final bool isIOS;
  final List<DesktopNavDestination> destinations;
  final int selectedIndex;
  final List<TaskList> lists;
  final int Function(SmartViewType view) countForSmartView;
  final int Function(String listId) openCountForList;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onCreateTask;
  final ValueChanged<SmartViewType> onOpenSmartView;
  final ValueChanged<TaskList> onOpenList;
  final VoidCallback onOpenFocusTimer;
  final VoidCallback onOpenSettings;
  final SmartViewType? selectedSmartView;
  final String? selectedListId;
  final bool collapsed;
  final VoidCallback? onToggleCollapse;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final isWindows = tokens.isWindows;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = collapsed || screenWidth < 740;
    final sidebarWidth = compact ? 70.0 : 252.0;
    final isNativeMac =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS && isIOS;
    final safePadding = MediaQuery.paddingOf(context);
    final topPad = isNativeMac
        ? 34.0
        : (DesktopUiScope.isDesktopOf(context) ? 12.0 : safePadding.top + 10.0);
    final bottomPad =
        DesktopUiScope.isDesktopOf(context) ? 12.0 : safePadding.bottom + 10.0;
    final shortcutPrefix = isIOS ? '⌘' : 'Ctrl+';
    final hasSubViewSelected =
        selectedSmartView != null || selectedListId != null;

    final sidebarInner = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top traffic-light clearance on macOS or status-bar clearance on iPhone Duo / iPad
        SizedBox(height: topPad),

        // App Header & Collapse Toggle
        Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
          child: Row(
            children: [
              if (!compact) ...[
                LiquidGlassIconBadge(
                  isIOS: isIOS,
                  icon: isIOS
                      ? CupertinoIcons.checkmark_alt_circle_fill
                      : Icons.task_alt_rounded,
                  color: tokens.primary,
                  size: 30,
                  iconSize: 17,
                  borderRadius: BorderRadius.circular(isWindows ? 8 : 9),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Task Manager',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: isIOS ? -0.3 : 0,
                      color: tokens.textPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              if (onToggleCollapse != null)
                Tooltip(
                  message: compact ? 'Expand Sidebar' : 'Collapse Sidebar',
                  child: _DesktopSidebarIconBtn(
                    isIOS: isIOS,
                    icon: isIOS
                        ? CupertinoIcons.sidebar_left
                        : Icons.menu_rounded,
                    onTap: onToggleCollapse!,
                  ),
                ),
              if (compact) const Spacer(),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Primary "+ New Task" Action Button
        Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 11 : 14),
          child: compact
              ? Tooltip(
                  message: 'New Task (${shortcutPrefix}N)',
                  child: LiquidGlassIconButton(
                    isIOS: isIOS,
                    icon: isIOS ? CupertinoIcons.add : Icons.add_rounded,
                    iconColor: tokens.onPrimary,
                    tintColor: tokens.primary,
                    size: 44,
                    iconSize: 22,
                    floating: tokens.isLiquidGlass,
                    onTap: onCreateTask,
                  ),
                )
              : _DesktopPrimaryCreateButton(
                  isIOS: isIOS,
                  isWindows: isWindows,
                  tokens: tokens,
                  shortcutHint: '${shortcutPrefix}N',
                  onTap: onCreateTask,
                ),
        ),

        const SizedBox(height: 14),

        // Primary Tabs + Smart & List Shortcuts
        Expanded(
          child: ListView(
            padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10),
            children: [
              for (var i = 0; i < destinations.length; i++)
                _DesktopNavTile(
                  isIOS: isIOS,
                  isWindows: isWindows,
                  compact: compact,
                  selected: !hasSubViewSelected && i == selectedIndex,
                  icon: destinations[i].icon,
                  activeIcon: destinations[i].activeIcon,
                  label: destinations[i].label,
                  badgeCount: destinations[i].badgeCount,
                  shortcutHint: '$shortcutPrefix${i + 1}',
                  onTap: () => onSelectTab(i),
                ),

              if (!compact) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                  child: Text(
                    'QUICK VIEWS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: tokens.textTertiary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                for (final smart in const [
                  SmartViewType.flagged,
                  SmartViewType.overdue,
                  SmartViewType.all,
                ])
                  _DesktopSecondaryTile(
                    isIOS: isIOS,
                    isWindows: isWindows,
                    selected: selectedSmartView == smart,
                    icon: AppIcons.forSmartView(smart, isIOS: isIOS),
                    color: AppIcons.colorForSmartView(
                      smart,
                      isDark: tokens.isDark,
                    ),
                    label: smart.title,
                    count: countForSmartView(smart),
                    onTap: () => onOpenSmartView(smart),
                  ),
                if (lists.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                    child: Text(
                      'MY LISTS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: tokens.textTertiary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  for (final list in lists)
                    _DesktopSecondaryTile(
                      isIOS: isIOS,
                      isWindows: isWindows,
                      selected: selectedListId == list.id,
                      icon: AppIcons.forListKey(list.iconKey, isIOS: isIOS),
                      color: Color(list.colorValue),
                      label: list.name,
                      count: openCountForList(list.id),
                      onTap: () => onOpenList(list),
                    ),
                ],
              ],
            ],
          ),
        ),

        // Divider + Footer Utilities
        Container(
          height: 0.7,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: tokens.divider.withValues(alpha: 0.6),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 8 : 10,
            8,
            compact ? 8 : 10,
            bottomPad,
          ),
          child: Column(
            children: [
              _DesktopNavTile(
                isIOS: isIOS,
                isWindows: isWindows,
                compact: compact,
                selected: false,
                icon: isIOS ? CupertinoIcons.timer : Icons.timer_outlined,
                activeIcon: isIOS ? CupertinoIcons.timer : Icons.timer_rounded,
                label: 'Focus Timer',
                shortcutHint: '${shortcutPrefix}T',
                onTap: onOpenFocusTimer,
              ),
              const SizedBox(height: 2),
              _DesktopNavTile(
                isIOS: isIOS,
                isWindows: isWindows,
                compact: compact,
                selected: false,
                icon: isIOS ? CupertinoIcons.gear_alt : Icons.settings_outlined,
                activeIcon:
                    isIOS ? CupertinoIcons.gear_alt : Icons.settings_rounded,
                label: 'Settings',
                shortcutHint: '$shortcutPrefix,',
                onTap: onOpenSettings,
              ),
            ],
          ),
        ),
      ],
    );

    Widget pane;
    if (tokens.isLiquidGlass) {
      pane = ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: Container(
            width: sidebarWidth,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: tokens.isDark
                    ? const [Color(0x9E141927), Color(0x8A0F1420)]
                    : const [Color(0xB8F8FAFF), Color(0xA6EDF2FC)],
              ),
              border: Border(
                right: BorderSide(
                  color: Colors.white.withValues(alpha: tokens.isDark ? 0.14 : 0.65),
                  width: 0.8,
                ),
              ),
            ),
            child: sidebarInner,
          ),
        ),
      );
    } else if (isWindows) {
      pane = Container(
        width: sidebarWidth,
        decoration: BoxDecoration(
          color: tokens.isDark
              ? const Color(0xE6202020)
              : const Color(0xE6F4F6FA),
          border: Border(
            right: BorderSide(
              color: tokens.divider.withValues(alpha: 0.8),
              width: 0.8,
            ),
          ),
        ),
        child: sidebarInner,
      );
    } else {
      pane = Container(
        width: sidebarWidth,
        decoration: BoxDecoration(
          color: tokens.cardSurface,
          border: Border(
            right: BorderSide(color: tokens.divider.withValues(alpha: 0.6)),
          ),
        ),
        child: sidebarInner,
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: sidebarWidth,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(),
      child: OverflowBox(
        alignment: AlignmentDirectional.topStart,
        minWidth: sidebarWidth,
        maxWidth: sidebarWidth,
        child: pane,
      ),
    );
  }
}

/// Pinned translucent desktop toolbar header replacing mobile collapsing large titles.
class DesktopPageToolbar extends StatelessWidget {
  const DesktopPageToolbar({
    super.key,
    required this.isIOS,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.accentColor,
    this.reserveMacStoplights = false,
  });

  final bool isIOS;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final Color? accentColor;
  final bool reserveMacStoplights;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final isWindows = tokens.isWindows;
    final topInset =
        DesktopUiScope.isDesktopOf(context) ? 0.0 : MediaQuery.paddingOf(context).top;
    final stoplightGap =
        reserveMacStoplights &&
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.macOS &&
            isIOS
        ? 68.0
        : 0.0;

    final row = Padding(
      padding: EdgeInsets.only(top: topInset),
      child: SizedBox(
        height: 58.0,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18 + stoplightGap, 0, 18, 0),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: isIOS ? -0.4 : -0.1,
                          color: accentColor ?? tokens.textPrimary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.textSecondary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(isWindows ? 6 : 10),
                        ),
                        child: Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tokens.textSecondary,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (actions.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      actions[i],
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );

    final totalHeight = 59.0 + topInset;

    if (tokens.isLiquidGlass) {
      return SizedBox(
        height: totalHeight,
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              height: totalHeight,
              decoration: BoxDecoration(
                color: tokens.isDark
                    ? const Color(0x8A0D1220)
                    : const Color(0x9EF5F8FE),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(
                      alpha: tokens.isDark ? 0.12 : 0.6,
                    ),
                    width: 0.7,
                  ),
                ),
              ),
              child: row,
            ),
          ),
        ),
      );
    }

    return Container(
      height: totalHeight,
      decoration: BoxDecoration(
        color: isWindows
            ? (tokens.isDark
                  ? const Color(0xE6202020)
                  : const Color(0xE6F4F6FA))
            : tokens.cardSurface.withValues(alpha: 0.92),
        border: Border(
          bottom: BorderSide(
            color: tokens.divider.withValues(alpha: 0.6),
            width: 0.8,
          ),
        ),
      ),
      child: row,
    );
  }
}

/// Pinned sliver wrapper around [DesktopPageToolbar] for CustomScrollView pages.
class DesktopSliverToolbar extends StatelessWidget {
  const DesktopSliverToolbar({
    super.key,
    required this.isIOS,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.accentColor,
    this.reserveMacStoplights = false,
  });

  final bool isIOS;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final Color? accentColor;
  final bool reserveMacStoplights;

  @override
  Widget build(BuildContext context) {
    final topInset =
        DesktopUiScope.isDesktopOf(context) ? 0.0 : MediaQuery.paddingOf(context).top;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _DesktopToolbarSliverDelegate(
        height: 59.0 + topInset,
        child: DesktopPageToolbar(
          isIOS: isIOS,
          title: title,
          subtitle: subtitle,
          leading: leading,
          actions: actions,
          accentColor: accentColor,
          reserveMacStoplights: reserveMacStoplights,
        ),
      ),
    );
  }
}

class _DesktopToolbarSliverDelegate extends SliverPersistentHeaderDelegate {
  const _DesktopToolbarSliverDelegate({
    required this.height,
    required this.child,
  });

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) =>
      child;

  @override
  bool shouldRebuild(_DesktopToolbarSliverDelegate oldDelegate) =>
      oldDelegate.height != height || oldDelegate.child != child;
}

/// Constrains box content comfortably on wide tablet and desktop monitors.
Widget wrapDesktopSliverWidth({
  required BuildContext context,
  required Widget child,
  double maxWidth = 1080,
}) {
  if (!ResponsiveLayout.useSidebar(context) &&
      !DesktopUiScope.isDesktopOf(context)) {
    return child;
  }
  return Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

class _DesktopSidebarIconBtn extends StatefulWidget {
  const _DesktopSidebarIconBtn({
    required this.isIOS,
    required this.icon,
    required this.onTap,
  });

  final bool isIOS;
  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_DesktopSidebarIconBtn> createState() => _DesktopSidebarIconBtnState();
}

class _DesktopSidebarIconBtnState extends State<_DesktopSidebarIconBtn> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: _hovered
                ? tokens.textPrimary.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(widget.isIOS ? 8 : 6),
          ),
          child: Icon(widget.icon, size: 17, color: tokens.textSecondary),
        ),
      ),
    );
  }
}

class _DesktopPrimaryCreateButton extends StatefulWidget {
  const _DesktopPrimaryCreateButton({
    required this.isIOS,
    required this.isWindows,
    required this.tokens,
    required this.shortcutHint,
    required this.onTap,
  });

  final bool isIOS;
  final bool isWindows;
  final AdaptiveColorTokens tokens;
  final String shortcutHint;
  final VoidCallback onTap;

  @override
  State<_DesktopPrimaryCreateButton> createState() =>
      _DesktopPrimaryCreateButtonState();
}

class _DesktopPrimaryCreateButtonState
    extends State<_DesktopPrimaryCreateButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final radius = BorderRadius.circular(widget.isWindows ? 8 : 12);
    final inner = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Icon(
            widget.isIOS ? CupertinoIcons.add : Icons.add_rounded,
            size: 17,
            color: tokens.onPrimary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'New Task',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: tokens.onPrimary,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          Text(
            widget.shortcutHint,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: tokens.onPrimary.withValues(alpha: 0.78),
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: tokens.isLiquidGlass
            ? LiquidGlassSurface(
                borderRadius: radius,
                blurSigma: 20,
                tintColor: tokens.primary,
                tintOpacity: _hovered
                    ? (tokens.isDark ? 0.85 : 0.94)
                    : (tokens.isDark ? 0.74 : 0.86),
                child: inner,
              )
            : AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                decoration: BoxDecoration(
                  color: _hovered
                      ? tokens.primary.withValues(alpha: 0.90)
                      : tokens.primary,
                  borderRadius: radius,
                ),
                child: inner,
              ),
      ),
    );
  }
}

class _DesktopNavTile extends StatefulWidget {
  const _DesktopNavTile({
    required this.isIOS,
    required this.isWindows,
    required this.compact,
    required this.selected,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.onTap,
    this.badgeCount = 0,
    this.shortcutHint,
  });

  final bool isIOS;
  final bool isWindows;
  final bool compact;
  final bool selected;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;
  final String? shortcutHint;
  final VoidCallback onTap;

  @override
  State<_DesktopNavTile> createState() => _DesktopNavTileState();
}

class _DesktopNavTileState extends State<_DesktopNavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final activeBg = widget.isWindows
        ? tokens.textPrimary.withValues(alpha: tokens.isDark ? 0.08 : 0.06)
        : tokens.primary.withValues(alpha: tokens.isDark ? 0.24 : 0.14);
    final hoverBg = tokens.textPrimary.withValues(
      alpha: tokens.isDark ? 0.06 : 0.04,
    );

    final fg = widget.selected
        ? (widget.isWindows ? tokens.textPrimary : tokens.primary)
        : tokens.textSecondary;

    final tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 38,
          margin: const EdgeInsets.symmetric(vertical: 1.5),
          padding: EdgeInsets.symmetric(horizontal: widget.compact ? 0 : 10),
          decoration: BoxDecoration(
            color: widget.selected
                ? activeBg
                : (_hovered ? hoverBg : Colors.transparent),
            borderRadius: BorderRadius.circular(widget.isWindows ? 7 : 10),
          ),
          child: Row(
            mainAxisAlignment: widget.compact
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              // Windows 11 left 3px accent indicator pill
              if (widget.isWindows && !widget.compact) ...[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 3,
                  height: widget.selected ? 18 : 0,
                  margin: const EdgeInsets.only(right: 9),
                  decoration: BoxDecoration(
                    color: widget.selected ? tokens.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    widget.selected ? widget.activeIcon : widget.icon,
                    size: 18,
                    color: widget.selected ? tokens.primary : fg,
                  ),
                  if (widget.compact && widget.badgeCount > 0)
                    Positioned(
                      right: -6,
                      top: -5,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: tokens.danger,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              if (!widget.compact) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight:
                          widget.selected ? FontWeight.w600 : FontWeight.w500,
                      color: widget.selected ? tokens.textPrimary : fg,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                if (widget.badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: widget.selected
                          ? tokens.primary
                          : tokens.textSecondary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${widget.badgeCount}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: widget.selected
                            ? tokens.onPrimary
                            : tokens.textSecondary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  )
                else if (_hovered && widget.shortcutHint != null)
                  Text(
                    widget.shortcutHint!,
                    style: TextStyle(
                      fontSize: 11,
                      color: tokens.textTertiary,
                      decoration: TextDecoration.none,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );

    if (widget.compact) {
      return Tooltip(message: widget.label, child: tile);
    }
    return tile;
  }
}

class _DesktopSecondaryTile extends StatefulWidget {
  const _DesktopSecondaryTile({
    required this.isIOS,
    required this.isWindows,
    required this.icon,
    required this.color,
    required this.label,
    required this.count,
    required this.onTap,
    this.selected = false,
  });

  final bool isIOS;
  final bool isWindows;
  final IconData icon;
  final Color color;
  final String label;
  final int count;
  final VoidCallback onTap;
  final bool selected;

  @override
  State<_DesktopSecondaryTile> createState() => _DesktopSecondaryTileState();
}

class _DesktopSecondaryTileState extends State<_DesktopSecondaryTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final activeBg = widget.color.withValues(alpha: tokens.isDark ? 0.20 : 0.12);
    final hoverBg = tokens.textPrimary.withValues(
      alpha: tokens.isDark ? 0.06 : 0.04,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 34,
          margin: const EdgeInsets.symmetric(vertical: 1),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: widget.selected
                ? activeBg
                : (_hovered ? hoverBg : Colors.transparent),
            borderRadius: BorderRadius.circular(widget.isWindows ? 7 : 9),
          ),
          child: Row(
            children: [
              LiquidGlassIconBadge(
                isIOS: widget.isIOS,
                icon: widget.icon,
                color: widget.color,
                size: 22,
                iconSize: 12,
                borderRadius: BorderRadius.circular(
                  widget.isWindows ? 6 : 11,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        widget.selected ? FontWeight.w700 : FontWeight.w500,
                    color: tokens.textPrimary,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
              Text(
                '${widget.count}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: widget.selected ? widget.color : tokens.textTertiary,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
