import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/liquid_glass.dart';

/// Native-feeling empty state component used across screens.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.isIOS,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accentColor,
    this.actionLabel,
    this.onAction,
  });

  final bool isIOS;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? accentColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: isIOS);
    final accent = accentColor ?? tokens.primary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LiquidGlassIconBadge(
              isIOS: isIOS,
              icon: icon,
              color: accent,
              size: 68,
              iconSize: 32,
              filled: false,
              borderRadius: BorderRadius.circular(isIOS ? 20 : 24),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
                letterSpacing: isIOS ? -0.3 : 0,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: tokens.textSecondary,
                decoration: TextDecoration.none,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              if (isIOS)
                CupertinoButton.filled(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  onPressed: onAction,
                  child: Text(actionLabel!),
                )
              else
                FilledButton.tonalIcon(
                  onPressed: onAction,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(actionLabel!),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
