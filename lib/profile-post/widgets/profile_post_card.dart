import 'package:material_ui/material_ui.dart';

import '../models/profile_post_models.dart';
import '../theme/profile_post_theme.dart';

/// Two-column item card matching Photos 1 & 2 (without `Add To Cart` on own posts).
class ProfilePostCard extends StatelessWidget {
  const ProfilePostCard({
    super.key,
    required this.post,
    required this.onTap,
  });

  final ProfilePost post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ProfilePostColors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: InkWell(
        key: ValueKey('post_card_${post.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: ProfilePostColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ProfilePostColors.borderLight),
            boxShadow: [
              BoxShadow(
                color: ProfilePostColors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PostThumbnail(post: post),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ProfilePostColors.black,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _MetaRow(
                      icon: Icons.category_outlined,
                      label: post.categoryLabel.isNotEmpty
                          ? post.categoryLabel
                          : 'Umum',
                      trailingIcon: Icons.verified_outlined,
                      trailingLabel: post.conditionLabel,
                    ),
                    const SizedBox(height: 4),
                    _SingleMetaRow(
                      icon: Icons.swap_horiz_rounded,
                      label: post.itemReplacement.isNotEmpty
                          ? post.itemReplacement
                          : 'Terbuka untuk barter',
                      highlight: true,
                    ),
                    const SizedBox(height: 4),
                    _SingleMetaRow(
                      icon: Icons.location_on_outlined,
                      label: post.itemLocation.isNotEmpty
                          ? post.itemLocation
                          : '-',
                    ),
                    const SizedBox(height: 7),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: post.offersCount > 0
                                  ? ProfilePostColors.brandGreenSoft
                                  : ProfilePostColors.inputFill,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_offer_outlined,
                                  size: 11,
                                  color: post.offersCount > 0
                                      ? ProfilePostColors.brandGreen
                                      : ProfilePostColors.mutedGrey,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    '${post.offersCount} tawaran',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: post.offersCount > 0
                                          ? ProfilePostColors.brandGreen
                                          : ProfilePostColors.mutedGrey,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: ProfilePostColors.mutedGrey,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PostThumbnail extends StatelessWidget {
  const _PostThumbnail({required this.post});

  final ProfilePost post;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: const Color(0xFFF3F4F6),
            child: Image.network(
              post.thumbnail,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const Center(
                  child: Icon(
                    Icons.inventory_2_outlined,
                    size: 34,
                    color: ProfilePostColors.mutedGrey,
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 7,
            left: 7,
            child: PostStatusBadge(status: post.status, compact: true),
          ),
        ],
      ),
    );
  }
}

/// Reusable status pill (`Tersedia`, `Dalam Negosiasi`, `Sudah Dibarter`).
class PostStatusBadge extends StatelessWidget {
  const PostStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final PostStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (bgColor, fgColor, dotColor) = switch (status) {
      PostStatus.available => (
          ProfilePostColors.brandGreenSoft,
          ProfilePostColors.brandGreen,
          ProfilePostColors.brandGreenLight,
        ),
      PostStatus.negotiating => (
          ProfilePostColors.negotiatingAmberBg,
          ProfilePostColors.negotiatingAmber,
          const Color(0xFFF59E0B),
        ),
      PostStatus.bartered => (
          ProfilePostColors.barteredBg,
          ProfilePostColors.barteredText,
          ProfilePostColors.mutedGrey,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fgColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == PostStatus.bartered)
            Icon(Icons.check_rounded, size: compact ? 10 : 12, color: fgColor)
          else
            Container(
              width: compact ? 6 : 7,
              height: compact ? 6 : 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          const SizedBox(width: 4),
          Text(
            status == PostStatus.negotiating && compact
                ? 'Negosiasi'
                : status.label,
            style: TextStyle(
              color: fgColor,
              fontSize: compact ? 10 : 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
    required this.trailingIcon,
    required this.trailingLabel,
  });

  final IconData icon;
  final String label;
  final IconData trailingIcon;
  final String trailingLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 12, color: ProfilePostColors.mutedGrey),
        const SizedBox(width: 3),
        Flexible(
          flex: 2,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: ProfilePostColors.textBody,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Icon(trailingIcon, size: 12, color: ProfilePostColors.mutedGrey),
        const SizedBox(width: 3),
        Flexible(
          flex: 3,
          child: Text(
            trailingLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: ProfilePostColors.textBody,
            ),
          ),
        ),
      ],
    );
  }
}

class _SingleMetaRow extends StatelessWidget {
  const _SingleMetaRow({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 12,
          color: highlight
              ? ProfilePostColors.brandGreen
              : ProfilePostColors.mutedGrey,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.w400,
              color: highlight
                  ? ProfilePostColors.brandGreen
                  : ProfilePostColors.mutedGrey,
            ),
          ),
        ),
      ],
    );
  }
}
