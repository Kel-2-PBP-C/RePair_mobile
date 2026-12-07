import 'package:flutter/material.dart';

import '../models/cart_item.dart';

class CartItemImage extends StatelessWidget {
  final CartItem item;
  final double size;

  const CartItemImage({super.key, required this.item, this.size = 85});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    IconData categoryIcon = Icons.inventory_2_outlined;

    if (item.category == 'Fashion') {
      categoryIcon = Icons.checkroom;
    } else if (item.category == 'Buku') {
      categoryIcon = Icons.menu_book;
    } else if (item.category == 'Aksesoris') {
      categoryIcon = Icons.backpack_outlined;
    }

    Widget placeholder() {
      return Container(
        width: size,
        height: size,
        color: colors.primaryContainer,
        child: Icon(categoryIcon, size: size * 0.45, color: colors.primary),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: item.imageUrl.isEmpty
          ? placeholder()
          : Image.network(
              item.imageUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return placeholder();
              },
            ),
    );
  }
}
