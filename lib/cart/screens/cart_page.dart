import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_page.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

import '../models/cart_item.dart';
import '../services/cart_store.dart';
import '../widgets/cart_item_card.dart';

/// Displays saved barter items inside [CartStore] using RePair's shared
/// Light + Emerald Pine Dark theme and navigates to [BarterDetailsPage] on tap.
class CartPage extends StatefulWidget {
  final CartStore? store;
  final void Function(BuildContext, CartItem)? onOpenDetail;
  final bool showAppBar;
  final String? baseUrl;
  final http.Client? client;
  final Future<String?> Function()? getToken;

  const CartPage({
    super.key,
    this.store,
    this.onOpenDetail,
    this.showAppBar = true,
    this.baseUrl,
    this.client,
    this.getToken,
  });

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _favoritesOnly = false;

  CartStore get _store => widget.store ?? cartStore;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDelete(CartItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: RepairPalette.surface(dialogContext),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Hapus Barang',
                    style: TextStyle(
                      color: RepairPalette.textPrimary(dialogContext),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hapus ${item.name} dari keranjang?',
                    style: TextStyle(
                      color: RepairPalette.textBody(dialogContext),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: RepairPalette.textBody(
                            dialogContext,
                          ),
                          side: BorderSide(
                            color: RepairPalette.border(dialogContext),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: RepairPalette.dangerFill(
                            dialogContext,
                          ),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Hapus'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmed == true && mounted) {
      _store.removeItem(item.id);
      _showMessage('Barang berhasil dihapus.');
    }
  }

  void _openDetail(CartItem item) {
    if (widget.onOpenDetail != null) {
      widget.onOpenDetail!(context, item);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BarterDetailsPage(
          barterId: item.id,
          baseUrl: widget.baseUrl,
          client: widget.client,
          getToken: widget.getToken,
        ),
      ),
    );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _favoritesOnly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scaffoldBg = RepairPalette.scaffoldBg(context);

    return Scaffold(
      extendBodyBehindAppBar: widget.showAppBar,
      backgroundColor: scaffoldBg,
      appBar: widget.showAppBar
          ? RepairHeaderBar(
              showBackButton: Navigator.canPop(context),
              roundedBottom: true,
            )
          : null,
      body: SafeArea(
        top: false,
        bottom: false,
        child: AnimatedBuilder(
          animation: _store,
          builder: (context, _) {
            final items = _store.searchItems(
              _searchQuery,
              favoritesOnly: _favoritesOnly,
            );
            final hasFilter = _searchQuery.trim().isNotEmpty || _favoritesOnly;

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _CartBanner(
                    savedCount: _store.items.length,
                    favoritesCount: _store.favoriteCount,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _CartSearchBar(
                          controller: _searchController,
                          onChanged: (value) {
                            setState(() => _searchQuery = value);
                          },
                          onClear: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _CartFilterChip(
                                    label: 'Semua',
                                    selected: !_favoritesOnly,
                                    onTap: () =>
                                        setState(() => _favoritesOnly = false),
                                  ),
                                  _CartFilterChip(
                                    label: 'Favorit',
                                    icon: _favoritesOnly
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    selected: _favoritesOnly,
                                    onTap: () =>
                                        setState(() => _favoritesOnly = true),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${items.length} barang',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: RepairPalette.textMuted(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (items.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _CartEmptyState(
                      isFiltered: hasFilter && _store.items.isNotEmpty,
                      favoritesOnlyEmpty:
                          _favoritesOnly && _store.items.isNotEmpty,
                      onResetFilters: _resetFilters,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final item = items[index];
                        return CartItemCard(
                          item: item,
                          isFavorite: _store.isFavorite(item.id),
                          onFavorite: () {
                            _store.toggleFavorite(item.id);
                            _showMessage(
                              _store.isFavorite(item.id)
                                  ? 'Ditambahkan ke favorit.'
                                  : 'Dihapus dari favorit.',
                            );
                          },
                          onDelete: () => _confirmDelete(item),
                          onDetail: () => _openDetail(item),
                        );
                      }, childCount: items.length),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CartBanner extends StatelessWidget {
  const _CartBanner({required this.savedCount, required this.favoritesCount});

  final int savedCount;
  final int favoritesCount;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18, 16 + topInset, 18, 18),
      decoration: BoxDecoration(
        gradient: RepairPalette.bannerGradient(context),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.shopping_cart_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Keranjang Saya',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Barang incaran siap diajukan barter.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _BannerStatTile(
                  icon: Icons.inventory_2_outlined,
                  value: '$savedCount',
                  label: 'Tersimpan',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BannerStatTile(
                  icon: Icons.favorite_border_rounded,
                  value: '$favoritesCount',
                  label: 'Favorit',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerStatTile extends StatelessWidget {
  const _BannerStatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartSearchBar extends StatelessWidget {
  const _CartSearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final muted = RepairPalette.textMuted(context);

    return Container(
      decoration: BoxDecoration(
        color: RepairPalette.surface(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: RepairPalette.border(context)
              .withValues(alpha: isDark ? 1.0 : 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return TextField(
            key: const ValueKey('cart_search_input'),
            controller: controller,
            onChanged: onChanged,
            style: TextStyle(
              color: RepairPalette.textPrimary(context),
              fontSize: 13.5,
            ),
            decoration: InputDecoration(
              hintText: 'Cari nama, kategori, atau lokasi...',
              hintStyle: TextStyle(color: muted, fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, color: muted, size: 20),
              suffixIcon: value.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Bersihkan pencarian',
                      icon: Icon(Icons.close_rounded, size: 18, color: muted),
                      onPressed: onClear,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CartFilterChip extends StatelessWidget {
  const _CartFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? RepairPalette.brandFill(context)
        : RepairPalette.surface(context);
    final fg = selected ? Colors.white : RepairPalette.textBody(context);
    final borderColor = selected
        ? RepairPalette.brandFill(context)
        : RepairPalette.border(context);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartEmptyState extends StatelessWidget {
  const _CartEmptyState({
    required this.isFiltered,
    required this.favoritesOnlyEmpty,
    required this.onResetFilters,
  });

  final bool isFiltered;
  final bool favoritesOnlyEmpty;
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    final brandGreen = RepairPalette.brandGreen(context);
    final iconBg = RepairPalette.brandGreenSoft(context);
    final title = isFiltered
        ? (favoritesOnlyEmpty
              ? 'Belum Ada Barang Favorit'
              : 'Barang Tidak Ditemukan')
        : 'Keranjang Masih Kosong';
    final subtitle = isFiltered
        ? 'Ubah kata kunci pencarian atau tampilkan semua barang tersimpan.'
        : 'Tambahkan barang menarik dari halaman utama atau detail barang untuk ditinjau di sini.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(
                isFiltered
                    ? Icons.search_off_rounded
                    : Icons.shopping_cart_outlined,
                size: 34,
                color: brandGreen,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: RepairPalette.textPrimary(context),
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: RepairPalette.textMuted(context),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (isFiltered) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: brandGreen,
                  side: BorderSide(color: brandGreen),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: onResetFilters,
                child: const Text('Tampilkan Semua'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
