import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:repair_mobile/barter_details/models/barter_response.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_screen.dart';
import 'package:repair_mobile/barter_details/screens/bid_form_screen.dart';
import 'package:repair_mobile/barter_details/screens/bid_repository.dart';
import 'package:repair_mobile/barter_details/screens/cart_repository.dart';

const String baseUrl = 'http://localhost:8000';
const String _envDevToken = String.fromEnvironment('BARTER_DEV_TOKEN');

class BarterDetailsPage extends StatefulWidget {
  const BarterDetailsPage({super.key, required this.barterId, this.getToken});

  final String barterId;
  final Future<String?> Function()? getToken;

  @override
  State<BarterDetailsPage> createState() => _BarterDetailsPageState();
}

class _BarterDetailsPageState extends State<BarterDetailsPage> {
  late Future<BarterDetailResponse> _future;
  late final BidRepository _bidRepo = BidRepository(
    baseUrl: baseUrl,
    getToken: _resolveToken,
  );
  late final CartRepository _cartRepo = CartRepository(
    baseUrl: baseUrl,
    getToken: _resolveToken,
  );

  Future<String?> _resolveToken() async {
    if (widget.getToken != null) return widget.getToken!();
    if (_envDevToken.isNotEmpty) return _envDevToken;
    // TODO: Zaki boleh tolong ganti TokenStore.read setelah login siap
    return null;
  }

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<BarterDetailResponse> _fetch() async {
    final uri = Uri.parse('$baseUrl/api/v1/barters/${widget.barterId}/');
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat barang (kode ${res.statusCode})');
    }
    return BarterDetailResponse.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  void _retry() {
    setState(() {
      _future = _fetch();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BarterDetailResponse>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _retry,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return _buildContent(context, snapshot.data!);
      },
    );
  }

  Widget _buildContent(BuildContext context, BarterDetailResponse detail) {
    final item = detail.barter;
    final owner = detail.owner;
    final otherIds = <OtherItemData, String>{};
    final otherItems = detail.otherItems.map((other) {
      final data = OtherItemData(
        title: other.title,
        thumbnailUrl: other.thumbnail,
        itemYear: other.yearText,
        brand: other.itemReplacement,
        condition: other.conditionText,
        location: other.itemLocation,
      );
      otherIds[data] = other.id;
      return data;
    }).toList();

    return BarterDetailsScreen(
      data: BarterDetailData(
        title: item.title,
        thumbnailUrl: item.thumbnail,
        itemYear: item.yearText,
        brand: item.itemReplacement,
        condition: item.conditionText,
        location: item.itemLocation,
        description: item.description,
        ownerInitials: owner.initials,
        ownerName: owner.name,
        ownerAvatarUrl: '',
        ownerContact: owner.contact,
        ownerRating: owner.stars,
      ),
      otherItems: otherItems,
      onDelete: detail.isOwner ? () => _notConnected(context, 'Hapus') : null,
      onReadMore: () => _showDescription(context, item.description),
      onAddToCart: () => _addToCart(context, widget.barterId),
      onMakeOffer: () => _makeOffer(context),
      onOtherItemTap: (other) {
        final id = otherIds[other];
        if (id == null) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                BarterDetailsPage(barterId: id, getToken: widget.getToken),
          ),
        );
      },
      onOtherItemAddToCart: (other) {
        final id = otherIds[other];
        if (id == null) return;
        _addToCart(context, id);
      },
    );
  }

  Future<void> _makeOffer(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);

    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BidFormScreen(targetId: widget.barterId, repository: _bidRepo),
      ),
    );

    if (ok == true) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Penawaran berhasil diajukan.')),
      );
    }
  }

  Future<void> _addToCart(BuildContext context, String barterId) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _cartRepo.add(barterId);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Ditambahkan ke keranjang.')),
        );
    } on CartException catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _showDescription(BuildContext context, String description) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(child: Text(description)),
        ),
      ),
    );
  }

  void _notConnected(BuildContext context, String label) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('$label belum tersambung ke API.')),
      );
  }
}
