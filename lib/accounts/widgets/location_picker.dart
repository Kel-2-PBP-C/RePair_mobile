import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/region_service.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

/// The web's `.brand-location-picker`: a text field with a chevron that opens
/// BogorTech cities from Django. Typing searches; a typed place is also fine.
class LocationPicker extends StatefulWidget {
  const LocationPicker({
    super.key,
    required this.service,
    required this.controller,
    required this.onCodeChanged,
    this.validator,
    this.decoration,
    this.style,
  });

  final RegionService service;

  /// Holds the location label shown in the field.
  final TextEditingController controller;

  /// The chosen city code, or '' once the user types the location by hand.
  final ValueChanged<String> onCodeChanged;
  final FormFieldValidator<String>? validator;

  /// Field look; defaults to Lengkapi Profil's `.brand-profile-field input`.
  /// The chevron is added as its prefix icon.
  final InputDecoration? decoration;
  final TextStyle? style;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  static const _typeYourself = 'Kamu tetap bisa mengetik lokasi sendiri.';

  final _link = LayerLink();
  final _portal = OverlayPortalController();
  final _focus = FocusNode();
  final _group = Object();
  final _cache = <String, List<RegionOption>>{};
  Timer? _debounce;
  List<RegionOption> _results = const [];
  String _status = '';
  bool _hasCode = false;
  int _revision = 0;
  double _width = 0;

  bool get _open => _portal.isShowing;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus && !_open) _openWithResults();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _openWithResults() {
    setState(_portal.show);
    // Seperti web: setelah memilih kota, daftar dibuka dari awal.
    _search(_hasCode ? '' : widget.controller.text.trim());
  }

  void _close() {
    _debounce?.cancel();
    _revision++;
    if (_open) setState(_portal.hide);
  }

  void _toggle() => _open ? _close() : _openWithResults();

  void _onTyped(String text) {
    // Teks yang diubah sendiri tidak lagi cocok dengan kode kota yang dipilih.
    if (_hasCode) {
      _hasCode = false;
      widget.onCodeChanged('');
    }
    if (!_open) setState(_portal.show);
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => _search(text.trim()),
    );
  }

  Future<void> _search(String query) async {
    final revision = ++_revision;
    final cached = _cache[query];
    if (cached != null) return _show(cached);
    setState(() {
      _results = const [];
      _status = 'Mencari kota…';
    });
    try {
      final results = await widget.service.searchRegions(query);
      if (!mounted || revision != _revision) return;
      _cache[query] = results;
      _show(results);
    } on AccountApiException catch (error) {
      if (!mounted || revision != _revision) return;
      setState(() {
        _results = const [];
        _status = '${error.message} $_typeYourself';
      });
    }
  }

  void _show(List<RegionOption> results) {
    setState(() {
      _results = results;
      _status = results.isEmpty ? 'Kota tidak ditemukan. $_typeYourself' : '';
    });
  }

  void _select(RegionOption option) {
    widget.controller.value = TextEditingValue(
      text: option.label,
      selection: TextSelection.collapsed(offset: option.label.length),
    );
    _hasCode = true;
    widget.onCodeChanged(option.code);
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    final isDark = RepairPalette.isDark(context);
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => Positioned(
        width: _width,
        child: CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomLeft,
          offset: const Offset(0, 6),
          child: TapRegion(groupId: _group, child: _popup(context, compact)),
        ),
      ),
      child: CompositedTransformTarget(
        link: _link,
        child: LayoutBuilder(
          builder: (context, constraints) {
            _width = constraints.maxWidth;
            return TapRegion(
              groupId: _group,
              onTapOutside: (_) => _close(),
              child: TextFormField(
                controller: widget.controller,
                focusNode: _focus,
                groupId: _group,
                validator: widget.validator,
                onChanged: _onTyped,
                textInputAction: TextInputAction.next,
                style:
                    widget.style ??
                    Brand.text(
                      compact ? 13 : 14,
                      FontWeight.w400,
                      color: isDark
                          ? RepairPalette.darkTextPrimary
                          : Brand.profileInk,
                    ),
                cursorColor: RepairPalette.brandGreen(context),
                decoration:
                    (widget.decoration ??
                            Brand.profileInput(
                              compact: compact,
                              context: context,
                            ))
                        .copyWith(
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 38,
                          ),
                          prefixIcon: IconButton(
                            key: const ValueKey('location_toggle'),
                            tooltip: _open
                                ? 'Sembunyikan pilihan kota'
                                : 'Tampilkan pilihan kota',
                            onPressed: _toggle,
                            icon: AnimatedRotation(
                              turns: _open ? .5 : 0,
                              duration: const Duration(milliseconds: 150),
                              child: Image.asset(
                                'assets/images/chevron_down.png',
                                width: 24,
                                height: 24,
                                color: isDark
                                    ? RepairPalette.darkTextMuted
                                    : null,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                        ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// `.brand-location-popup`: the floating list of cities under the field.
  Widget _popup(BuildContext context, bool compact) {
    final maxHeight = math.min(260.0, MediaQuery.sizeOf(context).height * .4);
    final isDark = RepairPalette.isDark(context);
    return Container(
      key: const ValueKey('location_options'),
      decoration: BoxDecoration(
        color: isDark ? RepairPalette.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? RepairPalette.darkBorder : Brand.profileBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? const Color(0x66000000)
                : const Color(0x26133C22),
            offset: const Offset(0, 4),
            blurRadius: 14,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(4),
              children: [
                for (final option in _results)
                  InkWell(
                    onTap: () => _select(option),
                    borderRadius: BorderRadius.circular(4),
                    hoverColor: isDark
                        ? RepairPalette.darkAccentSoft
                        : Brand.optionSelected,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(
                        option.label,
                        style: Brand.text(
                          13,
                          FontWeight.w400,
                          color: isDark
                              ? RepairPalette.darkTextPrimary
                              : Brand.profileInk,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                if (_status.isNotEmpty)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(
                        _status,
                        style: Brand.text(
                          12,
                          FontWeight.w400,
                          color: isDark
                              ? RepairPalette.darkTextMuted
                              : const Color(0xFF615B57),
                          height: 1.6,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
