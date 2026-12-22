import 'package:material_ui/material_ui.dart';

import '../models/profile_post_models.dart';
import '../services/profile_post_repository.dart';
import '../theme/profile_post_theme.dart';
import 'repair_toast.dart';

/// Bottom sheet displaying incoming barter offers so the owner can lock a partner.
Future<bool> showOffersBottomSheet(
  BuildContext context, {
  required ProfilePost post,
  required ProfilePostRepository repository,
}) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ProfilePostColors.surfaceOf(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _OffersSheetBody(post: post, repository: repository),
  );
  return changed ?? false;
}

class _OffersSheetBody extends StatefulWidget {
  const _OffersSheetBody({required this.post, required this.repository});

  final ProfilePost post;
  final ProfilePostRepository repository;

  @override
  State<_OffersSheetBody> createState() => _OffersSheetBodyState();
}

class _OffersSheetBodyState extends State<_OffersSheetBody> {
  List<BarterOffer> _offers = const [];
  bool _isLoading = true;
  int? _selectingOfferId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOffers();
  }

  Future<void> _loadOffers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final offers = await widget.repository.fetchOffers(widget.post.id);
      if (!mounted) return;
      setState(() {
        _offers = offers;
        _isLoading = false;
      });
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar penawar.';
        _isLoading = false;
      });
    }
  }

  Future<void> _selectOffer(BarterOffer offer) async {
    setState(() => _selectingOfferId = offer.id);
    try {
      await widget.repository.selectOffer(widget.post.id, offer.id);
      if (!mounted) return;
      showRepairToast(
        context,
        message: offer.isBid
            ? 'Penawaran "${offer.offererName}" disetujui dan barter selesai.'
            : 'Penawar "${offer.offererName}" dipilih untuk negosiasi.',
      );
      Navigator.of(context).pop(true);
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() => _selectingOfferId = null);
      showRepairToast(context, message: error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _selectingOfferId = null);
      showRepairToast(
        context,
        message: 'Gagal memilih penawar.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;
    final textPrimary = ProfilePostColors.textPrimaryOf(context);
    final textBody = ProfilePostColors.textBodyOf(context);
    final muted = ProfilePostColors.mutedTextOf(context);
    final border = ProfilePostColors.borderOf(context);
    final brandGreen = ProfilePostColors.brandGreenOf(context);
    final negotiatingBg = ProfilePostColors.negotiatingBgOf(context);
    final negotiatingText = ProfilePostColors.negotiatingTextOf(context);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Penawar',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.post.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(Icons.close_rounded, color: textPrimary),
                ),
              ],
            ),
            Divider(color: border),
            const SizedBox(height: 8),
            if (_isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: CircularProgressIndicator(color: brandGreen),
                ),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Column(
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ProfilePostColors.dangerTextOf(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _loadOffers,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              )
            else if (_offers.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Text(
                  'Belum ada tawaran untuk barang ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: muted),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _offers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final offer = _offers[index];
                    final isSelecting = _selectingOfferId == offer.id;
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: offer.isSelected
                            ? negotiatingBg.withValues(alpha: 0.45)
                            : ProfilePostColors.offWhiteOf(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: offer.isSelected
                              ? negotiatingText.withValues(alpha: 0.4)
                              : border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.person_outline_rounded,
                                size: 17,
                                color: brandGreen,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  offer.offererName,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                              ),
                              if (offer.isSelected)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: negotiatingBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Dipilih',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: negotiatingText,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            offer.offeredItemTitle,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: textBody,
                            ),
                          ),
                          if (offer.offeredItemDescription.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              offer.offeredItemDescription,
                              style: TextStyle(fontSize: 12.5, color: muted),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              if (offer.offererDomicile.isNotEmpty)
                                _OfferMeta(
                                  icon: Icons.location_on_outlined,
                                  text: offer.offererDomicile,
                                ),
                              if (offer.offererContact.isNotEmpty)
                                _OfferMeta(
                                  icon: Icons.chat_bubble_outline_rounded,
                                  text: offer.offererContact,
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton(
                              key: ValueKey('select_offer_${offer.id}'),
                              style: ProfilePostStyles.primaryButton(
                                context: context,
                              ),
                              onPressed: _selectingOfferId != null
                                  ? null
                                  : () => _selectOffer(offer),
                              child: Text(
                                isSelecting ? 'Memproses...' : 'Pilih',
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OfferMeta extends StatelessWidget {
  const _OfferMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: ProfilePostColors.mutedTextOf(context)),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: ProfilePostColors.textBodyOf(context),
            ),
          ),
        ),
      ],
    );
  }
}
