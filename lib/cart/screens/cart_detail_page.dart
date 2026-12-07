import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import '../widgets/cart_item_image.dart';

class CartDetailPage extends StatelessWidget {
  final CartItem item;

  const CartDetailPage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Barang')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: CartItemImage(item: item, size: 200)),
          const SizedBox(height: 20),
          Text(
            item.name,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text(
            'Deskripsi Barang',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(item.description),
          const SizedBox(height: 16),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.category),
            title: const Text('Kategori'),
            subtitle: Text(item.category),
          ),
          ListTile(
            leading: const Icon(Icons.location_on),
            title: const Text('Lokasi'),
            subtitle: Text(item.location),
          ),
          ListTile(
            leading: const Icon(Icons.verified_outlined),
            title: const Text('Kondisi'),
            subtitle: Text(item.condition),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Status'),
            subtitle: Text(item.status),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali ke Keranjang'),
          ),
        ],
      ),
    );
  }
}
