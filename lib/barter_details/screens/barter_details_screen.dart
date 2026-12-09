import 'package:material_ui/material_ui.dart';
import '../../shared/repair_header_bar.dart';
import '../../shared/repair_theme.dart';

class BarterDetailData {
  final String title;
  final String thumbnailUrl;
  final String ownerContact;
  final String ownerInitials;
  final String itemYear;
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
    required this.itemYear,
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
  final String itemYear;
  final String brand;
  final String condition;
  final String location;

  const OtherItemData({
    required this.title,
    required this.thumbnailUrl,
    required this.itemYear,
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
    this.onDelete,
    this.onReadMore,
    this.onAddToCart,
    this.onMakeOffer,
    this.onOtherItemTap,
    this.onOtherItemAddToCart,
  });

  final BarterDetailData data;
  final List<OtherItemData> otherItems;

  final VoidCallback? onDelete;
  final VoidCallback? onReadMore;
  final VoidCallback? onAddToCart;
  final VoidCallback? onMakeOffer;
  final ValueChanged<OtherItemData>? onOtherItemTap;
  final ValueChanged<OtherItemData>? onOtherItemAddToCart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RepairPalette.scaffoldBg(context),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(
          RepairHeaderBar.barHeight + MediaQuery.of(context).padding.top,
        ),
        child: const RepairHeaderBar(
          showBackButton: true,
          roundedBottom: true,
        ),
      ),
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
                      onDelete: onDelete,
                      onReadMore: onReadMore,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _OwnerRow(data: data),
                          const SizedBox(height: 24),
                          Text(
                            'Barang Lain dari ${data.ownerName}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: RepairPalette.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _OtherItemsSection(
                            items: otherItems,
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
            _BottomActions(onAddToCart: onAddToCart, onMakeOffer: onMakeOffer),
          ],
        ),
      ),
    );
  }
}

class _HeroWithInfo extends StatelessWidget {
  const _HeroWithInfo({required this.data, this.onDelete, this.onReadMore});

  final BarterDetailData data;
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
                        color: RepairPalette.dangerFill(context),
                        iconSize: 18,
                        onTap: onDelete,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: imageHeight - 16),
              child: _InfoCard(data: data, onReadMore: onReadMore),
            ),
          ],
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.data, this.onReadMore});

  final BarterDetailData data;
  final VoidCallback? onReadMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: RepairPalette.surface(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: RepairPalette.textPrimary(context),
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
                    _MetaRow(
                      icon: Icons.calendar_month_outlined,
                      text: data.itemYear,
                    ),
                    const SizedBox(height: 10),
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
                      data.description,
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.5,
                        color: RepairPalette.textMuted(context),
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
                          color: RepairPalette.brandGreen(context),
                          decoration: TextDecoration.underline,
                          decorationColor: RepairPalette.brandGreen(context),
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

    return Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: RepairPalette.brandFill(context),
          backgroundImage: hasAvatar ? NetworkImage(data.ownerAvatarUrl) : null,
          child: hasAvatar
              ? null
              : Text(
                  _initials,
                  style: const TextStyle(
                    color: RepairPalette.lightSurface,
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
                  color: RepairPalette.textPrimary(context),
                ),
              ),
              if (data.ownerContact.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  data.ownerContact,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: RepairPalette.textMuted(context)),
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
  const _OtherItemsSection({required this.items, this.onTap, this.onAddToCart});

  final List<OtherItemData> items;
  final ValueChanged<OtherItemData>? onTap;
  final ValueChanged<OtherItemData>? onAddToCart;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        height: 210,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: RepairPalette.inputFill(context),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          'Belum ada barang lain tersedia dari profil ini',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: RepairPalette.textPrimary(context),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: RepairPalette.inputFill(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 250, // tinggi tiap kartu
        ),
        itemBuilder: (context, i) => _OtherItemCard(
          item: items[i],
          onTap: onTap == null ? null : () => onTap!(items[i]),
          onAddToCart: onAddToCart == null
              ? null
              : () => onAddToCart!(items[i]),
        ),
      ),
    );
  }
}

class _OtherItemCard extends StatelessWidget {
  const _OtherItemCard({required this.item, this.onTap, this.onAddToCart});

  final OtherItemData item;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: RepairPalette.surface(context),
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
                      color: RepairPalette.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _MetaRow(
                        icon: Icons.calendar_month_outlined,
                        text: item.itemYear,
                        iconSize: 12,
                        fontSize: 11,
                      ),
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
                          backgroundColor: RepairPalette.brandFill(context),
                          foregroundColor: RepairPalette.surface(context),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({this.onAddToCart, this.onMakeOffer});

  final VoidCallback? onAddToCart;
  final VoidCallback? onMakeOffer;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
    );

    return Container(
      color: RepairPalette.surface(context),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 40,
              child: OutlinedButton.icon(
                onPressed: onAddToCart,
                icon: const Icon(Icons.add_shopping_cart, size: 18),
                label: const Text(
                  'Tambah ke Keranjang',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: RepairPalette.brandFill(context),
                  side: BorderSide(color: RepairPalette.brandFill(context)),
                  shape: shape,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 40,
              child: ElevatedButton(
                onPressed: onMakeOffer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: RepairPalette.brandFill(context),
                  foregroundColor: RepairPalette.surface(context),
                  elevation: 0,
                  shape: shape,
                ),
                child: const Text(
                  'Ajukan Penawaran',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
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
    return Row(
      children: [
        Icon(icon, size: iconSize, color: RepairPalette.textPrimary(context)),
        SizedBox(width: iconSize / 2),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: RepairPalette.brandFill(context),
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
    final placeholder = Container(
      color: RepairPalette.inputFill(context),
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        size: 40,
        color: RepairPalette.textMuted(context),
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
