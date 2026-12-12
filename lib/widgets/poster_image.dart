import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';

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
    this.radius = 10,
    this.size = 'w185',
    this.fallbackIcon = Icons.movie_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final url = AppConfig.tmdbImageUrl(path, size: size);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        color: AppColors.surfaceHighlight,
        child: url == null
            ? Icon(fallbackIcon, color: AppColors.textMuted, size: width * 0.36)
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (_, _) => Container(color: AppColors.surfaceHighlight),
                errorWidget: (_, _, _) =>
                    Icon(fallbackIcon, color: AppColors.textMuted, size: width * 0.36),
              ),
      ),
    );
  }
}
