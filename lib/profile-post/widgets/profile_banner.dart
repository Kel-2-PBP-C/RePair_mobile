import 'package:material_ui/material_ui.dart';

import '../models/profile_post_models.dart';
import '../theme/profile_post_theme.dart';

/// Green gradient header card showing user summary, post count, rating, and period toggle.
class ProfileBanner extends StatelessWidget {
  const ProfileBanner({
    super.key,
    required this.user,
    required this.stats,
    required this.selectedPeriod,
    required this.onSelectPeriod,
  });

  final ProfileUserSummary user;
  final ProfileStats stats;
  final StatsPeriod selectedPeriod;
  final ValueChanged<StatsPeriod> onSelectPeriod;

  @override
  Widget build(BuildContext context) {
    final postsCount = stats.posts.value.round();
    final ratingValue = stats.rating.value;
    final filledStars = ratingValue.round().clamp(0, 5);

    final isDark = ProfilePostColors.isDark(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18, 16 + topInset, 18, 18),
      decoration: BoxDecoration(
        gradient: ProfilePostColors.bannerGradientOf(context),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: isDark
                    ? ProfilePostColors.surfaceOf(context)
                    : ProfilePostColors.white,
                child: Text(
                  user.initials,
                  style: TextStyle(
                    color: ProfilePostColors.brandGreenOf(context),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ProfilePostColors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '$postsCount posts',
                          style: const TextStyle(
                            color: ProfilePostColors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (stats.showDelta && stats.posts.diff != 0)
                          _DeltaPill(metric: stats.posts, isFloat: false),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < 5; i++)
                              Icon(
                                i < filledStars
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 16,
                                color: i < filledStars
                                    ? ProfilePostColors.starAmber
                                    : ProfilePostColors.white.withValues(
                                        alpha: 0.45,
                                      ),
                              ),
                          ],
                        ),
                        Text(
                          '(${ratingValue.toStringAsFixed(1)})',
                          style: const TextStyle(
                            color: ProfilePostColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (stats.showDelta && stats.rating.diff != 0)
                          _DeltaPill(metric: stats.rating, isFloat: true),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: user.defaultLocationLabel.isNotEmpty
                    ? Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: ProfilePostColors.white.withValues(
                              alpha: 0.9,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              user.defaultLocationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ProfilePostColors.white.withValues(
                                  alpha: 0.9,
                                ),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: 8),
              _PeriodSelector(
                selectedPeriod: selectedPeriod,
                onSelectPeriod: onSelectPeriod,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.selectedPeriod,
    required this.onSelectPeriod,
  });

  final StatsPeriod selectedPeriod;
  final ValueChanged<StatsPeriod> onSelectPeriod;

  @override
  Widget build(BuildContext context) {
    final isDark = ProfilePostColors.isDark(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: ProfilePostColors.black.withValues(alpha: isDark ? 0.34 : 0.18),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: StatsPeriod.values.map((period) {
          final isSelected = period == selectedPeriod;
          return GestureDetector(
            key: ValueKey('stats_period_${period.code}'),
            onTap: () => onSelectPeriod(period),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark
                          ? ProfilePostColors.brandFillOf(context)
                          : ProfilePostColors.white)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                period.code,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? (isDark
                            ? ProfilePostColors.white
                            : ProfilePostColors.brandGreen)
                      : ProfilePostColors.white,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.metric, required this.isFloat});

  final StatMetric metric;
  final bool isFloat;

  @override
  Widget build(BuildContext context) {
    final isUp = metric.diff > 0;
    final prefix = isUp ? '+' : '';
    final diffText = isFloat
        ? '$prefix${metric.diff.toStringAsFixed(1)}'
        : '$prefix${metric.diff.round()}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: ProfilePostColors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$diffText (${metric.pct.toStringAsFixed(0)}%)',
        style: const TextStyle(
          color: ProfilePostColors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
