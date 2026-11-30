import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../state/task_manager_controller.dart';

/// Floating Undo banner that renders natively across both iOS Cupertino
/// and Android Material 3 without overlapping navigation bars.
class AdaptiveUndoBanner extends StatelessWidget {
  const AdaptiveUndoBanner({
    super.key,
    required this.isIOS,
    required this.undoAction,
    required this.onUndo,
    required this.onDismiss,
  });

  final bool isIOS;
  final UndoAction? undoAction;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final action = undoAction;
    if (action == null) return const SizedBox.shrink();

    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final bgColor = isIOS
        ? (tokens.isDark ? const Color(0xEE2C2C2E) : const Color(0xEE1C1C1E))
        : Theme.of(context).colorScheme.inverseSurface;
    final fgColor = isIOS
        ? Colors.white
        : Theme.of(context).colorScheme.onInverseSurface;
    final actionColor = isIOS
        ? const Color(0xFF0A84FF)
        : Theme.of(context).colorScheme.inversePrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.isLiquidGlass ? 20 : (isIOS ? 14 : 12)),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: tokens.isLiquidGlass ? 20 : 0,
            sigmaY: tokens.isLiquidGlass ? 20 : 0,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(
                tokens.isLiquidGlass ? 20 : (isIOS ? 14 : 12),
              ),
              border: tokens.isLiquidGlass
                  ? Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 0.9,
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
          children: [
            Expanded(
              child: Text(
                action.message,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fgColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onUndo,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  'Undo',
                  style: TextStyle(
                    color: actionColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: onDismiss,
              child: Icon(
                isIOS ? CupertinoIcons.xmark : Icons.close_rounded,
                size: 16,
                color: fgColor.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}
