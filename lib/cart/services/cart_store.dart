import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';

class CartStore extends ChangeNotifier {
  final String currentUserId;

  CartStore({required this.currentUserId});

  final List<CartItem> _items = [];
  final Set<String> _favorites = {};

  List<CartItem> get items => List<CartItem>.unmodifiable(_items);

  int get favoriteCount =>
      _items.where((item) => _favorites.contains(item.id)).length;

  bool contains(String id) {
    return _items.any((item) => item.id == id);
  }

  bool isFavorite(String id) {
    return _favorites.contains(id);
  }

  String? addItem(CartItem item) {
    if (currentUserId.isNotEmpty && item.ownerId == currentUserId) {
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
    setFavorite(id, !_favorites.contains(id));
  }

  void setFavorite(String id, bool isFavorite) {
    if (!contains(id)) return;
    if (_favorites.contains(id) == isFavorite) return;
    if (isFavorite) {
      _favorites.add(id);
    } else {
      _favorites.remove(id);
    }
    notifyListeners();
  }

  /// Replaces cart contents with the authoritative server snapshot from
  /// `/api/v1/cart/`.
  void replaceFromServer(
    List<CartItem> serverItems, {
    Set<String> favoriteIds = const {},
  }) {
    _items.clear();
    _favorites.clear();
    final seenIds = <String>{};
    for (final item in serverItems) {
      if (item.id.isEmpty || !seenIds.add(item.id)) continue;
      if (currentUserId.isNotEmpty && item.ownerId == currentUserId) continue;
      _items.add(item);
      if (favoriteIds.contains(item.id)) {
        _favorites.add(item.id);
      }
    }
    notifyListeners();
  }

  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);
    _favorites.remove(id);
    notifyListeners();
  }

  /// Updates an item's review state in-place after submitting a review dialog.
  void markOwnerReviewed(
    String id, {
    required int rating,
    required String comment,
  }) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    _items[index] = _items[index].copyWith(
      toOwnerRating: rating,
      toOwnerComment: comment,
    );
    notifyListeners();
  }

  void clear() {
    if (_items.isEmpty && _favorites.isEmpty) return;
    _items.clear();
    _favorites.clear();
    notifyListeners();
  }

  List<CartItem> searchItems(String query, {bool favoritesOnly = false}) {
    final keyword = query.trim().toLowerCase();

    return _items.where((item) {
      final matchesSearch =
          keyword.isEmpty ||
          item.name.toLowerCase().contains(keyword) ||
          item.location.toLowerCase().contains(keyword) ||
          item.category.toLowerCase().contains(keyword);

      return matchesSearch && (!favoritesOnly || isFavorite(item.id));
    }).toList();
  }
}

final cartStore = CartStore(currentUserId: '');
