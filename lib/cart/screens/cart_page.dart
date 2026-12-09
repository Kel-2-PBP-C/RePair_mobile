import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import '../services/cart_store.dart';
import '../widgets/cart_item_card.dart';
import 'cart_detail_page.dart';

class CartPage extends StatefulWidget {
  final CartStore? store;

  final void Function(BuildContext, CartItem)? onOpenDetail;

  final bool showAppBar;

  const CartPage({
    super.key,
    this.store,
    this.onOpenDetail,
    this.showAppBar = true,
  });

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  String searchQuery = '';
  bool favoritesOnly = false;

  CartStore get store => widget.store ?? cartStore;

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> confirmDelete(CartItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Barang'),
          content: Text('Hapus ${item.name} dari keranjang?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      store.removeItem(item.id);
      showMessage('Barang berhasil dihapus.');
    }
  }

  Future<void> addDemoItem() async {
    final selected = await showModalBottomSheet<CartItem>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Pilih Barang Demo',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              ...demoCartItems.map(
                (item) => ListTile(
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text(item.name),
                  subtitle: Text(item.location),
                  trailing: const Icon(Icons.add),
                  onTap: () => Navigator.pop(sheetContext, item),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (selected == null || !mounted) return;

    final error = store.addItem(selected);

    showMessage(error ?? 'Barang berhasil ditambahkan.');
  }

  void openDetail(CartItem item) {
    if (widget.onOpenDetail != null) {
      widget.onOpenDetail!(context, item);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CartDetailPage(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text(
                'My Cart',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: SafeArea(
        top: !widget.showAppBar,
        bottom: false,
        child: AnimatedBuilder(
          animation: store,
          builder: (context, child) {
            final items = store.searchItems(
              searchQuery,
              favoritesOnly: favoritesOnly,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your Saved Items',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text('Temukan barang untuk kehidupan kedua.'),
                      const SizedBox(height: 20),
                      TextField(
                        onChanged: (value) {
                          setState(() {
                            searchQuery = value;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Cari nama atau lokasi...',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: colors.surfaceContainerHighest,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        children: [
                          ChoiceChip(
                            label: const Text('Semua Barang'),
                            selected: !favoritesOnly,
                            onSelected: (_) {
                              setState(() {
                                favoritesOnly = false;
                              });
                            },
                          ),
                          ChoiceChip(
                            label: const Text('Favorit'),
                            avatar: const Icon(Icons.favorite_border, size: 18),
                            selected: favoritesOnly,
                            onSelected: (_) {
                              setState(() {
                                favoritesOnly = true;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('${items.length} barang ditampilkan'),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                store.items.isEmpty
                                    ? Icons.shopping_cart_outlined
                                    : Icons.search_off,
                                size: 70,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                store.items.isEmpty
                                    ? 'Your Cart is Empty'
                                    : 'Barang Tidak Ditemukan',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];

                            return CartItemCard(
                              item: item,
                              isFavorite: store.isFavorite(item.id),
                              onFavorite: () {
                                store.toggleFavorite(item.id);

                                showMessage(
                                  store.isFavorite(item.id)
                                      ? 'Ditambahkan ke favorit.'
                                      : 'Dihapus dari favorit.',
                                );
                              },
                              onDelete: () {
                                confirmDelete(item);
                              },
                              onDetail: () {
                                openDetail(item);
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: widget.store == null
          ? FloatingActionButton.extended(
              onPressed: addDemoItem,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Demo'),
            )
          : null,
    );
  }
}
