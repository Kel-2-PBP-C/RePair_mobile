import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    as material
    show DefaultMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_page.dart';
import 'package:repair_mobile/cart/cart_module.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

CartItem _sampleItem({
  String id = 'item-1',
  String ownerId = 'seller-1',
  String name = 'Kamera Analog',
  String description = 'Fungsi normal, lensa bersih.',
  String category = 'Elektronik',
  String location = 'Kota Depok',
  String condition = 'Bekas - Layak Pakai',
  String status = 'Tersedia',
  String imageUrl = '',
}) {
  return CartItem(
    id: id,
    ownerId: ownerId,
    name: name,
    description: description,
    category: category,
    location: location,
    condition: condition,
    status: status,
    imageUrl: imageUrl,
  );
}

void main() {
  group('CartStore', () {
    test('global cartStore dimulai kosong tanpa dummy data dan menjaga kepemilikan', () {
      expect(cartStore.items, isEmpty);
      expect(cartStore.favoriteCount, 0);

      final store = CartStore(currentUserId: 'noe');
      expect(
        store.addItem(_sampleItem(id: 'own-1', ownerId: 'noe')),
        'Tidak dapat menyimpan barang sendiri.',
      );
      expect(store.items, isEmpty);

      final other = _sampleItem(id: 'other-1', ownerId: 'aishaaa');
      expect(store.addItem(other), isNull);
      expect(store.addItem(other), 'Barang sudah ada di keranjang.');

      store.toggleFavorite('other-1');
      expect(store.isFavorite('other-1'), isTrue);
      expect(store.favoriteCount, 1);

      final foundByCategory = store.searchItems('elektronik');
      expect(foundByCategory, hasLength(1));

      store.removeItem('other-1');
      expect(store.items, isEmpty);
      expect(store.favoriteCount, 0);

      // currentUserId kosong tidak memblokir item dengan ownerId kosong.
      final anonymousStore = CartStore(currentUserId: '');
      expect(
        anonymousStore.addItem(_sampleItem(id: 'anon-1', ownerId: '')),
        isNull,
      );
      anonymousStore.clear();
      expect(anonymousStore.items, isEmpty);
    });
  });

  group('CartPage UI & interaksi', () {
    testWidgets(
      'tanpa Tambah Demo dan tanpa dummy data saat keranjang kosong',
      (tester) async {
        final store = CartStore(currentUserId: 'noe');

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            home: CartPage(store: store, showAppBar: true),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RepairHeaderBar), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.text('Tambah Demo'), findsNothing);
        expect(find.text('Pilih Barang Demo'), findsNothing);
        expect(find.text('Keranjang Saya'), findsOneWidget);
        expect(find.text('Keranjang Masih Kosong'), findsOneWidget);
        expect(find.text('0 barang'), findsOneWidget);
      },
    );

    testWidgets(
      'tanpa tombol Lihat Detail, mendukung favorit, search, reset filter, dan hapus konfirmasi',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = CartStore(currentUserId: 'noe')
          ..addItem(_sampleItem(id: 'c1', name: 'Kamera Analog'))
          ..addItem(
            _sampleItem(
              id: 'c2',
              ownerId: 'seller-2',
              name: 'Jaket Denim',
              category: 'Pakaian',
              location: 'Kota Bandung',
              status: 'Dalam Negosiasi',
            ),
          );

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            home: CartPage(store: store, showAppBar: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lihat Detail'), findsNothing);
        expect(find.text('Kamera Analog'), findsOneWidget);
        expect(find.text('Jaket Denim'), findsOneWidget);
        expect(find.text('2 barang'), findsOneWidget);

        // Toggle favorit pada item pertama lalu filter Favorit.
        await tester.tap(find.byTooltip('Favorit').first);
        await tester.pumpAndSettle();
        expect(find.text('Ditambahkan ke favorit.'), findsOneWidget);

        await tester.tap(find.text('Favorit').last);
        await tester.pumpAndSettle();
        expect(find.text('Kamera Analog'), findsOneWidget);
        expect(find.text('Jaket Denim'), findsNothing);
        expect(find.text('1 barang'), findsOneWidget);

        // Pencarian tanpa hasil menampilkan Reset Filter ("Tampilkan Semua").
        await tester.enterText(
          find.byKey(const ValueKey('cart_search_input')),
          'Barang Gaib',
        );
        await tester.pumpAndSettle();
        expect(find.text('Belum Ada Barang Favorit'), findsOneWidget);

        await tester.tap(find.text('Tampilkan Semua'));
        await tester.pumpAndSettle();
        expect(find.text('Kamera Analog'), findsOneWidget);
        expect(find.text('Jaket Denim'), findsOneWidget);

        // Batal hapus tidak menghapus barang; Konfirmasi Hapus menghapus item.
        await tester.tap(find.byTooltip('Hapus Barang').first);
        await tester.pumpAndSettle();
        expect(
          find.text('Hapus Kamera Analog dari keranjang?'),
          findsOneWidget,
        );

        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(find.text('Kamera Analog'), findsOneWidget);

        await tester.tap(find.byTooltip('Hapus Barang').first);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();
        expect(find.text('Kamera Analog'), findsNothing);
        expect(store.contains('c1'), isFalse);
        expect(find.text('Barang berhasil dihapus.'), findsOneWidget);
      },
    );

    testWidgets('mengetuk kartu membuka halaman BarterDetailsPage', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final store = CartStore(currentUserId: 'noe')
        ..addItem(_sampleItem(id: 'barter-77', name: 'Sepeda Lipat'));

      final client = MockClient((req) async {
        if (req.url.path == '/api/v1/barters/barter-77/') {
          return http.Response(
            jsonEncode({
              'barter': {
                'id': 'barter-77',
                'title': 'Sepeda Lipat Detail',
                'description': 'Kondisi sangat terawat',
                'thumbnail': '',
                'condition': 'GOOD',
                'condition_percentage': 90,
                'item_year': 2022,
                'item_replacement': 'Kamera Mirrorless',
                'item_location': 'Kota Depok',
                'status': 'AVAILABLE',
              },
              'owner': {
                'id': 'seller-1',
                'username': 'aishaaa',
                'name': 'Aisha',
                'initials': 'AI',
                'contact': '@aishaaa',
                'rating': 5.0,
                'review_count': 2,
              },
              'is_owner': false,
              'other_items': const [],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: RepairAppTheme.light(),
          localizationsDelegates: const [
            material.DefaultMaterialLocalizations.delegate,
          ],
          home: CartPage(
            store: store,
            showAppBar: false,
            baseUrl: 'http://test.local',
            client: client,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('cart_card_barter-77')));
      await tester.pumpAndSettle();

      expect(find.byType(BarterDetailsPage), findsOneWidget);
      expect(find.text('Sepeda Lipat Detail'), findsOneWidget);
      expect(find.text('Ajukan Penawaran'), findsOneWidget);
    });

    testWidgets(
      'mendukung Emerald Pine Dark Mode dan layar HP 360x640 tanpa overflow',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 640);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = CartStore(currentUserId: 'noe')
          ..addItem(
            _sampleItem(
              id: 'dark-1',
              name: 'Headphone Studio dengan Nama Panjang Sekali untuk Uji',
              location: 'Kota Administrasi Jakarta Selatan',
              status: 'Dalam Negosiasi',
            ),
          );

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            darkTheme: RepairAppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: CartPage(store: store, showAppBar: true),
          ),
        );
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        expect(scaffold.backgroundColor, RepairPalette.darkScaffold);

        final cardMaterial = tester.widget<Material>(
          find
              .ancestor(
                of: find.byKey(const ValueKey('cart_card_dark-1')),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(cardMaterial.color, RepairPalette.darkSurface);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
