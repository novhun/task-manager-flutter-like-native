import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/recurrence_rule.dart';
import '../../models/subtask_item.dart';
import '../../models/task_item.dart';
import '../../models/task_priority.dart';
import '../../state/task_manager_controller.dart';
import '../widgets/adaptive_controls.dart';

/// Full-featured Task Create/Edit sheet supporting subtasks, tags, recurrence,
/// due dates/times, reminders, priority, flagging, effort estimate, and focus launch.
class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({
    super.key,
    required this.isIOS,
    required this.controller,
    this.initialTask,
    this.defaultListId,
    this.defaultDueAt,
    this.onStartFocus,
  });

  final bool isIOS;
  final TaskManagerController controller;
  final TaskItem? initialTask;
  final String? defaultListId;
  final DateTime? defaultDueAt;
  final ValueChanged<TaskItem>? onStartFocus;

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  final _newSubtaskController = TextEditingController();

  late String _taskId;
  late bool _isExistingInDb;
  late bool _isCompleted;
  late bool _isFlagged;
  late TaskPriority _priority;
  String? _listId;
  DateTime? _dueAt;
  bool _hasDueTime = false;
  bool _reminderEnabled = false;
  DateTime? _reminderAt;
  late RecurrenceRule _recurrence;
  int? _estimatedMinutes;
  late int _actualMinutes;
  late DateTime _createdAt;
  DateTime? _completedAt;
  late List<SubtaskItem> _subtasks;
  late List<String> _tagIds;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialTask;
    final now = DateTime.now();

    _taskId = existing?.id ?? widget.controller.newId();
    _isExistingInDb =
        existing != null && widget.controller.findTask(existing.id) != null;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');

    _isCompleted = existing?.isCompleted ?? false;
    _isFlagged = existing?.isFlagged ?? false;
    _priority = existing?.priority ?? widget.controller.settings.defaultPriority;
    _listId = existing != null
        ? existing.listId
        : (widget.defaultListId ?? widget.controller.settings.defaultListId);
    _dueAt = existing?.dueAt ?? widget.defaultDueAt;
    _hasDueTime = existing?.hasDueTime ?? false;
    _reminderAt = existing?.reminderAt;
    _reminderEnabled = _reminderAt != null;
    _recurrence = existing?.recurrence ?? RecurrenceRule.none;
    _estimatedMinutes = existing?.estimatedMinutes;
    _actualMinutes = existing?.actualMinutes ?? 0;
    _createdAt = existing?.createdAt ?? now;
    _completedAt = existing?.completedAt;
    _subtasks = List.of(existing?.subtasks ?? const []);
    _tagIds = List.of(existing?.tagIds ?? const []);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _newSubtaskController.dispose();
    super.dispose();
  }

  TaskItem _buildDraftTask() {
    final now = DateTime.now();
    return TaskItem(
      id: _taskId,
      listId: _listId,
      title: _titleController.text.trim(),
      notes: _notesController.text.trim(),
      isCompleted: _isCompleted,
      isFlagged: _isFlagged,
      priority: _priority,
      dueAt: _dueAt,
      hasDueTime: _dueAt != null && _hasDueTime,
      reminderAt: _reminderEnabled ? _reminderAt : null,
      recurrence: _recurrence,
      estimatedMinutes: _estimatedMinutes,
      actualMinutes: _actualMinutes,
      createdAt: _createdAt,
      updatedAt: now,
      completedAt: _completedAt,
      subtasks: [
        for (var i = 0; i < _subtasks.length; i++)
          _subtasks[i].copyWith(sortOrder: i),
      ],
      tagIds: _tagIds,
    );
  }

  Future<void> _save() async {
    if (_titleController.text.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    AdaptivePlatform.mediumHaptic(widget.controller);
    final saved = await widget.controller.saveTask(_buildDraftTask());
    if (mounted) {
      Navigator.of(context).pop(saved);
    }
  }

  Future<void> _deleteTask() async {
    final existing = widget.controller.findTask(_taskId);
    if (existing == null) return;

    if (widget.controller.settings.confirmBeforeDelete) {
      final confirmed = await AdaptivePlatform.showConfirmDialog(
        context: context,
        isIOS: widget.isIOS,
        title: 'Delete Task',
        message: 'Delete "${existing.title}" permanently?',
        confirmLabel: 'Delete',
        isDestructive: true,
      );
      if (!confirmed || !mounted) return;
    }

    await widget.controller.deleteTask(existing);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _duplicateTask() async {
    final saved = await widget.controller.saveTask(_buildDraftTask());
    await widget.controller.duplicateTask(saved);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _addSubtask() {
    final text = _newSubtaskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _subtasks.add(
        SubtaskItem(
          id: widget.controller.newId(),
          taskId: _taskId,
          title: text,
          sortOrder: _subtasks.length,
          createdAt: DateTime.now(),
        ),
      );
      _newSubtaskController.clear();
    });
  }

  Future<void> _pickDate() async {
    final picked = await AdaptivePlatform.pickDate(
      context: context,
      isIOS: widget.isIOS,
      initialDate: _dueAt ?? DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (_hasDueTime && _dueAt != null) {
        _dueAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _dueAt!.hour,
          _dueAt!.minute,
        );
      } else {
        _dueAt = picked;
      }
      if (_reminderEnabled && _reminderAt == null) {
        _reminderAt = DateTime(picked.year, picked.month, picked.day, 9, 0);
      }
    });
  }

  Future<void> _pickTime() async {
    final base = _dueAt ?? DateTime.now();
    final initial = _hasDueTime
        ? TimeOfDay(hour: base.hour, minute: base.minute)
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await AdaptivePlatform.pickTime(
      context: context,
      isIOS: widget.isIOS,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _hasDueTime = true;
      _dueAt = DateTime(
        base.year,
        base.month,
        base.day,
        picked.hour,
        picked.minute,
      );
      if (_reminderEnabled) {
        _reminderAt = _dueAt;
      }
    });
  }

  Future<void> _pickReminderTime() async {
    final base = _reminderAt ?? _dueAt ?? DateTime.now();
    final picked = await AdaptivePlatform.pickTime(
      context: context,
      isIOS: widget.isIOS,
      initialTime: TimeOfDay(hour: base.hour, minute: base.minute),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _reminderEnabled = true;
      _reminderAt = DateTime(
        base.year,
        base.month,
        base.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _pickRecurrence() async {
    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'Repeat Schedule',
      actions: [
        for (final rule in RecurrenceRule.values)
          AdaptiveSheetAction(
            label: rule.label,
            materialIcon: _recurrence == rule
                ? Icons.check_rounded
                : Icons.repeat_rounded,
            onPressed: () => setState(() => _recurrence = rule),
          ),
      ],
    );
  }

  Future<void> _pickList() async {
    final lists = widget.controller.lists;
    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'Move to List',
      actions: [
        AdaptiveSheetAction(
          label: 'Inbox (No List)',
          materialIcon: Icons.inbox_rounded,
          onPressed: () => setState(() => _listId = null),
        ),
        for (final list in lists)
          AdaptiveSheetAction(
            label: list.name,
            materialIcon: AppIcons.forListKey(list.iconKey, isIOS: false),
            onPressed: () => setState(() => _listId = list.id),
          ),
      ],
    );
  }

  Future<void> _createTagDialog() async {
    final controller = TextEditingController();
    var selectedColor = AppColors.listSwatches.first.colorValue;

    final created = await (widget.isIOS
        ? showCupertinoDialog<bool>(
            context: context,
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, setDialogState) => CupertinoAlertDialog(
                title: const Text('New Tag'),
                content: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    children: [
                      CupertinoTextField(
                        controller: controller,
                        autofocus: true,
                        placeholder: 'Tag name',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final swatch in AppColors.listSwatches.take(6))
                            GestureDetector(
                              onTap: () => setDialogState(
                                () => selectedColor = swatch.colorValue,
                              ),
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: Color(swatch.colorValue),
                                  shape: BoxShape.circle,
                                  border: selectedColor == swatch.colorValue
                                      ? Border.all(
                                          color: CupertinoColors.label
                                              .resolveFrom(ctx),
                                          width: 2.5,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                actions: [
                  CupertinoDialogAction(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  CupertinoDialogAction(
                    isDefaultAction: true,
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Create'),
                  ),
                ],
              ),
            ),
          )
        : showDialog<bool>(
            context: context,
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, setDialogState) => AlertDialog(
                title: const Text('New Tag'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: controller,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Tag name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final swatch in AppColors.listSwatches.take(6))
                          GestureDetector(
                            onTap: () => setDialogState(
                              () => selectedColor = swatch.colorValue,
                            ),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Color(swatch.colorValue),
                                shape: BoxShape.circle,
                                border: selectedColor == swatch.colorValue
                                    ? Border.all(
                                        color: Theme.of(ctx)
                                            .colorScheme
                                            .onSurface,
                                        width: 2.5,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Create'),
                  ),
                ],
              ),
            ),
          ));

    final name = controller.text.trim();
    controller.dispose();
    if (created == true && name.isNotEmpty) {
      final tag = await widget.controller.saveTag(
        name: name,
        colorValue: selectedColor,
      );
      if (mounted) {
        setState(() {
          if (!_tagIds.contains(tag.id)) {
            _tagIds.add(tag.id);
          }
        });
      }
    }
  }

  Future<void> _launchFocus() async {
    if (_titleController.text.trim().isEmpty) return;
    final saved = await widget.controller.saveTask(_buildDraftTask());
    if (!mounted) return;
    Navigator.of(context).pop(saved);
    widget.onStartFocus?.call(saved);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final canSave = _titleController.text.trim().isNotEmpty && !_saving;
    final selectedList = widget.controller.findList(_listId);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final nextWeek = today.add(const Duration(days: 7));

    final body = ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      children: [
        // Title & Notes Group
        _EditorGroup(
          isIOS: widget.isIOS,
          children: [
            if (widget.isIOS) ...[
              CupertinoTextField(
                controller: _titleController,
                placeholder: 'Task title',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: null,
                onChanged: (_) => setState(() {}),
              ),
              _EditorDivider(tokens: tokens),
              CupertinoTextField(
                controller: _notesController,
                placeholder: 'Notes, links, or details...',
                maxLines: 4,
                minLines: 2,
                style: TextStyle(fontSize: 15, color: tokens.textPrimary),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: null,
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                child: TextField(
                  controller: _titleController,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Task title',
                    border: InputBorder.none,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              _EditorDivider(tokens: tokens),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                child: TextField(
                  controller: _notesController,
                  maxLines: 4,
                  minLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Notes, links, or details...',
                    border: InputBorder.none,
                  ),
                ),
              ),
            ],
          ],
        ),

        const SizedBox(height: 16),
        AdaptiveSectionHeader(
          isIOS: widget.isIOS,
          title: 'Subtasks (${_subtasks.where((s) => s.isCompleted).length}/${_subtasks.length})',
        ),
        _EditorGroup(
          isIOS: widget.isIOS,
          children: [
            for (var i = 0; i < _subtasks.length; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => setState(() {
                        _subtasks[i] = _subtasks[i].copyWith(
                          isCompleted: !_subtasks[i].isCompleted,
                        );
                      }),
                      child: Icon(
                        widget.isIOS
                            ? (_subtasks[i].isCompleted
                                ? CupertinoIcons.checkmark_circle_fill
                                : CupertinoIcons.circle)
                            : (_subtasks[i].isCompleted
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded),
                        size: 21,
                        color: _subtasks[i].isCompleted
                            ? tokens.success
                            : tokens.textTertiary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _subtasks[i].title,
                        style: TextStyle(
                          fontSize: 15,
                          color: _subtasks[i].isCompleted
                              ? tokens.textTertiary
                              : tokens.textPrimary,
                          decoration: _subtasks[i].isCompleted
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _subtasks.removeAt(i)),
                      child: Icon(
                        widget.isIOS
                            ? CupertinoIcons.minus_circle_fill
                            : Icons.close_rounded,
                        size: 18,
                        color: tokens.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              _EditorDivider(tokens: tokens),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  Icon(
                    widget.isIOS ? CupertinoIcons.plus_circle : Icons.add_rounded,
                    size: 20,
                    color: tokens.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: widget.isIOS
                        ? CupertinoTextField(
                            controller: _newSubtaskController,
                            placeholder: 'Add subtask...',
                            decoration: null,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _addSubtask(),
                          )
                        : TextField(
                            controller: _newSubtaskController,
                            decoration: const InputDecoration(
                              hintText: 'Add subtask...',
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _addSubtask(),
                          ),
                  ),
                  GestureDetector(
                    onTap: _addSubtask,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Text(
                        'Add',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: tokens.primary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),
        AdaptiveSectionHeader(isIOS: widget.isIOS, title: 'Date & Schedule'),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ScheduleQuickPill(
                  isIOS: widget.isIOS,
                  label: 'Today',
                  selected: _dueAt != null && _isSameDay(_dueAt!, today),
                  onTap: () => setState(() => _dueAt = today),
                ),
                const SizedBox(width: 8),
                _ScheduleQuickPill(
                  isIOS: widget.isIOS,
                  label: 'Tomorrow',
                  selected: _dueAt != null && _isSameDay(_dueAt!, tomorrow),
                  onTap: () => setState(() => _dueAt = tomorrow),
                ),
                const SizedBox(width: 8),
                _ScheduleQuickPill(
                  isIOS: widget.isIOS,
                  label: 'Next Week',
                  selected: _dueAt != null && _isSameDay(_dueAt!, nextWeek),
                  onTap: () => setState(() => _dueAt = nextWeek),
                ),
                if (_dueAt != null) ...[
                  const SizedBox(width: 8),
                  _ScheduleQuickPill(
                    isIOS: widget.isIOS,
                    label: 'Clear',
                    selected: false,
                    onTap: () => setState(() {
                      _dueAt = null;
                      _hasDueTime = false;
                      _reminderEnabled = false;
                      _reminderAt = null;
                    }),
                  ),
                ],
              ],
            ),
          ),
        ),
        _EditorGroup(
          isIOS: widget.isIOS,
          children: [
            _EditorRowTile(
              isIOS: widget.isIOS,
              icon: widget.isIOS ? CupertinoIcons.calendar : Icons.event_rounded,
              iconColor: tokens.danger,
              title: 'Due Date',
              value: _dueAt == null
                  ? 'None'
                  : DateFormat('EEE, MMM d, y').format(_dueAt!),
              onTap: _pickDate,
            ),
            _EditorDivider(tokens: tokens),
            _EditorSwitchTile(
              isIOS: widget.isIOS,
              icon: widget.isIOS ? CupertinoIcons.clock : Icons.access_time_rounded,
              iconColor: tokens.primary,
              title: 'Due Time',
              subtitle: _hasDueTime && _dueAt != null
                  ? DateFormat('h:mm a').format(_dueAt!)
                  : null,
              value: _hasDueTime,
              onChanged: (enabled) {
                if (enabled) {
                  _pickTime();
                } else {
                  setState(() => _hasDueTime = false);
                }
              },
              onTap: _hasDueTime ? _pickTime : null,
            ),
            _EditorDivider(tokens: tokens),
            _EditorSwitchTile(
              isIOS: widget.isIOS,
              icon: widget.isIOS ? CupertinoIcons.bell_fill : Icons.notifications_active_rounded,
              iconColor: tokens.warning,
              title: 'Reminder',
              subtitle: _reminderEnabled && _reminderAt != null
                  ? DateFormat('MMM d, h:mm a').format(_reminderAt!)
                  : null,
              value: _reminderEnabled,
              onChanged: (enabled) {
                if (enabled) {
                  _pickReminderTime();
                } else {
                  setState(() {
                    _reminderEnabled = false;
                    _reminderAt = null;
                  });
                }
              },
              onTap: _reminderEnabled ? _pickReminderTime : null,
            ),
            _EditorDivider(tokens: tokens),
            _EditorRowTile(
              isIOS: widget.isIOS,
              icon: widget.isIOS ? CupertinoIcons.repeat : Icons.repeat_rounded,
              iconColor: tokens.success,
              title: 'Repeat',
              value: _recurrence.label,
              onTap: _pickRecurrence,
            ),
          ],
        ),

        const SizedBox(height: 16),
        AdaptiveSectionHeader(isIOS: widget.isIOS, title: 'Organization'),
        _EditorGroup(
          isIOS: widget.isIOS,
          children: [
            _EditorRowTile(
              isIOS: widget.isIOS,
              icon: selectedList == null
                  ? (widget.isIOS ? CupertinoIcons.tray : Icons.inbox_rounded)
                  : AppIcons.forListKey(
                      selectedList.iconKey,
                      isIOS: widget.isIOS,
                    ),
              iconColor: selectedList == null
                  ? tokens.textSecondary
                  : Color(selectedList.colorValue),
              title: 'List',
              value: selectedList?.name ?? 'Inbox',
              onTap: _pickList,
            ),
            _EditorDivider(tokens: tokens),
            _EditorSwitchTile(
              isIOS: widget.isIOS,
              icon: widget.isIOS ? CupertinoIcons.flag_fill : Icons.star_rounded,
              iconColor: tokens.warning,
              title: 'Flagged',
              value: _isFlagged,
              onChanged: (v) => setState(() => _isFlagged = v),
            ),
            _EditorDivider(tokens: tokens),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      LiquidGlassIconBadge(
                        isIOS: widget.isIOS,
                        icon: AppIcons.forPriority(
                          _priority,
                          isIOS: widget.isIOS,
                        ),
                        color: _priority == TaskPriority.none
                            ? tokens.textSecondary
                            : _priority.color(isDark: tokens.isDark),
                        size: 28,
                        iconSize: 15,
                        filled: false,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Priority',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: tokens.textPrimary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in TaskPriority.values)
                        _ScheduleQuickPill(
                          isIOS: widget.isIOS,
                          icon: AppIcons.forPriority(p, isIOS: widget.isIOS),
                          label: p.label,
                          selected: _priority == p,
                          accentColor: p == TaskPriority.none
                              ? tokens.primary
                              : p.color(isDark: tokens.isDark),
                          onTap: () => setState(() => _priority = p),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            _EditorDivider(tokens: tokens),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tags',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: tokens.textPrimary,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _createTagDialog,
                        child: Text(
                          '+ New Tag',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: tokens.primary,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (widget.controller.tags.isEmpty)
                    Text(
                      'No tags yet. Tap + New Tag to create one.',
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.textSecondary,
                        decoration: TextDecoration.none,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in widget.controller.tags)
                          _ScheduleQuickPill(
                            isIOS: widget.isIOS,
                            label: '#${tag.name}',
                            selected: _tagIds.contains(tag.id),
                            accentColor: Color(tag.colorValue),
                            onTap: () => setState(() {
                              if (_tagIds.contains(tag.id)) {
                                _tagIds.remove(tag.id);
                              } else {
                                _tagIds.add(tag.id);
                              }
                            }),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),
        AdaptiveSectionHeader(isIOS: widget.isIOS, title: 'Focus & Effort'),
        _EditorGroup(
          isIOS: widget.isIOS,
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Estimated Duration',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: tokens.textPrimary,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                      if (_actualMinutes > 0)
                        Text(
                          '${_actualMinutes}m logged',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: tokens.primary,
                            decoration: TextDecoration.none,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final mins in [15, 25, 45, 60, 90])
                        _ScheduleQuickPill(
                          isIOS: widget.isIOS,
                          label: TaskFormatters.formatDurationMinutes(mins),
                          selected: _estimatedMinutes == mins,
                          onTap: () => setState(
                            () => _estimatedMinutes =
                                _estimatedMinutes == mins ? null : mins,
                          ),
                        ),
                    ],
                  ),
                  if (widget.onStartFocus != null &&
                      _titleController.text.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: widget.isIOS
                          ? CupertinoButton(
                              color: tokens.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              onPressed: _launchFocus,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    CupertinoIcons.timer,
                                    size: 18,
                                    color: tokens.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Start Focus Session',
                                    style: TextStyle(
                                      color: tokens.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : FilledButton.tonalIcon(
                              onPressed: _launchFocus,
                              icon: const Icon(Icons.timer_outlined),
                              label: const Text('Start Focus Session'),
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),

        if (_isExistingInDb) ...[
          const SizedBox(height: 16),
          _EditorGroup(
            isIOS: widget.isIOS,
            children: [
              _EditorRowTile(
                isIOS: widget.isIOS,
                icon: widget.isIOS
                    ? CupertinoIcons.doc_on_doc
                    : Icons.copy_rounded,
                iconColor: tokens.primary,
                title: 'Duplicate Task',
                value: '',
                onTap: _duplicateTask,
              ),
              _EditorDivider(tokens: tokens),
              _EditorRowTile(
                isIOS: widget.isIOS,
                icon: widget.isIOS
                    ? CupertinoIcons.delete
                    : Icons.delete_outline_rounded,
                iconColor: tokens.danger,
                title: 'Delete Task',
                titleColor: tokens.danger,
                value: '',
                onTap: _deleteTask,
              ),
            ],
          ),
        ],
      ],
    );

    if (widget.isIOS) {
      final safeBody = SafeArea(child: body);
      return CupertinoPageScaffold(
        backgroundColor:
            tokens.isLiquidGlass ? Colors.transparent : tokens.background,
        navigationBar: CupertinoNavigationBar(
          middle: Text(_isExistingInDb ? 'Task Details' : 'New Task'),
          backgroundColor: tokens.isLiquidGlass
              ? (tokens.isDark
                  ? const Color(0x880D1220)
                  : const Color(0x99F3F6FC))
              : null,
          leading: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: canSave ? _save : null,
            child: Text(
              'Save',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: canSave ? tokens.primary : tokens.textTertiary,
              ),
            ),
          ),
        ),
        child: tokens.isLiquidGlass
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
        title: Text(_isExistingInDb ? 'Task Details' : 'New Task'),
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: LiquidGlassIconButton(
            isIOS: false,
            icon: Icons.close_rounded,
            tooltip: 'Close',
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: canSave ? _save : null,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: tokens.isLiquidGlass ? LiquidGlassBackdrop(child: body) : body,
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _EditorGroup extends StatelessWidget {
  const _EditorGroup({
    required this.isIOS,
    required this.children,
  });

  final bool isIOS;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (tokens.isLiquidGlass) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(isIOS ? 18 : 20),
        blurSigma: 20,
        tintOpacity: tokens.isDark ? 0.42 : 0.64,
        child: column,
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
      child: column,
    );
  }
}

class _EditorDivider extends StatelessWidget {
  const _EditorDivider({required this.tokens});

  final AdaptiveColorTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 0.5,
      color: tokens.divider.withValues(alpha: 0.6),
    );
  }
}

class _EditorRowTile extends StatelessWidget {
  const _EditorRowTile({
    required this.isIOS,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onTap,
    this.titleColor,
  });

  final bool isIOS;
  final IconData icon;
  final Color iconColor;
  final String title;
  final Color? titleColor;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          LiquidGlassIconBadge(
            isIOS: isIOS,
            icon: icon,
            color: iconColor,
            size: 30,
            iconSize: 17,
            filled: false,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(width: 12),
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
        child: content,
      );
    }
    return InkWell(onTap: onTap, child: content);
  }
}

class _EditorSwitchTile extends StatelessWidget {
  const _EditorSwitchTile({
    required this.isIOS,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.onTap,
  });

  final bool isIOS;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          LiquidGlassIconBadge(
            isIOS: isIOS,
            icon: icon,
            color: iconColor,
            size: 30,
            iconSize: 17,
            filled: false,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w500,
                    color: tokens.textPrimary,
                    decoration: TextDecoration.none,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.primary,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.none,
                    ),
                  ),
              ],
            ),
          ),
          if (isIOS)
            CupertinoSwitch(value: value, onChanged: onChanged)
          else
            Switch(value: value, onChanged: onChanged),
        ],
      ),
    );

    if (onTap == null) return row;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: row,
    );
  }
}

class _ScheduleQuickPill extends StatelessWidget {
  const _ScheduleQuickPill({
    required this.isIOS,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.accentColor,
  });

  final bool isIOS;
  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final color = accentColor ?? tokens.primary;
    final rowContent = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 14,
            color: selected ? color : tokens.textSecondary,
          ),
          const SizedBox(width: 5),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? color : tokens.textPrimary,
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: rowContent,
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : tokens.cardSurface,
          borderRadius: BorderRadius.circular(isIOS ? 10 : 12),
          border: Border.all(
            color: selected ? color : tokens.divider.withValues(alpha: 0.65),
            width: selected ? 1.2 : 0.7,
          ),
        ),
        child: rowContent,
      ),
    );
  }
}
