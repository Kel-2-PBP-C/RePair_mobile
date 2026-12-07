import 'package:material_ui/material_ui.dart';

import '../models/profile_post_models.dart';
import '../services/profile_post_repository.dart';
import '../theme/profile_post_theme.dart';
import 'repair_toast.dart';

/// Dialog allowing the post owner to submit a 1-5 star review after completion.
Future<BarterReviewEntry?> showReviewDialog(
  BuildContext context, {
  required String postId,
  required String partnerName,
  required ProfilePostRepository repository,
}) {
  return showDialog<BarterReviewEntry>(
    context: context,
    builder: (_) => _ReviewDialogBody(
      postId: postId,
      partnerName: partnerName,
      repository: repository,
    ),
  );
}

class _ReviewDialogBody extends StatefulWidget {
  const _ReviewDialogBody({
    required this.postId,
    required this.partnerName,
    required this.repository,
  });

  final String postId;
  final String partnerName;
  final ProfilePostRepository repository;

  @override
  State<_ReviewDialogBody> createState() => _ReviewDialogBodyState();
}

class _ReviewDialogBodyState extends State<_ReviewDialogBody> {
  final _formKey = GlobalKey<FormState>();
  final _commentCtrl = TextEditingController();
  int _rating = 5;
  bool _submitting = false;

  static const Map<int, String> _ratingLabels = {
    5: '5 · Sangat puas',
    4: '4 · Bagus',
    3: '3 · Cukup',
    2: '2 · Kurang',
    1: '1 · Mengecewakan',
  };

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final entry = await widget.repository.submitReview(
        widget.postId,
        rating: _rating,
        comment: _commentCtrl.text.trim(),
      );
      if (!mounted) return;
      showRepairToast(context, message: 'Ulasan berhasil dikirim!');
      Navigator.of(context).pop(entry);
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showRepairToast(context, message: error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showRepairToast(
        context,
        message: 'Gagal mengirim ulasan.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ProfilePostColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Beri Ulasan ke ${widget.partnerName}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ProfilePostColors.black,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final value = index + 1;
                    final selected = value <= _rating;
                    return IconButton(
                      key: ValueKey('review_star_$value'),
                      onPressed: () => setState(() => _rating = value),
                      icon: Icon(
                        selected
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 32,
                        color: selected
                            ? ProfilePostColors.starAmber
                            : ProfilePostColors.mutedGrey,
                      ),
                    );
                  }),
                ),
                Center(
                  child: Text(
                    _ratingLabels[_rating] ?? '',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: ProfilePostColors.textBody,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Komentar',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: ProfilePostColors.black,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  key: const ValueKey('review_comment_input'),
                  controller: _commentCtrl,
                  minLines: 3,
                  maxLines: 4,
                  decoration: ProfilePostStyles.filledInput(
                    hintText: 'Tulis pengalaman barter Anda',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Komentar wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    FilledButton(
                      style: ProfilePostStyles.dangerButton(),
                      onPressed:
                          _submitting ? null : () => Navigator.of(context).pop(),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      key: const ValueKey('review_submit_btn'),
                      style: ProfilePostStyles.primaryButton(),
                      onPressed: _submitting ? null : _submit,
                      child: Text(_submitting ? 'Mengirim...' : 'Kirim'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
