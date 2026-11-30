import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/task_item.dart';

/// Shared human-friendly date and duration formatters.
class TaskFormatters {
  const TaskFormatters._();

  static final DateFormat _shortDate = DateFormat('EEE, MMM d');
  static final DateFormat _monthDay = DateFormat('MMM d');
  static final DateFormat _timeOnly = DateFormat('h:mm a');

  static String formatDueBadge(TaskItem task, [DateTime? clock]) {
    final due = task.dueAt;
    if (due == null) return '';

    final now = clock ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    final diffDays = dueDay.difference(today).inDays;

    String dayLabel;
    if (diffDays == 0) {
      dayLabel = 'Today';
    } else if (diffDays == 1) {
      dayLabel = 'Tomorrow';
    } else if (diffDays == -1) {
      dayLabel = 'Yesterday';
    } else if (diffDays > 1 && diffDays < 7) {
      dayLabel = DateFormat('EEEE').format(due);
    } else if (due.year == now.year) {
      dayLabel = _shortDate.format(due);
    } else {
      dayLabel = DateFormat('MMM d, y').format(due);
    }

    if (task.hasDueTime) {
      return '$dayLabel, ${_timeOnly.format(due)}';
    }
    return dayLabel;
  }

  static String formatShortDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return _monthDay.format(date);
  }

  static String formatDurationMinutes(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    if (rem == 0) return '${hours}h';
    return '${hours}h ${rem}m';
  }
}

/// Platform-native search bar (`CupertinoSearchTextField` vs Material 3 pill input).
class AdaptiveSearchInput extends StatelessWidget {
  const AdaptiveSearchInput({
    super.key,
    required this.isIOS,
    required this.controller,
    required this.onChanged,
    this.placeholder = 'Search tasks, notes, tags...',
    this.onClear,
  });

  final bool isIOS;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String placeholder;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final isGlass = LiquidGlassScope.isEnabled(context);
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);

    if (isIOS) {
      final field = CupertinoSearchTextField(
        controller: controller,
        placeholder: placeholder,
        backgroundColor: isGlass ? Colors.transparent : null,
        onChanged: onChanged,
        onSuffixTap: () {
          controller.clear();
          onChanged('');
          onClear?.call();
        },
      );
      if (isGlass) {
        return LiquidGlassSurface(
          borderRadius: BorderRadius.circular(22),
          blurSigma: 20,
          tintOpacity: tokens.isDark ? 0.42 : 0.64,
          child: field,
        );
      }
      return field;
    }

    final scheme = Theme.of(context).colorScheme;
    final field = TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: placeholder,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                  onClear?.call();
                },
              )
            : null,
        filled: !isGlass,
        fillColor: isGlass ? Colors.transparent : scheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
      ),
    );
    if (isGlass) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(28),
        blurSigma: 20,
        tintOpacity: tokens.isDark ? 0.42 : 0.64,
        child: field,
      );
    }
    return field;
  }
}

/// Platform-native section header (Apple uppercase grouped label vs M3 titleSmall).
class AdaptiveSectionHeader extends StatelessWidget {
  const AdaptiveSectionHeader({
    super.key,
    required this.isIOS,
    required this.title,
    this.trailing,
    this.accentColor,
  });

  final bool isIOS;
  final String title;
  final Widget? trailing;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isIOS ? 20 : 16,
        14,
        isIOS ? 20 : 16,
        6,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              isIOS ? title.toUpperCase() : title,
              style: TextStyle(
                fontSize: isIOS ? 12.5 : 14,
                fontWeight: isIOS ? FontWeight.w600 : FontWeight.w700,
                letterSpacing: isIOS ? 0.5 : 0.1,
                color: accentColor ??
                    (isIOS ? tokens.textSecondary : tokens.primary),
                decoration: TextDecoration.none,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Platform-native segmented control (`CupertinoSlidingSegmentedControl` vs M3 `SegmentedButton`).
class AdaptiveSegmentedControl<T extends Object> extends StatelessWidget {
  const AdaptiveSegmentedControl({
    super.key,
    required this.isIOS,
    required this.value,
    required this.segments,
    required this.onChanged,
  });

  final bool isIOS;
  final T value;
  final Map<T, String> segments;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    if (isIOS) {
      return SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<T>(
          groupValue: value,
          onValueChanged: (selected) {
            if (selected != null) onChanged(selected);
          },
          children: {
            for (final entry in segments.entries)
              entry.key: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(
                  entry.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ),
          },
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        showSelectedIcon: false,
        selected: {value},
        onSelectionChanged: (set) {
          if (set.isNotEmpty) onChanged(set.first);
        },
        segments: [
          for (final entry in segments.entries)
            ButtonSegment<T>(
              value: entry.key,
              label: Text(
                entry.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}
