import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/app_settings.dart';
import '../../models/task_list.dart';
import '../../models/task_tag.dart';
import '../../state/task_manager_controller.dart';
import '../widgets/adaptive_controls.dart';
import '../widgets/desktop_chrome.dart';
import 'list_detail_screen.dart';
import 'list_editor_sheet.dart';

/// Lists & Smart Views hub:
/// - Responsive 2/3-column Smart Views grid adapting from phone to desktop
/// - Custom Lists / Projects with progress & counts
/// - Side-by-side Lists + Tags panel on wide screens
class ListsScreen extends StatelessWidget {
  const ListsScreen({
    super.key,
    required this.isIOS,
    required this.onOpenQuickAdd,
    required this.onOpenSettings,
    this.onSelectSmartView,
    this.onSelectList,
  });

  final bool isIOS;
  final VoidCallback onOpenQuickAdd;
  final VoidCallback onOpenSettings;
  final ValueChanged<SmartViewType>? onSelectSmartView;
  final ValueChanged<TaskList>? onSelectList;

  void _openSmartView(BuildContext context, SmartViewType view) {
    if (onSelectSmartView != null) {
      onSelectSmartView!(view);
      return;
    }
    AdaptivePlatform.pushPage<void>(
      context: context,
      isIOS: isIOS,
      builder: (_) => ListDetailScreen(isIOS: isIOS, smartView: view),
    );
  }

  void _openCustomList(BuildContext context, TaskList list) {
    if (onSelectList != null) {
      onSelectList!(list);
      return;
    }
    AdaptivePlatform.pushPage<void>(
      context: context,
      isIOS: isIOS,
      builder: (_) => ListDetailScreen(isIOS: isIOS, taskList: list),
    );
  }

  void _openTag(BuildContext context, TaskTag tag) {
    AdaptivePlatform.pushPage<void>(
      context: context,
      isIOS: isIOS,
      builder: (_) => ListDetailScreen(isIOS: isIOS, tag: tag),
    );
  }

  void _openListEditor(
    BuildContext context,
    TaskManagerController controller, [
    TaskList? existing,
  ]) {
    AdaptivePlatform.showModalSheet<void>(
      context: context,
      isIOS: isIOS,
      fullHeight: true,
      builder: (_) => ListEditorSheet(
        isIOS: isIOS,
        controller: controller,
        existingList: existing,
      ),
    );
  }

  Future<void> _deleteTagConfirm(
    BuildContext context,
    TaskManagerController controller,
    TaskTag tag,
  ) async {
    final confirmed = await AdaptivePlatform.showConfirmDialog(
      context: context,
      isIOS: isIOS,
      title: 'Delete Tag "#${tag.name}"?',
      message: 'This removes the tag from all tasks.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed) {
      await controller.deleteTag(tag);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TaskManagerController>();
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);

    const smartViews = [
      SmartViewType.today,
      SmartViewType.upcoming,
      SmartViewType.flagged,
      SmartViewType.overdue,
      SmartViewType.all,
      SmartViewType.completed,
    ];

    final useDesktopToolbar = ResponsiveLayout.useDesktopToolbar(context);
    final hPad = ResponsiveLayout.horizontalPadding(context);

    Widget wrapWidth(Widget child) => wrapDesktopSliverWidth(
      context: context,
      maxWidth: 1080,
      child: child,
    );

    Widget buildListsSection() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdaptiveSectionHeader(
            isIOS: isIOS,
            title: 'My Lists',
            trailing: GestureDetector(
              onTap: () => _openListEditor(context, controller),
              child: Text(
                '+ Add List',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.primary,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: _ListsContainer(
              isIOS: isIOS,
              children: [
                _CustomListRow(
                  isIOS: isIOS,
                  icon: AppIcons.forSmartView(
                    SmartViewType.inbox,
                    isIOS: isIOS,
                  ),
                  color: AppIcons.colorForSmartView(
                    SmartViewType.inbox,
                    isDark: tokens.isDark,
                  ),
                  name: 'Inbox',
                  openCount: controller.inboxCount,
                  onTap: () => _openSmartView(context, SmartViewType.inbox),
                ),
                for (final list in controller.lists)
                  _CustomListRow(
                    isIOS: isIOS,
                    icon: AppIcons.forListKey(list.iconKey, isIOS: isIOS),
                    color: Color(list.colorValue),
                    name: list.name,
                    openCount: controller.openCountForList(list.id),
                    onTap: () => _openCustomList(context, list),
                    onLongPress: () => _openListEditor(
                      context,
                      controller,
                      list,
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    Widget buildTagsSection() {
      if (controller.tags.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdaptiveSectionHeader(isIOS: isIOS, title: 'Tags'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: Builder(
              builder: (context) {
                final tagsWrap = Padding(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in controller.tags)
                        GestureDetector(
                          onTap: () => _openTag(context, tag),
                          onLongPress: () =>
                              _deleteTagConfirm(context, controller, tag),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Color(
                                tag.colorValue,
                              ).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(
                                isIOS ? 10 : 12,
                              ),
                              border: Border.all(
                                color: Color(
                                  tag.colorValue,
                                ).withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '#${tag.name}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(tag.colorValue),
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${controller.openCountForTag(tag.id)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textSecondary,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
                if (tokens.isLiquidGlass) {
                  return LiquidGlassSurface(
                    borderRadius: BorderRadius.circular(18),
                    blurSigma: 20,
                    tintOpacity: tokens.isDark ? 0.40 : 0.64,
                    child: tagsWrap,
                  );
                }
                return Container(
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
                  child: tagsWrap,
                );
              },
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
            title: 'Lists',
            subtitle: '${controller.lists.length + 1} lists',
            actions: [
              LiquidGlassIconButton(
                isIOS: isIOS,
                icon: isIOS
                    ? CupertinoIcons.folder_badge_plus
                    : Icons.create_new_folder_outlined,
                tooltip: 'New List',
                onTap: () => _openListEditor(context, controller),
              ),
              LiquidGlassIconButton(
                isIOS: isIOS,
                icon: isIOS
                    ? CupertinoIcons.plus
                    : Icons.add_rounded,
                tooltip: 'New Task',
                onTap: onOpenQuickAdd,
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
            largeTitle: const Text('Lists'),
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
                  icon: CupertinoIcons.folder_badge_plus,
                  tooltip: 'New List',
                  onTap: () => _openListEditor(context, controller),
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
            title: const Text('Lists'),
            actions: [
              LiquidGlassIconButton(
                isIOS: false,
                icon: Icons.create_new_folder_outlined,
                tooltip: 'New List',
                onTap: () => _openListEditor(context, controller),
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

        // Smart Views Responsive Grid (2 cols on phone, 3 cols on tablet/desktop)
        SliverToBoxAdapter(
          child: wrapWidth(
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 4),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 560 ? 3 : 2;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: smartViews.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: cols == 3 ? 2.15 : 2.05,
                    ),
                    itemBuilder: (context, index) {
                      final view = smartViews[index];
                      final count = controller.countForSmartView(view);
                      final color = AppIcons.colorForSmartView(
                        view,
                        isDark: tokens.isDark,
                      );
                      return _SmartViewTile(
                        isIOS: isIOS,
                        icon: AppIcons.forSmartView(view, isIOS: isIOS),
                        label: view.title,
                        count: count,
                        color: color,
                        onTap: () => _openSmartView(context, view),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),

        // My Lists + Tags responsive layout
        SliverToBoxAdapter(
          child: wrapWidth(
            LayoutBuilder(
              builder: (context, constraints) {
                final splitCols =
                    constraints.maxWidth >= 780 && controller.tags.isNotEmpty;
                if (splitCols) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: buildListsSection()),
                      Expanded(flex: 2, child: buildTagsSection()),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    buildListsSection(),
                    buildTagsSection(),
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

class _SmartViewTile extends StatelessWidget {
  const _SmartViewTile({
    required this.isIOS,
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
  });

  final bool isIOS;
  final IconData icon;
  final String label;
  final int count;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final inner = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LiquidGlassIconBadge(
                isIOS: true,
                icon: icon,
                color: color,
                size: 32,
                iconSize: 17,
              ),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );

    if (tokens.isLiquidGlass) {
      return GestureDetector(
        onTap: onTap,
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(20),
          blurSigma: 20,
          tintOpacity: tokens.isDark ? 0.42 : 0.64,
          child: inner,
        ),
      );
    }

    if (isIOS) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: tokens.cardSurface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: inner,
        ),
      );
    }

    return Card(
      color: tokens.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: tokens.divider.withValues(alpha: 0.35),
          width: 0.6,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: inner),
    );
  }
}

class _ListsContainer extends StatelessWidget {
  const _ListsContainer({
    required this.isIOS,
    required this.children,
  });

  final bool isIOS;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    if (isIOS) {
      final groupColumn = Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 56),
                child: Container(height: 0.5, color: tokens.divider),
              ),
          ],
        ],
      );

      if (tokens.isLiquidGlass) {
        return LiquidGlassSurface(
          borderRadius: BorderRadius.circular(18),
          blurSigma: 20,
          tintOpacity: tokens.isDark ? 0.42 : 0.64,
          child: groupColumn,
        );
      }

      return Container(
        decoration: BoxDecoration(
          color: tokens.cardSurface,
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: groupColumn,
      );
    }

    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _CustomListRow extends StatelessWidget {
  const _CustomListRow({
    required this.isIOS,
    required this.icon,
    required this.color,
    required this.name,
    required this.openCount,
    required this.onTap,
    this.onLongPress,
  });

  final bool isIOS;
  final IconData icon;
  final Color color;
  final String name;
  final int openCount;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          LiquidGlassIconBadge(
            isIOS: isIOS,
            icon: icon,
            color: color,
            size: 32,
            iconSize: 17,
            borderRadius: isIOS ? null : BorderRadius.circular(10),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: tokens.textPrimary,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          Text(
            '$openCount',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: tokens.textSecondary,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            isIOS
                ? CupertinoIcons.chevron_forward
                : Icons.chevron_right_rounded,
            size: 18,
            color: tokens.textTertiary,
          ),
        ],
      ),
    );

    if (isIOS) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: row,
      );
    }

    if (tokens.isLiquidGlass) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(18),
          blurSigma: 18,
          tintOpacity: tokens.isDark ? 0.40 : 0.64,
          child: row,
        ),
      );
    }

    return Card(
      color: tokens.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: tokens.divider.withValues(alpha: 0.35),
          width: 0.6,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: row,
      ),
    );
  }
}
