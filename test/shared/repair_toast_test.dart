import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/repair_theme.dart';
import 'package:repair_mobile/shared/repair_toast.dart';

void main() {
  Widget harness({
    required ThemeMode themeMode,
    required String message,
    bool isError = false,
  }) {
    return MaterialApp(
      theme: RepairAppTheme.light(),
      darkTheme: RepairAppTheme.dark(),
      themeMode: themeMode,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => showRepairToast(
                context,
                message: message,
                isError: isError,
                duration: const Duration(seconds: 5),
              ),
              child: const Text('Trigger'),
            ),
          ),
        ),
      ),
    );
  }

  group('RepairToast', () {
    testWidgets('anchors at bottom and uses white surface in Light Mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(themeMode: ThemeMode.light, message: 'Berhasil disimpan!'),
      );
      await tester.tap(find.text('Trigger'));
      await tester.pump();

      final cardFinder = find.byType(RepairToastCard);
      expect(cardFinder, findsOneWidget);
      expect(find.text('Berhasil disimpan!'), findsOneWidget);

      final viewSize = tester.getSize(find.byType(Scaffold));
      final cardRect = tester.getRect(cardFinder);
      expect(cardRect.center.dy, greaterThan(viewSize.height * 0.5));

      final container = tester.widget<Container>(
        find.descendant(of: cardFinder, matching: find.byType(Container)).first,
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, RepairPalette.lightSurface);

      // Flush auto-dismiss timer cleanly.
      await tester.pump(const Duration(seconds: 6));
      expect(cardFinder, findsNothing);
    });

    testWidgets('uses high-contrast elevated surface in Dark Mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          themeMode: ThemeMode.dark,
          message: 'Terjadi kesalahan',
          isError: true,
        ),
      );
      await tester.tap(find.text('Trigger'));
      await tester.pump();

      final cardFinder = find.byType(RepairToastCard);
      expect(cardFinder, findsOneWidget);

      final container = tester.widget<Container>(
        find.descendant(of: cardFinder, matching: find.byType(Container)).first,
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, RepairPalette.darkSurfaceElevated);

      final text = tester.widget<Text>(find.text('Terjadi kesalahan'));
      expect(text.style?.color, RepairPalette.darkTextPrimary);

      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('dismisses immediately when swiped horizontally or downward', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(themeMode: ThemeMode.light, message: 'Geser horizontal'),
      );
      await tester.tap(find.text('Trigger'));
      await tester.pump();
      expect(find.text('Geser horizontal'), findsOneWidget);

      await tester.fling(
        find.text('Geser horizontal'),
        const Offset(400, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Geser horizontal'), findsNothing);

      // Re-trigger and test downward swipe.
      await tester.pumpWidget(
        harness(themeMode: ThemeMode.light, message: 'Geser ke bawah'),
      );
      await tester.tap(find.text('Trigger'));
      await tester.pump();
      expect(find.text('Geser ke bawah'), findsOneWidget);

      await tester.fling(
        find.text('Geser ke bawah'),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Geser ke bawah'), findsNothing);
    });
  });
}
