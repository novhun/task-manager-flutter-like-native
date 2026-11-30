import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/liquid_glass.dart';
import '../../data/database/app_database.dart';
import '../../models/app_settings.dart';
import '../../models/task_priority.dart';
import '../../state/task_manager_controller.dart';
import '../widgets/adaptive_controls.dart';

/// Native Settings & Local SQLite Database Management screen.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.isIOS,
  });

  final bool isIOS;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  DatabaseStats? _stats;
  String? _statusBanner;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final controller = context.read<TaskManagerController>();
    final stats = await controller.getDatabaseStats();
    if (mounted) {
      setState(() => _stats = stats);
    }
  }

  Future<void> _exportBackup(TaskManagerController controller) async {
    final json = await controller.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: json));

    String? savedPath;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      final file = File(p.join(dir.path, 'task_manager_backup_$stamp.json'));
      await file.writeAsString(json);
      savedPath = file.path;
    } catch (_) {
      // Clipboard copy still succeeds in environments without filesystem access.
    }

    if (!mounted) return;
    setState(() {
      _statusBanner = savedPath != null
          ? 'Backup copied to clipboard & saved to ${p.basename(savedPath)}'
          : 'Backup JSON copied to clipboard';
    });

    await _showJsonBackupSheet(json);
  }

  Future<void> _showJsonBackupSheet(String json) async {
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    await AdaptivePlatform.showModalSheet<void>(
      context: context,
      isIOS: widget.isIOS,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Exported SQLite Backup (JSON)',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(ctx).pop(),
                    child: Text(
                      'Done',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: tokens.primary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      json,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _importBackup(TaskManagerController controller) async {
    final textController = TextEditingController();
    String? importError;

    await AdaptivePlatform.showModalSheet<void>(
      context: context,
      isIOS: widget.isIOS,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final tokens = AdaptiveColorTokens.of(ctx, isIOS: widget.isIOS);
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Import Backup JSON',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Paste previously exported JSON to restore your tasks, lists, tags, and focus history.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: tokens.textSecondary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (widget.isIOS)
                    CupertinoTextField(
                      controller: textController,
                      maxLines: 7,
                      minLines: 5,
                      placeholder: '{ "schemaVersion": 1, ... }',
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tokens.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    )
                  else
                    TextField(
                      controller: textController,
                      maxLines: 7,
                      minLines: 5,
                      decoration: InputDecoration(
                        hintText: '{ "schemaVersion": 1, ... }',
                        filled: true,
                        fillColor: tokens.cardSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  if (importError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      importError!,
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.danger,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (widget.isIOS)
                    CupertinoButton.filled(
                      borderRadius: BorderRadius.circular(12),
                      onPressed: () async {
                        try {
                          await controller.importBackupJson(
                            textController.text.trim(),
                          );
                          await _loadStats();
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (mounted) {
                            setState(() {
                              _statusBanner =
                                  'Backup restored into SQLite database';
                            });
                          }
                        } catch (err) {
                          setModalState(() => importError = '$err');
                        }
                      },
                      child: const Text('Restore Backup'),
                    )
                  else
                    FilledButton(
                      onPressed: () async {
                        try {
                          await controller.importBackupJson(
                            textController.text.trim(),
                          );
                          await _loadStats();
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (mounted) {
                            setState(() {
                              _statusBanner =
                                  'Backup restored into SQLite database';
                            });
                          }
                        } catch (err) {
                          setModalState(() => importError = '$err');
                        }
                      },
                      child: const Text('Restore Backup'),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );

    textController.dispose();
  }

  Future<void> _pickDefaultList(TaskManagerController controller) async {
    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'Default List for New Tasks',
      actions: [
        AdaptiveSheetAction(
          label: 'Inbox',
          materialIcon: Icons.inbox_rounded,
          onPressed: () => controller.updateSettings(
            controller.settings.copyWith(defaultListId: null),
          ),
        ),
        for (final list in controller.lists)
          AdaptiveSheetAction(
            label: list.name,
            materialIcon: AppIcons.forListKey(list.iconKey, isIOS: false),
            onPressed: () => controller.updateSettings(
              controller.settings.copyWith(defaultListId: list.id),
            ),
          ),
      ],
    );
  }

  Future<void> _pickDefaultPriority(TaskManagerController controller) async {
    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'Default Priority',
      actions: [
        for (final p in TaskPriority.values)
          AdaptiveSheetAction(
            label: p.label,
            cupertinoIcon: AppIcons.forPriority(p, isIOS: true),
            materialIcon: AppIcons.forPriority(p, isIOS: false),
            onPressed: () => controller.updateSettings(
              controller.settings.copyWith(defaultPriority: p),
            ),
          ),
      ],
    );
  }

  Future<void> _pickDailyGoal(TaskManagerController controller) async {
    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'Daily Task Goal',
      actions: [
        for (final count in [3, 5, 8, 10])
          AdaptiveSheetAction(
            label: '$count tasks per day',
            materialIcon: Icons.flag_outlined,
            onPressed: () => controller.updateSettings(
              controller.settings.copyWith(dailyGoalCount: count),
            ),
          ),
      ],
    );
  }

  Future<void> _pickPomodoro(TaskManagerController controller) async {
    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'Default Focus Session',
      actions: [
        for (final mins in [15, 25, 45, 60])
          AdaptiveSheetAction(
            label: '$mins minutes',
            materialIcon: Icons.timer_outlined,
            onPressed: () => controller.updateSettings(
              controller.settings.copyWith(pomodoroMinutes: mins),
            ),
          ),
      ],
    );
  }

  Future<void> _reloadStarterData(TaskManagerController controller) async {
    final confirmed = await AdaptivePlatform.showConfirmDialog(
      context: context,
      isIOS: widget.isIOS,
      title: 'Load Starter Sample Data?',
      message:
          'This replaces your current local database with starter sample projects and tasks.',
      confirmLabel: 'Load Samples',
      isDestructive: true,
    );
    if (!confirmed) return;
    await controller.loadStarterSampleData();
    await _loadStats();
    if (mounted) {
      setState(() => _statusBanner = 'Sample starter tasks loaded');
    }
  }

  Future<void> _resetAllData(TaskManagerController controller) async {
    final confirmed = await AdaptivePlatform.showConfirmDialog(
      context: context,
      isIOS: widget.isIOS,
      title: 'Reset All Local Data?',
      message:
          'All tasks, lists, subtasks, tags, and focus sessions will be permanently deleted from this device.',
      confirmLabel: 'Delete Everything',
      isDestructive: true,
    );
    if (!confirmed) return;
    await controller.resetAllData();
    await _loadStats();
    if (mounted) {
      setState(() => _statusBanner = 'Local SQLite database cleared');
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TaskManagerController>();
    final settings = controller.settings;
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final defaultListName =
        controller.findList(settings.defaultListId)?.name ?? 'Inbox';

    final content = ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      children: [
        if (_statusBanner != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: tokens.success.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.success.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(
                  widget.isIOS
                      ? CupertinoIcons.checkmark_circle_fill
                      : Icons.check_circle_rounded,
                  color: tokens.success,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _statusBanner!,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: tokens.textPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

        AdaptiveSectionHeader(isIOS: widget.isIOS, title: 'Appearance'),
        _SettingsCard(
          isIOS: widget.isIOS,
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Color Theme',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 10),
                  AdaptiveSegmentedControl<ThemeMode>(
                    isIOS: widget.isIOS,
                    value: settings.themeMode,
                    segments: const {
                      ThemeMode.system: 'System',
                      ThemeMode.light: 'Light',
                      ThemeMode.dark: 'Dark',
                    },
                    onChanged: (mode) => controller.updateSettings(
                      settings.copyWith(themeMode: mode),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Native Platform UI',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Automatically adapts to iOS, Android, macOS Desktop, or Windows Fluent — or preview any style.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.textSecondary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final style in AppPlatformStyle.values)
                        _PlatformStylePill(
                          isIOS: widget.isIOS,
                          style: style,
                          selected: settings.platformStyle == style,
                          onTap: () => controller.updateSettings(
                            settings.copyWith(platformStyle: style),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Apple Liquid Glass UI',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Translucent floating capsule dock and optical frosted surfaces (default on Apple iOS/macOS).',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.textSecondary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 10),
                  AdaptiveSegmentedControl<LiquidGlassStyle>(
                    isIOS: widget.isIOS,
                    value: settings.liquidGlassStyle,
                    segments: {
                      LiquidGlassStyle.auto: LiquidGlassStyle.auto.label,
                      LiquidGlassStyle.on: LiquidGlassStyle.on.label,
                      LiquidGlassStyle.off: LiquidGlassStyle.off.label,
                    },
                    onChanged: (glass) => controller.updateSettings(
                      settings.copyWith(liquidGlassStyle: glass),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),
        AdaptiveSectionHeader(isIOS: widget.isIOS, title: 'Task Preferences'),
        _SettingsCard(
          isIOS: widget.isIOS,
          children: [
            _SettingsRow(
              isIOS: widget.isIOS,
              title: 'Default List',
              value: defaultListName,
              onTap: () => _pickDefaultList(controller),
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsRow(
              isIOS: widget.isIOS,
              leading: LiquidGlassIconBadge(
                isIOS: widget.isIOS,
                icon: AppIcons.forPriority(
                  settings.defaultPriority,
                  isIOS: widget.isIOS,
                ),
                color: settings.defaultPriority == TaskPriority.none
                    ? tokens.textSecondary
                    : settings.defaultPriority.color(isDark: tokens.isDark),
                size: 28,
                iconSize: 15,
                filled: false,
                borderRadius: BorderRadius.circular(8),
              ),
              title: 'Default Priority',
              value: settings.defaultPriority.label,
              onTap: () => _pickDefaultPriority(controller),
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsRow(
              isIOS: widget.isIOS,
              title: 'Daily Goal',
              value: '${settings.dailyGoalCount} tasks',
              onTap: () => _pickDailyGoal(controller),
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsRow(
              isIOS: widget.isIOS,
              title: 'Focus Timer Duration',
              value: '${settings.pomodoroMinutes} min',
              onTap: () => _pickPomodoro(controller),
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsSwitch(
              isIOS: widget.isIOS,
              title: 'Show Completed Tasks',
              value: settings.showCompletedByDefault,
              onChanged: (v) => controller.updateSettings(
                settings.copyWith(showCompletedByDefault: v),
              ),
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsSwitch(
              isIOS: widget.isIOS,
              title: 'Confirm Before Delete',
              value: settings.confirmBeforeDelete,
              onChanged: (v) => controller.updateSettings(
                settings.copyWith(confirmBeforeDelete: v),
              ),
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsSwitch(
              isIOS: widget.isIOS,
              title: 'Haptic Feedback',
              value: settings.hapticsEnabled,
              onChanged: (v) => controller.updateSettings(
                settings.copyWith(hapticsEnabled: v),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),
        AdaptiveSectionHeader(
          isIOS: widget.isIOS,
          title: 'Local SQLite Database',
        ),
        _SettingsCard(
          isIOS: widget.isIOS,
          children: [
            if (_stats != null) ...[
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Offline Local Storage',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_stats!.taskCount} tasks · ${_stats!.subtaskCount} subtasks · ${_stats!.listCount} lists · ${_stats!.tagCount} tags · ${_stats!.focusSessionCount} focus sessions',
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.textSecondary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    if (_stats!.fileSizeBytes > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Database size: ${(_stats!.fileSizeBytes / 1024).toStringAsFixed(1)} KB',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: tokens.textTertiary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _SettingsDivider(tokens: tokens),
            ],
            _SettingsRow(
              isIOS: widget.isIOS,
              title: 'Export Backup (JSON)',
              value: 'Copy & Save',
              onTap: () => _exportBackup(controller),
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsRow(
              isIOS: widget.isIOS,
              title: 'Import Backup (JSON)',
              value: 'Restore',
              onTap: () => _importBackup(controller),
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsRow(
              isIOS: widget.isIOS,
              title: 'Clear Completed Tasks',
              value: '${controller.completedCount}',
              onTap: () async {
                await controller.clearCompletedTasks();
                await _loadStats();
              },
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsRow(
              isIOS: widget.isIOS,
              title: 'Load Starter Sample Data',
              value: '',
              onTap: () => _reloadStarterData(controller),
            ),
            _SettingsDivider(tokens: tokens),
            _SettingsRow(
              isIOS: widget.isIOS,
              title: 'Reset All Local Data',
              titleColor: tokens.danger,
              value: '',
              onTap: () => _resetAllData(controller),
            ),
          ],
        ),
      ],
    );

    final centeredContent = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: content,
      ),
    );
    final isDesktop = DesktopUiScope.isDesktopOf(context);

    if (widget.isIOS) {
      final safeBody = SafeArea(child: centeredContent);
      return CupertinoPageScaffold(
        backgroundColor:
            tokens.isLiquidGlass ? Colors.transparent : tokens.background,
        navigationBar: CupertinoNavigationBar(
          middle: const Text('Settings'),
          backgroundColor: tokens.isLiquidGlass
              ? (tokens.isDark
                  ? const Color(0x880D1220)
                  : const Color(0x99F3F6FC))
              : null,
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ),
        child: tokens.isLiquidGlass && !isDesktop
            ? LiquidGlassBackdrop(child: safeBody)
            : safeBody,
      );
    }

    return Scaffold(
      backgroundColor:
          tokens.isLiquidGlass ? Colors.transparent : tokens.background,
      appBar: AppBar(
        backgroundColor: tokens.isLiquidGlass ? Colors.transparent : null,
        surfaceTintColor: tokens.isLiquidGlass ? Colors.transparent : null,
        title: const Text('Settings'),
        leading: isDesktop
            ? IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: tokens.isLiquidGlass && !isDesktop
          ? LiquidGlassBackdrop(child: centeredContent)
          : centeredContent,
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.isIOS,
    required this.children,
  });

  final bool isIOS;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    if (tokens.isLiquidGlass) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(isIOS ? 18 : 20),
        blurSigma: 20,
        tintOpacity: tokens.isDark ? 0.42 : 0.64,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: tokens.cardSurface,
        borderRadius: BorderRadius.circular(isIOS ? 12 : 16),
        border: isIOS
            ? null
            : Border.all(
                color: tokens.divider.withValues(alpha: 0.35),
                width: 0.7,
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider({required this.tokens});

  final AdaptiveColorTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 0.5,
      color: tokens.divider.withValues(alpha: 0.6),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.isIOS,
    required this.title,
    required this.value,
    required this.onTap,
    this.leading,
    this.titleColor,
  });

  final bool isIOS;
  final Widget? leading;
  final String title;
  final String value;
  final VoidCallback onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w500,
                color: titleColor ?? tokens.textPrimary,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          if (value.isNotEmpty)
            Text(
              value,
              style: TextStyle(
                fontSize: 14.5,
                color: tokens.textSecondary,
                decoration: TextDecoration.none,
              ),
            ),
          const SizedBox(width: 4),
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
        child: row,
      );
    }
    return InkWell(onTap: onTap, child: row);
  }
}

class _SettingsSwitch extends StatelessWidget {
  const _SettingsSwitch({
    required this.isIOS,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final bool isIOS;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w500,
                color: tokens.textPrimary,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          if (isIOS)
            CupertinoSwitch(value: value, onChanged: onChanged)
          else
            Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _PlatformStylePill extends StatelessWidget {
  const _PlatformStylePill({
    required this.isIOS,
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final bool isIOS;
  final AppPlatformStyle style;
  final bool selected;
  final VoidCallback onTap;

  IconData _iconForStyle() {
    switch (style) {
      case AppPlatformStyle.device:
        return isIOS ? CupertinoIcons.sparkles : Icons.auto_awesome_rounded;
      case AppPlatformStyle.ios:
        return isIOS
            ? CupertinoIcons.device_phone_portrait
            : Icons.phone_iphone_rounded;
      case AppPlatformStyle.android:
        return isIOS ? CupertinoIcons.layers_alt : Icons.android_rounded;
      case AppPlatformStyle.macos:
        return isIOS
            ? CupertinoIcons.desktopcomputer
            : Icons.laptop_mac_rounded;
      case AppPlatformStyle.windows:
        return isIOS
            ? CupertinoIcons.rectangle_on_rectangle
            : Icons.desktop_windows_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final fg = selected ? tokens.onPrimary : tokens.textPrimary;
    final bg = selected
        ? tokens.primary
        : tokens.elevatedSurface.withValues(alpha: tokens.isDark ? 0.65 : 0.85);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(
              tokens.isWindows ? 7 : (isIOS ? 10 : 12),
            ),
            border: Border.all(
              color: selected
                  ? tokens.primary
                  : tokens.divider.withValues(alpha: 0.5),
              width: 0.9,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_iconForStyle(), size: 14.5, color: fg),
              const SizedBox(width: 6),
              Text(
                style.shortLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: fg,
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
