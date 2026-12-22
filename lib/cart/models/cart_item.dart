/// Saved barter item shown inside the Keranjang (Cart) module.
class CartItem {
  static const Map<String, String> _conditionLabels = {
    'NEW': 'Baru',
    'GOOD': 'Bekas - Layak Pakai',
    'REPAIR': 'Butuh Perbaikan',
    'PARTS': 'Butuh Perbaikan',
  };

  static const Map<String, String> _statusLabels = {
    'AVAILABLE': 'Tersedia',
    'NEGOTIATING': 'Dalam Negosiasi',
    'BARTERED': 'Sudah Dibarter',
  };

  static const Map<String, String> _categoryLabels = {
    'elektronik': 'Elektronik',
    'buku': 'Buku',
    'pakaian': 'Pakaian',
    'perabot': 'Perabot',
    'hobi': 'Hobi',
    'aksesoris': 'Aksesoris',
    'olahraga': 'Olahraga',
    'lainnya': 'Lainnya',
  };

  final String id;
  final String ownerId;
  final String ownerName;
  final String ownerContact;
  final String name;
  final String description;
  final String category;
  final String location;
  final String locationCode;
  final String condition;
  final String status;
  final String itemReplacement;
  final String imageUrl;
  final Map<String, dynamic>? rawBarter;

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
    this.ownerName = '',
    this.ownerContact = '',
    this.itemReplacement = '',
    this.locationCode = '',
    this.rawBarter,
  });

  /// Parses an item returned by `GET /api/v1/cart/` (`CartItemSerializer`)
  /// or a standalone barter JSON object.
  factory CartItem.fromApiJson(Map<String, dynamic> json, {String? baseUrl}) {
    final nested = json['barter'];
    final barter = nested is Map<String, dynamic>
        ? nested
        : (nested is Map ? Map<String, dynamic>.from(nested) : null);
    final source = barter ?? json;

    final id = _firstNonEmpty([json['barter_id'], barter?['id'], json['id']]);
    final ownerId = _firstNonEmpty([
      json['owner_username'],
      source['owner_username'],
      json['owner'],
      source['owner'],
    ]);
    final ownerName = _firstNonEmpty([
      json['owner_name'],
      source['owner_name'],
    ]);
    final ownerContact = _firstNonEmpty([
      json['owner_contact'],
      source['owner_contact'],
    ]);

    return CartItem(
      id: id,
      ownerId: ownerId,
      ownerName: ownerName,
      ownerContact: ownerContact,
      name: _firstNonEmpty([source['title'], source['name']]),
      description: (source['description'] ?? '').toString().trim(),
      category: _resolveCategory(source),
      location: _firstNonEmpty([source['item_location'], source['location']]),
      locationCode: (source['location_code'] ?? '').toString().trim(),
      condition: _resolveCondition(source),
      status: _resolveStatus(source),
      itemReplacement: _firstNonEmpty([
        source['item_replacement'],
        source['replacement'],
      ]),
      imageUrl: _resolveImageUrl(
        (source['thumbnail'] ?? '').toString().trim(),
        baseUrl: baseUrl,
      ),
      rawBarter: barter != null
          ? Map<String, dynamic>.unmodifiable(barter)
          : null,
    );
  }

  /// Builds a `fallbackBarterItem` map for [BarterDetailsPage] when network
  /// detail lookup fails or returns 404.
  Map<String, dynamic> toFallbackBarterJson() {
    final base = rawBarter != null
        ? Map<String, dynamic>.from(rawBarter!)
        : <String, dynamic>{};
    return {
      ...base,
      'id': id,
      'source': 'forum',
      'owner_username': ownerId,
      if (ownerName.isNotEmpty) 'owner_name': ownerName,
      if (ownerContact.isNotEmpty) 'owner_contact': ownerContact,
      'is_owner': false,
      if ((base['title'] ?? '').toString().isEmpty) 'title': name,
      if ((base['description'] ?? '').toString().isEmpty)
        'description': description,
      if ((base['thumbnail'] ?? '').toString().isEmpty && imageUrl.isNotEmpty)
        'thumbnail': imageUrl,
      if ((base['condition_label'] ?? '').toString().isEmpty &&
          condition.isNotEmpty)
        'condition_label': condition,
      if ((base['condition'] ?? '').toString().isEmpty && condition.isNotEmpty)
        'condition': condition,
      if ((base['item_location'] ?? '').toString().isEmpty &&
          location.isNotEmpty)
        'item_location': location,
      if (locationCode.isNotEmpty &&
          (base['location_code'] ?? '').toString().isEmpty)
        'location_code': locationCode,
      if (itemReplacement.isNotEmpty &&
          (base['item_replacement'] ?? '').toString().isEmpty)
        'item_replacement': itemReplacement,
      if ((base['category_label'] ?? '').toString().isEmpty &&
          category.isNotEmpty)
        'category_label': category,
      if ((base['status_label'] ?? '').toString().isEmpty && status.isNotEmpty)
        'status_label': status,
    };
  }

  static String _firstNonEmpty(List<Object?> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static String _resolveCategory(Map<String, dynamic> source) {
    final label = (source['category_label'] ?? '').toString().trim();
    if (label.isNotEmpty) return label;
    final code = (source['category'] ?? '').toString().trim();
    if (code.isEmpty) return '';
    return _categoryLabels[code.toLowerCase()] ?? code;
  }

  static String _resolveCondition(Map<String, dynamic> source) {
    final label = (source['condition_label'] ?? '').toString().trim();
    if (label.isNotEmpty) return label;
    final raw = (source['condition'] ?? '').toString().trim();
    if (raw.isEmpty) return '';
    return _conditionLabels[raw.toUpperCase()] ?? raw;
  }

  static String _resolveStatus(Map<String, dynamic> source) {
    final label = (source['status_label'] ?? '').toString().trim();
    if (label.isNotEmpty) return label;
    final raw = (source['status'] ?? '').toString().trim();
    if (raw.isEmpty) return 'Tersedia';
    return _statusLabels[raw.toUpperCase()] ?? raw;
  }

  static String _resolveImageUrl(String rawUrl, {String? baseUrl}) {
    if (rawUrl.isEmpty) return '';
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    final normalizedBase = (baseUrl ?? '').trim().replaceAll(
      RegExp(r'/+$'),
      '',
    );
    if (normalizedBase.isEmpty) return rawUrl;
    return rawUrl.startsWith('/')
        ? '$normalizedBase$rawUrl'
        : '$normalizedBase/$rawUrl';
  }
}
