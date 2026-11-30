import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/task_item.dart';
import '../../models/task_priority.dart';
import '../../state/task_manager_controller.dart';
import 'adaptive_controls.dart';

/// Fast native bottom modal for creating tasks in 2 taps,
/// or jumping straight into the full detailed editor.
class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({
    super.key,
    required this.isIOS,
    required this.controller,
    this.initialListId,
    this.initialDueAt,
    this.initialFlagged = false,
    required this.onOpenFullEditor,
  });

  final bool isIOS;
  final TaskManagerController controller;
  final String? initialListId;
  final DateTime? initialDueAt;
  final bool initialFlagged;
  final ValueChanged<TaskItem> onOpenFullEditor;

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  late String? _listId;
  DateTime? _dueAt;
  late TaskPriority _priority;
  late bool _isFlagged;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _listId = widget.initialListId ?? widget.controller.settings.defaultListId;
    _dueAt = widget.initialDueAt;
    _priority = widget.controller.settings.defaultPriority;
    _isFlagged = widget.initialFlagged;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _saving) return;

    setState(() => _saving = true);
    AdaptivePlatform.mediumHaptic(widget.controller);
    await widget.controller.createQuickTask(
      title: title,
      notes: _notesController.text.trim(),
      listId: _listId,
      dueAt: _dueAt,
      priority: _priority,
      isFlagged: _isFlagged,
    );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _expandToFullEditor() {
    final now = DateTime.now();
    final draft = TaskItem(
      id: widget.controller.newId(),
      listId: _listId,
      title: _titleController.text.trim(),
      notes: _notesController.text.trim(),
      priority: _priority,
      dueAt: _dueAt,
      isFlagged: _isFlagged,
      createdAt: now,
      updatedAt: now,
    );
    Navigator.of(context).pop();
    widget.onOpenFullEditor(draft);
  }

  Future<void> _pickCustomDate() async {
    final picked = await AdaptivePlatform.pickDate(
      context: context,
      isIOS: widget.isIOS,
      initialDate: _dueAt ?? DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() => _dueAt = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final lists = widget.controller.lists;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'New Task',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _expandToFullEditor,
                    child: Text(
                      'Full Editor',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.primary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (widget.isIOS) ...[
                CupertinoTextField(
                  controller: _titleController,
                  autofocus: true,
                  placeholder: 'What needs to be done?',
                  padding: const EdgeInsets.all(14),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  onChanged: (_) => setState(() {}),
                  decoration: BoxDecoration(
                    color: tokens.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(height: 8),
                CupertinoTextField(
                  controller: _notesController,
                  placeholder: 'Notes (optional)',
                  maxLines: 2,
                  minLines: 1,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _titleController,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'What needs to be done?',
                    filled: true,
                    fillColor: tokens.elevatedSurface.withValues(alpha: 0.55),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesController,
                  maxLines: 2,
                  minLines: 1,
                  decoration: InputDecoration(
                    hintText: 'Add notes...',
                    filled: true,
                    fillColor: tokens.elevatedSurface.withValues(alpha: 0.35),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Quick Schedule Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _QuickOptionChip(
                      isIOS: widget.isIOS,
                      icon: widget.isIOS
                          ? CupertinoIcons.calendar_today
                          : Icons.today_rounded,
                      label: 'Today',
                      selected: _isSameDay(_dueAt, today),
                      color: tokens.primary,
                      onTap: () => setState(
                        () => _dueAt = _isSameDay(_dueAt, today) ? null : today,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _QuickOptionChip(
                      isIOS: widget.isIOS,
                      icon: widget.isIOS
                          ? CupertinoIcons.sunrise
                          : Icons.wb_sunny_outlined,
                      label: 'Tomorrow',
                      selected: _isSameDay(_dueAt, tomorrow),
                      color: tokens.warning,
                      onTap: () => setState(
                        () => _dueAt =
                            _isSameDay(_dueAt, tomorrow) ? null : tomorrow,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _QuickOptionChip(
                      isIOS: widget.isIOS,
                      icon: widget.isIOS
                          ? CupertinoIcons.calendar
                          : Icons.event_rounded,
                      label: _dueAt != null &&
                              !_isSameDay(_dueAt, today) &&
                              !_isSameDay(_dueAt, tomorrow)
                          ? TaskFormatters.formatShortDate(_dueAt!)
                          : 'Pick Date',
                      selected: _dueAt != null &&
                          !_isSameDay(_dueAt, today) &&
                          !_isSameDay(_dueAt, tomorrow),
                      color: tokens.primary,
                      onTap: _pickCustomDate,
                    ),
                    const SizedBox(width: 8),
                    _QuickOptionChip(
                      isIOS: widget.isIOS,
                      icon: widget.isIOS
                          ? CupertinoIcons.flag_fill
                          : Icons.star_rounded,
                      label: 'Flag',
                      selected: _isFlagged,
                      color: tokens.warning,
                      onTap: () => setState(() => _isFlagged = !_isFlagged),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Priority & List selector row
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final prio in [
                      TaskPriority.none,
                      TaskPriority.low,
                      TaskPriority.medium,
                      TaskPriority.high,
                      TaskPriority.urgent,
                    ]) ...[
                      _QuickOptionChip(
                        isIOS: widget.isIOS,
                        icon: AppIcons.forPriority(prio, isIOS: widget.isIOS),
                        label: prio == TaskPriority.none
                            ? 'No Priority'
                            : prio.label,
                        selected: _priority == prio && prio != TaskPriority.none,
                        color: prio == TaskPriority.none
                            ? tokens.textSecondary
                            : prio.color(isDark: tokens.isDark),
                        onTap: () => setState(() => _priority = prio),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _QuickOptionChip(
                      isIOS: widget.isIOS,
                      label: 'Inbox',
                      selected: _listId == null,
                      color: tokens.textSecondary,
                      onTap: () => setState(() => _listId = null),
                    ),
                    const SizedBox(width: 6),
                    for (final list in lists) ...[
                      _QuickOptionChip(
                        isIOS: widget.isIOS,
                        label: list.name,
                        selected: _listId == list.id,
                        color: Color(list.colorValue),
                        dotColor: Color(list.colorValue),
                        onTap: () => setState(() => _listId = list.id),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (widget.isIOS)
                CupertinoButton.filled(
                  borderRadius: BorderRadius.circular(12),
                  onPressed:
                      _titleController.text.trim().isEmpty ? null : _submit,
                  child: const Text(
                    'Add Task',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                )
              else
                FilledButton.icon(
                  onPressed:
                      _titleController.text.trim().isEmpty ? null : _submit,
                  icon: const Icon(Icons.add_task_rounded),
                  label: const Text('Add Task'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _isSameDay(DateTime? a, DateTime b) {
    if (a == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _QuickOptionChip extends StatelessWidget {
  const _QuickOptionChip({
    required this.isIOS,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
    this.icon,
    this.dotColor,
  });

  final bool isIOS;
  final IconData? icon;
  final Color? dotColor;
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final rowContent = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dotColor != null) ...[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
        ],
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
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: rowContent,
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.18)
              : tokens.cardSurface,
          borderRadius: BorderRadius.circular(isIOS ? 10 : 12),
          border: Border.all(
            color: selected ? color : tokens.divider.withValues(alpha: 0.7),
            width: selected ? 1.2 : 0.7,
          ),
        ),
        child: rowContent,
      ),
    );
  }
}
