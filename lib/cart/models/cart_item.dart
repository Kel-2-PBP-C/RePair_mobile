class CartItem {
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String category;
  final String location;
  final String condition;
  final String status;
  final String imageUrl;

  const CartItem({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.description,
    required this.category,
    required this.location,
    required this.condition,
    required this.status,
    this.imageUrl = '',
  });
}
