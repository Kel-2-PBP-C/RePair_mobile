import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

import '../models/profile_post_models.dart';
import '../theme/profile_post_theme.dart';

/// Displays negotiation details or barter reviews for a post creator inside
/// the unified barter detail screen.
class PostOwnerStatusSection extends StatelessWidget {
  const PostOwnerStatusSection({
    super.key,
    required this.post,
    required this.isBusy,
    required this.onOpenReview,
  });

  final ProfilePost post;
  final bool isBusy;
  final VoidCallback onOpenReview;

  @override
  Widget build(BuildContext context) {
    final surface = ProfilePostColors.surfaceOf(context);
    final border = ProfilePostColors.borderOf(context);
    final textPrimary = ProfilePostColors.textPrimaryOf(context);
    final textBody = ProfilePostColors.textBodyOf(context);
    final muted = ProfilePostColors.mutedTextOf(context);
    final brandGreen = ProfilePostColors.brandGreenOf(context);
    final negotiatingBg = ProfilePostColors.negotiatingBgOf(context);
    final negotiatingText = ProfilePostColors.negotiatingTextOf(context);

    if (post.status == PostStatus.negotiating && post.selectedOffer != null) {
      final offer = post.selectedOffer!;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: negotiatingBg.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: negotiatingText.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Penawar Terpilih',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: negotiatingText,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 16,
                  color: textPrimary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    offer.offererName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Menawarkan: ${offer.offeredItemTitle}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textBody,
              ),
            ),
            if (offer.offeredItemDescription.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                offer.offeredItemDescription,
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 14,
                    color: brandGreen,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      offer.offererContact,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: textBody,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (post.status == PostStatus.bartered) {
      final partnerName = post.selectedOffer?.offererName ?? 'Penawar';
      final toOfferer = post.reviews.toOfferer;
      final toOwner = post.reviews.toOwner;

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ulasan Anda untuk $partnerName',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            if (toOfferer != null)
              _ReviewDisplay(entry: toOfferer)
            else ...[
              Text(
                'Anda belum memberi ulasan kepada $partnerName.',
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const ValueKey('detail_open_review_btn'),
                style: ProfilePostStyles.primaryButton(context: context),
                onPressed: isBusy ? null : onOpenReview,
                icon: const Icon(Icons.star_outline_rounded, size: 17),
                label: const Text('Beri Ulasan'),
              ),
            ],
            Divider(height: 24, color: border),
            Text(
              'Ulasan penawar untuk Anda',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            if (toOwner != null)
              _ReviewDisplay(entry: toOwner)
            else
              Text(
                'Penawar belum mengirim ulasan.',
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// Bottom action bar for item creators: Lock / Edit / Delete while available,
/// and negotiation management while negotiating.
class PostOwnerActionBar extends StatelessWidget {
  const PostOwnerActionBar({
    super.key,
    required this.post,
    required this.isBusy,
    required this.onLockBarter,
    required this.onEdit,
    required this.onDelete,
    required this.onCompleteBarter,
    required this.onChangeOffer,
    required this.onCancelNegotiation,
  });

  final ProfilePost post;
  final bool isBusy;
  final VoidCallback onLockBarter;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCompleteBarter;
  final VoidCallback onChangeOffer;
  final VoidCallback onCancelNegotiation;

  @override
  Widget build(BuildContext context) {
    if (post.status == PostStatus.bartered) {
      return const SizedBox.shrink();
    }

    final brandGreen = ProfilePostColors.brandGreenOf(context);
    final isDark = RepairPalette.isDark(context);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? RepairPalette.darkSurface : ProfilePostColors.white,
        border: Border(top: BorderSide(color: RepairPalette.border(context))),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: post.status == PostStatus.available
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('detail_lock_barter_btn'),
                    style: ProfilePostStyles.primaryButton(context: context),
                    onPressed: isBusy ? null : onLockBarter,
                    icon: const Icon(Icons.lock_outline_rounded, size: 18),
                    label: Text('Lock Barter (${post.offersCount} tawaran)'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('detail_edit_btn'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: brandGreen,
                            side: BorderSide(color: brandGreen),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: isBusy ? null : onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text(
                            'Edit',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('detail_delete_btn'),
                          style: ProfilePostStyles.dangerButton(
                            context: context,
                          ),
                          onPressed: isBusy ? null : onDelete,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          label: const Text(
                            'Hapus',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('detail_complete_btn'),
                    style: ProfilePostStyles.primaryButton(context: context),
                    onPressed: isBusy ? null : onCompleteBarter,
                    icon: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                    ),
                    label: const Text('Selesaikan Barter'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('detail_change_offer_btn'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: brandGreen,
                            side: BorderSide(color: brandGreen),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: isBusy ? null : onChangeOffer,
                          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                          label: const Text(
                            'Ubah Penawar',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('detail_cancel_negotiation_btn'),
                          style:
                              ProfilePostStyles.dangerButton(context: context)
                                  .copyWith(
                                    padding: const WidgetStatePropertyAll(
                                      EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 11,
                                      ),
                                    ),
                                  ),
                          onPressed: isBusy ? null : onCancelNegotiation,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text(
                            'Batalkan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _ReviewDisplay extends StatelessWidget {
  const _ReviewDisplay({required this.entry});

  final BarterReviewEntry entry;

  @override
  Widget build(BuildContext context) {
    final muted = ProfilePostColors.mutedTextOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (int i = 0; i < 5; i++)
              Icon(
                i < entry.rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 18,
                color: i < entry.rating ? ProfilePostColors.starAmber : muted,
              ),
            const SizedBox(width: 6),
            Text(
              '${entry.rating}/5',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: muted,
              ),
            ),
          ],
        ),
        if (entry.comment.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            entry.comment,
            style: TextStyle(
              fontSize: 13,
              color: ProfilePostColors.textBodyOf(context),
            ),
          ),
        ],
      ],
    );
  }
}
