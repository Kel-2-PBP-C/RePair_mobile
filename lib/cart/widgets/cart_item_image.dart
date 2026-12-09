import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

import '../models/cart_item.dart';

/// Displays an item's network thumbnail or a category-aware placeholder.
class CartItemImage extends StatelessWidget {
  final CartItem item;
  final double size;

  const CartItemImage({super.key, required this.item, this.size = 92});

  IconData _iconForCategory(String category) {
    final normalized = category.trim().toLowerCase();
    return switch (normalized) {
      'fashion' || 'pakaian' => Icons.checkroom_outlined,
      'buku' => Icons.menu_book_outlined,
      'aksesoris' => Icons.backpack_outlined,
      'elektronik' => Icons.devices_other_outlined,
      'perabot' => Icons.chair_outlined,
      'hobi' => Icons.sports_esports_outlined,
      _ => Icons.inventory_2_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final placeholderBg = RepairPalette.brandGreenSoft(context);
    final placeholderFg = RepairPalette.brandGreen(context);
    final categoryIcon = _iconForCategory(item.category);

    Widget placeholder() {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: placeholderBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(categoryIcon, size: size * 0.42, color: placeholderFg),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: item.imageUrl.trim().isEmpty
          ? placeholder()
          : Image.network(
              item.imageUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => placeholder(),
            ),
    );
  }
}
