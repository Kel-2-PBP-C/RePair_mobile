import 'package:flutter/gestures.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:url_launcher/url_launcher.dart';

/// Renders the web's legal page body with the `.brand-legal-*` styles.
///
/// Only the tags those templates use are supported: paragraphs, headings,
/// sections, `<strong>`, `<code>`, `<time>` and links.
class LegalHtml extends StatefulWidget {
  const LegalHtml({
    super.key,
    required this.html,
    required this.onOpenDocument,
    this.contentWeight = FontWeight.w800,
  });

  final String html;

  /// Opens another legal document in the app: 'terms' or 'privacy'.
  final ValueChanged<String> onOpenDocument;

  /// The terms page is bold throughout; the privacy page uses 600.
  final FontWeight contentWeight;

  @override
  State<LegalHtml> createState() => _LegalHtmlState();
}

class _LegalHtmlState extends State<LegalHtml> {
  static const _ink = Color(0xFF4C4541);
  final _links = <String, TapGestureRecognizer>{};

  @override
  void dispose() {
    for (final recognizer in _links.values) {
      recognizer.dispose();
    }
    super.dispose();
  }

  TapGestureRecognizer _linkTo(String href) =>
      _links[href] ??= TapGestureRecognizer()..onTap = () => _open(href);

  void _open(String href) {
    // Link internal web (/terms/, /privacy/) dibuka sebagai halaman app.
    if (href.startsWith('/')) {
      final slug = switch (Uri.parse(href).path) {
        '/privacy/' => 'privacy',
        '/terms/' => 'terms',
        _ => null,
      };
      if (slug != null) widget.onOpenDocument(slug);
      return;
    }
    launchUrl(Uri.parse(href), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    final blocks = <Widget>[];
    for (final node in html_parser.parseFragment(widget.html).nodes) {
      _addBlocks(node, blocks, compact);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: blocks,
    );
  }

  void _addBlocks(dom.Node node, List<Widget> blocks, bool compact) {
    if (node is! dom.Element) return;
    switch (node.localName) {
      case 'p':
        final classes = node.classes;
        final (style, align, gap) = classes.contains('brand-legal-meta')
            ? (
                _style(compact ? 12 : 14, FontWeight.w800),
                TextAlign.center,
                compact ? 18.0 : 24.0,
              )
            : classes.contains('brand-legal-intro')
            ? (
                _style(compact ? 14 : 16, FontWeight.w800),
                TextAlign.center,
                26.0,
              )
            : (
                _style(compact ? 14 : 16, widget.contentWeight),
                TextAlign.start,
                18.0,
              );
        blocks.add(_paragraph(node, style, align, bottom: gap));
      case 'h2':
        blocks.add(
          _paragraph(
            node,
            _style(compact ? 18 : 20, FontWeight.w800, height: 1.4),
            TextAlign.start,
            top: 10,
            bottom: 12,
          ),
        );
      default:
        for (final child in node.nodes) {
          _addBlocks(child, blocks, compact);
        }
    }
  }

  Widget _paragraph(
    dom.Element element,
    TextStyle style,
    TextAlign align, {
    double top = 0,
    required double bottom,
  }) {
    final spans = <TextSpan>[];
    _addSpans(element, style, spans);
    // HTML menggabungkan spasi; buang spasi di awal dan akhir paragraf.
    if (spans.isNotEmpty) {
      spans.first = _withText(spans.first, spans.first.text!.trimLeft());
      spans.last = _withText(spans.last, spans.last.text!.trimRight());
    }
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: bottom),
      child: Text.rich(TextSpan(children: spans), textAlign: align),
    );
  }

  void _addSpans(
    dom.Node node,
    TextStyle style,
    List<TextSpan> spans, {
    String? href,
  }) {
    if (node is dom.Text) {
      final text = node.text.replaceAll(RegExp(r'\s+'), ' ');
      if (text.isEmpty) return;
      spans.add(
        TextSpan(
          text: text,
          style: style,
          recognizer: href == null ? null : _linkTo(href),
        ),
      );
      return;
    }
    if (node is! dom.Element) return;
    var childStyle = style;
    var childHref = href;
    switch (node.localName) {
      case 'strong' || 'b':
        childStyle = style.copyWith(
          fontWeight: FontWeight.w800,
          fontVariations: [FontVariation.weight(800)],
        );
      case 'code':
        childStyle = style.copyWith(
          fontFamily: 'monospace',
          fontFamilyFallback: const ['Courier New'],
        );
      case 'a':
        childHref = node.attributes['href'];
        childStyle = style.copyWith(
          color: Brand.greenDark,
          decoration: TextDecoration.underline,
        );
      case 'br':
        spans.add(TextSpan(text: '\n', style: style));
        return;
    }
    for (final child in node.nodes) {
      _addSpans(child, childStyle, spans, href: childHref);
    }
  }

  static TextSpan _withText(TextSpan span, String text) =>
      TextSpan(text: text, style: span.style, recognizer: span.recognizer);

  static TextStyle _style(
    double size,
    FontWeight weight, {
    double height = 1.458,
  }) =>
      Brand.text(size, weight, color: _ink, letterSpacing: .6, height: height);
}
