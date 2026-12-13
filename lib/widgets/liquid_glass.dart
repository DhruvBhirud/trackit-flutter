import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/app_theme.dart';

/// Ambient atmospheric backdrop so translucent Liquid Glass surfaces visibly
/// refract subtle color gradients across dark screens.
class LiquidGlassBackground extends StatelessWidget {
  final Widget child;

  const LiquidGlassBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        Positioned(
          top: -120,
          left: -90,
          child: IgnorePointer(
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.indigo.withValues(alpha: 0.24),
                    AppColors.indigo.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 160,
          right: -110,
          child: IgnorePointer(
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.cyan.withValues(alpha: 0.14),
                    AppColors.cyan.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -110,
          left: 20,
          child: IgnorePointer(
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.indigoLight.withValues(alpha: 0.11),
                    AppColors.indigoLight.withValues(alpha: 0.0),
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
}

/// True backdrop-blurred Liquid Glass surface for floating bars, sheets, and modals.
class LiquidGlass extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? tintColor;
  final double borderOpacity;
  final List<BoxShadow>? shadows;

  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.blur = 20,
    this.padding,
    this.margin,
    this.tintColor,
    this.borderOpacity = 0.16,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    final tint = tintColor ?? const Color(0xFF11192C);
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadows ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.36),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.13),
                  tint.withValues(alpha: 0.68),
                  tint.withValues(alpha: 0.80),
                ],
                stops: const [0.0, 0.35, 1.0],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: borderOpacity),
                width: 0.9,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Lightweight specular glass card for high-FPS scrollable lists.
class GlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? accentBorder;

  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.accentBorder,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.08),
            AppColors.surface.withValues(alpha: 0.82),
            const Color(0xFF0A1020).withValues(alpha: 0.90),
          ],
          stops: const [0.0, 0.4, 1.0],
        ),
        border: Border.all(
          color: accentBorder ?? Colors.white.withValues(alpha: 0.12),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Frosted Liquid Glass AppBar with iOS-style translucent blur and crisp hairline border.
class LiquidGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final double titleSpacing;
  final PreferredSizeWidget? bottom;

  const LiquidGlassAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.centerTitle = false,
    this.titleSpacing = NavigationToolbar.kMiddleSpacing,
    this.bottom,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF0D1426).withValues(alpha: 0.82),
                const Color(0xFF0A0F1D).withValues(alpha: 0.68),
              ],
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.10),
                width: 0.8,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: leading,
            title: title,
            actions: actions,
            centerTitle: centerTitle,
            titleSpacing: titleSpacing,
            bottom: bottom,
          ),
        ),
      ),
    );
  }
}

class LiquidDockItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const LiquidDockItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// Floating iOS-style Liquid Glass bottom navigation bar with draggable
/// refractive lens bubble, jelly squash-and-stretch physics, and haptic feedback.
class LiquidGlassDock extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<LiquidDockItem> items;
  final ScrollController? scrollController;

  const LiquidGlassDock({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.items,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final extraBottom = (bottomInset - 6).clamp(0.0, double.infinity);
    final hasGlassTheme = GlassTheme.maybeOf(context) != null;

    final bar = Padding(
      padding: EdgeInsets.only(bottom: extraBottom),
      child: GlassTabBar.bottom(
        selectedIndex: selectedIndex,
        onTabSelected: (index) {
          HapticFeedback.selectionClick();
          onDestinationSelected(index);
        },
        scrollController: scrollController,
        horizontalPadding: 14,
        verticalPadding: 12,
        barHeight: 62,
        barBorderRadius: 32,
        iconSize: 22,
        labelFontSize: 10.5,
        iconLabelSpacing: 3,
        magnification: 1.18,
        indicatorPinchStrength: 0.45,
        indicatorJelly: IndicatorJellyPhysics.native,
        indicatorLens: IndicatorLensOptics.native,
        selectedIconColor: Colors.white,
        selectedLabelColor: Colors.white,
        unselectedIconColor: AppColors.textSecondary,
        unselectedLabelColor: AppColors.textSecondary,
        interactionGlowColor: AppColors.indigoLight,
        glowBlurRadius: 24,
        glowSpreadRadius: 4,
        glowOpacity: 0.45,
        tabs: [
          for (final item in items)
            GlassTab(
              icon: Icon(item.icon),
              activeIcon: Icon(item.selectedIcon),
              label: item.label,
              glowColor: AppColors.indigoLight,
            ),
        ],
      ),
    );

    if (hasGlassTheme) return bar;
    return GlassTheme(
      data: const GlassThemeData.ios27(brightness: Brightness.dark),
      child: bar,
    );
  }
}
