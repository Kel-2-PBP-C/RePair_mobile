import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/auth_gate.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/shared/navi.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.accountService});

  final AccountService? accountService;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AccountService _accountService =
      widget.accountService ?? AccountApiService();

  @override
  void dispose() {
    if (widget.accountService == null) _accountService.close();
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
