import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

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
    final theme = Theme.of(context);
    final isDark = RepairPalette.isDark(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: isDark
            ? theme.colorScheme
            : ColorScheme.fromSeed(
                seedColor: Brand.greenDark,
                primary: Brand.greenDark,
              ),
        scaffoldBackgroundColor: isDark
            ? RepairPalette.darkScaffold
            : const Color(0xFFF6F8F5),
        textTheme: theme.textTheme.apply(fontFamily: Brand.fontFamily),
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
                  color: Brand.cream,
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
    return const BrandBackdrop(
      child: Column(
        children: [
          BrandHeader(),
          SizedBox(height: 32),
          CircularProgressIndicator(
            color: Brand.cream,
            semanticsLabel: 'Memuat akun',
          ),
        ],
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
    return BrandBackdrop(
      child: Column(
        children: [
          const BrandHeader(),
          const SizedBox(height: 28),
          BrandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Akun belum dapat dimuat',
                  textAlign: TextAlign.center,
                  style: Brand.text(18, FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Brand.text(13, FontWeight.w500, height: 1.5),
                ),
                const SizedBox(height: 20),
                BrandButton(onPressed: onRetry, child: const Text('Coba lagi')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
