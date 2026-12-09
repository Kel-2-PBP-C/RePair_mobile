import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/profile_post_models.dart';
import '../services/profile_post_repository.dart';
import '../theme/profile_post_theme.dart';

/// Opens the filter & sort bottom sheet matching the web sidebar filters.
Future<PostFilterQuery?> showPostFilterSheet(
  BuildContext context, {
  required PostFilterQuery currentFilter,
  required ProfilePostRepository repository,
}) {
  return showModalBottomSheet<PostFilterQuery>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ProfilePostColors.surfaceOf(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _PostFilterSheetBody(
      initialFilter: currentFilter,
      repository: repository,
    ),
  );
}

class _PostFilterSheetBody extends StatefulWidget {
  const _PostFilterSheetBody({
    required this.initialFilter,
    required this.repository,
  });

  final PostFilterQuery initialFilter;
  final ProfilePostRepository repository;

  @override
  State<_PostFilterSheetBody> createState() => _PostFilterSheetBodyState();
}

class _PostFilterSheetBodyState extends State<_PostFilterSheetBody> {
  late final TextEditingController _locationCtrl;
  late String _locationCode;
  late String _locationLabel;
  PostCondition? _condition;
  PostStatus? _status;
  late PostSortOrder _sort;

  Timer? _regionDebounce;
  List<RegionOption> _regionResults = const [];
  bool _loadingRegions = false;

  @override
  void initState() {
    super.initState();
    _locationCode = widget.initialFilter.locationCode;
    _locationLabel = widget.initialFilter.location;
    _locationCtrl = TextEditingController(text: _locationLabel);
    _condition = widget.initialFilter.condition;
    _status = widget.initialFilter.status;
    _sort = widget.initialFilter.sort;
  }

  @override
  void dispose() {
    _regionDebounce?.cancel();
    _locationCtrl.dispose();
    super.dispose();
  }

  void _onLocationChanged(String value) {
    _locationCode = '';
    _locationLabel = value.trim();
    _regionDebounce?.cancel();
    _regionDebounce = Timer(const Duration(milliseconds: 250), () {
      _searchRegions(value.trim());
    });
  }

  Future<void> _searchRegions(String query) async {
    setState(() => _loadingRegions = true);
    try {
      final results = await widget.repository.searchRegions(query);
      if (!mounted) return;
      setState(() {
        _regionResults = results;
        _loadingRegions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _regionResults = const [];
        _loadingRegions = false;
      });
    }
  }

  void _reset() {
    Navigator.of(context).pop(
      PostFilterQuery(query: widget.initialFilter.query),
    );
  }

  void _apply() {
    Navigator.of(context).pop(
      PostFilterQuery(
        query: widget.initialFilter.query,
        locationCode: _locationCode,
        location: _locationLabel,
        condition: _condition,
        status: _status,
        sort: _sort,
        page: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textPrimary = ProfilePostColors.textPrimaryOf(context);
    final textBody = ProfilePostColors.textBodyOf(context);
    final muted = ProfilePostColors.mutedTextOf(context);
    final border = ProfilePostColors.borderOf(context);
    final brandGreen = ProfilePostColors.brandGreenOf(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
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
                Text(
                  'Filter & Urutkan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const Spacer(),
                TextButton(
                  key: const ValueKey('filter_reset_btn'),
                  onPressed: _reset,
                  child: Text(
                    'Reset',
                    style: TextStyle(
                      color: ProfilePostColors.dangerTextOf(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const _SectionLabel('Lokasi'),
            const SizedBox(height: 6),
            TextField(
              key: const ValueKey('filter_location_input'),
              controller: _locationCtrl,
              onChanged: _onLocationChanged,
              onTap: () {
                if (_regionResults.isEmpty) {
                  _searchRegions(_locationCtrl.text.trim());
                }
              },
              style: TextStyle(color: textPrimary, fontSize: 13.5),
              decoration: ProfilePostStyles.filledInput(
                context: context,
                hintText: 'Cari wilayah (mis. Depok)',
                prefixIcon: Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: muted,
                ),
                suffixIcon: _locationCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded, size: 18, color: muted),
                        onPressed: () {
                          setState(() {
                            _locationCtrl.clear();
                            _locationCode = '';
                            _locationLabel = '';
                            _regionResults = const [];
                          });
                        },
                      )
                    : null,
              ),
            ),
            if (_loadingRegions)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(minHeight: 2),
              )
            else if (_regionResults.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 6),
                constraints: const BoxConstraints(maxHeight: 140),
                decoration: BoxDecoration(
                  color: ProfilePostColors.offWhiteOf(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: border),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _regionResults.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: border),
                  itemBuilder: (context, index) {
                    final region = _regionResults[index];
                    return ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      leading: Icon(
                        Icons.place_outlined,
                        size: 16,
                        color: brandGreen,
                      ),
                      title: Text(
                        region.name,
                        style: TextStyle(fontSize: 12.5, color: textPrimary),
                      ),
                      onTap: () {
                        setState(() {
                          _locationCtrl.text = region.name;
                          _locationCode = region.code;
                          _locationLabel = region.name;
                          _regionResults = const [];
                        });
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            const _SectionLabel('Kondisi Barang'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterOptionChip(
                  label: 'Semua kondisi',
                  selected: _condition == null,
                  onTap: () => setState(() => _condition = null),
                ),
                ...PostCondition.values.map(
                  (condition) => _FilterOptionChip(
                    key: ValueKey('filter_condition_${condition.code}'),
                    label: condition.label,
                    selected: _condition == condition,
                    onTap: () => setState(() => _condition = condition),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _SectionLabel('Status Barter'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterOptionChip(
                  label: 'Semua status',
                  selected: _status == null,
                  onTap: () => setState(() => _status = null),
                ),
                ...PostStatus.values.map(
                  (status) => _FilterOptionChip(
                    key: ValueKey('filter_status_${status.code}'),
                    label: status.label,
                    selected: _status == status,
                    onTap: () => setState(() => _status = status),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _SectionLabel('Urutkan'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PostSortOrder.values
                  .map(
                    (sortOrder) => _FilterOptionChip(
                      key: ValueKey('filter_sort_${sortOrder.code}'),
                      label: sortOrder.label,
                      selected: _sort == sortOrder,
                      onTap: () => setState(() => _sort = sortOrder),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textBody,
                      side: BorderSide(color: border),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('filter_apply_btn'),
                    style: ProfilePostStyles.primaryButton(context: context),
                    onPressed: _apply,
                    child: const Text('Terapkan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: ProfilePostColors.textBodyOf(context),
      ),
    );
  }
}

class _FilterOptionChip extends StatelessWidget {
  const _FilterOptionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? ProfilePostColors.brandFillOf(context)
              : ProfilePostColors.inputFillOf(context),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected
                ? ProfilePostColors.white
                : ProfilePostColors.textBodyOf(context),
          ),
        ),
      ),
    );
  }
}
