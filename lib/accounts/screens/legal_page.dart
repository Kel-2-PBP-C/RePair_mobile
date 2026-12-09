import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/legal_service.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/accounts/widgets/legal_html.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

/// The web's /terms/ and /privacy/ pages, loaded from Django.
class LegalPage extends StatefulWidget {
  const LegalPage({super.key, required this.service, required this.slug});

  final LegalService service;

  /// 'terms' or 'privacy'.
  final String slug;

  static Route<void> route(LegalService service, String slug) =>
      MaterialPageRoute<void>(
        builder: (_) => LegalPage(service: service, slug: slug),
      );

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  LegalDocument? _document;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final document = await widget.service.document(widget.slug);
      if (mounted) setState(() => _document = document);
    } on AccountApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    return BrandBackdrop(
      child: Column(
        children: [
          SizedBox(height: compact ? 26 : 36),
          RepairBrandLogo(width: compact ? 164 : 200),
          SizedBox(height: compact ? 20 : 24),
          BrandCard(
            padding: compact
                ? const EdgeInsets.symmetric(vertical: 24, horizontal: 18)
                : const EdgeInsets.symmetric(vertical: 36, horizontal: 40),
            child: _content(context, compact),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, bool compact) {
    final isDark = RepairPalette.isDark(context);
    final error = _error;
    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            error,
            textAlign: TextAlign.center,
            style: Brand.text(
              13,
              FontWeight.w600,
              color: isDark ? RepairPalette.darkTextPrimary : Brand.ink,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          BrandButton(onPressed: _load, child: const Text('Coba lagi')),
        ],
      );
    }
    final document = _document;
    if (document == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: CircularProgressIndicator(
            color: RepairPalette.brandGreen(context),
            semanticsLabel: 'Memuat dokumen',
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          document.title,
          textAlign: TextAlign.center,
          style: Brand.text(
            compact ? 26 : 36,
            FontWeight.w800,
            color: isDark
                ? RepairPalette.darkTextPrimary
                : const Color(0xFF4C4541),
            letterSpacing: .6,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 14),
        LegalHtml(
          html: document.html,
          contentWeight: document.slug == 'privacy'
              ? FontWeight.w600
              : FontWeight.w800,
          onOpenDocument: (slug) =>
              Navigator.of(context).push(LegalPage.route(widget.service, slug)),
        ),
        const SizedBox(height: 10),
        Center(
          child: SizedBox(
            width: 200,
            child: BrandButton(
              key: const ValueKey('legal_close'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
          ),
        ),
      ],
    );
  }
}
