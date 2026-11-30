import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/task_item.dart';
import '../../state/task_manager_controller.dart';

/// Built-in Pomodoro / Focus Timer modal that persists completed sessions
/// directly into SQLite and updates the linked task's logged minutes.
class FocusTimerSheet extends StatefulWidget {
  const FocusTimerSheet({
    super.key,
    required this.isIOS,
    required this.controller,
    this.initialTask,
  });

  final bool isIOS;
  final TaskManagerController controller;
  final TaskItem? initialTask;

  @override
  State<FocusTimerSheet> createState() => _FocusTimerSheetState();
}

class _FocusTimerSheetState extends State<FocusTimerSheet> {
  Timer? _timer;
  late int _selectedMinutes;
  late int _remainingSeconds;
  bool _isRunning = false;
  bool _sessionSaved = false;
  String? _selectedTaskId;

  @override
  void initState() {
    super.initState();
    _selectedTaskId = widget.initialTask?.id;
    _selectedMinutes = widget.initialTask?.estimatedMinutes ??
        widget.controller.settings.pomodoroMinutes;
    if (_selectedMinutes <= 0) _selectedMinutes = 25;
    _remainingSeconds = _selectedMinutes * 60;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setDuration(int minutes) {
    if (_isRunning) return;
    setState(() {
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _sessionSaved = false;
    });
  }

  void _toggleStartPause() {
    AdaptivePlatform.selectionHaptic(widget.controller);
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }

    setState(() {
      _isRunning = true;
      _sessionSaved = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _timer?.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
        });
        _saveCompletedSession(_selectedMinutes);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _remainingSeconds = _selectedMinutes * 60;
      _sessionSaved = false;
    });
  }

  Future<void> _finishEarly() async {
    _timer?.cancel();
    final elapsedSeconds = (_selectedMinutes * 60) - _remainingSeconds;
    final elapsedMinutes = math.max(1, (elapsedSeconds / 60).round());
    setState(() => _isRunning = false);
    await _saveCompletedSession(elapsedMinutes);
  }

  Future<void> _saveCompletedSession(int minutes) async {
    if (_sessionSaved) return;
    AdaptivePlatform.mediumHaptic(widget.controller);
    await widget.controller.recordFocusSession(
      taskId: _selectedTaskId,
      durationMinutes: minutes,
    );
    if (mounted) {
      setState(() => _sessionSaved = true);
    }
  }

  Future<void> _pickTask() async {
    final openTasks = widget.controller.tasks
        .where((t) => !t.isCompleted)
        .toList();
    await AdaptivePlatform.showActionSheet(
      context: context,
      isIOS: widget.isIOS,
      title: 'Focus Task',
      actions: [
        AdaptiveSheetAction(
          label: 'General Focus (No Task)',
          materialIcon: Icons.timer_outlined,
          onPressed: () => setState(() => _selectedTaskId = null),
        ),
        for (final task in openTasks.take(12))
          AdaptiveSheetAction(
            label: task.title,
            materialIcon: Icons.check_circle_outline_rounded,
            onPressed: () => setState(() => _selectedTaskId = task.id),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final totalSeconds = _selectedMinutes * 60;
    final progress = totalSeconds == 0
        ? 0.0
        : ((totalSeconds - _remainingSeconds) / totalSeconds).clamp(0.0, 1.0);
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');
    final activeTask = _selectedTaskId == null
        ? null
        : widget.controller.findTask(_selectedTaskId!);

    final body = SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          children: [
            // Task Selector Pill
            GestureDetector(
              onTap: _isRunning ? null : _pickTask,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: tokens.cardSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      widget.isIOS
                          ? CupertinoIcons.scope
                          : Icons.track_changes_rounded,
                      color: tokens.primary,
                      size: 19,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        activeTask?.title ?? 'Select a task to focus on...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: activeTask != null
                              ? tokens.textPrimary
                              : tokens.textSecondary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                    if (!_isRunning)
                      Icon(
                        widget.isIOS
                            ? CupertinoIcons.chevron_up_chevron_down
                            : Icons.unfold_more_rounded,
                        size: 18,
                        color: tokens.textTertiary,
                      ),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Circular Timer Ring
            SizedBox(
              width: 230,
              height: 230,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(230, 230),
                    painter: _RingPainter(
                      progress: progress,
                      trackColor: tokens.elevatedSurface,
                      progressColor:
                          _sessionSaved ? tokens.success : tokens.primary,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$mins:$secs',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: tokens.textPrimary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _sessionSaved
                            ? 'Session saved!'
                            : (_isRunning ? 'Deep Focus' : 'Ready'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _sessionSaved
                              ? tokens.success
                              : tokens.textSecondary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Preset Duration Pills
            Wrap(
              spacing: 10,
              children: [
                for (final preset in [15, 25, 45, 60])
                  GestureDetector(
                    onTap: _isRunning ? null : () => _setDuration(preset),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedMinutes == preset
                            ? tokens.primary.withValues(alpha: 0.16)
                            : tokens.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedMinutes == preset
                              ? tokens.primary
                              : tokens.divider.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '${preset}m',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _selectedMinutes == preset
                              ? tokens.primary
                              : tokens.textSecondary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const Spacer(),

            if (_sessionSaved && activeTask != null && !activeTask.isCompleted)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  width: double.infinity,
                  child: widget.isIOS
                      ? CupertinoButton(
                          color: tokens.success,
                          borderRadius: BorderRadius.circular(12),
                          onPressed: () async {
                            await widget.controller.toggleTaskCompletion(
                              activeTask,
                            );
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          child: const Text(
                            'Mark Task Complete',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      : FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.success,
                          ),
                          onPressed: () async {
                            await widget.controller.toggleTaskCompletion(
                              activeTask,
                            );
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Mark Task Complete'),
                        ),
                ),
              ),

            Row(
              children: [
                Expanded(
                  child: widget.isIOS
                      ? CupertinoButton(
                          color: tokens.cardSurface,
                          borderRadius: BorderRadius.circular(12),
                          onPressed: _reset,
                          child: Text(
                            'Reset',
                            style: TextStyle(color: tokens.textPrimary),
                          ),
                        )
                      : OutlinedButton(
                          onPressed: _reset,
                          child: const Text('Reset'),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: widget.isIOS
                      ? CupertinoButton.filled(
                          borderRadius: BorderRadius.circular(12),
                          onPressed: _toggleStartPause,
                          child: Text(
                            _isRunning ? 'Pause' : 'Start Focus',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        )
                      : FilledButton.icon(
                          onPressed: _toggleStartPause,
                          icon: Icon(
                            _isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(_isRunning ? 'Pause' : 'Start Focus'),
                        ),
                ),
              ],
            ),

            if (_remainingSeconds < totalSeconds && !_sessionSaved) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: _finishEarly,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    'Finish & Log Progress',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.primary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final isDesktop = DesktopUiScope.isDesktopOf(context);
    if (widget.isIOS) {
      return CupertinoPageScaffold(
        backgroundColor:
            tokens.isLiquidGlass ? Colors.transparent : tokens.background,
        navigationBar: CupertinoNavigationBar(
          middle: const Text('Focus Timer'),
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
            ? LiquidGlassBackdrop(child: body)
            : body,
      );
    }

    return Scaffold(
      backgroundColor:
          tokens.isLiquidGlass ? Colors.transparent : tokens.background,
      appBar: AppBar(
        backgroundColor: tokens.isLiquidGlass ? Colors.transparent : null,
        surfaceTintColor: tokens.isLiquidGlass ? Colors.transparent : null,
        title: const Text('Focus Timer'),
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: LiquidGlassIconButton(
            isIOS: false,
            icon: Icons.close_rounded,
            tooltip: 'Close',
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      body: tokens.isLiquidGlass && !isDesktop
          ? LiquidGlassBackdrop(child: body)
          : body,
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.trackColor != trackColor;
  }
}
