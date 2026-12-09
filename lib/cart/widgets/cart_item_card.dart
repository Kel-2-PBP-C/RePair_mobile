import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import 'cart_item_image.dart';

class CartItemCard extends StatelessWidget {
  final CartItem item;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onDelete;
  final VoidCallback onDetail;

  const CartItemCard({
    super.key,
    required this.item,
    required this.isFavorite,
    required this.onFavorite,
    required this.onDelete,
    required this.onDetail,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final availableColor = isDark
        ? const Color(0xFF6AD488)
        : Colors.green.shade700;
    final pendingColor = isDark
        ? const Color(0xFFFBBF24)
        : Colors.orange.shade800;
    final dangerColor = isDark ? const Color(0xFFF87171) : Colors.red;
    final mutedColor = isDark ? const Color(0xFF9EB0A4) : Colors.grey;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CartItemImage(item: item),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text('Lokasi: ${item.location}'),
                      Text('Kondisi: ${item.condition}'),
                      const SizedBox(height: 6),
                      Text(
                        item.status,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: item.status == 'Tersedia'
                              ? availableColor
                              : pendingColor,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Favorit',
                  onPressed: onFavorite,
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? dangerColor : mutedColor,
                  ),
                ),
              ],
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: onDetail,
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Lihat Detail'),
                ),
                IconButton(
                  tooltip: 'Hapus Barang',
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline, color: dangerColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
