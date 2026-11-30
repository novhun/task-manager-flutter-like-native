import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Inherited configuration propagated to screens & widgets for Apple Liquid Glass mode.
class LiquidGlassScope extends InheritedWidget {
  const LiquidGlassScope({
    super.key,
    required this.enabled,
    required this.isDark,
    required this.accentColor,
    required super.child,
  });

  final bool enabled;
  final bool isDark;
  final Color accentColor;

  static LiquidGlassScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LiquidGlassScope>();

  static bool isEnabled(BuildContext context) =>
      maybeOf(context)?.enabled ?? false;

  @override
  bool updateShouldNotify(LiquidGlassScope oldWidget) =>
      enabled != oldWidget.enabled ||
      isDark != oldWidget.isDark ||
      accentColor != oldWidget.accentColor;
}

/// Multi-layered atmospheric backdrop behind Liquid Glass surfaces so blur and
/// specular refraction reveal subtle color depth as content scrolls underneath.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({
    super.key,
    required this.child,
    this.isDarkOverride,
    this.accentOverride,
  });

  final Widget child;
  final bool? isDarkOverride;
  final Color? accentOverride;

  @override
  Widget build(BuildContext context) {
    final scope = LiquidGlassScope.maybeOf(context);
    final isDark =
        isDarkOverride ??
        scope?.isDark ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final accent =
        accentOverride ??
        scope?.accentColor ??
        (isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF));

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [
                      Color(0xFF04060D),
                      Color(0xFF0B1120),
                      Color(0xFF060911),
                    ]
                  : const [
                      Color(0xFFEEF2FA),
                      Color(0xFFF5F7FC),
                      Color(0xFFE8EEF9),
                    ],
            ),
          ),
        ),
        Positioned(
          top: -90,
          right: -70,
          child: _GlowOrb(
            size: 290,
            color: accent.withValues(alpha: isDark ? 0.25 : 0.16),
          ),
        ),
        Positioned(
          top: 220,
          left: -100,
          child: _GlowOrb(
            size: 260,
            color: const Color(0xFF5856D6).withValues(alpha: isDark ? 0.18 : 0.11),
          ),
        ),
        Positioned(
          bottom: -80,
          right: -60,
          child: _GlowOrb(
            size: 260,
            color: const Color(0xFF30D158).withValues(alpha: isDark ? 0.12 : 0.08),
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// Optical Apple iOS 26 Liquid Glass container with `BackdropFilter` blur,
/// diagonal translucent sheen, and luminous specular rim highlight.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.blurSigma = 22,
    this.tintColor,
    this.tintOpacity,
    this.floating = false,
    this.padding,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final double? tintOpacity;
  final bool floating;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scope = LiquidGlassScope.maybeOf(context);
    final isDark =
        scope?.isDark ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final tint = tintColor ?? (isDark ? const Color(0xFF1B2132) : Colors.white);
    final baseAlpha = tintOpacity ?? (isDark ? 0.44 : 0.64);

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: floating
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
                  blurRadius: 24,
                  spreadRadius: -4,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.035),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: CustomPaint(
            foregroundPainter: _SpecularRimPainter(
              borderRadius: borderRadius,
              isDark: isDark,
              tintColor: tintColor,
            ),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tint.withValues(
                      alpha: (baseAlpha + (isDark ? 0.10 : 0.14)).clamp(0.0, 0.92),
                    ),
                    tint.withValues(alpha: baseAlpha),
                    tint.withValues(
                      alpha: (baseAlpha - 0.10).clamp(0.08, 0.85),
                    ),
                  ],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecularRimPainter extends CustomPainter {
  const _SpecularRimPainter({
    required this.borderRadius,
    required this.isDark,
    this.tintColor,
  });

  final BorderRadius borderRadius;
  final bool isDark;
  final Color? tintColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(0.6);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.34 : 0.88),
          Colors.white.withValues(alpha: isDark ? 0.08 : 0.25),
          (tintColor ?? Colors.white).withValues(alpha: isDark ? 0.14 : 0.36),
          Colors.white.withValues(alpha: isDark ? 0.20 : 0.65),
        ],
        stops: const [0.0, 0.35, 0.72, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);
  }

  @override
  bool shouldRepaint(_SpecularRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.isDark != isDark ||
      oldDelegate.tintColor != tintColor;
}

/// Circular translucent Liquid Glass icon button for navigation bars, app bars,
/// modal toolbars, and floating action orbs. Falls back to native Cupertino/Material
/// buttons when Liquid Glass is disabled.
class LiquidGlassIconButton extends StatelessWidget {
  const LiquidGlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.isIOS = true,
    this.size = 36,
    this.iconSize = 18,
    this.iconColor,
    this.tintColor,
    this.floating = false,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final bool isIOS;
  final double size;
  final double iconSize;
  final Color? iconColor;
  final Color? tintColor;
  final bool floating;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scope = LiquidGlassScope.maybeOf(context);
    final isGlass = scope?.enabled ?? false;
    final isDark =
        scope?.isDark ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final accent =
        scope?.accentColor ??
        (isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF));

    if (!isGlass) {
      if (isIOS) {
        final btn = CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size.square(size),
          onPressed: onTap,
          child: Icon(icon, size: iconSize + 2, color: iconColor ?? accent),
        );
        return tooltip != null ? Semantics(label: tooltip, button: true, child: btn) : btn;
      }
      return IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        icon: Icon(icon, color: iconColor),
      );
    }

    final resolvedColor =
        iconColor ??
        (tintColor != null
            ? Colors.white
            : (isDark ? Colors.white : const Color(0xFF111827)));

    Widget button = Center(
      widthFactor: 1,
      heightFactor: 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.42 : 1.0,
          child: LiquidGlassSurface(
            borderRadius: BorderRadius.circular(size / 2),
            blurSigma: 22,
            floating: floating,
            tintColor: tintColor,
            tintOpacity: tintColor != null
                ? (isDark ? 0.70 : 0.84)
                : (isDark ? 0.44 : 0.72),
            child: SizedBox(
              width: size,
              height: size,
              child: Center(
                child: Icon(icon, size: iconSize, color: resolvedColor),
              ),
            ),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Optical tinted Liquid Glass container for smart view glyphs, list icons,
/// metric badges, and empty-state emblems. Falls back to solid/soft native
/// containers when Liquid Glass is disabled.
class LiquidGlassIconBadge extends StatelessWidget {
  const LiquidGlassIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.isIOS = true,
    this.size = 32,
    this.iconSize = 17,
    this.borderRadius,
    this.filled = true,
  });

  final IconData icon;
  final Color color;
  final bool isIOS;
  final double size;
  final double iconSize;
  final BorderRadius? borderRadius;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scope = LiquidGlassScope.maybeOf(context);
    final isGlass = scope?.enabled ?? false;
    final isDark =
        scope?.isDark ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final resolvedRadius = borderRadius ?? BorderRadius.circular(size / 2);

    if (!isGlass) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: filled ? color : color.withValues(alpha: 0.14),
          borderRadius: borderRadius == null && isIOS ? null : resolvedRadius,
          shape: borderRadius == null && isIOS
              ? BoxShape.circle
              : BoxShape.rectangle,
        ),
        child: Icon(
          icon,
          size: iconSize,
          color: filled ? Colors.white : color,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: resolvedRadius,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.34 : 0.24),
            blurRadius: filled ? 12 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LiquidGlassSurface(
        borderRadius: resolvedRadius,
        blurSigma: 18,
        tintColor: color,
        tintOpacity: filled
            ? (isDark ? 0.72 : 0.82)
            : (isDark ? 0.24 : 0.16),
        child: Center(
          child: Icon(
            icon,
            size: iconSize,
            color: filled ? Colors.white : color,
          ),
        ),
      ),
    );
  }
}

/// Destination entry for [LiquidGlassTabDock].
class LiquidGlassTabItem {
  const LiquidGlassTabItem({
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

/// Apple iOS 26 floating Liquid Glass capsule dock with animated sliding active
/// lens and detached circular `+` quick-add orb.
class LiquidGlassTabDock extends StatelessWidget {
  const LiquidGlassTabDock({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.onCreateTap,
    required this.accentColor,
    required this.inactiveColor,
    required this.badgeColor,
    this.isIOS = true,
  });

  final List<LiquidGlassTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback? onCreateTap;
  final Color accentColor;
  final Color inactiveColor;
  final Color badgeColor;
  final bool isIOS;

  @override
  Widget build(BuildContext context) {
    final isDark =
        LiquidGlassScope.maybeOf(context)?.isDark ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding + 10),
      child: Row(
        children: [
          Expanded(
            child: LiquidGlassSurface(
              borderRadius: BorderRadius.circular(32),
              blurSigma: 28,
              floating: true,
              tintOpacity: isDark ? 0.50 : 0.68,
              padding: const EdgeInsets.all(5),
              child: SizedBox(
                height: 54,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final tabWidth = constraints.maxWidth / items.length;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          left: selectedIndex * tabWidth,
                          top: 0,
                          bottom: 0,
                          width: tabWidth,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(27),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  accentColor.withValues(
                                    alpha: isDark ? 0.28 : 0.18,
                                  ),
                                  accentColor.withValues(
                                    alpha: isDark ? 0.16 : 0.10,
                                  ),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: isDark ? 0.22 : 0.72,
                                ),
                                width: 0.9,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < items.length; i++)
                              Expanded(
                                child: _DockButton(
                                  item: items[i],
                                  selected: i == selectedIndex,
                                  accentColor: accentColor,
                                  inactiveColor: inactiveColor,
                                  badgeColor: badgeColor,
                                  onTap: () => onSelect(i),
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          if (onCreateTap != null) ...[
            const SizedBox(width: 10),
            LiquidGlassIconButton(
              icon: isIOS ? CupertinoIcons.add : Icons.add_rounded,
              onTap: onCreateTap,
              isIOS: isIOS,
              size: 60,
              iconSize: 28,
              iconColor: Colors.white,
              tintColor: accentColor,
              floating: true,
              tooltip: 'New Task',
            ),
          ],
        ],
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.item,
    required this.selected,
    required this.accentColor,
    required this.inactiveColor,
    required this.badgeColor,
    required this.onTap,
  });

  final LiquidGlassTabItem item;
  final bool selected;
  final Color accentColor;
  final Color inactiveColor;
  final Color badgeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? accentColor : inactiveColor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                selected ? item.activeIcon : item.icon,
                size: 22,
                color: fg,
              ),
              if (item.badgeCount > 0)
                Positioned(
                  right: -10,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4.5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 15,
                    ),
                    child: Text(
                      item.badgeCount > 99 ? '99+' : '${item.badgeCount}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: fg,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}
