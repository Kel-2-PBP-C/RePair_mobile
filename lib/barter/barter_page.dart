import 'package:flutter/material.dart';

import 'barter_api_service.dart';
import 'barter_config.dart';

class BarterPage extends StatefulWidget {
  const BarterPage({super.key, this.service, this.baseUrl});

  /// Bisa diisi service lain (misalnya untuk testing). Kalau null,
  /// halaman membuat service default yang terhubung ke Django.
  final BarterApiService? service;

  /// Alamat backend Django. Kalau null memakai [barterDefaultBaseUrl].
  final String? baseUrl;

  @override
  State<BarterPage> createState() => _BarterPageState();
}

class _BarterPageState extends State<BarterPage> {
  static const Color primaryColor = Color(0xFF305D49);
  static const Color backgroundColor = Color(0xFFF5F7F3);

  String searchQuery = '';
  String selectedFilter = 'Semua';

  Future<void> showAddDialog() async {
  final formKey = GlobalKey<FormState>();

  String name = '';
  String description = '';
  String condition = '';
  String year = '';
  String thumbnail = '';
  String replacement = '';
  String location = '';

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Post Barang',
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Nama Barang',
                    ),
                    onChanged: (value) => name = value,
                    validator: (value) =>
                        value == null || value.trim().isEmpty
                            ? 'Nama barang wajib diisi'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'URL Foto Barang',
                      prefixIcon: Icon(Icons.image_outlined),
                    ),
                    onChanged: (value) => thumbnail = value,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi Barang',
                    ),
                    maxLines: 3,
                    onChanged: (value) => description = value,
                    validator: (value) =>
                        (value ?? '').trim().length < 15
                            ? 'Minimal 15 karakter'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Tahun Barang',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) => year = value,
                    validator: (value) {
                      final number = int.tryParse(value ?? '');
                      if (number == null || number <= 0) {
                        return 'Masukkan tahun yang valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Kondisi Barang (%)',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) => condition = value,
                    validator: (value) {
                      final number = int.tryParse(value ?? '');
                      if (number == null ||
                          number < 0 ||
                          number > 100) {
                        return 'Masukkan angka 0–100';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Lokasi Barang',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    onChanged: (value) => location = value,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Barang yang Diinginkan',
                    ),
                    onChanged: (value) => replacement = value,
                    validator: (value) =>
                        value == null || value.trim().isEmpty
                            ? 'Wajib diisi'
                            : null,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) {
                return;
              }

              setState(() {
                items.add({
                  'name': name.trim(),
                  'description': description.trim(),
                  'condition': int.parse(condition),
                  'year': int.parse(year),
                  'thumbnail': thumbnail.trim(),
                  'replacement': replacement.trim(),
                  'location': location.trim(),
                });

                selectedFilter = 'Semua';
              });

              Navigator.pop(dialogContext);
            },
            child: const Text('Post Barang'),
          ),
        ],
      );
    },
  );
}

  Future<void> showEditDialog(Map<String, dynamic> item) async {
  final formKey = GlobalKey<FormState>();

  String name = item['name'].toString();
  String condition = item['condition'].toString();
  String description = (item['description'] ?? '').toString();
  String year = (item['year'] ?? '').toString();
  String thumbnail = (item['thumbnail'] ?? '').toString();
  String replacement = (item['replacement'] ?? '').toString();
  String location = (item['location'] ?? '').toString();

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Edit Barang',
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: name,
                    decoration: const InputDecoration(
                      labelText: 'Nama Barang',
                    ),
                    onChanged: (value) => name = value,
                    validator: (value) =>
                        (value ?? '').trim().isEmpty
                            ? 'Nama barang wajib diisi'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: thumbnail,
                    decoration: const InputDecoration(
                      labelText: 'URL Foto Barang',
                    ),
                    onChanged: (value) => thumbnail = value,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: description,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi Barang',
                    ),
                    maxLines: 3,
                    onChanged: (value) => description = value,
                    validator: (value) =>
                        (value ?? '').trim().length < 15
                            ? 'Minimal 15 karakter'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: year,
                    decoration: const InputDecoration(
                      labelText: 'Tahun Barang',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) => year = value,
                    validator: (value) {
                      final number = int.tryParse(value ?? '');
                      if (number == null || number <= 0) {
                        return 'Masukkan tahun yang valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: condition,
                    decoration: const InputDecoration(
                      labelText: 'Kondisi Barang (%)',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) => condition = value,
                    validator: (value) {
                      final number = int.tryParse(value ?? '');
                      if (number == null ||
                          number < 0 ||
                          number > 100) {
                        return 'Masukkan angka 0–100';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: location,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi Barang',
                    ),
                    onChanged: (value) => location = value,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: replacement,
                    decoration: const InputDecoration(
                      labelText: 'Barang yang Diinginkan',
                    ),
                    onChanged: (value) => replacement = value,
                    validator: (value) =>
                        (value ?? '').trim().isEmpty
                            ? 'Wajib diisi'
                            : null,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) {
                return;
              }

              setState(() {
                item['name'] = name.trim();
                item['condition'] = int.parse(condition);
                item['description'] = description.trim();
                item['year'] = int.parse(year);
                item['thumbnail'] = thumbnail.trim();
                item['replacement'] = replacement.trim();
                item['location'] = location.trim();
              });

              Navigator.pop(dialogContext);
            },
            child: const Text('Simpan Perubahan'),
          ),
        ],
      );
    },
  );
}

  Future<void> showDeleteDialog(Map<String, dynamic> item) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Hapus Barang',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        content: Text(
          'Apakah kamu yakin ingin menghapus ${item['name']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              setState(() {
                items.remove(item);
              });

              Navigator.pop(dialogContext);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Barang berhasil dihapus'),
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      );
    },
  );
}

  // Data sekarang diambil dari Django (bukan data statis lagi).
  final List<Map<String, dynamic>> items = [];
  bool isLoading = true;
  String? errorMessage;

  late final BarterApiService _service;

  @override
  void initState() {
    super.initState();
    _service = widget.service ??
        BarterApiService(baseUrl: widget.baseUrl ?? barterDefaultBaseUrl);
    fetchBarters();
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse((value ?? '').toString()) ?? 0;
  }

  // Ubah JSON dari Django ke bentuk Map yang dipakai UI halaman ini.
  Map<String, dynamic> _fromJson(Map<String, dynamic> json) {
    return {
      'id': json['id'],
      'owner_username': json['owner_username'] ?? '',
      'name': (json['title'] ?? '').toString(),
      'description': (json['description'] ?? '').toString(),
      'condition': _toInt(json['condition_percentage']),
      'condition_label': json['condition'],
      'year': _toInt(json['item_year']),
      'thumbnail': (json['thumbnail'] ?? '').toString(),
      'replacement': (json['item_replacement'] ?? '').toString(),
      'location': (json['item_location'] ?? '').toString(),
      'shipping_method': json['shipping_method'],
      'status': json['status'],
    };
  }

  // READ: ambil daftar barang dari Django REST Framework (GET).
  Future<void> fetchBarters() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    String? error;
    List<Map<String, dynamic>> fetched = [];

    try {
      final rawItems = await _service.fetchItems();
      fetched = rawItems.map(_fromJson).toList();
    } on BarterApiException catch (e) {
      error = e.message;
    }

    if (!mounted) return;
    setState(() {
      // Kalau gagal, data lama tetap dipertahankan (tidak dikosongkan).
      if (error == null) {
        items
          ..clear()
          ..addAll(fetched);
      }
      errorMessage = error;
      isLoading = false;
    });
  }

  List<Map<String, dynamic>> get filteredItems {
    return items.where((item) {
      final name = item['name'].toString().toLowerCase();
      final int condition = _toInt(item['condition']);

      final matchesSearch =
          name.contains(searchQuery.toLowerCase());

      bool matchesFilter = true;

      if (selectedFilter == 'Baik') {
        matchesFilter = condition >= 80;
      } else if (selectedFilter == 'Cukup') {
        matchesFilter = condition >= 50 && condition < 80;
      } else if (selectedFilter == 'Kurang') {
        matchesFilter = condition < 50;
      }

      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final displayedItems = filteredItems;

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        title: const Text(
          'RePair',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () {},
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: fetchBarters,
        child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Search Bar
            TextField(
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Cari barang...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Filter kondisi
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['Semua', 'Baik', 'Cukup', 'Kurang']
                    .map((filter) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: selectedFilter == filter,
                      selectedColor: primaryColor,
                      backgroundColor: Colors.white,
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: selectedFilter == filter
                            ? Colors.white
                            : Colors.black87,
                      ),
                      onSelected: (selected) {
                        setState(() {
                          selectedFilter = filter;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 20),

            // Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFDCEBDD),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tukar Barang,\nKurangi Limbah!',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.recycling,
                    size: 60,
                    color: primaryColor,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Rekomendasi Barang',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            // Daftar barang
            if (isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(color: primaryColor),
                ),
              )
            else if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Column(
                    children: [
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: fetchBarters,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              )
            else if (displayedItems.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    items.isEmpty
                        ? 'Belum ada barang yang tersedia untuk dibarter'
                        : 'Barang tidak ditemukan',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: displayedItems.length,
                gridDelegate:
                    const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 250,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 240,
                ),
                itemBuilder: (context, index) {
                  final item = displayedItems[index];

                  return Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius:
                                  const BorderRadius.vertical(
                                top: Radius.circular(12),
                              ),
                            ),
                            child: (item['thumbnail'] ?? '').toString().isNotEmpty
                              ? ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(12),
                                  ),
                                  child: Image.network(
                                    item['thumbnail'].toString(),
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(
                                        Icons.broken_image_outlined,
                                        size: 60,
                                        color: Colors.grey,
                                      );
                                    },
                                  ),
                                  )
                                  : const Icon(
                                  Icons.image_outlined,
                                  size: 60,
                                  color: Colors.grey,
                                ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['name'].toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Kondisi: ${item['condition']}%",
                                style: const TextStyle(
                                  color: primaryColor,
                                ),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                      constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.all(4),
                                    tooltip: 'Edit Barang',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                        color: primaryColor,
                                    ),
                                    onPressed: () => showEditDialog(item),
                                  ),
                                  IconButton(
                                    constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.all(4),
                                  tooltip: 'Hapus Barang',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                                    onPressed: () => showDeleteDialog(item),
                                    ),
                                    IconButton(
                                    constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.all(4),
                                      tooltip: 'Keranjang',
                                      icon: const Icon(
                                          Icons.add_shopping_cart,
                                          color: primaryColor,
                                          ),
                                            onPressed: () {},
                                          ),
                                    ],
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

            const SizedBox(height: 80),
          ],
        ),
      ),
      ),

      floatingActionButton: FloatingActionButton.extended(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      onPressed: showAddDialog,
      icon: const Icon(Icons.add),
      label: const Text('Post Barang'),
    ),
    );
  }
}