import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

class FollowButtonWidget extends StatelessWidget {
  final bool isFollowing;
  final bool followRequested;
  final bool followsYou;
  final bool busy;
  final bool compact;
  final VoidCallback onPressed;

  const FollowButtonWidget({
    super.key,
    required this.isFollowing,
    this.followRequested = false,
    this.followsYou = false,
    this.busy = false,
    this.compact = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color bg;
    final Color fg;
    final BorderSide? side;

    if (busy) {
      label = '...';
      bg = AppColors.surfaceHighlight;
      fg = AppColors.textSecondary;
      side = null;
    } else if (isFollowing) {
      label = 'Following';
      bg = AppColors.surfaceMuted;
      fg = AppColors.textPrimary;
      side = const BorderSide(color: AppColors.borderStrong);
    } else if (followRequested) {
      label = 'Requested';
      bg = AppColors.amber.withValues(alpha: 0.16);
      fg = AppColors.amberLight;
      side = BorderSide(color: AppColors.amber.withValues(alpha: 0.5));
    } else if (followsYou) {
      label = 'Follow Back';
      bg = AppColors.indigo;
      fg = Colors.white;
      side = null;
    } else {
      label = 'Follow';
      bg = AppColors.indigo;
      fg = Colors.white;
      side = null;
    }

    return OutlinedButton(
      onPressed: busy ? null : onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        side: side ?? BorderSide.none,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 6 : 8,
        ),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label, style: TextStyle(fontSize: compact ? 11 : 12, fontWeight: FontWeight.w600)),
    );
  }
}

class UserFollowCard extends StatelessWidget {
  final CommunityUserSummary profile;
  final bool isSelf;
  final bool canFollow;
  final bool busy;
  final VoidCallback onOpenProfile;
  final VoidCallback onToggleFollow;
  final VoidCallback? onAcceptRequest;
  final VoidCallback? onDeclineRequest;
  final VoidCallback? onRemoveFollower;

  const UserFollowCard({
    super.key,
    required this.profile,
    required this.isSelf,
    required this.canFollow,
    required this.busy,
    required this.onOpenProfile,
    required this.onToggleFollow,
    this.onAcceptRequest,
    this.onDeclineRequest,
    this.onRemoveFollower,
  });

  @override
  Widget build(BuildContext context) {
    final name = profile.displayName.isNotEmpty ? profile.displayName : profile.username;
    final initials = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    return InkWell(
      onTap: onOpenProfile,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.indigo.withValues(alpha: 0.25),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.indigoLight,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (profile.isPrivate) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.lock, size: 12, color: AppColors.amberLight),
                          ],
                        ],
                      ),
                      Text(
                        '@${profile.username}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (!isSelf && canFollow)
                  FollowButtonWidget(
                    isFollowing: profile.isFollowing,
                    followRequested: profile.followRequested,
                    followsYou: profile.followsYou,
                    busy: busy,
                    compact: true,
                    onPressed: onToggleFollow,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              profile.canViewLibrary
                  ? '${profile.showsWatching + profile.showsCompleted} shows · ${profile.moviesWatched} movies · ${profile.watchlistCount} watchlist · ${profile.followersCount} followers'
                  : 'Private library · ${profile.followersCount} followers · ${profile.followingCount} following',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            if (profile.incomingRequestPending &&
                (onAcceptRequest != null || onDeclineRequest != null)) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  if (onAcceptRequest != null)
                    FilledButton(
                      onPressed: busy ? null : onAcceptRequest,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Accept', style: TextStyle(fontSize: 11)),
                    ),
                  const SizedBox(width: 8),
                  if (onDeclineRequest != null)
                    OutlinedButton(
                      onPressed: busy ? null : onDeclineRequest,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Decline', style: TextStyle(fontSize: 11)),
                    ),
                ],
              ),
            ],
            if (onRemoveFollower != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: busy ? null : onRemoveFollower,
                icon: const Icon(Icons.person_remove_outlined, size: 14, color: AppColors.roseLight),
                label: const Text(
                  'Remove follower',
                  style: TextStyle(fontSize: 11, color: AppColors.roseLight),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
