import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/account_page_layout.dart';

/// Theme, Back handling, and the "processing" overlay shared by account screens.
class AccountShell extends StatelessWidget {
  const AccountShell({
    super.key,
    required this.busy,
    required this.canPop,
    required this.onBack,
    required this.child,
  });

  final bool busy;

  /// Whether system Back may leave this screen; otherwise [onBack] runs.
  final bool canPop;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B57)),
        scaffoldBackgroundColor: const Color(0xFFF6F8F5),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      child: PopScope<Object?>(
        canPop: !busy && canPop,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && !busy) onBack();
        },
        child: Stack(
          children: [
            ExcludeFocus(excluding: busy, child: child),
            if (busy) ...[
              const ModalBarrier(dismissible: false, color: Colors.black26),
              const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Memproses permintaan',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AccountLoadingPage extends StatelessWidget {
  const AccountLoadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Re&Pair')),
      body: const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Memuat akun'),
      ),
    );
  }
}

class AccountUnavailablePage extends StatelessWidget {
  const AccountUnavailablePage({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AccountPageLayout(
      title: 'Akun belum dapat dimuat',
      subtitle: message,
      child: FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
    );
  }
}
