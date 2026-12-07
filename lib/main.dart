import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'
    as material
    show DefaultMaterialLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/auth_gate.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/google_sign_in_client.dart';
import 'package:repair_mobile/accounts/services/legal_service.dart';
import 'package:repair_mobile/accounts/services/region_service.dart';
import 'package:repair_mobile/accounts/services/settings_service.dart';
import 'package:repair_mobile/profile-post/services/http_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';
import 'package:repair_mobile/shared/main_shell.dart';

void main() {
  // Di web, SDK Google dimuat lebih awal agar popup terbuka saat tombol ditekan.
  if (kIsWeb) deviceGoogleSignIn.ensureReady().ignore();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.accountService,
    this.legalService,
    this.regionService,
    this.settingsService,
    this.postRepository,
  });

  final AccountService? accountService;
  final LegalService? legalService;
  final RegionService? regionService;
  final SettingsService? settingsService;

  /// Profile Post data for the Posts tab.
  final ProfilePostRepository? postRepository;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AccountService _accountService =
      widget.accountService ?? AccountApiService();
  late final LegalService _legalService =
      widget.legalService ?? LegalApiService();

  /// Region search needs the signed-in session, so it shares the account API.
  late final RegionService _regionService =
      widget.regionService ??
      switch (_accountService) {
        final RegionService regions => regions,
        _ => AccountApiService(),
      };

  /// Profil & Pengaturan also needs the signed-in session.
  late final SettingsService _settingsService =
      widget.settingsService ??
      switch (_accountService) {
        final SettingsService settings => settings,
        _ => AccountApiService(),
      };

  /// Profile Post talks to the same Django as the login and rides on its
  /// session, so the Posts tab shows the signed-in user's posts.
  late final ProfilePostRepository _postRepository =
      widget.postRepository ??
      switch (_accountService) {
        final AccountApiService api => HttpProfilePostRepository(
          baseUrl: api.baseUrl,
          client: api.moduleClient(),
        ),
        _ => HttpProfilePostRepository(
          baseUrl: AccountApiService.defaultBaseUrl,
        ),
      };

  @override
  void dispose() {
    if (widget.accountService == null) _accountService.close();
    final legal = _legalService;
    if (legal is LegalApiService) legal.close();
    final regions = _regionService;
    if (widget.regionService == null &&
        !identical(regions, _accountService) &&
        regions is AccountApiService) {
      regions.close();
    }
    final settings = _settingsService;
    if (widget.settingsService == null &&
        !identical(settings, _accountService) &&
        settings is AccountApiService) {
      settings.close();
    }
    final posts = _postRepository;
    if (widget.postRepository == null && posts is HttpProfilePostRepository) {
      posts.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Re&Pair',
      // Barter dan Keranjang memakai package:flutter/material; dialog dan
      // bottom sheet-nya butuh terjemahan Material dari package itu juga.
      localizationsDelegates: const [
        material.DefaultMaterialLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: AuthGate(
        service: _accountService,
        legalService: _legalService,
        regionService: _regionService,
        settingsService: _settingsService,
        mainBuilder: (context, settings) =>
            MainShell(settings: settings, postRepository: _postRepository),
      ),
    );
  }
}
