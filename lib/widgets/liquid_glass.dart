import 'dart:ui';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart';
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
    this.borderRadius = 20,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.accentBorder,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.11),
            const Color(0xFF0E162B).withValues(alpha: 0.84),
            const Color(0xFF070C18).withValues(alpha: 0.92),
          ],
          stops: const [0.0, 0.32, 1.0],
        ),
        border: Border.all(
          color: accentBorder ?? Colors.white.withValues(alpha: 0.14),
          width: 0.85,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

/// iOS Settings-style inset-grouped glass container separating rows with crisp
/// hairline dividers inside a single unified translucent platter.
class GlassSection extends StatelessWidget {
  final List<Widget> children;
  final double borderRadius;
  final double dividerIndent;

  const GlassSection({
    super.key,
    required this.children,
    this.borderRadius = 20,
    this.dividerIndent = 56,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return GlassCard(
      borderRadius: borderRadius,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                Divider(
                  height: 0.6,
                  thickness: 0.6,
                  indent: dividerIndent,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Circular iOS 26/27 frosted glass toolbar button for app bars and overlays.
class GlassCircleButton extends StatelessWidget {
  final Widget icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final double size;

  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onPressed();
        },
        customBorder: const CircleBorder(),
        child: Ink(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.05),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 0.8,
            ),
          ),
          child: Center(child: icon),
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Frosted Liquid Glass AppBar with iOS-style translucent blur, circular back
/// pill, and crisp hairline border.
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
    final canPop = Navigator.of(context).canPop();
    final effectiveLeading = leading ??
        (canPop
            ? Center(
                child: GlassCircleButton(
                  tooltip: 'Back',
                  icon: const Icon(
                    CupertinoIcons.chevron_left,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              )
            : null);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF0D1426).withValues(alpha: 0.84),
                const Color(0xFF090E1B).withValues(alpha: 0.72),
              ],
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.09),
                width: 0.7,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: effectiveLeading,
            title: title,
            titleTextStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.35,
              color: AppColors.textPrimary,
            ),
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
        // liquid_glass_widgets 1.28.0's lens_content_warp.frag omits the Flutter < 3.46
        // OpenGL ES texture Y-flip, inverting the active tab inside the lens on Android.
        indicatorLens: defaultTargetPlatform == TargetPlatform.iOS
            ? IndicatorLensOptics.native
            : IndicatorLensOptics.disabled,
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

/// iOS-style Liquid Glass route transition with rounded superellipse page clipping
/// and an expanded swipe-back edge zone (`edgeWidth`, default `64px`) so edge-swipe
/// back navigation works reliably past Android's system gesture strip as well as on iOS.
class LiquidSwipeBackPageTransitionsBuilder extends PageTransitionsBuilder {
  final double edgeWidth;
  final double? transitionCornerRadius;

  const LiquidSwipeBackPageTransitionsBuilder({
    this.edgeWidth = 64.0,
    this.transitionCornerRadius,
  });

  GlassPageTransitionsBuilder get _glassTransition =>
      GlassPageTransitionsBuilder(
        transitionCornerRadius: transitionCornerRadius,
      );

  @override
  Duration get transitionDuration => _glassTransition.transitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _glassTransition.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final transitioned = _glassTransition.buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
    if (route.fullscreenDialog || edgeWidth <= 20.0) {
      return transitioned;
    }

    return _WideEdgeSwipeBackDetector<T>(
      route: route,
      animation: animation,
      edgeWidth: edgeWidth,
      child: transitioned,
    );
  }
}

class _WideEdgeSwipeBackDetector<T> extends StatefulWidget {
  final PageRoute<T> route;
  final Animation<double> animation;
  final double edgeWidth;
  final Widget child;

  const _WideEdgeSwipeBackDetector({
    required this.route,
    required this.animation,
    required this.edgeWidth,
    required this.child,
  });

  @override
  State<_WideEdgeSwipeBackDetector<T>> createState() =>
      _WideEdgeSwipeBackDetectorState<T>();
}

class _WideEdgeSwipeBackDetectorState<T>
    extends State<_WideEdgeSwipeBackDetector<T>> {
  static const double _kCupertinoEdgeWidth = 20.0;
  static const double _kMinFlingVelocity = 350.0;

  late final HorizontalDragGestureRecognizer _recognizer;
  bool _dragging = false;
  double _progress = 1.0;

  @override
  void initState() {
    super.initState();
    _recognizer = HorizontalDragGestureRecognizer(debugOwner: this)
      ..onStart = _handleDragStart
      ..onUpdate = _handleDragUpdate
      ..onEnd = _handleDragEnd
      ..onCancel = _handleDragCancel;
  }

  @override
  void dispose() {
    _recognizer.dispose();
    if (_dragging) {
      _dragging = false;
      final nav = widget.route.navigator;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (nav != null && nav.mounted && nav.userGestureInProgress) {
          nav.didStopUserGesture();
        }
      });
    }
    super.dispose();
  }

  double _toLogical(double value) {
    return Directionality.of(context) == TextDirection.rtl ? -value : value;
  }

  void _handlePointerDown(PointerDownEvent event) {
    final nav = widget.route.navigator;
    if (widget.route.popGestureEnabled &&
        !(nav?.userGestureInProgress ?? false)) {
      _recognizer.addPointer(event);
    }
  }

  void _handleDragStart(DragStartDetails details) {
    if (!mounted || !widget.route.isCurrent) return;
    _dragging = true;
    _progress = 1.0;
    widget.route.handleStartBackGesture(progress: 1.0);
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!mounted || !_dragging) return;
    final width = context.size?.width ?? 0.0;
    if (width <= 0) return;
    final delta = _toLogical((details.primaryDelta ?? 0.0) / width);
    _progress = (_progress - delta).clamp(0.0, 1.0);
    widget.route.handleUpdateBackGestureProgress(progress: _progress);
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!mounted || !_dragging) return;
    _dragging = false;
    final velocity = _toLogical(details.velocity.pixelsPerSecond.dx);
    final shouldPop = velocity >= _kMinFlingVelocity ||
        (velocity > -_kMinFlingVelocity && _progress < 0.5);
    _finishDrag(shouldPop);
  }

  void _handleDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    _finishDrag(false);
  }

  void _finishDrag(bool shouldPop) {
    final nav = widget.route.navigator;
    if (!shouldPop) {
      widget.route.handleCancelBackGesture();
      return;
    }

    if (widget.route.isCurrent) {
      nav?.pop();
    }
    final anim = widget.animation;
    if (anim.isAnimating) {
      late final AnimationStatusListener statusListener;
      statusListener = (AnimationStatus status) {
        if (status == AnimationStatus.dismissed ||
            status == AnimationStatus.completed) {
          anim.removeStatusListener(statusListener);
          if (nav != null && nav.mounted && nav.userGestureInProgress) {
            nav.didStopUserGesture();
          }
        }
      };
      anim.addStatusListener(statusListener);
    } else if (nav != null && nav.mounted && nav.userGestureInProgress) {
      nav.didStopUserGesture();
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final sidePadding = Directionality.of(context) == TextDirection.rtl
        ? padding.right
        : padding.left;
    final innerStart = sidePadding > _kCupertinoEdgeWidth
        ? sidePadding
        : _kCupertinoEdgeWidth;
    final extraWidth = (widget.edgeWidth - innerStart).clamp(0.0, double.infinity);

    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (extraWidth > 0)
          PositionedDirectional(
            start: innerStart,
            width: extraWidth,
            top: 0,
            bottom: 0,
            child: Listener(
              onPointerDown: _handlePointerDown,
              behavior: HitTestBehavior.translucent,
            ),
          ),
      ],
    );
  }
}
