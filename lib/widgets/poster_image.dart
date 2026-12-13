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
    final url = AppConfig.tmdbImageUrl(path, size: size);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.surfaceHighlight,
                    AppColors.surface,
                  ],
                ),
              ),
              child: url == null
                  ? Icon(fallbackIcon, color: AppColors.textMuted, size: width * 0.36)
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
                        color: AppColors.textMuted,
                        size: width * 0.36,
                      ),
                    ),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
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
