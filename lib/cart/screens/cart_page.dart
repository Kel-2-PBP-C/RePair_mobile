import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_page.dart';
import 'package:repair_mobile/profile-post/services/http_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';
import 'package:repair_mobile/profile-post/widgets/repair_toast.dart';
import 'package:repair_mobile/profile-post/widgets/review_dialog.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

import '../models/cart_item.dart';
import '../services/cart_api_service.dart';
import '../services/cart_store.dart';
import '../widgets/cart_item_card.dart';

/// Displays saved barter items inside [CartStore] synced with `/api/v1/cart/`
/// when network configuration is provided, and navigates to [BarterDetailsPage]
/// on tap.
class CartPage extends StatefulWidget {
  final CartStore? store;
  final void Function(BuildContext, CartItem)? onOpenDetail;
  final bool showAppBar;
  final ProfilePostRepository? postRepository;
  final CartApiService? apiService;
  final String? baseUrl;
  final http.Client? client;
  final Future<String?> Function()? getToken;

  const CartPage({
    super.key,
    this.store,
    this.onOpenDetail,
    this.showAppBar = true,
    this.postRepository,
    this.apiService,
    this.baseUrl,
    this.client,
    this.getToken,
  });

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _busyIds = <String>{};
  String _searchQuery = '';
  bool _favoritesOnly = false;
  CartApiService? _ownedApiService;
  HttpProfilePostRepository? _ownedPostRepository;
  bool _isInitialLoading = false;
  bool _isSyncing = false;
  String? _syncErrorMessage;

  CartStore get _store => widget.store ?? cartStore;

  ProfilePostRepository get _postRepository {
    if (widget.postRepository != null) return widget.postRepository!;
    return _ownedPostRepository ??= HttpProfilePostRepository(
      baseUrl: widget.baseUrl ?? _apiService?.baseUrl,
      client: widget.client,
    );
  }

  bool get _hasRemoteSync =>
      widget.apiService != null ||
      widget.baseUrl != null ||
      widget.client != null ||
      widget.getToken != null;

  CartApiService? get _apiService {
    if (widget.apiService != null) return widget.apiService;
    if (!_hasRemoteSync) return null;
    return _ownedApiService ??= CartApiService(
      baseUrl: widget.baseUrl,
      client: widget.client,
      getToken: widget.getToken,
    );
  }

  @override
  void initState() {
    super.initState();
    if (_hasRemoteSync) {
      _isInitialLoading = _store.items.isEmpty;
      _syncFromServer(silent: true);
    }
  }

  @override
  void didUpdateWidget(covariant CartPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final endpointChanged =
        oldWidget.baseUrl != widget.baseUrl ||
        oldWidget.client != widget.client ||
        oldWidget.getToken != widget.getToken ||
        oldWidget.apiService != widget.apiService;
    if (endpointChanged) {
      _ownedApiService?.dispose();
      _ownedApiService = null;
      _ownedPostRepository?.dispose();
      _ownedPostRepository = null;
      if (_hasRemoteSync) {
        _syncFromServer(silent: true);
      } else {
        setState(() {
          _isInitialLoading = false;
          _isSyncing = false;
          _syncErrorMessage = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _ownedApiService?.dispose();
    _ownedPostRepository?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    showRepairToast(context, message: message, isError: isError);
  }

  Future<void> _syncFromServer({bool silent = false}) async {
    final service = _apiService;
    if (service == null || _isSyncing) return;

    if (mounted) {
      setState(() {
        _isSyncing = true;
        if (_store.items.isEmpty && !silent) {
          _isInitialLoading = true;
        }
        _syncErrorMessage = null;
      });
    }

    try {
      final entries = await service.fetchItems();
      if (!mounted) return;
      final items = entries.map((entry) => entry.item).toList();
      final favoriteIds = {
        for (final entry in entries)
          if (entry.isFavorite) entry.item.id,
      };
      _store.replaceFromServer(items, favoriteIds: favoriteIds);
      setState(() {
        _isInitialLoading = false;
        _isSyncing = false;
        _syncErrorMessage = null;
      });
    } on CartApiException catch (error) {
      if (!mounted) return;
      // Preserve local items on 404 (mock or legacy backend without GET cart).
      if (error.statusCode == 404) {
        setState(() {
          _isInitialLoading = false;
          _isSyncing = false;
          _syncErrorMessage = null;
        });
        return;
      }
      setState(() {
        _isInitialLoading = false;
        _isSyncing = false;
        _syncErrorMessage = error.message;
      });
      if (!silent) {
        _showMessage(error.message, isError: true);
      }
    } catch (_) {
      const message = 'Gagal memuat data keranjang dari server.';
      if (!mounted) return;
      setState(() {
        _isInitialLoading = false;
        _isSyncing = false;
        _syncErrorMessage = message;
      });
      if (!silent) {
        _showMessage(message, isError: true);
      }
    }
  }

  Future<void> _toggleFavorite(CartItem item) async {
    if (_busyIds.contains(item.id)) return;
    final wasFavorite = _store.isFavorite(item.id);
    final nextFavorite = !wasFavorite;
    final service = _apiService;

    if (service == null) {
      _store.toggleFavorite(item.id);
      _showMessage(
        _store.isFavorite(item.id)
            ? 'Ditambahkan ke favorit.'
            : 'Dihapus dari favorit.',
      );
      return;
    }

    setState(() => _busyIds.add(item.id));
    _store.setFavorite(item.id, nextFavorite);
    try {
      final confirmed = await service.setFavorite(
        item.id,
        isFavorite: nextFavorite,
      );
      if (!mounted) return;
      _store.setFavorite(item.id, confirmed);
      _showMessage(
        confirmed ? 'Ditambahkan ke favorit.' : 'Dihapus dari favorit.',
      );
    } on CartApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 404) {
        _showMessage(
          nextFavorite ? 'Ditambahkan ke favorit.' : 'Dihapus dari favorit.',
        );
      } else {
        _store.setFavorite(item.id, wasFavorite);
        _showMessage(error.message, isError: true);
      }
    } catch (_) {
      if (!mounted) return;
      _store.setFavorite(item.id, wasFavorite);
      _showMessage('Gagal memperbarui status favorit.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(item.id));
      }
    }
  }

  Future<void> _confirmDelete(CartItem item) async {
    if (_busyIds.contains(item.id)) return;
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

    if (confirmed != true || !mounted) return;

    final service = _apiService;
    if (service == null) {
      _store.removeItem(item.id);
      _showMessage('Barang berhasil dihapus.');
      return;
    }

    setState(() => _busyIds.add(item.id));
    try {
      await service.removeItem(item.id);
      if (!mounted) return;
      _store.removeItem(item.id);
      _showMessage('Barang berhasil dihapus.');
    } on CartApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 404) {
        _store.removeItem(item.id);
        _showMessage('Barang berhasil dihapus.');
      } else {
        _showMessage(error.message, isError: true);
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal menghapus barang dari keranjang.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(item.id));
      }
    }
  }

  Future<void> _openReviewDialog(CartItem item) async {
    if (_busyIds.contains(item.id)) return;
    final partnerName = item.ownerName.trim().isNotEmpty
        ? item.ownerName.trim()
        : (item.ownerId.trim().isNotEmpty ? item.ownerId.trim() : 'Pemilik');
    final entry = await showReviewDialog(
      context,
      postId: item.id,
      partnerName: partnerName,
      repository: _postRepository,
    );
    if (entry != null && mounted) {
      _store.markOwnerReviewed(
        item.id,
        rating: entry.rating,
        comment: entry.comment,
      );
      if (_hasRemoteSync) {
        await _syncFromServer(silent: true);
      }
    }
  }

  Future<void> _openDetail(CartItem item) async {
    if (widget.onOpenDetail != null) {
      widget.onOpenDetail!(context, item);
      return;
    }

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BarterDetailsPage(
          barterId: item.id,
          postRepository: _postRepository,
          fallbackBarterItem: item.toFallbackBarterJson(),
          baseUrl: widget.baseUrl,
          client: widget.client,
          getToken: widget.getToken,
        ),
      ),
    );
    if (!mounted) return;
    if (changed == true && _hasRemoteSync) {
      await _syncFromServer(silent: true);
    }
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

            return RefreshIndicator(
              color: RepairPalette.brandGreen(context),
              onRefresh: _hasRemoteSync
                  ? () => _syncFromServer(silent: false)
                  : () async {},
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _CartBanner(
                      savedCount: _store.items.length,
                      favoritesCount: _store.favoriteCount,
                    ),
                  ),
                  if (_isSyncing && !_isInitialLoading)
                    SliverToBoxAdapter(
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: RepairPalette.brandGreen(context),
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                  if (_syncErrorMessage != null && _store.items.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: _CartErrorBanner(
                          message: _syncErrorMessage!,
                          onRetry: () => _syncFromServer(silent: false),
                        ),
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
                                      onTap: () => setState(
                                        () => _favoritesOnly = false,
                                      ),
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
                  if (_isInitialLoading && _store.items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: RepairPalette.brandGreen(context),
                        ),
                      ),
                    )
                  else if (items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _CartEmptyState(
                        isFiltered: hasFilter && _store.items.isNotEmpty,
                        favoritesOnlyEmpty:
                            _favoritesOnly && _store.items.isNotEmpty,
                        errorMessage: _store.items.isEmpty
                            ? _syncErrorMessage
                            : null,
                        onResetFilters: _resetFilters,
                        onRetrySync: _hasRemoteSync
                            ? () => _syncFromServer(silent: false)
                            : null,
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
                            isBusy: _busyIds.contains(item.id),
                            onFavorite: () => _toggleFavorite(item),
                            onDelete: () => _confirmDelete(item),
                            onDetail: () => _openDetail(item),
                            onReview: item.canOffererReview
                                ? () => _openReviewDialog(item)
                                : null,
                          );
                        }, childCount: items.length),
                      ),
                    ),
                ],
              ),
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
    this.errorMessage,
    this.onRetrySync,
  });

  final bool isFiltered;
  final bool favoritesOnlyEmpty;
  final VoidCallback onResetFilters;
  final String? errorMessage;
  final VoidCallback? onRetrySync;

  @override
  Widget build(BuildContext context) {
    final brandGreen = RepairPalette.brandGreen(context);
    final iconBg = RepairPalette.brandGreenSoft(context);
    final hasError = errorMessage != null && !isFiltered;
    final title = hasError
        ? 'Gagal Memuat Keranjang'
        : isFiltered
        ? (favoritesOnlyEmpty
              ? 'Belum Ada Barang Favorit'
              : 'Barang Tidak Ditemukan')
        : 'Keranjang Masih Kosong';
    final subtitle = hasError
        ? errorMessage!
        : isFiltered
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
              decoration: BoxDecoration(
                color: hasError
                    ? RepairPalette.dangerFill(context).withValues(alpha: 0.14)
                    : iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasError
                    ? Icons.cloud_off_rounded
                    : isFiltered
                    ? Icons.search_off_rounded
                    : Icons.shopping_cart_outlined,
                size: 34,
                color: hasError
                    ? RepairPalette.dangerText(context)
                    : brandGreen,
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
            ] else if (hasError && onRetrySync != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: brandGreen,
                  side: BorderSide(color: brandGreen),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: onRetrySync,
                child: const Text('Coba Lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CartErrorBanner extends StatelessWidget {
  const _CartErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final danger = RepairPalette.dangerText(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: RepairPalette.dangerFill(context).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: RepairPalette.textBody(context),
                fontSize: 12.5,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Muat Ulang',
              style: TextStyle(color: danger, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
