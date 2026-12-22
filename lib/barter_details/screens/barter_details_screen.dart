import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

const Color _green = Color(0xFF3A7D3C);
const Color _darkGreen = Color(0xFF1F5C34);
const Color _pageGrey = Color(0xFFEFEFEF);
const Color _listGrey = Color(0xFFE2E2E2);
const Color _emptyGrey = Color(0xFFDDDDDD);
const Color _textDark = Color(0xFF111111);
const Color _textMuted = Color(0xFF6B6B6B);
const Color _deleteRed = Color(0xFFD32F2F);

class BarterDetailData {
  final String title;
  final String thumbnailUrl;
  final String ownerContact;
  final String ownerInitials;
  final String brand;
  final String condition;
  final String location;
  final String description;
  final String ownerName;
  final String ownerAvatarUrl;
  final int ownerRating;

  const BarterDetailData({
    required this.title,
    required this.thumbnailUrl,
    this.ownerContact = '',
    this.ownerInitials = '',
    required this.brand,
    required this.condition,
    required this.location,
    required this.description,
    required this.ownerName,
    required this.ownerAvatarUrl,
    required this.ownerRating,
  });
}

class OtherItemData {
  final String title;
  final String thumbnailUrl;
  final String brand;
  final String condition;
  final String location;

  const OtherItemData({
    required this.title,
    required this.thumbnailUrl,
    required this.brand,
    required this.condition,
    required this.location,
  });
}

class BarterDetailsScreen extends StatelessWidget {
  const BarterDetailsScreen({
    super.key,
    required this.data,
    this.otherItems = const [],
    this.isOwner = false,
    this.inCart = false,
    this.userHasOffered = false,
    this.isBusy = false,
    this.statusBadge,
    this.statusSection,
    this.ownerActions,
    this.onBack,
    this.onDelete,
    this.onReadMore,
    this.onAddToCart,
    this.onMakeOffer,
    this.onCancelOffer,
    this.onOtherItemTap,
    this.onOtherItemAddToCart,
  });

  final BarterDetailData data;
  final List<OtherItemData> otherItems;
  final bool isOwner;
  final bool inCart;
  final bool userHasOffered;
  final bool isBusy;
  final Widget? statusBadge;
  final Widget? statusSection;
  final Widget? ownerActions;
  final VoidCallback? onBack;

  final VoidCallback? onDelete;
  final VoidCallback? onReadMore;
  final VoidCallback? onAddToCart;
  final VoidCallback? onMakeOffer;
  final VoidCallback? onCancelOffer;
  final ValueChanged<OtherItemData>? onOtherItemTap;
  final ValueChanged<OtherItemData>? onOtherItemAddToCart;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final pageBg = isDark ? RepairPalette.darkScaffold : _pageGrey;
    final textPrimary = isDark ? RepairPalette.darkTextPrimary : _textDark;

    return Scaffold(
      backgroundColor: pageBg,
      appBar: Navigator.canPop(context)
          ? RepairHeaderBar(
              showBackButton: true,
              roundedBottom: true,
              onBack: onBack,
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HeroWithInfo(
                      data: data,
                      statusBadge: statusBadge,
                      onDelete: isOwner && ownerActions != null
                          ? null
                          : onDelete,
                      onReadMore: onReadMore,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _OwnerRow(data: data),
                          if (statusSection != null) ...[
                            const SizedBox(height: 18),
                            statusSection!,
                          ],
                          const SizedBox(height: 24),
                          Text(
                            'Barang Lain dari ${data.ownerName}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _OtherItemsSection(
                            items: otherItems,
                            showAddToCart: !isOwner,
                            onTap: onOtherItemTap,
                            onAddToCart: onOtherItemAddToCart,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (isOwner)
              ownerActions ?? const SizedBox.shrink()
            else
              _BottomActions(
                inCart: inCart,
                userHasOffered: userHasOffered,
                isBusy: isBusy,
                onAddToCart: onAddToCart,
                onMakeOffer: onMakeOffer,
                onCancelOffer: onCancelOffer,
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroWithInfo extends StatelessWidget {
  const _HeroWithInfo({
    required this.data,
    this.statusBadge,
    this.onDelete,
    this.onReadMore,
  });

  final BarterDetailData data;
  final Widget? statusBadge;
  final VoidCallback? onDelete;
  final VoidCallback? onReadMore;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageHeight = constraints.maxWidth * 0.69;

        return Stack(
          children: [
            SizedBox(
              width: double.infinity,
              height: imageHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _NetworkImage(url: data.thumbnailUrl),
                  if (onDelete != null)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: _CircleIconButton(
                        icon: Icons.delete,
                        color: _deleteRed,
                        iconSize: 18,
                        onTap: onDelete,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: imageHeight - 16),
              child: _InfoCard(
                data: data,
                statusBadge: statusBadge,
                onReadMore: onReadMore,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.data, this.statusBadge, this.onReadMore});

  final BarterDetailData data;
  final Widget? statusBadge;
  final VoidCallback? onReadMore;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final surface = isDark ? RepairPalette.darkSurface : Colors.white;
    final textPrimary = isDark ? RepairPalette.darkTextPrimary : _textDark;
    final textMuted = isDark ? RepairPalette.darkTextMuted : _textMuted;
    final accentGreen = isDark ? RepairPalette.darkAccentGreen : _darkGreen;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (statusBadge != null) ...[statusBadge!, const SizedBox(height: 8)],
          Text(
            data.title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MetaRow(icon: Icons.autorenew, text: data.brand),
                    const SizedBox(height: 10),
                    _MetaRow(icon: Icons.help, text: data.condition),
                    const SizedBox(height: 10),
                    _MetaRow(icon: Icons.location_on, text: data.location),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      data.description.isNotEmpty
                          ? data.description
                          : 'Tidak ada deskripsi.',
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.5,
                        color: textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: onReadMore,
                      child: Text(
                        'Read More',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: accentGreen,
                          decoration: TextDecoration.underline,
                          decorationColor: accentGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OwnerRow extends StatelessWidget {
  const _OwnerRow({required this.data});

  final BarterDetailData data;

  String get _initials {
    if (data.ownerInitials.isNotEmpty) return data.ownerInitials;
    final parts = data.ownerName.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final second = parts.length > 1 ? parts[1][0] : '';
    return (first + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hasAvatar = data.ownerAvatarUrl.isNotEmpty;
    final isDark = RepairPalette.isDark(context);
    final textPrimary = isDark ? RepairPalette.darkTextPrimary : _textDark;
    final textMuted = isDark ? RepairPalette.darkTextMuted : _textMuted;

    return Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: isDark ? RepairPalette.darkBrandFill : _darkGreen,
          backgroundImage: hasAvatar ? NetworkImage(data.ownerAvatarUrl) : null,
          child: hasAvatar
              ? null
              : Text(
                  _initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.ownerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              if (data.ownerContact.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  data.ownerContact,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: textMuted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _OtherItemsSection extends StatelessWidget {
  const _OtherItemsSection({
    required this.items,
    this.showAddToCart = true,
    this.onTap,
    this.onAddToCart,
  });

  final List<OtherItemData> items;
  final bool showAddToCart;
  final ValueChanged<OtherItemData>? onTap;
  final ValueChanged<OtherItemData>? onAddToCart;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final emptyBg = isDark ? RepairPalette.darkSurfaceElevated : _emptyGrey;
    final listBg = isDark ? RepairPalette.darkSurfaceElevated : _listGrey;
    final textPrimary = isDark ? RepairPalette.darkTextPrimary : _textDark;

    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        height: 210,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: emptyBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          'Belum ada barang lain tersedia dari profil ini',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: textPrimary,
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: listBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: showAddToCart ? 250 : 216,
        ),
        itemBuilder: (context, i) => _OtherItemCard(
          item: items[i],
          showAddToCart: showAddToCart,
          onTap: onTap == null ? null : () => onTap!(items[i]),
          onAddToCart: !showAddToCart || onAddToCart == null
              ? null
              : () => onAddToCart!(items[i]),
        ),
      ),
    );
  }
}

class _OtherItemCard extends StatelessWidget {
  const _OtherItemCard({
    required this.item,
    this.showAddToCart = true,
    this.onTap,
    this.onAddToCart,
  });

  final OtherItemData item;
  final bool showAddToCart;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final surface = isDark ? RepairPalette.darkSurface : Colors.white;
    final textPrimary = isDark ? RepairPalette.darkTextPrimary : _textDark;

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _NetworkImage(url: item.thumbnailUrl),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.center,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _MetaRow(
                        icon: Icons.autorenew,
                        text: item.brand,
                        iconSize: 12,
                        fontSize: 11,
                      ),
                      _MetaRow(
                        icon: Icons.help,
                        text: item.condition,
                        iconSize: 12,
                        fontSize: 11,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _MetaRow(
                    icon: Icons.location_on,
                    text: item.location,
                    iconSize: 12,
                    fontSize: 11,
                  ),
                  if (showAddToCart) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: 28,
                        child: ElevatedButton.icon(
                          onPressed: onAddToCart,
                          icon: const Icon(Icons.add_shopping_cart, size: 13),
                          label: const Text(
                            'Add To Cart',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? RepairPalette.darkBrandFill
                                : _green,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    this.inCart = false,
    this.userHasOffered = false,
    this.isBusy = false,
    this.onAddToCart,
    this.onMakeOffer,
    this.onCancelOffer,
  });

  final bool inCart;
  final bool userHasOffered;
  final bool isBusy;
  final VoidCallback? onAddToCart;
  final VoidCallback? onMakeOffer;
  final VoidCallback? onCancelOffer;

  @override
  Widget build(BuildContext context) {
    if (onAddToCart == null && onMakeOffer == null && onCancelOffer == null) {
      return const SizedBox.shrink();
    }

    final isDark = RepairPalette.isDark(context);
    final surface = isDark ? RepairPalette.darkSurface : Colors.white;
    final accentGreen = isDark ? RepairPalette.darkAccentGreen : _darkGreen;
    final fillGreen = isDark ? RepairPalette.darkBrandFill : _darkGreen;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );

    final Widget cartButton = inCart
        ? OutlinedButton.icon(
            key: const ValueKey('detail_already_in_cart_btn'),
            onPressed: null,
            icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
            label: const Text(
              'Sudah di Keranjang',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              disabledForegroundColor: accentGreen.withValues(alpha: 0.78),
              side: BorderSide(color: accentGreen.withValues(alpha: 0.45)),
              shape: shape,
            ),
          )
        : OutlinedButton.icon(
            key: const ValueKey('detail_add_to_cart_btn'),
            onPressed: isBusy ? null : onAddToCart,
            icon: const Icon(Icons.add_shopping_cart, size: 18),
            label: const Text(
              'Tambah ke Keranjang',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: accentGreen,
              side: BorderSide(color: accentGreen),
              shape: shape,
            ),
          );

    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: RepairPalette.border(context))),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: userHasOffered
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 42,
                    child: ElevatedButton.icon(
                      key: const ValueKey('detail_make_offer_btn'),
                      onPressed: isBusy ? null : onMakeOffer,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text(
                        'Ubah Penawaran',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: fillGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: shape,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: SizedBox(height: 40, child: cartButton)),
                      if (onCancelOffer != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: ElevatedButton.icon(
                              key: const ValueKey('detail_cancel_offer_btn'),
                              onPressed: isBusy ? null : onCancelOffer,
                              icon: const Icon(Icons.close_rounded, size: 17),
                              label: const Text(
                                'Batalkan Penawaran',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: RepairPalette.dangerFill(
                                  context,
                                ),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: shape,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(child: SizedBox(height: 40, child: cartButton)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: ElevatedButton(
                        key: const ValueKey('detail_make_offer_btn'),
                        onPressed: isBusy ? null : onMakeOffer,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: fillGreen,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: shape,
                        ),
                        child: const Text(
                          'Ajukan Penawaran',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.text,
    this.iconSize = 16,
    this.fontSize = 12,
  });

  final IconData icon;
  final String text;
  final double iconSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final iconColor = isDark ? RepairPalette.darkTextPrimary : _textDark;
    final valueColor = isDark ? RepairPalette.darkAccentGreen : _darkGreen;

    return Row(
      children: [
        Icon(icon, size: iconSize, color: iconColor),
        SizedBox(width: iconSize / 2),
        Flexible(
          child: Text(
            text.isNotEmpty ? text : '-',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.color,
    this.iconSize = 20,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final double iconSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(icon, color: Colors.white, size: iconSize),
        ),
      ),
    );
  }
}

class _NetworkImage extends StatelessWidget {
  const _NetworkImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final placeholder = Container(
      color: isDark ? RepairPalette.darkInputFill : Colors.grey[300],
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        size: 40,
        color: isDark ? RepairPalette.darkTextMuted : Colors.grey,
      ),
    );
    if (url.isEmpty) return placeholder;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
