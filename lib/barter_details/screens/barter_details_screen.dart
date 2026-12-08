import 'package:material_ui/material_ui.dart';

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
    this.onChat,
    this.onReadMore,
    this.onAddToCart,
    this.onMakeOffer,
    this.onOtherItemTap,
    this.onOtherItemAddToCart,
  });

  final BarterDetailData data;
  final List<OtherItemData> otherItems;

  final VoidCallback? onDelete;
  final VoidCallback? onChat;
  final VoidCallback? onReadMore;
  final VoidCallback? onAddToCart;
  final VoidCallback? onMakeOffer;
  final ValueChanged<OtherItemData>? onOtherItemTap;
  final ValueChanged<OtherItemData>? onOtherItemAddToCart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageGrey,
      // TODO: pasang header di sini (appBar: ...).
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
                          _OwnerRow(data: data, onChat: onChat),
                          const SizedBox(height: 24),
                          Text(
                            'Barang Lain dari ${data.ownerName}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _textDark,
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
  const _HeroWithInfo({
    required this.data,
    this.onDelete,
    this.onReadMore,
  });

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
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _textDark,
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
                    _MetaRow(icon: Icons.calendar_month_outlined, text: data.itemYear),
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
                      style: const TextStyle(
                        fontSize: 10,
                        height: 1.5,
                        color: _textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: onReadMore,
                      child: const Text(
                        'Read More',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _darkGreen,
                          decoration: TextDecoration.underline,
                          decorationColor: _darkGreen,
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
  const _OwnerRow({required this.data, this.onChat});

  final BarterDetailData data;
  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    final hasAvatar = data.ownerAvatarUrl.isNotEmpty;

    return Row(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: Colors.grey[300],
          backgroundImage: hasAvatar ? NetworkImage(data.ownerAvatarUrl) : null,
          child: hasAvatar ? null : const Icon(Icons.person, color: Colors.white),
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
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 2),
              _StarRating(rating: data.ownerRating),
            ],
          ),
        ),
        _CircleIconButton(
          icon: Icons.chat_bubble_outline,
          color: _darkGreen,
          onTap: onChat,
        ),
      ],
    );
  }
}

class _StarRating extends StatelessWidget {
  const _StarRating({required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (i) => Icon(
          Icons.star,
          size: 16,
          color: i < rating ? const Color(0xFFFFC107) : Colors.grey[400],
        ),
      ),
    );
  }
}

class _OtherItemsSection extends StatelessWidget {
  const _OtherItemsSection({
    required this.items,
    this.onTap,
    this.onAddToCart,
  });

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
          color: _emptyGrey,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'Belum ada barang lain tersedia dari profil ini',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: _textDark,
          ),
        ),
      );
    }

    final cardWidth = (MediaQuery.sizeOf(context).width - 40 - 24 - 10) / 2;

    return Container(
      height: 260,
      decoration: BoxDecoration(
        color: _listGrey,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final item = items[i];
          return _OtherItemCard(
            item: item,
            width: cardWidth,
            onTap: onTap == null ? null : () => onTap!(item),
            onAddToCart: onAddToCart == null ? null : () => onAddToCart!(item),
          );
        },
      ),
    );
  }
}

class _OtherItemCard extends StatelessWidget {
  const _OtherItemCard({
    required this.item,
    required this.width,
    this.onTap,
    this.onAddToCart,
  });

  final OtherItemData item;
  final double width;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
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
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _MetaRow(
                          icon: Icons.calendar_month_outlined,
                          text: item.itemYear,
                          iconSize: 10,
                          fontSize: 8,
                        ),
                        _MetaRow(
                          icon: Icons.autorenew,
                          text: item.brand,
                          iconSize: 10,
                          fontSize: 8,
                        ),
                        _MetaRow(
                          icon: Icons.help,
                          text: item.condition,
                          iconSize: 10,
                          fontSize: 8,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _MetaRow(
                      icon: Icons.location_on,
                      text: item.location,
                      iconSize: 10,
                      fontSize: 8,
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: 22,
                        child: ElevatedButton.icon(
                          onPressed: onAddToCart,
                          icon: const Icon(Icons.add_shopping_cart, size: 11),
                          label: const Text(
                            'Add To Cart',
                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.w600),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _green,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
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
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));

    return Container(
      color: Colors.white,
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
                  foregroundColor: _darkGreen,
                  side: const BorderSide(color: _darkGreen),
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
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: iconSize, color: _textDark),
        SizedBox(width: iconSize / 2),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: _darkGreen,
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
      color: Colors.grey[300],
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, size: 40, color: Colors.grey),
    );
    if (url.isEmpty) return placeholder;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}