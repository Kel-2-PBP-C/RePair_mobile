import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/auth_gate.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/google_sign_in_client.dart';
import 'package:repair_mobile/accounts/services/legal_service.dart';
import 'package:repair_mobile/accounts/services/region_service.dart';
import 'package:repair_mobile/shared/navi.dart';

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
  });

  final AccountService? accountService;
  final LegalService? legalService;
  final RegionService? regionService;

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Re&Pair',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: AuthGate(
        service: _accountService,
        legalService: _legalService,
        regionService: _regionService,
        mainBuilder: (context, openAccount) =>
            _HomePage(onOpenAccount: openAccount),
      ),
    );
  }
}

class _HomePage extends StatelessWidget {
  const _HomePage({required this.onOpenAccount});

  final VoidCallback onOpenAccount;

  @override
  Widget build(BuildContext context) {
    // Account access lives in the app shell; shared navigation stays intact.
    return Scaffold(
      body: const Nav(),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('account_entry'),
        onPressed: onOpenAccount,
        icon: const Icon(Icons.person_outline),
        label: const Text('Akun'),
      ),
    );
  }
}
