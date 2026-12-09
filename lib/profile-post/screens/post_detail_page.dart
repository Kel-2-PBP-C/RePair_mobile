import 'package:material_ui/material_ui.dart';

import 'package:repair_mobile/barter_details/screens/barter_details_page.dart';

import '../models/profile_post_models.dart';
import '../services/http_profile_post_repository.dart';
import '../services/profile_post_repository.dart';
import '../theme/profile_post_theme.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/offers_bottom_sheet.dart';
import '../widgets/profile_post_card.dart';
import '../widgets/repair_header_bar.dart';
import '../widgets/repair_toast.dart';
import '../widgets/review_dialog.dart';
import 'post_form_page.dart';

/// Detail & management page for a single user post (Edit, Delete, Lock, Complete, Review).
class PostDetailPage extends StatefulWidget {
  const PostDetailPage({
    super.key,
    required this.initialPost,
    required this.repository,
    required this.userSummary,
  });

  final ProfilePost initialPost;
  final ProfilePostRepository repository;
  final ProfileUserSummary userSummary;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  late ProfilePost _post;
  bool _hasChanges = false;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _post = widget.initialPost;
  }

  Future<void> _refreshDetail() async {
    try {
      final latest = await widget.repository.fetchPostDetail(_post.id);
      if (!mounted) return;
      setState(() => _post = latest);
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      showRepairToast(context, message: error.message, isError: true);
    }
  }

  Future<void> _openEdit() async {
    if (!_post.canEditOrDelete || _isBusy) return;
    final updated = await Navigator.of(context).push<ProfilePost>(
      MaterialPageRoute(
        builder: (_) => PostFormPage(
          repository: widget.repository,
          userSummary: widget.userSummary,
          initialPost: _post,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _post = updated;
        _hasChanges = true;
      });
    }
  }

  Future<void> _deletePost() async {
    if (!_post.canEditOrDelete || _isBusy) return;
    final confirmed = await showConfirmActionDialog(
      context,
      title: 'Apakah anda yakin ingin menghapus barang ini?',
      message: 'Barang yang sudah dihapus tidak dapat dikembalikan.',
      cancelLabel: 'Batal',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await widget.repository.deletePost(_post.id);
      if (!mounted) return;
      showRepairToast(context, message: '"${_post.title}" berhasil dihapus!');
      Navigator.of(context).pop(true);
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(
        context,
        message: 'Post tidak dapat dihapus saat ini.',
        isError: true,
      );
    }
  }

  Future<void> _openOffers() async {
    if (_isBusy) return;
    final changed = await showOffersBottomSheet(
      context,
      post: _post,
      repository: widget.repository,
    );
    if (changed && mounted) {
      _hasChanges = true;
      await _refreshDetail();
    }
  }

  Future<void> _cancelNegotiation() async {
    if (_isBusy) return;
    final confirmed = await showConfirmActionDialog(
      context,
      title: 'Batalkan negosiasi?',
      message: 'Status barang akan kembali menjadi Tersedia dan penawar terpilih tidak lagi dikunci.',
      cancelLabel: 'Kembali',
      confirmLabel: 'Batalkan',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await widget.repository.cancelNegotiation(_post.id);
      _hasChanges = true;
      await _refreshDetail();
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: 'Negosiasi berhasil dibatalkan.');
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: error.message, isError: true);
    }
  }

  Future<void> _completeBarter() async {
    if (_isBusy) return;
    final confirmed = await showConfirmActionDialog(
      context,
      title: 'Selesaikan barter?',
      message: 'Status barang akan menjadi Sudah Dibarter dan tidak dapat dikembalikan ke status sebelumnya.',
      cancelLabel: 'Batal',
      confirmLabel: 'Selesaikan',
      isDestructive: false,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await widget.repository.completeBarter(_post.id);
      _hasChanges = true;
      await _refreshDetail();
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: 'Barter berhasil diselesaikan!');
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: error.message, isError: true);
    }
  }

  Future<void> _openReview() async {
    if (_isBusy) return;
    final partnerName = _post.selectedOffer?.offererName ?? 'Penawar';
    final entry = await showReviewDialog(
      context,
      postId: _post.id,
      partnerName: partnerName,
      repository: widget.repository,
    );
    if (entry != null && mounted) {
      _hasChanges = true;
      await _refreshDetail();
    }
  }

  Future<void> _openBarterDetails() async {
    final repository = widget.repository;
    final page = switch (repository) {
      final HttpProfilePostRepository httpRepo => BarterDetailsPage(
        barterId: _post.id,
        baseUrl: httpRepo.baseUrl,
        client: httpRepo.sessionClient,
      ),
      _ => BarterDetailsPage(barterId: _post.id),
    };
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_hasChanges);
        }
      },
      child: Scaffold(
        backgroundColor: ProfilePostColors.pageBackgroundOf(context),
        body: Column(
          children: [
            RepairHeaderBar(
              showBackButton: true,
              roundedBottom: true,
              onBack: () => Navigator.of(context).pop(_hasChanges),
            ),
            Expanded(
              child: RefreshIndicator(
                color: ProfilePostColors.brandGreenOf(context),
                onRefresh: _refreshDetail,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DetailCard(post: _post),
                      const SizedBox(height: 14),
                      _buildStatusSection(),
                      const SizedBox(height: 16),
                      _buildActionButtons(),
                      const SizedBox(height: 10),
                      _buildBarterDetailPreviewButton(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusSection() {
    final surface = ProfilePostColors.surfaceOf(context);
    final border = ProfilePostColors.borderOf(context);
    final textPrimary = ProfilePostColors.textPrimaryOf(context);
    final textBody = ProfilePostColors.textBodyOf(context);
    final muted = ProfilePostColors.mutedTextOf(context);
    final brandGreen = ProfilePostColors.brandGreenOf(context);
    final negotiatingBg = ProfilePostColors.negotiatingBgOf(context);
    final negotiatingText = ProfilePostColors.negotiatingTextOf(context);

    if (_post.status == PostStatus.negotiating && _post.selectedOffer != null) {
      final offer = _post.selectedOffer!;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: negotiatingBg.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: negotiatingText.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Penawar Terpilih',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: negotiatingText,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 16,
                  color: textPrimary,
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
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Menawarkan: ${offer.offeredItemTitle}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textBody,
              ),
            ),
            if (offer.offeredItemDescription.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                offer.offeredItemDescription,
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 14,
                    color: brandGreen,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      offer.offererContact,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: textBody,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_post.status == PostStatus.bartered) {
      final partnerName = _post.selectedOffer?.offererName ?? 'Penawar';
      final toOfferer = _post.reviews.toOfferer;
      final toOwner = _post.reviews.toOwner;

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ulasan Anda untuk $partnerName',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            if (toOfferer != null)
              _ReviewDisplay(entry: toOfferer)
            else ...[
              Text(
                'Anda belum memberi ulasan kepada $partnerName.',
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const ValueKey('detail_open_review_btn'),
                style: ProfilePostStyles.primaryButton(context: context),
                onPressed: _openReview,
                icon: const Icon(Icons.star_outline_rounded, size: 17),
                label: const Text('Beri Ulasan'),
              ),
            ],
            Divider(height: 24, color: border),
            Text(
              'Ulasan penawar untuk Anda',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            if (toOwner != null)
              _ReviewDisplay(entry: toOwner)
            else
              Text(
                'Penawar belum mengirim ulasan.',
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildActionButtons() {
    final brandGreen = ProfilePostColors.brandGreenOf(context);

    if (_post.status == PostStatus.available) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            key: const ValueKey('detail_lock_barter_btn'),
            style: ProfilePostStyles.primaryButton(context: context),
            onPressed: _isBusy ? null : _openOffers,
            icon: const Icon(Icons.lock_outline_rounded, size: 18),
            label: Text('Lock Barter (${_post.offersCount} tawaran)'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('detail_edit_btn'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: brandGreen,
                    side: BorderSide(color: brandGreen),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _isBusy ? null : _openEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('detail_delete_btn'),
                  style: ProfilePostStyles.dangerButton(context: context),
                  onPressed: _isBusy ? null : _deletePost,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Hapus'),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (_post.status == PostStatus.negotiating) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            key: const ValueKey('detail_complete_btn'),
            style: ProfilePostStyles.primaryButton(context: context),
            onPressed: _isBusy ? null : _completeBarter,
            icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
            label: const Text('Selesaikan Barter'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('detail_change_offer_btn'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: brandGreen,
                    side: BorderSide(color: brandGreen),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _isBusy ? null : _openOffers,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text(
                    'Ubah Penawar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('detail_cancel_negotiation_btn'),
                  style: ProfilePostStyles.dangerButton(context: context)
                      .copyWith(
                        padding: const WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                  onPressed: _isBusy ? null : _cancelNegotiation,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text(
                    'Batalkan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildBarterDetailPreviewButton() {
    final brandGreen = ProfilePostColors.brandGreenOf(context);
    return OutlinedButton.icon(
      key: const ValueKey('detail_open_barter_details_btn'),
      style: OutlinedButton.styleFrom(
        foregroundColor: brandGreen,
        side: BorderSide(color: brandGreen),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: _isBusy ? null : _openBarterDetails,
      icon: const Icon(Icons.open_in_new_rounded, size: 18),
      label: const Text('Lihat Halaman Detail Barter'),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.post});

  final ProfilePost post;

  @override
  Widget build(BuildContext context) {
    final isDark = ProfilePostColors.isDark(context);
    final surface = ProfilePostColors.surfaceOf(context);
    final border = ProfilePostColors.borderOf(context);
    final textPrimary = ProfilePostColors.textPrimaryOf(context);
    final textBody = ProfilePostColors.textBodyOf(context);
    final brandGreen = ProfilePostColors.brandGreenOf(context);

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: ProfilePostColors.black.withValues(
              alpha: isDark ? 0.28 : 0.05,
            ),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 220,
            width: double.infinity,
            child: Image.network(
              post.thumbnail,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: ProfilePostColors.imagePlaceholderBgOf(context),
                  child: Center(
                    child: Icon(
                      Icons.inventory_2_outlined,
                      size: 48,
                      color: ProfilePostColors.mutedTextOf(context),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PostStatusBadge(status: post.status),
                const SizedBox(height: 10),
                Text(
                  post.title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                _DetailInfoRow(
                  icon: Icons.category_outlined,
                  label: 'Kategori',
                  value: post.categoryLabel.isNotEmpty
                      ? post.categoryLabel
                      : 'Belum diatur',
                ),
                _DetailInfoRow(
                  icon: Icons.verified_outlined,
                  label: 'Kondisi',
                  value: post.conditionLabel,
                ),
                _DetailInfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'Lokasi',
                  value: post.itemLocation.isNotEmpty ? post.itemLocation : '-',
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: ProfilePostColors.brandGreenSoftOf(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.swap_horiz_rounded,
                        size: 18,
                        color: brandGreen,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Dicari: ${post.itemReplacement.isNotEmpty ? post.itemReplacement : 'Terbuka untuk barter'}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: brandGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Deskripsi',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ProfilePostColors.pageBackgroundOf(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    post.description,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: textBody,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final muted = ProfilePostColors.mutedTextOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: muted),
          const SizedBox(width: 8),
          SizedBox(
            width: 78,
            child: Text(label, style: TextStyle(fontSize: 12.5, color: muted)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ProfilePostColors.textPrimaryOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewDisplay extends StatelessWidget {
  const _ReviewDisplay({required this.entry});

  final BarterReviewEntry entry;

  @override
  Widget build(BuildContext context) {
    final muted = ProfilePostColors.mutedTextOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (int i = 0; i < 5; i++)
              Icon(
                i < entry.rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 18,
                color: i < entry.rating ? ProfilePostColors.starAmber : muted,
              ),
            const SizedBox(width: 6),
            Text(
              '${entry.rating}/5',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: muted,
              ),
            ),
          ],
        ),
        if (entry.comment.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            entry.comment,
            style: TextStyle(
              fontSize: 13,
              color: ProfilePostColors.textBodyOf(context),
            ),
          ),
        ],
      ],
    );
  }
}
