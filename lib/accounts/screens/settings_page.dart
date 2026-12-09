import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/models/account_settings.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/region_service.dart';
import 'package:repair_mobile/accounts/services/settings_service.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/accounts/widgets/location_picker.dart';
import 'package:repair_mobile/profile-post/theme/profile_post_theme.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

/// Palette for Profil & Pengaturan: Profile Post's colors ([ProfilePostColors])
/// in light mode, so it looks like the Posts tab next to it, and the Emerald
/// Pine dark theme.
class _SettingsPalette {
  const _SettingsPalette({
    required this.isDark,
    required this.scaffold,
    required this.card,
    required this.inputFill,
    required this.ink,
    required this.muted,
    required this.line,
    required this.field,
    required this.focus,
    required this.invalid,
    required this.formError,
    required this.soft,
    required this.softInk,
    required this.avatar,
    required this.leaf,
    required this.chipLine,
    required this.chipInk,
    required this.chipOnLine,
    required this.chipOn,
    required this.chipHover,
    required this.marker,
    required this.dangerLine,
    required this.dangerSoft,
    required this.dangerHover,
    required this.dangerButton,
    required this.dangerButtonLine,
    required this.messageLine,
    required this.reauthHint,
    required this.hint,
    required this.checkboxBorder,
  });

  final bool isDark;
  final Color scaffold;
  final Color card;
  final Color inputFill;
  final Color ink;
  final Color muted;
  final Color line;
  final Color field;
  final Color focus;
  final Color invalid;
  final Color formError;
  final Color soft;
  final Color softInk;
  final Color avatar;
  final Color leaf;
  final Color chipLine;
  final Color chipInk;
  final Color chipOnLine;
  final Color chipOn;
  final Color chipHover;
  final Color marker;
  final Color dangerLine;
  final Color dangerSoft;
  final Color dangerHover;
  final Color dangerButton;
  final Color dangerButtonLine;
  final Color messageLine;
  final Color reauthHint;
  final Color hint;
  final Color checkboxBorder;

  static const light = _SettingsPalette(
    isDark: false,
    scaffold: ProfilePostColors.pageBackground,
    card: ProfilePostColors.white,
    inputFill: ProfilePostColors.inputFill,
    ink: ProfilePostColors.black,
    muted: ProfilePostColors.mutedGrey,
    line: ProfilePostColors.borderLight,
    field: ProfilePostColors.borderLight,
    focus: ProfilePostColors.brandGreen,
    invalid: ProfilePostColors.dangerRed,
    formError: ProfilePostColors.dangerRed,
    soft: ProfilePostColors.pageBackground,
    softInk: ProfilePostColors.textBody,
    avatar: ProfilePostColors.white,
    leaf: ProfilePostColors.brandGreen,
    chipLine: ProfilePostColors.borderLight,
    chipInk: ProfilePostColors.textBody,
    chipOnLine: ProfilePostColors.successBadgeBg,
    chipOn: ProfilePostColors.brandGreenSoft,
    chipHover: Color(0xFFF5F7F2),
    marker: ProfilePostColors.brandGreen,
    dangerLine: ProfilePostColors.dangerRedSoft,
    dangerSoft: Color(0xFFFDF2F2),
    dangerHover: Color(0xFFFBE4E4),
    dangerButton: ProfilePostColors.dangerRed,
    dangerButtonLine: Color(0xFFB00000),
    messageLine: ProfilePostColors.successBadgeBg,
    reauthHint: ProfilePostColors.negotiatingAmber,
    hint: ProfilePostColors.mutedGrey,
    checkboxBorder: Color(0xFF767676),
  );

  static const dark = _SettingsPalette(
    isDark: true,
    scaffold: RepairPalette.darkScaffold,
    card: RepairPalette.darkSurface,
    inputFill: RepairPalette.darkInputFill,
    ink: RepairPalette.darkTextPrimary,
    muted: RepairPalette.darkTextMuted,
    line: RepairPalette.darkBorder,
    field: RepairPalette.darkBorder,
    focus: RepairPalette.darkAccentGreen,
    invalid: RepairPalette.darkDangerText,
    formError: RepairPalette.darkDangerText,
    soft: RepairPalette.darkSurfaceElevated,
    softInk: RepairPalette.darkTextBody,
    avatar: RepairPalette.darkAccentSoft,
    leaf: RepairPalette.darkAccentGreen,
    chipLine: RepairPalette.darkBorder,
    chipInk: RepairPalette.darkTextBody,
    chipOnLine: Color(0xFF2D6A45),
    chipOn: RepairPalette.darkAccentSoft,
    chipHover: Color(0xFF24342B),
    marker: RepairPalette.darkAccentGreen,
    dangerLine: RepairPalette.darkDangerLine,
    dangerSoft: RepairPalette.darkDangerSoft,
    dangerHover: Color(0xFF521D20),
    dangerButton: RepairPalette.darkDangerFill,
    dangerButtonLine: Color(0xFFB83B3B),
    messageLine: Color(0xFF2D6A45),
    reauthHint: Color(0xFFE9A08B),
    hint: RepairPalette.darkTextMuted,
    checkboxBorder: RepairPalette.darkTextMuted,
  );

  static _SettingsPalette of(BuildContext context) =>
      RepairPalette.isDark(context) ? dark : light;
}

/// Plus Jakarta Sans at any weight the web uses (650 included).
TextStyle _text(
  double size,
  double weight, {
  Color color = const Color(0xFF244B37),
  double? height,
  double letterSpacing = 0,
}) {
  final step = FontWeight.values[(weight / 100).round().clamp(1, 9) - 1];
  return Brand.text(
    size,
    step,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  ).copyWith(fontVariations: [FontVariation.weight(weight)]);
}

/// Profil & Pengaturan, like the web's `/accounts/profile/`: profile summary,
/// Edit Profil, statistics, favourite categories, Keluar dari Akun, and the
/// Preferensi, Keamanan and Hapus akun sections.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.service,
    required this.accounts,
    required this.regions,
    required this.onSignedOut,
  });

  final SettingsService service;

  /// Ends the session for Keluar dari Akun.
  final AccountService accounts;

  /// BogorTech cities for the Lokasi dropdown while editing.
  final RegionService regions;

  /// Back to Login, with a message for it (after Hapus Akun or an expired
  /// session).
  final ValueChanged<String?> onSignedOut;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

enum _Section { preferences, security, delete }

class _SettingsPageState extends State<SettingsPage> {
  AccountSettings? _settings;
  String? _loadError;
  bool _busy = false;

  // Profil
  bool _editing = false;
  final _usernameFocus = FocusNode();
  final _username = TextEditingController();
  final _location = TextEditingController();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _birthDate = TextEditingController();
  final _socialContact = TextEditingController();
  String _domicileCode = '';
  final Set<String> _categories = {};
  String? _profileError;
  String? _profileNotice;
  String? _logoutError;

  // Pengaturan tambahan
  final Set<_Section> _open = {};
  bool _emailNotifications = true;
  bool _profileVisibility = true;
  String _language = 'id';
  String? _preferencesError;
  String? _preferencesNotice;
  final _oldPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmation = TextEditingController();
  String? _passwordError;
  String? _passwordNotice;
  final _deletePassword = TextEditingController();
  bool _deleteConfirmed = false;
  String? _deleteError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _usernameFocus.dispose();
    for (final controller in [
      _username,
      _location,
      _fullName,
      _email,
      _birthDate,
      _socialContact,
      _oldPassword,
      _newPassword,
      _confirmation,
      _deletePassword,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final settings = await widget.service.getSettings();
      if (mounted) setState(() => _show(settings));
    } on AccountApiException catch (error) {
      if (!mounted) return;
      if (error.sessionExpired) return widget.onSignedOut(error.message);
      setState(() => _loadError = error.message);
    }
  }

  /// Puts fresh data from Django on the page, like the web after a redirect.
  void _show(AccountSettings settings) {
    _settings = settings;
    _resetProfileForm();
    _emailNotifications = settings.emailNotifications;
    _profileVisibility = settings.profileVisibility;
    _language = settings.language;
  }

  void _resetProfileForm() {
    final settings = _settings!;
    _username.text = settings.username;
    _location.text = settings.domicile;
    _domicileCode = settings.domicileCode;
    _fullName.text = settings.fullName;
    _email.text = settings.email;
    _birthDate.text = settings.birthDate;
    _socialContact.text = settings.socialContact;
    _categories
      ..clear()
      ..addAll(settings.preferredCategories);
  }

  void _clearMessages() {
    _profileError = _profileNotice = _logoutError = null;
    _preferencesError = _preferencesNotice = null;
    _passwordError = _passwordNotice = _deleteError = null;
  }

  /// Runs one request; Django's error goes to [onError] for its section.
  Future<void> _run(
    Future<void> Function() request,
    void Function(String message) onError,
  ) async {
    if (_busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _clearMessages();
    });
    try {
      await request();
    } on AccountApiException catch (error) {
      if (!mounted) return;
      if (error.sessionExpired) return widget.onSignedOut(error.message);
      setState(() => onError(error.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startEditing() {
    if (_editing) return;
    setState(() {
      _clearMessages();
      _editing = true;
    });
    _usernameFocus.requestFocus();
  }

  /// Batal: back to the saved values, like the web's snapshot restore.
  void _cancelEditing() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _resetProfileForm();
      _profileError = null;
      _editing = false;
    });
  }

  Future<void> _saveProfile() => _run(() async {
    final update = await widget.service.saveProfile(
      username: _username.text.trim(),
      fullName: _fullName.text.trim(),
      email: _email.text.trim(),
      domicile: _location.text.trim(),
      domicileCode: _domicileCode,
      categories: [
        for (final (value, _) in profileCategories)
          if (_categories.contains(value)) value,
      ],
      birthDate: _birthDate.text.trim(),
      socialContact: _socialContact.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _editing = false;
      _show(update.settings);
      _profileNotice = update.message;
    });
  }, (message) => _profileError = message);

  Future<void> _savePreferences() => _run(() async {
    final update = await widget.service.savePreferences(
      emailNotifications: _emailNotifications,
      profileVisibility: _profileVisibility,
      language: _language,
    );
    if (!mounted) return;
    setState(() {
      _settings = update.settings;
      _preferencesNotice = update.message;
    });
  }, (message) => _preferencesError = message);

  Future<void> _changePassword() => _run(() async {
    final update = await widget.service.changePassword(
      oldPassword: _oldPassword.text,
      newPassword: _newPassword.text,
      confirmation: _confirmation.text,
    );
    if (!mounted) return;
    setState(() {
      _settings = update.settings;
      _oldPassword.clear();
      _newPassword.clear();
      _confirmation.clear();
      _passwordNotice = update.message;
    });
  }, (message) => _passwordError = message);

  Future<void> _deleteAccount() async {
    final withGoogle = _settings!.deleteRequiresGoogle;
    final problem = !withGoogle && _deletePassword.text.isEmpty
        ? 'Masukkan password saat ini.'
        : !_deleteConfirmed
        ? 'Centang konfirmasi untuk menghapus akun.'
        : null;
    if (problem != null) {
      setState(() => _deleteError = problem);
      return;
    }
    await _run(() async {
      final message = await widget.service.deleteAccount(
        password: withGoogle ? null : _deletePassword.text,
      );
      // Null berarti pemilih akun Google ditutup; akun tetap ada.
      if (message != null && mounted) widget.onSignedOut(message);
    }, (message) => _deleteError = message);
  }

  Future<void> _logout() => _run(() async {
    await widget.accounts.logout();
    if (mounted) widget.onSignedOut(null);
  }, (message) => _logoutError = message);

  Future<void> _pickBirthDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final current = DateTime.tryParse(_birthDate.text.trim());
    final picked = await showDatePicker(
      context: context,
      initialDate: current != null && !current.isAfter(today)
          ? current
          : DateTime(today.year - 20),
      firstDate: DateTime(1900),
      lastDate: today,
    );
    if (picked == null) return;
    String two(int value) => value.toString().padLeft(2, '0');
    _birthDate.text = '${picked.year}-${two(picked.month)}-${two(picked.day)}';
  }

  void _toggleSection(_Section section) => setState(
    () => _open.contains(section) ? _open.remove(section) : _open.add(section),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = _SettingsPalette.of(context);
    final settings = _settings;
    final Widget body;
    if (settings != null) {
      body = _page(context, settings);
    } else if (_loadError != null) {
      body = SafeArea(
        bottom: false,
        child: _LoadError(message: _loadError!, onRetry: _load),
      );
    } else {
      body = Center(
        child: CircularProgressIndicator(
          color: palette.leaf,
          semanticsLabel: 'Memuat Profil & Pengaturan',
        ),
      );
    }

    return Theme(
      // Date picker dan dropdown memakai warna RePair, bukan ungu bawaan.
      data: theme.copyWith(
        colorScheme: palette.isDark
            ? ColorScheme.fromSeed(
                seedColor: palette.leaf,
                brightness: Brightness.dark,
                primary: palette.leaf,
                onPrimary: const Color(0xFF081B10),
                surface: palette.card,
                onSurface: palette.ink,
              )
            : ColorScheme.fromSeed(
                seedColor: ProfilePostColors.brandGreen,
                primary: ProfilePostColors.brandGreen,
                surface: Colors.white,
              ),
        textTheme: theme.textTheme.apply(
          fontFamily: Brand.fontFamily,
          bodyColor: palette.ink,
          displayColor: palette.ink,
        ),
      ),
      child: Scaffold(
        key: const ValueKey('settings_page'),
        // Latar abu-abu muda seperti Profile Post; banner hijau di atas ikut
        // terlihat di balik header bersama, sama seperti halaman Posts.
        backgroundColor: palette.scaffold,
        body: Stack(
          children: [
            ExcludeFocus(excluding: _busy, child: body),
            if (_busy) ...[
              ModalBarrier(
                dismissible: false,
                color: palette.isDark ? Colors.black54 : Colors.white54,
              ),
              Center(
                child: CircularProgressIndicator(
                  color: palette.leaf,
                  semanticsLabel: 'Memproses permintaan',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _page(BuildContext context, AccountSettings settings) {
    final palette = _SettingsPalette.of(context);
    final compact = Brand.isCompact(context);
    final profileCard = _profileCard(settings, compact);
    final activityCard = _activityCard(settings, compact);

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProfileBanner(settings: settings),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding: compact
                    ? const EdgeInsets.fromLTRB(16, 16, 16, 0)
                    : const EdgeInsets.fromLTRB(32, 20, 32, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Profil & Pengaturan',
                      style: _text(16.5, 700, color: palette.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelola data diri, kategori favorit, dan keamanan akunmu.',
                      style: _text(
                        12.5,
                        400,
                        color: palette.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (compact) ...[
                      profileCard,
                      const SizedBox(height: 12),
                      activityCard,
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 86, child: profileCard),
                          const SizedBox(width: 16),
                          Expanded(flex: 114, child: activityCard),
                        ],
                      ),
                    const SizedBox(height: 16),
                    ..._additionalSettings(settings, compact),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// `.settings-profile-card`: Username and Lokasi, plus the other profile
  /// fields while editing. Name, email and avatar sit in [_ProfileBanner].
  Widget _profileCard(AccountSettings settings, bool compact) {
    final palette = _SettingsPalette.of(context);
    final gap = SizedBox(height: compact ? 16 : 18);

    return _Card(
      padding: compact
          ? const EdgeInsets.fromLTRB(16, 16, 16, 20)
          : const EdgeInsets.fromLTRB(22, 22, 22, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Data Profil', style: _text(15, 700, color: palette.ink)),
          const SizedBox(height: 14),
          if (_profileError != null) ...[
            _FormError(_profileError!),
            const SizedBox(height: 12),
          ],
          _Field(
            label: 'Username',
            child: _Input(
              fieldKey: const ValueKey('settings_username'),
              controller: _username,
              focusNode: _usernameFocus,
              readOnly: !_editing,
              autofillHints: const [AutofillHints.username],
            ),
          ),
          gap,
          _Field(
            label: 'Lokasi',
            child: _editing
                ? LocationPicker(
                    key: const ValueKey('settings_location'),
                    service: widget.regions,
                    controller: _location,
                    onCodeChanged: (code) => _domicileCode = code,
                    decoration: _Input.decoration(palette),
                    style: _Input.textStyle(palette),
                  )
                // Seperti web: menyentuh Lokasi membuka mode edit.
                : _Input(
                    fieldKey: const ValueKey('settings_location'),
                    controller: _location,
                    readOnly: true,
                    onTap: _startEditing,
                  ),
          ),
          if (_editing) ...[
            gap,
            _Field(
              label: 'Nama lengkap',
              required: true,
              child: _Input(
                fieldKey: const ValueKey('settings_full_name'),
                controller: _fullName,
                autofillHints: const [AutofillHints.name],
              ),
            ),
            gap,
            _Field(
              label: 'Email',
              required: true,
              help: settings.isGoogleAccount
                  ? const [
                      'Email terverifikasi dari akun Google dan tidak dapat '
                          'diubah di sini.',
                    ]
                  : const [],
              child: _Input(
                fieldKey: const ValueKey('settings_email'),
                controller: _email,
                enabled: !settings.isGoogleAccount,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
            ),
            gap,
            _Field(
              label: 'Tanggal lahir',
              required: true,
              child: _Input(
                fieldKey: const ValueKey('settings_birth_date'),
                controller: _birthDate,
                hintText: 'YYYY-MM-DD',
                keyboardType: TextInputType.datetime,
                suffixIcon: IconButton(
                  tooltip: 'Pilih tanggal',
                  onPressed: _pickBirthDate,
                  color: palette.softInk,
                  icon: const Icon(Icons.calendar_today_outlined, size: 19),
                ),
              ),
            ),
            gap,
            _Field(
              label: 'Kontak pilihan',
              help: const [
                'Opsional. Isi kontak yang Anda pilih, misalnya WhatsApp, '
                    'LINE, atau username media sosial.',
              ],
              child: _Input(
                fieldKey: const ValueKey('settings_social_contact'),
                controller: _socialContact,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// `.settings-preferences-card`: statistics, categories, Edit Profil and
  /// Keluar dari Akun.
  Widget _activityCard(AccountSettings settings, bool compact) {
    final items = settings.itemsExchanged;
    final reputation = settings.reputationPercent;
    final buttonWidth = math.min(270.0, MediaQuery.sizeOf(context).width);

    return _Card(
      padding: compact
          ? const EdgeInsets.fromLTRB(16, 16, 16, 20)
          : const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Stat(
                  label: 'Barang Ditukar',
                  value: items?.toString(),
                  compact: compact,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _Stat(
                  label: 'Reputasi',
                  value: reputation == null ? null : '$reputation%',
                  compact: compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (value, label) in profileCategories)
                  _CategoryChip(
                    value: value,
                    label: label,
                    selected: _categories.contains(value),
                    compact: compact,
                    // Kategori hanya bisa dipilih saat Edit Profil.
                    onTap: _editing
                        ? () => setState(
                            () => _categories.contains(value)
                                ? _categories.remove(value)
                                : _categories.add(value),
                          )
                        : null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          if (!_editing)
            SizedBox(
              width: buttonWidth,
              child: BrandButton(
                key: const ValueKey('settings_edit'),
                onPressed: _startEditing,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SvgIcon(_SvgIcon.pencil, size: 18, viewBox: 24, stroke: 2),
                    SizedBox(width: 8),
                    Text('Edit Profil'),
                  ],
                ),
              ),
            )
          else ...[
            SizedBox(
              width: buttonWidth,
              child: BrandButton(
                key: const ValueKey('settings_save'),
                onPressed: _saveProfile,
                child: const Text('Simpan Profil'),
              ),
            ),
            const SizedBox(height: 10),
            _PlainLink(
              key: const ValueKey('settings_cancel'),
              label: 'Batal',
              onTap: _cancelEditing,
            ),
          ],
          if (_profileNotice != null) ...[
            const SizedBox(height: 14),
            _Notice(_profileNotice!),
          ],
          SizedBox(height: compact ? 18 : 14),
          _LogoutButton(key: const ValueKey('account_logout'), onTap: _logout),
          if (_logoutError != null) ...[
            const SizedBox(height: 10),
            _FormError(_logoutError!, center: true),
          ],
        ],
      ),
    );
  }

  /// `.settings-additional`: the three expandable `<details>` sections.
  List<Widget> _additionalSettings(AccountSettings settings, bool compact) {
    final gap = SizedBox(height: compact ? 10 : 12);
    return [
      _Details(
        title: 'Preferensi',
        open: _open.contains(_Section.preferences),
        onToggle: () => _toggleSection(_Section.preferences),
        compact: compact,
        child: _preferences(compact),
      ),
      gap,
      _Details(
        title: 'Keamanan',
        open: _open.contains(_Section.security),
        onToggle: () => _toggleSection(_Section.security),
        compact: compact,
        child: _security(settings, compact),
      ),
      gap,
      _Details(
        title: 'Hapus akun',
        danger: true,
        open: _open.contains(_Section.delete),
        onToggle: () => _toggleSection(_Section.delete),
        compact: compact,
        child: _delete(settings, compact),
      ),
    ];
  }

  Widget _preferences(bool compact) {
    final palette = _SettingsPalette.of(context);
    final inputStyle = _Input.textStyle(palette);
    return _AccountForm(
      intro: 'Sesuaikan notifikasi, privasi profil, dan bahasa aplikasi.',
      compact: compact,
      children: [
        _CheckboxField(
          key: const ValueKey('pref_email_notifications'),
          label: 'Notifikasi email',
          value: _emailNotifications,
          onChanged: (value) => setState(() => _emailNotifications = value),
        ),
        _CheckboxField(
          key: const ValueKey('pref_profile_visibility'),
          label: 'Profil dapat dilihat pengguna lain',
          value: _profileVisibility,
          onChanged: (value) => setState(() => _profileVisibility = value),
        ),
        _Field(
          label: 'Bahasa',
          required: true,
          child: DropdownButtonFormField<String>(
            key: const ValueKey('pref_language'),
            initialValue: _language,
            onChanged: (value) {
              if (value != null) setState(() => _language = value);
            },
            items: [
              for (final (value, label) in const [
                ('id', 'Bahasa Indonesia'),
                ('en', 'English'),
              ])
                DropdownMenuItem(
                  value: value,
                  child: Text(label, style: inputStyle),
                ),
            ],
            style: inputStyle,
            dropdownColor: palette.card,
            borderRadius: BorderRadius.circular(10),
            iconEnabledColor: palette.softInk,
            decoration: _Input.decoration(palette, radius: 10),
          ),
        ),
        if (_preferencesError != null) _FormError(_preferencesError!),
        if (_preferencesNotice != null) _Notice(_preferencesNotice!),
        _FormButton(
          buttonKey: const ValueKey('pref_save'),
          label: 'Simpan Preferensi',
          compact: compact,
          onPressed: _savePreferences,
        ),
      ],
    );
  }

  Widget _security(AccountSettings settings, bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (settings.isGoogleAccount) ...[
          const _Heading('Akun Google'),
          const _Muted(
            'Akunmu terhubung dengan Google. Gunakan username dan password '
            'RePair setelah verifikasi Google.',
          ),
          if (settings.deleteRequiresGoogle) ...[
            const SizedBox(height: 8),
            const _Muted(
              'Verifikasi ulang akun Google diperlukan sebelum menghapus akun '
              'RePair.',
            ),
          ],
          if (settings.canChangePassword) const SizedBox(height: 20),
        ],
        if (settings.canChangePassword) ...[
          const _Heading('Ubah kata sandi RePair'),
          _AccountForm(
            intro:
                'Masukkan kata sandi saat ini sebelum membuat kata sandi baru.',
            compact: compact,
            children: [
              _Field(
                label: 'Old password',
                required: true,
                child: _Input(
                  fieldKey: const ValueKey('password_old'),
                  controller: _oldPassword,
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                ),
              ),
              _Field(
                label: 'New password',
                required: true,
                help: settings.passwordHelp,
                helpAsList: true,
                child: _Input(
                  fieldKey: const ValueKey('password_new'),
                  controller: _newPassword,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                ),
              ),
              _Field(
                label: 'New password confirmation',
                required: true,
                help: const [
                  'Enter the same password as before, for verification.',
                ],
                child: _Input(
                  fieldKey: const ValueKey('password_confirm'),
                  controller: _confirmation,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                ),
              ),
              if (_passwordError != null) _FormError(_passwordError!),
              if (_passwordNotice != null) _Notice(_passwordNotice!),
              _FormButton(
                buttonKey: const ValueKey('password_save'),
                label: 'Ubah Kata Sandi',
                compact: compact,
                onPressed: _changePassword,
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _delete(AccountSettings settings, bool compact) {
    return _AccountForm(
      intro:
          'Akun, profil, postingan barang, dan semua data milikmu akan dihapus '
          'permanen dan tidak dapat dipulihkan. Kamu akan keluar dari semua '
          'perangkat. Setelahnya, kamu dapat mendaftar lagi dengan email dan '
          'akun Google yang sama.',
      hint: settings.deleteRequiresGoogle
          ? 'Setelah menekan Hapus Akun, pilih lagi akun Google ini untuk '
                'verifikasi ulang.'
          : null,
      compact: compact,
      children: [
        if (!settings.deleteRequiresGoogle)
          _Field(
            label: 'Password saat ini',
            required: true,
            child: _Input(
              fieldKey: const ValueKey('delete_password'),
              controller: _deletePassword,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
            ),
          ),
        _CheckboxField(
          key: const ValueKey('delete_confirm'),
          label:
              'Saya memahami bahwa akun, profil, dan semua data milik saya akan '
              'dihapus permanen dan tidak dapat dipulihkan.',
          value: _deleteConfirmed,
          onChanged: (value) => setState(() {
            _deleteConfirmed = value;
            _deleteError = null;
          }),
        ),
        if (_deleteError != null) _FormError(_deleteError!),
        _FormButton(
          buttonKey: const ValueKey('delete_submit'),
          label: 'Hapus Akun',
          compact: compact,
          danger: true,
          onPressed: _deleteAccount,
        ),
      ],
    );
  }
}

/// White card like Profile Post's form card: rounded, soft black shadow
/// (dark Emerald Pine surface in dark mode).
class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    required this.padding,
    this.radius = 16,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? palette.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: palette.isDark ? 0.35 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Green banner like Profile Post's `ProfileBanner`: avatar with initials,
/// name, @username, email and the domicile (daerah). Like Profile Post it
/// reaches up behind the app's shared header.
class _ProfileBanner extends StatelessWidget {
  const _ProfileBanner({required this.settings});

  final AccountSettings settings;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    final initials = settings.initials.isNotEmpty
        ? settings.initials
        : settings.username
              .substring(0, math.min(2, settings.username.length))
              .toUpperCase();
    final soft = Colors.white.withValues(alpha: 0.9);
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      key: const ValueKey('settings_banner'),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: ProfilePostColors.bannerGradientOf(context),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 16 + topInset, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: palette.isDark
                          ? palette.card
                          : ProfilePostColors.white,
                      child: ExcludeSemantics(
                        child: Text(
                          initials,
                          style: _text(18, 800, color: palette.leaf),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            settings.fullName.isNotEmpty
                                ? settings.fullName
                                : settings.username,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _text(17, 700, color: Colors.white),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '@${settings.username}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _text(12.5, 500, color: Colors.white),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            settings.email.isNotEmpty
                                ? settings.email
                                : 'Email belum diisi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _text(12, 400, color: soft),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 13, color: soft),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        settings.domicile.isNotEmpty
                            ? settings.domicile
                            : 'Lokasi belum diisi',
                        key: const ValueKey('settings_banner_location'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text(11.5, 500, color: soft),
                      ),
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

/// `.settings-field`: a label, the input, then help text.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.required = false,
    this.help = const [],
    this.helpAsList = false,
  });

  final String label;
  final Widget child;

  /// Adds the web's `*` after required labels.
  final bool required;
  final List<String> help;

  /// Django's password rules are a bulleted list.
  final bool helpAsList;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    final labelStyle = _text(13, 600, color: palette.ink);
    final helpStyle = _text(12, 400, color: palette.muted, height: 1.6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(child: Text(label, style: labelStyle)),
            if (required)
              ExcludeSemantics(child: Text(' *', style: labelStyle)),
          ],
        ),
        const SizedBox(height: 6),
        child,
        if (help.isNotEmpty) const SizedBox(height: 6),
        for (final text in help)
          helpAsList
              ? Padding(
                  padding: const EdgeInsets.only(left: 6, top: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('•  ', style: helpStyle),
                      Expanded(child: Text(text, style: helpStyle)),
                    ],
                  ),
                )
              : Text(text, style: helpStyle),
      ],
    );
  }
}

/// `.settings-field input`: white/dark surface, 46px tall, rounded border.
class _Input extends StatelessWidget {
  const _Input({
    required this.fieldKey,
    required this.controller,
    this.focusNode,
    this.readOnly = false,
    this.enabled = true,
    this.obscureText = false,
    this.onTap,
    this.hintText,
    this.suffixIcon,
    this.keyboardType,
    this.autofillHints,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool readOnly;
  final bool enabled;
  final bool obscureText;
  final VoidCallback? onTap;
  final String? hintText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;

  static TextStyle textStyle(_SettingsPalette palette) =>
      _text(14, 400, color: palette.ink, height: 1.4);

  /// Grey filled input like Profile Post's `ProfilePostStyles.filledInput`.
  static InputDecoration decoration(
    _SettingsPalette palette, {
    double radius = 12,
    String? hintText,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: side,
    );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: palette.inputFill,
      hoverColor: Colors.transparent,
      hintText: hintText,
      hintStyle: _text(13, 400, color: palette.hint),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      suffixIcon: suffixIcon,
      border: border(BorderSide.none),
      enabledBorder: border(BorderSide.none),
      disabledBorder: border(BorderSide.none),
      focusedBorder: border(BorderSide(color: palette.focus, width: 1.5)),
      errorBorder: border(BorderSide(color: palette.invalid, width: 1.2)),
      focusedErrorBorder: border(
        BorderSide(color: palette.invalid, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    final style = textStyle(palette);
    return TextFormField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      readOnly: readOnly,
      enabled: enabled,
      obscureText: obscureText,
      enableSuggestions: !obscureText,
      autocorrect: false,
      onTap: onTap,
      keyboardType: keyboardType,
      autofillHints: readOnly ? null : autofillHints,
      mouseCursor: readOnly ? SystemMouseCursors.basic : null,
      style: enabled ? style : style.copyWith(color: palette.softInk),
      cursorColor: palette.leaf,
      decoration: decoration(
        palette,
        hintText: hintText,
        suffixIcon: suffixIcon,
      ).copyWith(fillColor: enabled ? palette.inputFill : palette.soft),
    );
  }
}

/// `.settings-stat`: a number (or a dash) above its label.
class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.compact,
  });

  final String label;

  /// Null shows "—" and "Belum ada data", like the web.
  final String? value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 76 : 88),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: palette.soft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value ?? '—',
            textAlign: TextAlign.center,
            style: _text(
              compact ? 21 : 24,
              700,
              color: palette.ink,
              height: 1.25,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: _text(12, 600, color: palette.softInk, height: 1.6),
          ),
          if (value == null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Belum ada data',
                textAlign: TextAlign.center,
                style: _text(11, 400, color: palette.muted, height: 1.6),
              ),
            ),
        ],
      ),
    );
  }
}

/// `.settings-category`: a pill with the web's icon; green when chosen.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.value,
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final String value;
  final String label;
  final bool selected;
  final bool compact;

  /// Null outside Edit Profil, where the chips only show the choice.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    final color = selected ? palette.leaf : palette.chipInk;
    final radius = BorderRadius.circular(999);
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          hoverColor: palette.chipHover,
          child: Ink(
            padding: compact
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 5)
                : const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? palette.chipOn : palette.card,
              borderRadius: radius,
              border: Border.all(
                color: selected ? palette.chipOnLine : palette.chipLine,
              ),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? 20 : 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SvgIcon(
                    _SvgIcon.categories[value]!,
                    size: 15,
                    viewBox: 20,
                    stroke: 1.4,
                    color: color,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: _text(
                      compact ? 11 : 12,
                      600,
                      color: color,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Line icons from the web template's inline SVGs (stroke, no fill).
class _SvgIcon extends StatelessWidget {
  const _SvgIcon(
    this.draw, {
    required this.size,
    required this.viewBox,
    required this.stroke,
    this.color,
  });

  final void Function(Path path) draw;
  final double size;
  final double viewBox;
  final double stroke;
  final Color? color;

  /// `<path d="m16 3 5 5-12 12H4v-5Z"/><path d="m13 6 5 5"/>`
  static void pencil(Path p) => p
    ..moveTo(16, 3)
    ..lineTo(21, 8)
    ..lineTo(9, 20)
    ..lineTo(4, 20)
    ..lineTo(4, 15)
    ..close()
    ..moveTo(13, 6)
    ..lineTo(18, 11);

  static final Map<String, void Function(Path path)> categories = {
    'elektronik': (p) => p
      ..addRRect(RRect.fromLTRBR(3, 4, 17, 14, const Radius.circular(1.5)))
      ..moveTo(7, 17)
      ..lineTo(13, 17)
      ..moveTo(10, 14)
      ..lineTo(10, 17)
      ..moveTo(6, 7)
      ..lineTo(9, 7)
      ..lineTo(9, 11)
      ..lineTo(6, 11)
      ..close()
      ..moveTo(12, 7)
      ..lineTo(14, 7)
      ..moveTo(12, 10)
      ..lineTo(14, 10),
    'buku': (p) => p
      ..moveTo(10, 5)
      ..cubicTo(8, 4, 6, 4, 3, 4)
      ..lineTo(3, 16)
      ..cubicTo(6, 16, 8, 16, 10, 17)
      ..cubicTo(12, 16, 14, 16, 17, 16)
      ..lineTo(17, 4)
      ..cubicTo(14, 4, 12, 4, 10, 5)
      ..close()
      ..moveTo(10, 5)
      ..lineTo(10, 17),
    'pakaian': (p) => p
      ..moveTo(7, 4)
      ..lineTo(3, 6)
      ..lineTo(1, 10)
      ..lineTo(5, 12)
      ..lineTo(6, 10)
      ..lineTo(6, 17)
      ..lineTo(14, 17)
      ..lineTo(14, 10)
      ..lineTo(15, 12)
      ..lineTo(19, 10)
      ..lineTo(17, 6)
      ..lineTo(13, 4)
      ..cubicTo(13, 7, 7, 7, 7, 4)
      ..close(),
    'perabot': (p) => p
      ..moveTo(4, 10)
      ..lineTo(4, 6)
      ..arcToPoint(const Offset(6, 4), radius: const Radius.circular(2))
      ..lineTo(14, 4)
      ..arcToPoint(const Offset(16, 6), radius: const Radius.circular(2))
      ..lineTo(16, 10)
      ..moveTo(4, 10)
      ..lineTo(2, 10)
      ..lineTo(2, 16)
      ..lineTo(18, 16)
      ..lineTo(18, 10)
      ..lineTo(16, 10)
      ..moveTo(4, 10)
      ..lineTo(16, 10)
      ..moveTo(4, 16)
      ..lineTo(4, 18)
      ..moveTo(16, 16)
      ..lineTo(16, 18),
    'hobi': (p) => p
      ..moveTo(6, 7)
      ..lineTo(14, 7)
      ..cubicTo(17, 7, 18, 14, 17, 16)
      ..cubicTo(16, 18, 13, 15, 12, 14)
      ..lineTo(8, 14)
      ..cubicTo(7, 15, 4, 18, 3, 16)
      ..cubicTo(2, 14, 3, 7, 6, 7)
      ..close()
      ..moveTo(6, 9)
      ..lineTo(6, 13)
      ..moveTo(4, 11)
      ..lineTo(8, 11),
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _SvgPainter(
          draw: draw,
          viewBox: viewBox,
          stroke: stroke,
          color: color ?? DefaultTextStyle.of(context).style.color!,
        ),
      ),
    );
  }
}

class _SvgPainter extends CustomPainter {
  _SvgPainter({
    required this.draw,
    required this.viewBox,
    required this.stroke,
    required this.color,
  });

  final void Function(Path path) draw;
  final double viewBox;
  final double stroke;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / viewBox;
    canvas.scale(scale);
    final path = Path();
    draw(path);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_SvgPainter old) =>
      old.color != color || old.draw != draw || old.stroke != stroke;
}

/// `.settings-detail`: a `<details>` card that opens on its summary.
class _Details extends StatelessWidget {
  const _Details({
    required this.title,
    required this.open,
    required this.onToggle,
    required this.compact,
    required this.child,
    this.danger = false,
  });

  final String title;
  final bool open;
  final VoidCallback onToggle;
  final bool compact;
  final Widget child;

  /// `.settings-detail-danger` for Hapus akun.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    final line = danger ? palette.dangerLine : palette.line;
    final color = danger ? palette.invalid : palette.ink;
    const radius = 16.0;
    return _Card(
      padding: EdgeInsets.zero,
      radius: radius,
      borderColor: line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onToggle,
              borderRadius: open
                  ? BorderRadius.vertical(top: Radius.circular(radius))
                  : BorderRadius.circular(radius),
              child: Padding(
                padding: compact
                    ? const EdgeInsets.symmetric(horizontal: 16, vertical: 14)
                    : const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    AnimatedRotation(
                      turns: open ? .25 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: CustomPaint(
                        size: const Size(12, 12),
                        painter: _MarkerPainter(
                          danger ? palette.invalid : palette.marker,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: _text(compact ? 14 : 15, 650, color: color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: line)),
              ),
              padding: compact
                  ? const EdgeInsets.fromLTRB(16, 14, 16, 20)
                  : const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: child,
            ),
        ],
      ),
    );
  }
}

/// The `<summary>` disclosure triangle.
class _MarkerPainter extends CustomPainter {
  const _MarkerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .25, size.height * .15)
      ..lineTo(size.width * .85, size.height * .5)
      ..lineTo(size.width * .25, size.height * .85)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkerPainter old) => old.color != color;
}

/// `.account-form` inside a section: muted intro, then the fields.
class _AccountForm extends StatelessWidget {
  const _AccountForm({
    required this.intro,
    required this.compact,
    required this.children,
    this.hint,
  });

  final String intro;
  final bool compact;
  final List<Widget> children;

  /// `.account-reauth-hint` under the intro.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    final gap = SizedBox(height: compact ? 16 : 18);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Muted(intro),
        if (hint != null) ...[
          const SizedBox(height: 10),
          Text(
            hint!,
            style: _text(14, 400, color: palette.reauthHint, height: 1.6),
          ),
        ],
        const SizedBox(height: 24),
        for (final (index, child) in children.indexed) ...[
          if (index > 0) gap,
          child,
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: _text(
            20,
            650,
            color: palette.ink,
            height: 1.3,
            letterSpacing: -.6,
          ),
        ),
      ),
    );
  }
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    return Text(text, style: _text(14, 400, color: palette.muted, height: 1.6));
  }
}

/// `.checkbox-field`: an 18px box with its label; the whole row toggles.
class _CheckboxField extends StatelessWidget {
  const _CheckboxField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox.square(
              dimension: 24,
              child: Checkbox(
                value: value,
                onChanged: (checked) => onChanged(checked ?? false),
                activeColor: palette.marker,
                checkColor: palette.isDark
                    ? const Color(0xFF081B10)
                    : Colors.white,
                side: BorderSide(color: palette.checkboxBorder, width: 1.2),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  label,
                  style: _text(14, 400, color: palette.ink, height: 1.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Form buttons: full width on phones (`.account-form .button`), red for
/// Hapus Akun (`.button-danger`).
class _FormButton extends StatelessWidget {
  const _FormButton({
    required this.buttonKey,
    required this.label,
    required this.compact,
    required this.onPressed,
    this.danger = false,
  });

  /// On the button itself, so tests can check it is a [BrandButton].
  final Key buttonKey;
  final String label;
  final bool compact;
  final VoidCallback onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    final Widget button = danger
        ? Material(
            key: buttonKey,
            color: palette.dangerButton,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: palette.dangerButtonLine),
            ),
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(8),
              hoverColor: palette.dangerButtonLine,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      label,
                      style: _text(14, 600, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          )
        : BrandButton(key: buttonKey, onPressed: onPressed, child: Text(label));
    if (compact) return button;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 160),
        child: IntrinsicWidth(child: button),
      ),
    );
  }
}

/// `.settings-cancel`: the Batal link under Simpan Profil.
class _PlainLink extends StatelessWidget {
  const _PlainLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: palette.ink,
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: Text(label, style: _text(13, 600, color: palette.ink)),
    );
  }
}

/// `.settings-logout`: the small red outlined button.
class _LogoutButton extends StatelessWidget {
  const _LogoutButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    final radius = BorderRadius.circular(9);
    return Material(
      color: palette.dangerSoft,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: palette.dangerLine),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        hoverColor: palette.dangerHover,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                'Keluar dari Akun',
                style: _text(13, 600, color: palette.invalid),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `.message`: the web's green success message.
class _Notice extends StatelessWidget {
  const _Notice(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: palette.chipOn,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.messageLine),
        ),
        child: Text(
          message,
          style: _text(14, 400, color: palette.ink, height: 1.6),
        ),
      ),
    );
  }
}

/// `.form-error`.
class _FormError extends StatelessWidget {
  const _FormError(this.message, {this.center = false});

  final String message;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: _text(13, 400, color: palette.formError, height: 1.6),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: _text(14, 400, color: palette.muted, height: 1.6),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 200,
              child: BrandButton(
                onPressed: onRetry,
                child: const Text('Coba lagi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
