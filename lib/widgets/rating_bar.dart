import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';

class RatingBarWidget extends StatefulWidget {
  final String itemType; // "movie" | "show"
  final int itemId;
  final int? currentRating;
  final ValueChanged<int?> onUpdated;

  const RatingBarWidget({
    super.key,
    required this.itemType,
    required this.itemId,
    required this.currentRating,
    required this.onUpdated,
  });

  @override
  State<RatingBarWidget> createState() => _RatingBarWidgetState();
}

class _RatingBarWidgetState extends State<RatingBarWidget> {
  bool _saving = false;

  Future<void> _setRating(int score) async {
    HapticFeedback.selectionClick();
    final app = AppStateScope.of(context);
    setState(() => _saving = true);
    try {
      await app.api.upsertRating(
        itemType: widget.itemType,
        itemId: widget.itemId,
        rating: score,
      );
      widget.onUpdated(score);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _clearRating() async {
    final app = AppStateScope.of(context);
    setState(() => _saving = true);
    try {
      await app.api.deleteRating(itemType: widget.itemType, itemId: widget.itemId);
      widget.onUpdated(null);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Your Rating:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 8),
            if (widget.currentRating != null) ...[
              Text(
                '${widget.currentRating}/10',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.amberLight,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _saving ? null : _clearRating,
                child: const Text(
                  'Clear',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.roseLight,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: List.generate(10, (idx) {
            final score = idx + 1;
            final active = widget.currentRating == score;
            final filled = widget.currentRating != null && score <= widget.currentRating!;
            return InkWell(
              onTap: _saving ? null : () => _setRating(score),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.amber
                      : filled
                          ? AppColors.amber.withValues(alpha: 0.18)
                          : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: filled ? AppColors.amber.withValues(alpha: 0.6) : AppColors.borderStrong,
                  ),
                ),
                child: Text(
                  '$score',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? Colors.black
                        : filled
                            ? AppColors.amberLight
                            : AppColors.textSecondary,
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
