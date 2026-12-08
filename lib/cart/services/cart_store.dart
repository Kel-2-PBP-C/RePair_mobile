import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';

class CartStore extends ChangeNotifier {
  final String currentUserId;

  CartStore({required this.currentUserId});

  final List<CartItem> _items = [];
  final Set<String> _favorites = {};

  List<CartItem> get items => List<CartItem>.unmodifiable(_items);

  bool contains(String id) {
    return _items.any((item) => item.id == id);
  }

  bool isFavorite(String id) {
    return _favorites.contains(id);
  }

  String? addItem(CartItem item) {
    if (item.ownerId == currentUserId) {
      return 'Tidak dapat menyimpan barang sendiri.';
    }

    if (contains(item.id)) {
      return 'Barang sudah ada di keranjang.';
    }

    _items.add(item);
    notifyListeners();
    return null;
  }

  void toggleFavorite(String id) {
    if (!contains(id)) return;

    if (_favorites.contains(id)) {
      _favorites.remove(id);
    } else {
      _favorites.add(id);
    }

    notifyListeners();
  }

  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);
    _favorites.remove(id);
    notifyListeners();
  }

  List<CartItem> searchItems(String query, {bool favoritesOnly = false}) {
    final keyword = query.trim().toLowerCase();

    return _items.where((item) {
      final matchesSearch =
          item.name.toLowerCase().contains(keyword) ||
          item.location.toLowerCase().contains(keyword);

      return matchesSearch && (!favoritesOnly || isFavorite(item.id));
    }).toList();
  }
}

// Data sementara untuk pengujian modul.
const demoCartItems = [
  CartItem(
    id: '1',
    ownerId: 'user2',
    name: 'Kemeja Flanel',
    description: 'Kemeja flanel masih layak pakai.',
    category: 'Fashion',
    location: 'Depok',
    condition: 'Baik',
    status: 'Tersedia',
  ),
  CartItem(
    id: '2',
    ownerId: 'user3',
    name: 'Buku Pemrograman',
    description: 'Buku belajar dasar pemrograman.',
    category: 'Buku',
    location: 'Jakarta',
    condition: 'Sangat Baik',
    status: 'Tersedia',
  ),
  CartItem(
    id: '3',
    ownerId: 'user4',
    name: 'Tas Ransel',
    description: 'Tas untuk kegiatan sehari-hari.',
    category: 'Aksesoris',
    location: 'Bandung',
    condition: 'Baik',
    status: 'Tersedia',
  ),
  CartItem(
    id: '4',
    ownerId: 'user5',
    name: 'Sepatu Sneakers',
    description: 'Sepatu yang masih nyaman digunakan.',
    category: 'Fashion',
    location: 'Depok',
    condition: 'Baik',
    status: 'Tersedia',
  ),
  CartItem(
    id: '5',
    ownerId: 'user1',
    name: 'Botol Minum Milik Sendiri',
    description: 'Barang untuk pengujian kepemilikan.',
    category: 'Aksesoris',
    location: 'Depok',
    condition: 'Baik',
    status: 'Tersedia',
  ),
];

final cartStore = CartStore(currentUserId: 'user1')
  ..addItem(demoCartItems[0])
  ..addItem(demoCartItems[1])
  ..addItem(demoCartItems[2]);
