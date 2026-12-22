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

    testWidgets(
      'memuat item dari GET /api/v1/cart/, sinkron favorit ke server, dan menghapus via DELETE',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = CartStore(currentUserId: 'noe')
          ..addItem(_sampleItem(id: 'stale-99', name: 'Item Sesi Sebelumnya'));

        var deleted = false;
        var isFav = false;
        final calls = <String>[];

        final client = MockClient((req) async {
          calls.add('${req.method} ${req.url.path}');
          if (req.method == 'GET' && req.url.path == '/api/v1/cart/') {
            return http.Response(
              jsonEncode([
                {
                  'id': 1,
                  'barter_id': 'srv-1',
                  'is_favorite': isFav,
                  'owner_username': 'aishaaa',
                  'owner_name': 'Aisha',
                  'owner_contact': '@aishaaa',
                  'barter': {
                    'id': 'srv-1',
                    'title': 'Keyboard Mekanik',
                    'description': 'Switch tactile halus.',
                    'thumbnail': '',
                    'condition': 'GOOD',
                    'item_location': 'Kota Depok',
                    'category': 'elektronik',
                    'category_label': 'Elektronik',
                    'status': 'AVAILABLE',
                    'status_label': 'Tersedia',
                    'item_replacement': 'Mouse Wireless',
                  },
                },
              ]),
              200,
            );
          }
          if (req.method == 'POST' &&
              req.url.path == '/api/v1/cart/srv-1/favorite/') {
            final payload = jsonDecode(req.body) as Map<String, dynamic>;
            isFav = payload['is_favorite'] == true;
            return http.Response(
              jsonEncode({'success': true, 'is_favorite': isFav}),
              200,
            );
          }
          if (req.method == 'DELETE' && req.url.path == '/api/v1/cart/srv-1/') {
            deleted = true;
            return http.Response('', 204);
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            home: CartPage(
              store: store,
              showAppBar: false,
              baseUrl: 'http://test.local',
              client: client,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Item Sesi Sebelumnya'), findsNothing);
        expect(find.text('Keyboard Mekanik'), findsOneWidget);
        expect(find.text('Mouse Wireless'), findsOneWidget);
        expect(find.text('1 barang'), findsOneWidget);

        await tester.tap(find.byTooltip('Favorit').first);
        await tester.pumpAndSettle();
        expect(isFav, isTrue);
        expect(store.isFavorite('srv-1'), isTrue);
        expect(find.text('Ditambahkan ke favorit.'), findsOneWidget);

        await tester.tap(find.byTooltip('Hapus Barang').first);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(deleted, isTrue);
        expect(store.items, isEmpty);
        expect(find.text('Barang berhasil dihapus.'), findsOneWidget);
        expect(calls, [
          'GET /api/v1/cart/',
          'POST /api/v1/cart/srv-1/favorite/',
          'DELETE /api/v1/cart/srv-1/',
        ]);
      },
    );

    testWidgets(
      'mengembalikan state favorit & mempertahankan item bila server menolak (500)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = CartStore(currentUserId: 'noe')
          ..addItem(_sampleItem(id: 'srv-2', name: 'Headset Studio'));

        final client = MockClient((req) async {
          if (req.method == 'GET' && req.url.path == '/api/v1/cart/') {
            return http.Response(
              jsonEncode([
                {
                  'id': 2,
                  'barter_id': 'srv-2',
                  'is_favorite': false,
                  'owner_username': 'budi',
                  'barter': {
                    'id': 'srv-2',
                    'title': 'Headset Studio',
                    'description': 'Suara jernih',
                    'condition': 'GOOD',
                    'item_location': 'Kota Depok',
                    'status': 'AVAILABLE',
                  },
                },
              ]),
              200,
            );
          }
          if (req.method == 'POST' &&
              req.url.path == '/api/v1/cart/srv-2/favorite/') {
            return http.Response(
              jsonEncode({'detail': 'Server gagal memperbarui favorit.'}),
              500,
            );
          }
          if (req.method == 'DELETE' && req.url.path == '/api/v1/cart/srv-2/') {
            return http.Response(
              jsonEncode({'detail': 'Server gagal menghapus barang.'}),
              500,
            );
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            home: CartPage(
              store: store,
              showAppBar: false,
              baseUrl: 'http://test.local',
              client: client,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Favorit').first);
        await tester.pumpAndSettle();
        expect(store.isFavorite('srv-2'), isFalse);
        expect(find.text('Server gagal memperbarui favorit.'), findsOneWidget);

        await tester.tap(find.byTooltip('Hapus Barang').first);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();
        expect(store.contains('srv-2'), isTrue);
        expect(find.text('Headset Studio'), findsOneWidget);
        expect(find.text('Server gagal menghapus barang.'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan status gagal muat saat keranjang kosong dan pulih saat Coba Lagi',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = CartStore(currentUserId: 'noe');
        var failFirst = true;

        final client = MockClient((req) async {
          if (req.method == 'GET' && req.url.path == '/api/v1/cart/') {
            if (failFirst) {
              failFirst = false;
              return http.Response(
                jsonEncode({'detail': 'Layanan keranjang sedang sibuk.'}),
                503,
              );
            }
            return http.Response(
              jsonEncode([
                {
                  'id': 3,
                  'barter_id': 'srv-3',
                  'is_favorite': false,
                  'owner_username': 'citra',
                  'barter': {
                    'id': 'srv-3',
                    'title': 'Tas Kamera',
                    'description': 'Waterproof',
                    'condition': 'NEW',
                    'item_location': 'Kota Bogor',
                    'status': 'AVAILABLE',
                  },
                },
              ]),
              200,
            );
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            home: CartPage(
              store: store,
              showAppBar: false,
              baseUrl: 'http://test.local',
              client: client,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Gagal Memuat Keranjang'), findsOneWidget);
        expect(find.text('Layanan keranjang sedang sibuk.'), findsOneWidget);

        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(find.text('Tas Kamera'), findsOneWidget);
        expect(find.text('Gagal Memuat Keranjang'), findsNothing);
      },
    );

    testWidgets(
      'tetap membuka BarterDetailsPage lewat data keranjang saat semua endpoint 404',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = CartStore(currentUserId: 'noe')
          ..addItem(
            _sampleItem(
              id: '50332fa2-1760-47d1-b31b-3e1e1586457f',
              ownerId: 'seller-1',
              name: 'Jaket Parka Hijau',
              description: 'Ukuran L, masih sangat bagus.',
              location: 'Jakarta Selatan',
              condition: 'Seperti Baru',
            ),
          );

        final client = MockClient((_) async => http.Response('Not Found', 404));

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

        await tester.tap(
          find.byKey(
            const ValueKey('cart_card_50332fa2-1760-47d1-b31b-3e1e1586457f'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BarterDetailsPage), findsOneWidget);
        expect(find.text('Jaket Parka Hijau'), findsOneWidget);
        expect(find.text('Jakarta Selatan'), findsOneWidget);
        expect(find.text('Ajukan Penawaran'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan Sudah Diajukan, Tawaran Dipilih, dan membuka dialog ulasan langsung dari Cart',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = CartStore(currentUserId: 'noe');
        var reviewSubmitted = false;

        final client = MockClient((req) async {
          if (req.method == 'GET' && req.url.path == '/api/v1/cart/') {
            return http.Response(
              jsonEncode([
                {
                  'id': 1,
                  'barter_id': 'c-offered',
                  'is_favorite': false,
                  'owner_username': 'aisha',
                  'owner_name': 'Aisha',
                  'has_user_offered': true,
                  'user_offer_status': 'pending',
                  'is_selected_offerer': false,
                  'barter': {
                    'id': 'c-offered',
                    'title': 'Gitar Akustik',
                    'description': 'Mulus',
                    'condition': 'GOOD',
                    'item_location': 'Kota Depok',
                    'status': 'AVAILABLE',
                    'status_label': 'Tersedia',
                  },
                },
                {
                  'id': 2,
                  'barter_id': 'c-winner',
                  'is_favorite': false,
                  'owner_username': 'budi',
                  'owner_name': 'Budi',
                  'has_user_offered': true,
                  'user_offer_status': 'selected',
                  'is_selected_offerer': true,
                  'to_owner_review': reviewSubmitted
                      ? {'rating': 5, 'comment': 'Mantap!'}
                      : null,
                  'barter': {
                    'id': 'c-winner',
                    'title': 'Sepeda Lipat',
                    'description': 'Terawat',
                    'condition': 'NEW',
                    'item_location': 'Kota Bogor',
                    'status': 'BARTERED',
                    'status_label': 'Sudah Dibarter',
                  },
                },
              ]),
              200,
            );
          }
          if (req.method == 'POST' &&
              req.url.path == '/api/profile-post/posts/c-winner/reviews/') {
            reviewSubmitted = true;
            return http.Response(
              jsonEncode({
                'id': 12,
                'rating': 5,
                'comment': 'Mantap!',
                'role': 'OFFERER_TO_OWNER',
              }),
              201,
            );
          }
          return http.Response('Not Found', 404);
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

        expect(find.text('Sudah Diajukan'), findsOneWidget);
        final reviewShortcut = find.byKey(
          const ValueKey('cart_review_btn_c-winner'),
        );
        expect(reviewShortcut, findsOneWidget);

        await tester.tap(reviewShortcut);
        await tester.pumpAndSettle();

        expect(find.text('Beri Ulasan ke Budi'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('review_comment_input')),
          'Mantap!',
        );
        await tester.tap(find.byKey(const ValueKey('review_submit_btn')));
        await tester.pumpAndSettle();

        expect(reviewSubmitted, isTrue);
        expect(
          find.byKey(const ValueKey('cart_review_btn_c-winner')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('cart_reviewed_badge_c-winner')),
          findsOneWidget,
        );
        expect(find.text('Sudah Diulas (5/5)'), findsOneWidget);
      },
    );
  });
}
