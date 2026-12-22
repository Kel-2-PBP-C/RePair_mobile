import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/profile-post/theme/profile_post_theme.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

import '../models/cart_item.dart';
import 'cart_item_image.dart';

/// Saved item card styled after RePair's Light + Emerald Pine palette.
///
/// Tapping anywhere on the card navigates to the item's detail page via [onDetail].
class CartItemCard extends StatelessWidget {
  final CartItem item;
  final bool isFavorite;
  final bool isBusy;
  final VoidCallback onFavorite;
  final VoidCallback onDelete;
  final VoidCallback onDetail;
  final VoidCallback? onReview;

  const CartItemCard({
    super.key,
    required this.item,
    required this.isFavorite,
    this.isBusy = false,
    required this.onFavorite,
    required this.onDelete,
    required this.onDetail,
    this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final surface = RepairPalette.surface(context);
    final border = RepairPalette.border(context);
    final textPrimary = RepairPalette.textPrimary(context);
    final textBody = RepairPalette.textBody(context);
    final textMuted = RepairPalette.textMuted(context);
    final dangerColor = RepairPalette.dangerText(context);

    final categoryLabel = item.category.trim();
    final locationLabel = item.location.trim().isNotEmpty
        ? item.location.trim()
        : '-';
    final conditionLabel = item.condition.trim().isNotEmpty
        ? item.condition.trim()
        : '-';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: InkWell(
          key: ValueKey('cart_card_${item.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: onDetail,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CartItemImage(item: item, size: 92),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _CartStatusPill(status: item.status),
                                if (item.showOfferedBadge)
                                  const _OfferedStatusPill(),
                                if (item.isNegotiatingStatus &&
                                    item.isSelectedOfferer)
                                  const _SelectedWinnerPill(),
                                if (categoryLabel.isNotEmpty)
                                  _CategoryPill(label: categoryLabel),
                              ],
                            ),
                          ),
                          _CompactIconButton(
                            tooltip: isFavorite
                                ? 'Hapus dari Favorit'
                                : 'Favorit',
                            icon: isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFavorite ? dangerColor : textMuted,
                            onPressed: isBusy ? null : onFavorite,
                          ),
                          const SizedBox(width: 2),
                          _CompactIconButton(
                            tooltip: 'Hapus Barang',
                            icon: Icons.delete_outline_rounded,
                            color: dangerColor,
                            onPressed: isBusy ? null : onDelete,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      if (item.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: textBody,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              children: [
                                _MetaItem(
                                  icon: Icons.location_on_outlined,
                                  label: locationLabel,
                                  color: textMuted,
                                  textColor: textBody,
                                ),
                                _MetaItem(
                                  icon: Icons.verified_outlined,
                                  label: conditionLabel,
                                  color: textMuted,
                                  textColor: textBody,
                                ),
                                if (item.itemReplacement.trim().isNotEmpty)
                                  _MetaItem(
                                    icon: Icons.swap_horiz_rounded,
                                    label: item.itemReplacement.trim(),
                                    color: textMuted,
                                    textColor: textBody,
                                  ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: textMuted,
                          ),
                        ],
                      ),
                      if (item.canOffererReview && onReview != null) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: ValueKey('cart_review_btn_${item.id}'),
                            style:
                                ProfilePostStyles.primaryButton(
                                  context: context,
                                ).copyWith(
                                  padding: const WidgetStatePropertyAll(
                                    EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  minimumSize: const WidgetStatePropertyAll(
                                    Size(0, 36),
                                  ),
                                ),
                            onPressed: isBusy ? null : onReview,
                            icon: const Icon(
                              Icons.star_outline_rounded,
                              size: 17,
                            ),
                            label: const Text('Beri Ulasan'),
                          ),
                        ),
                      ] else if (item.isBarteredStatus &&
                          item.isSelectedOfferer &&
                          item.hasReviewedOwner) ...[
                        const SizedBox(height: 8),
                        Container(
                          key: ValueKey('cart_reviewed_badge_${item.id}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: RepairPalette.brandGreenSoft(context),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 15,
                                color: ProfilePostColors.starAmber,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Sudah Diulas (${item.toOwnerRating}/5)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: RepairPalette.brandGreen(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartStatusPill extends StatelessWidget {
  const _CartStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final normalized = status.trim().toLowerCase();

    final (Color bg, Color fg, Color dot, String label) = switch (normalized) {
      'tersedia' || 'available' || '' => (
        RepairPalette.brandGreenSoft(context),
        RepairPalette.brandGreen(context),
        RepairPalette.lightBrandGreenMid,
        status.trim().isEmpty ? 'Tersedia' : status.trim(),
      ),
      'negosiasi' || 'dalam negosiasi' || 'negotiating' || 'pending' => (
        isDark ? RepairPalette.darkNegotiatingBg : const Color(0xFFFEF3C7),
        isDark ? RepairPalette.darkNegotiatingText : const Color(0xFFB45309),
        const Color(0xFFF59E0B),
        status.trim(),
      ),
      _ => (
        isDark ? RepairPalette.darkBarteredBg : const Color(0xFFF1F5F9),
        RepairPalette.textMuted(context),
        RepairPalette.textMuted(context),
        status.trim(),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferedStatusPill extends StatelessWidget {
  const _OfferedStatusPill();

  @override
  Widget build(BuildContext context) {
    final fg = RepairPalette.brandGreen(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: RepairPalette.brandGreenSoft(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 11, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              'Sudah Diajukan',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedWinnerPill extends StatelessWidget {
  const _SelectedWinnerPill();

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final bg = isDark
        ? RepairPalette.darkNegotiatingBg
        : const Color(0xFFFEF3C7);
    final fg = isDark
        ? RepairPalette.darkNegotiatingText
        : const Color(0xFFB45309);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Text(
        'Tawaran Dipilih',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: fg,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: RepairPalette.inputFill(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: RepairPalette.textBody(context),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.textColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: textColor),
          ),
        ),
      ],
    );
  }
}

class _CompactIconButton extends StatelessWidget {
  const _CompactIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      icon: Icon(icon, size: 20, color: color),
    );
  }
}
