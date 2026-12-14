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
        ColoredBox(color: context.palette.background),
        child,
      ],
    );
  }
}

/// Frosted sober translucent surface for floating bars, sheets, and modals.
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
    final c = context.palette;
    final tint = tintColor ?? c.surface;
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadows ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: c.isDark ? 0.42 : 0.10),
                blurRadius: 20,
                offset: const Offset(0, 8),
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
              color: tint.withValues(alpha: c.isDark ? 0.90 : 0.94),
              border: Border.all(
                color: c.border,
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

/// Sober matte card surface for scrollable lists and detail sections.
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
    final c = context.palette;
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: c.surface,
        border: Border.all(
          color: accentBorder ?? c.border,
          width: 1.0,
        ),
        boxShadow: c.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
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
                  color: context.palette.divider,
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
    final c = context.palette;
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
            color: c.surfaceMuted.withValues(alpha: 0.92),
            border: Border.all(
              color: c.border,
              width: 0.9,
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
    final c = context.palette;
    final canPop = Navigator.of(context).canPop();
    final effectiveLeading = leading ??
        (canPop
            ? Center(
                child: GlassCircleButton(
                  tooltip: 'Back',
                  icon: Icon(
                    CupertinoIcons.chevron_left,
                    size: 18,
                    color: c.textPrimary,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              )
            : null);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface.withValues(alpha: c.isDark ? 0.88 : 0.92),
            border: Border(
              bottom: BorderSide(
                color: c.border,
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
            titleTextStyle: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.35,
              color: c.textPrimary,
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
    final c = context.palette;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final extraBottom = (bottomInset - 6).clamp(0.0, double.infinity);
    final hasGlassTheme = GlassTheme.maybeOf(context) != null;
    final activeColor = c.isDark ? Colors.white : AppColors.indigo;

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
        selectedIconColor: activeColor,
        selectedLabelColor: activeColor,
        unselectedIconColor: c.textSecondary,
        unselectedLabelColor: c.textSecondary,
        interactionGlowColor: c.indigoAccent,
        glowBlurRadius: 16,
        glowSpreadRadius: 2,
        glowOpacity: c.isDark ? 0.30 : 0.16,
        tabs: [
          for (final item in items)
            GlassTab(
              icon: Icon(item.icon),
              activeIcon: Icon(item.selectedIcon),
              label: item.label,
              glowColor: c.indigoAccent,
            ),
        ],
      ),
    );

    if (hasGlassTheme) return bar;
    return GlassTheme(
      data: GlassThemeData.ios27(brightness: c.brightness),
      child: bar,
    );
  }
}

/// iOS-style Liquid Glass route transition with rounded superellipse page clipping
/// and an interactive Instagram-style swipe-back gesture across the screen
/// (`edgeWidth`, default `double.infinity`) so swiping right anywhere on a
/// pushed page slides it back cleanly on both Android and iOS.
class LiquidSwipeBackPageTransitionsBuilder extends PageTransitionsBuilder {
  final double edgeWidth;
  final double? transitionCornerRadius;

  const LiquidSwipeBackPageTransitionsBuilder({
    this.edgeWidth = double.infinity,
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
    Widget buildSlide(Widget pageChild) {
      return _glassTransition.buildTransitions<T>(
        route,
        context,
        animation,
        secondaryAnimation,
        pageChild,
      );
    }

    if (route.fullscreenDialog || edgeWidth <= 0.0) {
      return buildSlide(child);
    }

    final nav = route.navigator;
    final slide = nav != null
        ? ValueListenableBuilder<bool>(
            valueListenable: nav.userGestureInProgressNotifier,
            child: child,
            builder: (context, _, preservedChild) => buildSlide(preservedChild!),
          )
        : buildSlide(child);

    return _FullscreenSwipeBackDetector<T>(
      route: route,
      animation: animation,
      edgeWidth: edgeWidth,
      child: slide,
    );
  }
}

class _DirectionalSwipeBackRecognizer extends HorizontalDragGestureRecognizer {
  final TextDirection Function() getDirection;

  _DirectionalSwipeBackRecognizer({
    required this.getDirection,
    super.debugOwner,
  });

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    final slop = computeHitSlop(pointerDeviceKind, gestureSettings);
    final forwardDist = getDirection() == TextDirection.rtl
        ? -globalDistanceMoved
        : globalDistanceMoved;
    if (forwardDist < -slop) {
      // Moved in the wrong horizontal direction; release the pointer immediately.
      resolve(GestureDisposition.rejected);
      return false;
    }
    return forwardDist > slop;
  }
}

class _FullscreenSwipeBackDetector<T> extends StatefulWidget {
  final PageRoute<T> route;
  final Animation<double> animation;
  final double edgeWidth;
  final Widget child;

  const _FullscreenSwipeBackDetector({
    required this.route,
    required this.animation,
    required this.edgeWidth,
    required this.child,
  });

  @override
  State<_FullscreenSwipeBackDetector<T>> createState() =>
      _FullscreenSwipeBackDetectorState<T>();
}

class _FullscreenSwipeBackDetectorState<T>
    extends State<_FullscreenSwipeBackDetector<T>> {
  static const double _kCupertinoEdgeWidth = 20.0;
  static const double _kMinFlingVelocity = 300.0;
  static const double _kPopProgressThreshold = 0.65;

  late final _DirectionalSwipeBackRecognizer _recognizer;
  bool _dragging = false;
  double _progress = 1.0;

  @override
  void initState() {
    super.initState();
    _recognizer = _DirectionalSwipeBackRecognizer(
      getDirection: () => mounted ? Directionality.of(context) : TextDirection.ltr,
      debugOwner: this,
    )
      ..onStart = _handleDragStart
      ..onUpdate = _handleDragUpdate
      ..onEnd = _handleDragEnd
      ..onCancel = _handleDragCancel;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _recognizer.gestureSettings = MediaQuery.maybeGestureSettingsOf(context);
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

  bool _isWithinStartZone(PointerDownEvent event) {
    final width = context.size?.width ?? 0.0;
    if (width <= 0) return false;
    final padding = MediaQuery.paddingOf(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final sidePadding = isRtl ? padding.right : padding.left;
    final cupertinoZone = sidePadding > _kCupertinoEdgeWidth
        ? sidePadding
        : _kCupertinoEdgeWidth;
    final offsetFromStart =
        isRtl ? (width - event.localPosition.dx) : event.localPosition.dx;
    // Let Cupertino's own inner edge detector handle [0..cupertinoZone] so both
    // recognizers never contend for the exact same narrow edge pointer.
    return offsetFromStart >= cupertinoZone &&
        offsetFromStart <= widget.edgeWidth;
  }

  void _handlePointerDown(PointerDownEvent event) {
    final nav = widget.route.navigator;
    if (!widget.route.popGestureEnabled ||
        (nav?.userGestureInProgress ?? false) ||
        !_isWithinStartZone(event)) {
      return;
    }
    _recognizer.addPointer(event);
  }

  void _handleDragStart(DragStartDetails details) {
    final nav = widget.route.navigator;
    if (!mounted ||
        !widget.route.isCurrent ||
        !widget.route.popGestureEnabled ||
        (nav?.userGestureInProgress ?? false)) {
      return;
    }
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
        (velocity > -_kMinFlingVelocity && _progress < _kPopProgressThreshold);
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
    return Listener(
      onPointerDown: _handlePointerDown,
      behavior: HitTestBehavior.translucent,
      child: widget.child,
    );
  }
}
