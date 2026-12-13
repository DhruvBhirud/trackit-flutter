import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'liquid_glass.dart';

/// Shared dark-glass shimmer sweep animation that automatically pauses when
/// system Reduce Motion (`disableAnimations`) is enabled.
class ShimmerEffect extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const ShimmerEffect({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1400),
  });

  @override
  State<ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<ShimmerEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = -1.2 + (_controller.value * 2.4);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 0.65, -0.35),
              end: Alignment(slide + 0.65, 0.35),
              colors: [
                Colors.white.withValues(alpha: 0.0),
                Colors.white.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.24),
                Colors.white.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

/// Rounded skeleton block used inside shimmer layouts and poster placeholders.
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  final bool animate;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 8,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.09),
            Colors.white.withValues(alpha: 0.04),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.07),
          width: 0.6,
        ),
      ),
    );
    return animate ? ShimmerEffect(child: box) : box;
  }
}

/// Card skeleton list matching tracked Show/Movie/Discover cards.
class ShimmerMediaCardList extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;

  const ShimmerMediaCardList({
    super.key,
    this.itemCount = 3,
    this.padding = EdgeInsets.zero,
    this.shrinkWrap = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: ShimmerEffect(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < itemCount; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i == itemCount - 1 ? 0 : 10),
                child: const GlassCard(
                  borderRadius: 20,
                  padding: EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(
                        width: 76,
                        height: 112,
                        radius: 13,
                        animate: false,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                ShimmerBox(width: 48, height: 16, radius: 6, animate: false),
                                SizedBox(width: 6),
                                ShimmerBox(width: 34, height: 14, radius: 6, animate: false),
                              ],
                            ),
                            SizedBox(height: 8),
                            ShimmerBox(width: 170, height: 15, radius: 7, animate: false),
                            SizedBox(height: 8),
                            ShimmerBox(height: 11, radius: 6, animate: false),
                            SizedBox(height: 5),
                            ShimmerBox(width: 190, height: 11, radius: 6, animate: false),
                            SizedBox(height: 12),
                            Row(
                              children: [
                                ShimmerBox(width: 78, height: 26, radius: 999, animate: false),
                                SizedBox(width: 8),
                                ShimmerBox(width: 72, height: 26, radius: 999, animate: false),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Compact row skeleton list for Feed, People, Notifications, Stats, and Settings.
class ShimmerListSkeleton extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool scrollable;

  const ShimmerListSkeleton({
    super.key,
    this.itemCount = 4,
    this.padding = const EdgeInsets.all(16),
    this.scrollable = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = ShimmerEffect(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < itemCount; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == itemCount - 1 ? 0 : 10),
              child: const GlassCard(
                borderRadius: 18,
                padding: EdgeInsets.all(14),
                child: Row(
                  children: [
                    ShimmerBox(width: 42, height: 42, radius: 21, animate: false),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerBox(width: 150, height: 14, radius: 7, animate: false),
                          SizedBox(height: 6),
                          ShimmerBox(width: 210, height: 11, radius: 6, animate: false),
                        ],
                      ),
                    ),
                    SizedBox(width: 10),
                    ShimmerBox(width: 60, height: 28, radius: 999, animate: false),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    if (scrollable) {
      return ListView(
        padding: padding,
        children: [content],
      );
    }
    return Padding(padding: padding, child: content);
  }
}

/// Hero skeleton for Show/Movie detail screens and user profiles.
class ShimmerDetailSkeleton extends StatelessWidget {
  const ShimmerDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        pad.top + kToolbarHeight + 12,
        16,
        pad.bottom + 24,
      ),
      children: [
        ShimmerEffect(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const GlassCard(
                borderRadius: 22,
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 100, height: 148, radius: 14, animate: false),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShimmerBox(width: 160, height: 20, radius: 8, animate: false),
                              SizedBox(height: 8),
                              ShimmerBox(width: 110, height: 13, radius: 6, animate: false),
                              SizedBox(height: 12),
                              ShimmerBox(height: 11, radius: 6, animate: false),
                              SizedBox(height: 6),
                              ShimmerBox(height: 11, radius: 6, animate: false),
                              SizedBox(height: 6),
                              ShimmerBox(width: 140, height: 11, radius: 6, animate: false),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        ShimmerBox(width: 110, height: 36, radius: 999, animate: false),
                        SizedBox(width: 10),
                        ShimmerBox(width: 96, height: 36, radius: 999, animate: false),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              for (int i = 0; i < 3; i++)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    borderRadius: 18,
                    padding: EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 140, height: 14, radius: 7, animate: false),
                        SizedBox(height: 8),
                        ShimmerBox(height: 12, radius: 6, animate: false),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Atmospheric boot shimmer while restoring persisted session state.
class ShimmerBootScreen extends StatelessWidget {
  const ShimmerBootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LiquidGlassBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: const GlassCard(
                borderRadius: 24,
                padding: EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ShimmerBox(width: 48, height: 48, radius: 14),
                    SizedBox(height: 14),
                    Text(
                      'TrackIT',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 14),
                    ShimmerBox(height: 12, radius: 6),
                    SizedBox(height: 8),
                    ShimmerBox(width: 180, height: 12, radius: 6),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
