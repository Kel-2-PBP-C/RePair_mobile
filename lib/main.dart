import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/accounts_module.dart';
import 'package:repair_mobile/accounts/services/demo_account_store.dart';
import 'package:repair_mobile/shared/navi.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Retain local demo accounts when the module is closed and reopened.
  final _accountStore = DemoAccountStore();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Re&Pair',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      routes: {
        AccountsModule.routeName: (_) => AccountsModule(store: _accountStore),
      },
      home: const _HomePage(),
    );
  }
}

class _HomePage extends StatelessWidget {
  const _HomePage();

  @override
  Widget build(BuildContext context) {
    // Account access lives in the app shell; shared navigation stays intact.
    return Scaffold(
      body: const Nav(),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('account_entry'),
        onPressed: () => Navigator.pushNamed(context, AccountsModule.routeName),
        icon: const Icon(Icons.person_outline),
        label: const Text('Akun'),
      ),
    );
  }
}
