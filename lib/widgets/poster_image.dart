import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';
import 'shimmer.dart';

class PosterImage extends StatelessWidget {
  final String? path;
  final double width;
  final double height;
  final double radius;
  final String size;
  final IconData fallbackIcon;

  const PosterImage({
    super.key,
    required this.path,
    this.width = 76,
    this.height = 112,
    this.radius = 13,
    this.size = 'w185',
    this.fallbackIcon = Icons.movie_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final url = AppConfig.tmdbImageUrl(path, size: size);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: c.isDark ? 0.34 : 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: c.surfaceMuted,
              child: url == null
                  ? Icon(fallbackIcon, color: c.textMuted, size: width * 0.36)
                  : CachedNetworkImage(
                      imageUrl: url,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => ShimmerBox(
                        width: width,
                        height: height,
                        radius: radius,
                      ),
                      errorWidget: (_, _, _) => Icon(
                        fallbackIcon,
                        color: c.textMuted,
                        size: width * 0.36,
                      ),
                    ),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: c.border,
                    width: 0.7,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
