import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    as material
    show DefaultMaterialLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/barter/barter_api_service.dart';
import 'package:repair_mobile/barter/barter_config.dart';
import 'package:repair_mobile/barter/barter_form_dialog.dart';
import 'package:repair_mobile/barter/barter_page.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_page.dart';
import 'package:repair_mobile/barter_details/screens/cart_repository.dart';
import 'package:repair_mobile/cart/screens/cart_page.dart';
import 'package:repair_mobile/cart/services/cart_store.dart';
import 'package:repair_mobile/main.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/profile-post/screens/post_form_page.dart';
import 'package:repair_mobile/profile-post/services/demo_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/http_profile_post_repository.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

const _base = 'http://test.local';

Map<String, dynamic> barterJson({
  required String id,
  required String title,
  int? percentage,
  String condition = 'GOOD',
  String category = 'hobi',
  String locationCode = '3276',
  String owner = 'admin',
  bool isOwner = false,
  String thumbnail = 'https://placehold.co/600x400.png',
}) {
  return {
    'id': id,
    'owner': 1,
    'owner_username': owner,
    'is_owner': isOwner,
    'thumbnail': thumbnail,
    'title': title,
    'description': 'Deskripsi barang $title',
    'category': category,
    'condition': condition,
    'condition_percentage': percentage,
    'status': 'AVAILABLE',
    'item_year': 2020,
    'item_replacement': 'apa saja',
    'item_location': 'Depok',
    'location_code': locationCode,
    'created_at': '2026-12-01T10:00:00Z',
    'updated_at': '2026-12-01T10:00:00Z',
  };
}

final sampleItems = [
  barterJson(id: 'a1', title: 'nokia', percentage: 70, owner: 'aishaaa'),
  barterJson(id: 'b2', title: 'squishy', percentage: 100),
  barterJson(id: 'c3', title: 'buku lama', percentage: 30),
];

http.Response jsonResponse(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Future<void> pumpPage(WidgetTester tester, BarterApiService service) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 915);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(MaterialApp(home: BarterPage(service: service)));
  await tester.pumpAndSettle();
}

BarterApiService serviceWith(
  MockClientHandler handler, {
  bool loggedIn = false,
  String? username,
}) => BarterApiService(
  client: MockClient(handler),
  baseUrl: _base,
  authProvider: loggedIn
      ? () async => BarterAuth(
          cookieHeader: 'sessionid=abc; csrftoken=tok',
          csrfToken: 'tok',
          username: username,
        )
      : null,
);

Future<void> fillCreateForm(
  WidgetTester tester, {
  String thumbnail = 'https://placehold.co/600x400.png',
  String categoryLabel = 'Hobi',
  bool pickCategory = true,
  String location = 'Depok',
}) async {
  Future<void> enter(String key, String value) async {
    final f = find.byKey(ValueKey(key));
    await tester.ensureVisible(f);
    await tester.enterText(f, value);
  }

  await enter('barter_title', 'Sepeda Lipat');
  await enter('barter_thumbnail', thumbnail);
  await enter('barter_description', 'Sepeda lipat masih bagus');
  if (pickCategory) {
    final categoryField = find.byKey(const ValueKey('barter_category'));
    await tester.ensureVisible(categoryField);
    await tester.tap(categoryField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(categoryLabel).last);
    await tester.pumpAndSettle();
  }
  await enter('barter_location', location);
  await tester.pumpAndSettle();
}

Finder findCreateFab() => find.byKey(const ValueKey('barter_create_fab'));

Future<void> tapDialogButton(WidgetTester tester, String label) async {
  final button = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.widgetWithText(ElevatedButton, label),
  );
  await tester.ensureVisible(button);
  await tester.tap(button);
}

Future<void> tapChip(WidgetTester tester, String label) async {
  final chip = find.widgetWithText(ChoiceChip, label);
  await tester.ensureVisible(chip); // baris chip bisa di-scroll horizontal
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

void main() {
  group('READ - Main Page', () {
    testWidgets('menampilkan barang dari endpoint DRF yang benar', (
      tester,
    ) async {
      Uri? requested;
      await pumpPage(
        tester,
        serviceWith((req) async {
          requested = req.url;
          return jsonResponse(sampleItems, 200);
        }),
      );

      expect(requested.toString(), '$_base/add_items/api/barter/');
      expect(find.text('nokia'), findsOneWidget);
      expect(find.text('squishy'), findsOneWidget);
      expect(find.text('Kondisi: 70%'), findsOneWidget);
      expect(find.text('Kondisi: 100%'), findsOneWidget);
    });

    testWidgets('filter kondisi memakai condition_percentage', (tester) async {
      await pumpPage(
        tester,
        serviceWith((_) async => jsonResponse(sampleItems, 200)),
      );

      await tapChip(tester, 'Baik');
      expect(find.text('squishy'), findsOneWidget);
      expect(find.text('nokia'), findsNothing);
      expect(find.text('buku lama'), findsNothing);

      await tapChip(tester, 'Cukup');
      expect(find.text('nokia'), findsOneWidget);
      expect(find.text('squishy'), findsNothing);

      await tapChip(tester, 'Kurang');
      expect(find.text('buku lama'), findsOneWidget);
      expect(find.text('nokia'), findsNothing);

      await tapChip(tester, 'Semua');
      expect(find.text('nokia', skipOffstage: false), findsOneWidget);
      expect(find.text('squishy', skipOffstage: false), findsOneWidget);
      expect(find.text('buku lama', skipOffstage: false), findsOneWidget);
    });

    testWidgets('persentase kosong (null): tampil "-", hanya di filter Semua', (
      tester,
    ) async {
      final items = [
        {
          ...barterJson(id: 'p1', title: 'post profil', percentage: 0),
          'condition': null,
          'condition_percentage': null,
        },
        barterJson(id: 'b2', title: 'squishy', percentage: 100),
      ];
      await pumpPage(
        tester,
        serviceWith((_) async => jsonResponse(items, 200)),
      );
      expect(find.text('Kondisi: -'), findsOneWidget);
      await tapChip(tester, 'Kurang');
      expect(find.text('post profil'), findsNothing);
      await tapChip(tester, 'Baik');
      expect(find.text('post profil'), findsNothing);
      await tapChip(tester, 'Semua');
      expect(find.text('post profil'), findsOneWidget);
    });

    testWidgets(
      'persentase kosong dengan PostCondition menampilkan label & filter Baik/Cukup/Kurang',
      (tester) async {
        final items = [
          barterJson(id: 'n1', title: 'Kamera Baru', condition: 'NEW'),
          barterJson(id: 'g1', title: 'Meja Layak', condition: 'GOOD'),
          barterJson(id: 'r1', title: 'Radio Rusak', condition: 'REPAIR'),
        ];
        await pumpPage(
          tester,
          serviceWith((_) async => jsonResponse(items, 200)),
        );

        expect(find.text('Kondisi: Baru', skipOffstage: false), findsOneWidget);
        expect(
          find.text('Kondisi: Bekas - Layak Pakai', skipOffstage: false),
          findsOneWidget,
        );
        expect(
          find.text('Kondisi: Butuh Perbaikan', skipOffstage: false),
          findsOneWidget,
        );

        await tapChip(tester, 'Baik');
        expect(find.text('Kamera Baru'), findsOneWidget);
        expect(find.text('Meja Layak'), findsOneWidget);
        expect(find.text('Radio Rusak'), findsNothing);

        await tapChip(tester, 'Cukup');
        expect(find.text('Meja Layak'), findsOneWidget);
        expect(find.text('Kamera Baru'), findsNothing);
        expect(find.text('Radio Rusak'), findsNothing);

        await tapChip(tester, 'Kurang');
        expect(find.text('Radio Rusak'), findsOneWidget);
        expect(find.text('Kamera Baru'), findsNothing);
        expect(find.text('Meja Layak'), findsNothing);
      },
    );

    testWidgets('search dan filter bisa dipakai bersamaan', (tester) async {
      await pumpPage(
        tester,
        serviceWith((_) async => jsonResponse(sampleItems, 200)),
      );

      await tester.enterText(find.byType(TextField).first, 'NOK');
      await tester.pumpAndSettle();
      expect(find.text('nokia'), findsOneWidget);
      expect(find.text('squishy'), findsNothing);

      await tapChip(tester, 'Cukup');
      expect(find.text('nokia'), findsOneWidget);

      await tapChip(tester, 'Baik');
      expect(find.text('nokia'), findsNothing);
      expect(find.text('Barang tidak ditemukan'), findsOneWidget);
    });

    testWidgets('gambar gagal dimuat diganti placeholder', (tester) async {
      await pumpPage(
        tester,
        serviceWith((_) async => jsonResponse(sampleItems, 200)),
      );
      // Di test, semua Image.network gagal -> errorBuilder dipakai.
      expect(
        find.byIcon(Icons.broken_image_outlined, skipOffstage: false),
        findsNWidgets(3),
      );
    });

    testWidgets('empty state saat database kosong', (tester) async {
      await pumpPage(tester, serviceWith((_) async => jsonResponse([], 200)));
      expect(
        find.text('Belum ada barang yang tersedia untuk dibarter'),
        findsOneWidget,
      );
    });

    testWidgets('error state + Coba Lagi memuat ulang data', (tester) async {
      var calls = 0;
      await pumpPage(
        tester,
        serviceWith((_) async {
          calls++;
          if (calls == 1) return http.Response('<h1>Server Error</h1>', 500);
          return jsonResponse(sampleItems, 200);
        }),
      );

      expect(
        find.textContaining('Server sedang bermasalah (500)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('nokia'), findsOneWidget);
      expect(calls, 2);
    });

    testWidgets('server mati -> pesan koneksi, tidak crash', (tester) async {
      await pumpPage(
        tester,
        serviceWith((_) async => throw http.ClientException('refused')),
      );
      expect(
        find.textContaining('Tidak dapat terhubung ke server'),
        findsOneWidget,
      );
    });

    testWidgets('JSON tidak lengkap / null tidak membuat crash', (
      tester,
    ) async {
      await pumpPage(
        tester,
        serviceWith(
          (_) async => jsonResponse([
            {'id': 'x', 'title': null, 'condition_percentage': null},
            'bukan-objek',
          ], 200),
        ),
      );
      expect(find.text('Kondisi: -'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('CREATE - Post Barang', () {
    testWidgets('belum login -> tidak membuka form, muncul pesan', (
      tester,
    ) async {
      await pumpPage(
        tester,
        serviceWith((_) async => jsonResponse(sampleItems, 200)),
      );
      await tester.tap(findCreateFab());
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('login terlebih dahulu'), findsOneWidget);
    });

    testWidgets('input tidak valid ditolak sebelum request dikirim', (
      tester,
    ) async {
      var posts = 0;
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'POST') posts++;
          return jsonResponse(sampleItems, 200);
        }, loggedIn: true),
      );
      await tester.tap(findCreateFab());
      await tester.pumpAndSettle();
      await fillCreateForm(tester, thumbnail: 'bukan-url', pickCategory: false);
      await tapDialogButton(tester, 'Post Barang');
      await tester.pumpAndSettle();

      expect(find.text('Masukkan URL yang valid (http/https)'), findsOneWidget);
      expect(find.text('Pilih kategori barang'), findsOneWidget);
      expect(posts, 0);
    });

    testWidgets('sukses: POST JSON benar, dialog tutup, daftar dimuat ulang', (
      tester,
    ) async {
      final db = [...sampleItems];
      http.Request? postReq;
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'POST') {
            postReq = req;
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            final created = barterJson(
              id: 'new1',
              title: body['title'] as String,
              category: body['category'] as String,
              condition: body['condition'] as String,
              isOwner: true,
            );
            db.insert(0, created);
            return jsonResponse(created, 201);
          }
          return jsonResponse(db, 200);
        }, loggedIn: true),
      );

      await tester.tap(findCreateFab());
      await tester.pumpAndSettle();
      await fillCreateForm(tester);
      await tapDialogButton(tester, 'Post Barang');
      await tester.pumpAndSettle();

      final req = postReq!;
      expect(req.url.toString(), '$_base/add_items/api/barter/');
      expect(req.headers['X-CSRFToken'], 'tok');
      expect(req.headers['Cookie'], contains('sessionid=abc'));
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body.containsKey('owner'), isFalse);
      expect(body.containsKey('id'), isFalse);
      expect(body['title'], 'Sepeda Lipat');
      expect(body['category'], 'hobi');
      expect(body['condition'], 'GOOD');
      expect(body['item_location'], 'Depok');
      expect(body.containsKey('item_year'), isFalse);
      expect(body.containsKey('condition_percentage'), isFalse);
      expect(body.containsKey('shipping_method'), isFalse);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Barang berhasil diposting'), findsOneWidget);
      expect(find.text('Sepeda Lipat'), findsOneWidget);
    });

    testWidgets('gagal (400): dialog tetap terbuka, input tidak hilang, '
        'tidak ada barang palsu', (tester) async {
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'POST') {
            return jsonResponse({
              'thumbnail': ['Enter a valid URL.'],
            }, 400);
          }
          return jsonResponse(sampleItems, 200);
        }, loggedIn: true),
      );

      await tester.tap(findCreateFab());
      await tester.pumpAndSettle();
      await fillCreateForm(tester);
      await tapDialogButton(tester, 'Post Barang');
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('URL foto: Enter a valid URL.'), findsOneWidget);
      expect(find.text('Sepeda Lipat'), findsOneWidget); // masih di input
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Sepeda Lipat'), findsNothing); // tidak masuk daftar
    });

    testWidgets('submit ganda dicegah saat request berjalan', (tester) async {
      var posts = 0;
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'POST') {
            posts++;
            await Future<void>.delayed(const Duration(milliseconds: 300));
            return jsonResponse(
              barterJson(id: 'n', title: 'Sepeda Lipat', percentage: 65),
              201,
            );
          }
          return jsonResponse(sampleItems, 200);
        }, loggedIn: true),
      );

      await tester.tap(findCreateFab());
      await tester.pumpAndSettle();
      await fillCreateForm(tester);
      await tapDialogButton(tester, 'Post Barang');
      await tester.pump(const Duration(milliseconds: 50));
      // Tombol sedang loading (disabled) -> tap lagi tidak mengirim request.
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      await tester.tap(find.byType(ElevatedButton).last, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(posts, 1);
    });
  });

  group('UPDATE - Edit Barang', () {
    final ownedItems = [
      barterJson(id: 'a1', title: 'nokia', percentage: 70, isOwner: true),
      barterJson(id: 'b2', title: 'squishy', percentage: 100),
    ];

    testWidgets('tombol Edit hanya muncul di barang milik sendiri', (
      tester,
    ) async {
      await pumpPage(
        tester,
        serviceWith((_) async => jsonResponse(ownedItems, 200), loggedIn: true),
      );
      expect(find.byTooltip('Edit Barang'), findsOneWidget);
    });

    testWidgets('tanpa is_owner, kepemilikan dicek dari username login', (
      tester,
    ) async {
      final items = [
        {...ownedItems[0]}..remove('is_owner'),
        {...ownedItems[1]}..remove('is_owner'),
      ];
      items[0]['owner_username'] = 'aishaaa';
      await pumpPage(
        tester,
        serviceWith(
          (_) async => jsonResponse(items, 200),
          loggedIn: true,
          username: 'aishaaa',
        ),
      );
      expect(find.byTooltip('Edit Barang'), findsOneWidget);
    });

    testWidgets('belum login -> tidak ada tombol Edit', (tester) async {
      await pumpPage(
        tester,
        serviceWith((_) async => jsonResponse(sampleItems, 200)),
      );
      expect(find.byTooltip('Edit Barang'), findsNothing);
    });

    testWidgets('form berisi data lama; Batal tidak mengirim request', (
      tester,
    ) async {
      var patches = 0;
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'PATCH') patches++;
          return jsonResponse(ownedItems, 200);
        }, loggedIn: true),
      );
      await tester.tap(find.byTooltip('Edit Barang'));
      await tester.pumpAndSettle();

      final title = tester.widget<TextFormField>(
        find.byKey(const ValueKey('barter_title')),
      );
      expect(title.controller?.text, 'nokia');
      final location = tester.widget<TextFormField>(
        find.byKey(const ValueKey('barter_location')),
      );
      expect(location.controller?.text, 'Depok');

      await tester.enterText(
        find.byKey(const ValueKey('barter_title')),
        'nokia baru',
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(patches, 0);
      expect(find.text('nokia'), findsOneWidget);
      expect(find.text('nokia baru'), findsNothing);
    });

    testWidgets('sukses: PATCH ke UUID asli, hanya field yang berubah', (
      tester,
    ) async {
      final db = ownedItems.map((e) => {...e}).toList();
      http.Request? patchReq;
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'PATCH') {
            patchReq = req;
            final changes = jsonDecode(req.body) as Map<String, dynamic>;
            db[0] = {...db[0], ...changes};
            return jsonResponse(db[0], 200);
          }
          return jsonResponse(db, 200);
        }, loggedIn: true),
      );
      await tester.tap(find.byTooltip('Edit Barang'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('barter_title')),
        'nokia 3310',
      );
      final categoryField = find.byKey(const ValueKey('barter_category'));
      await tester.ensureVisible(categoryField);
      await tester.tap(categoryField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elektronik').last);
      await tester.pumpAndSettle();
      await tapDialogButton(tester, 'Simpan Perubahan');
      await tester.pumpAndSettle();

      final req = patchReq!;
      expect(req.url.toString(), '$_base/add_items/api/barter/a1/');
      expect(jsonDecode(req.body), {
        'title': 'nokia 3310',
        'category': 'elektronik',
      });
      expect(req.headers['X-CSRFToken'], 'tok');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Barang berhasil diperbarui'), findsOneWidget);
      expect(find.text('nokia 3310'), findsOneWidget);
    });

    testWidgets('gagal (403): dialog tetap terbuka, data di daftar tidak '
        'berubah', (tester) async {
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'PATCH') {
            return jsonResponse({
              'message': 'Kamu bukan pemilik barang ini',
            }, 403);
          }
          return jsonResponse(ownedItems, 200);
        }, loggedIn: true),
      );
      await tester.tap(find.byTooltip('Edit Barang'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('barter_title')),
        'nokia palsu',
      );
      await tapDialogButton(tester, 'Simpan Perubahan');
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Kamu bukan pemilik barang ini'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('nokia'), findsOneWidget);
      expect(find.text('nokia palsu'), findsNothing);
    });

    testWidgets('kategori kondisi lama tidak valid -> wajib dipilih ulang', (
      tester,
    ) async {
      final items = [
        {...ownedItems[0], 'condition': '50'},
      ];
      var patches = 0;
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'PATCH') patches++;
          return jsonResponse(items, 200);
        }, loggedIn: true),
      );
      await tester.tap(find.byTooltip('Edit Barang'));
      await tester.pumpAndSettle();
      await tapDialogButton(tester, 'Simpan Perubahan');
      await tester.pumpAndSettle();
      expect(find.text('Pilih kondisi barang'), findsOneWidget);
      expect(patches, 0);
    });
  });

  group('DELETE - Hapus Barang', () {
    List<Map<String, dynamic>> owned() => [
      barterJson(id: 'a1', title: 'nokia', percentage: 70, isOwner: true),
      barterJson(id: 'b2', title: 'squishy', percentage: 100),
    ];

    testWidgets('tombol Hapus hanya muncul di barang milik sendiri', (
      tester,
    ) async {
      await pumpPage(
        tester,
        serviceWith((_) async => jsonResponse(owned(), 200), loggedIn: true),
      );
      expect(find.byTooltip('Hapus Barang'), findsOneWidget);
    });

    testWidgets('Batal tidak mengirim DELETE', (tester) async {
      var deletes = 0;
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'DELETE') deletes++;
          return jsonResponse(owned(), 200);
        }, loggedIn: true),
      );
      await tester.tap(find.byTooltip('Hapus Barang'));
      await tester.pumpAndSettle();
      expect(
        find.text('Apakah kamu yakin ingin menghapus nokia?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(deletes, 0);
      expect(find.text('nokia'), findsOneWidget);
    });

    testWidgets('sukses: DELETE ke UUID asli, 204 tanpa body, daftar '
        'dimuat ulang', (tester) async {
      final db = owned();
      http.Request? deleteReq;
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'DELETE') {
            deleteReq = req;
            db.removeWhere((e) => e['id'] == 'a1');
            return http.Response('', 204);
          }
          return jsonResponse(db, 200);
        }, loggedIn: true),
      );
      await tester.tap(find.byTooltip('Hapus Barang'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
      await tester.pumpAndSettle();

      final req = deleteReq!;
      expect(req.url.toString(), '$_base/add_items/api/barter/a1/');
      expect(req.headers['X-CSRFToken'], 'tok');
      expect(find.text('Barang berhasil dihapus'), findsOneWidget);
      expect(find.text('nokia'), findsNothing);
      expect(find.text('squishy'), findsOneWidget);
    });

    testWidgets('gagal (403/timeout): barang tidak hilang dari daftar', (
      tester,
    ) async {
      await pumpPage(
        tester,
        serviceWith((req) async {
          if (req.method == 'DELETE') {
            return jsonResponse({
              'message': 'Kamu bukan pemilik barang ini',
            }, 403);
          }
          return jsonResponse(owned(), 200);
        }, loggedIn: true),
      );
      await tester.tap(find.byTooltip('Hapus Barang'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Kamu bukan pemilik barang ini'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('nokia'), findsOneWidget);
    });
  });

  group('BarterApiService', () {
    test('timeout -> pesan yang jelas', () async {
      final service = BarterApiService(
        baseUrl: _base,
        timeout: const Duration(milliseconds: 20),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return jsonResponse([], 200);
        }),
      );
      expect(
        service.fetchItems(),
        throwsA(
          isA<BarterApiException>().having(
            (e) => e.message,
            'message',
            contains('tidak merespons'),
          ),
        ),
      );
    });

    test('respons HTML (redirect login) tidak membuat crash', () async {
      final service = BarterApiService(
        baseUrl: _base,
        client: MockClient((_) async => http.Response('<html></html>', 200)),
      );
      expect(service.fetchItems(), throwsA(isA<BarterApiException>()));
    });

    test('GET tidak mengirim CSRF, tapi mengirim cookie sesi', () async {
      late http.Request captured;
      final service = BarterApiService(
        baseUrl: _base,
        authProvider: () async =>
            const BarterAuth(cookieHeader: 'sessionid=s', csrfToken: 't'),
        client: MockClient((req) async {
          captured = req;
          return jsonResponse([], 200);
        }),
      );
      await service.fetchItems();
      expect(captured.headers['Cookie'], 'sessionid=s');
      expect(captured.headers.containsKey('X-CSRFToken'), isFalse);
    });
  });

  group('UI - layar HP', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets(
        'tanpa overflow di ${size.width.toInt()}x${size.height.toInt()}, '
        'termasuk dialog saat keyboard muncul',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.view.resetViewInsets();
          });
          final items = [
            barterJson(
              id: 'a1',
              title: 'Nama barang yang sangat panjang sekali untuk card',
              percentage: 70,
              isOwner: true,
            ),
            barterJson(id: 'b2', title: 'squishy', percentage: 100),
          ];
          await tester.pumpWidget(
            MaterialApp(
              home: BarterPage(
                service: serviceWith(
                  (_) async => jsonResponse(items, 200),
                  loggedIn: true,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(findCreateFab());
          await tester.pumpAndSettle();
          // Simulasi keyboard HP terbuka.
          tester.view.viewInsets = const FakeViewPadding(bottom: 280);
          await tester.pumpAndSettle();
          final field = find.byKey(const ValueKey('barter_replacement'));
          await tester.ensureVisible(field);
          await tester.enterText(field, 'apa saja');
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Konfigurasi base URL (sama dengan modul accounts)', () {
    test('dart-define API_BASE_URL selalu menang', () {
      expect(
        resolveBarterBaseUrl(
          fromEnvironment: 'https://contoh.test',
          isRelease: true,
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'https://contoh.test',
      );
    });

    test('APK release memakai PWS kelompok', () {
      expect(
        resolveBarterBaseUrl(
          fromEnvironment: '',
          isRelease: true,
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'https://noe-andrew-repair.pws.cs.ui.ac.id',
      );
    });

    test('debug Android emulator memakai 10.0.2.2', () {
      expect(
        resolveBarterBaseUrl(
          fromEnvironment: '',
          isRelease: false,
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'http://10.0.2.2:8000',
      );
    });

    test('debug Chrome memakai localhost', () {
      expect(
        resolveBarterBaseUrl(
          fromEnvironment: '',
          isRelease: false,
          isWeb: true,
          platform: TargetPlatform.macOS,
        ),
        'http://localhost:8000',
      );
    });

    test('garis miring di akhir base URL dibuang', () async {
      late Uri url;
      final service = BarterApiService(
        baseUrl: 'https://contoh.test/',
        client: MockClient((req) async {
          url = req.url;
          return jsonResponse([], 200);
        }),
      );
      await service.fetchItems();
      expect(url.toString(), 'https://contoh.test/add_items/api/barter/');
    });
  });

  group('KERANJANG - sinkronisasi CartRepository, CartStore, & CartPage', () {
    testWidgets(
      'tambah barang lain memanggil CartRepository dan menambah ke CartStore',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        final store = CartStore(currentUserId: 'noe');
        late http.Request cartReq;
        final cartRepo = CartRepository(
          baseUrl: _base,
          client: MockClient((req) async {
            cartReq = req;
            return jsonResponse({'detail': 'ok'}, 201);
          }),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              material.DefaultMaterialLocalizations.delegate,
            ],
            home: BarterPage(
              service: serviceWith(
                (_) async => jsonResponse([
                  barterJson(
                    id: 'item-1',
                    title: 'nokia',
                    percentage: 70,
                    owner: 'aishaaa',
                  ),
                ], 200),
                loggedIn: true,
                username: 'noe',
              ),
              cartRepository: cartRepo,
              cartStore: store,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Keranjang'));
        await tester.pumpAndSettle();

        expect(cartReq.url.toString(), '$_base/api/v1/cart/');
        expect(jsonDecode(cartReq.body), {'barter': 'item-1'});
        expect(store.contains('item-1'), isTrue);
        expect(find.text('nokia ditambahkan ke keranjang.'), findsOneWidget);

        await tester.tap(find.byTooltip('Buka Keranjang'));
        await tester.pumpAndSettle();
        expect(find.byType(CartPage), findsOneWidget);
        expect(find.text('nokia'), findsOneWidget);
      },
    );

    testWidgets(
      'tetap sinkron ke CartStore saat /api/v1/cart/ mengembalikan 404 & cegah duplikat/barang sendiri',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        final store = CartStore(currentUserId: 'noe');
        var cartHits = 0;
        final cartRepo = CartRepository(
          baseUrl: _base,
          client: MockClient((_) async {
            cartHits++;
            return http.Response('', 404);
          }),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              material.DefaultMaterialLocalizations.delegate,
            ],
            home: BarterPage(
              service: serviceWith(
                (_) async => jsonResponse([
                  barterJson(
                    id: 'other-1',
                    title: 'sepeda',
                    percentage: 85,
                    owner: 'aishaaa',
                  ),
                  barterJson(
                    id: 'own-1',
                    title: 'kamera',
                    percentage: 90,
                    owner: 'noe',
                  ),
                ], 200),
                loggedIn: true,
                username: 'noe',
              ),
              cartRepository: cartRepo,
              cartStore: store,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cartButtons = find.byTooltip('Keranjang');
        await tester.tap(cartButtons.at(0));
        await tester.pumpAndSettle();
        expect(cartHits, 1);
        expect(store.contains('other-1'), isTrue);
        expect(find.text('sepeda ditambahkan ke keranjang.'), findsOneWidget);

        // Duplikat tidak memanggil backend lagi.
        await tester.tap(cartButtons.at(0));
        await tester.pumpAndSettle();
        expect(cartHits, 1);
        expect(find.text('Barang sudah ada di keranjang.'), findsOneWidget);

        // Barang sendiri ditolak sebelum memanggil backend atau mengubah store.
        await tester.tap(cartButtons.at(1));
        await tester.pumpAndSettle();
        expect(cartHits, 1);
        expect(store.contains('own-1'), isFalse);
        expect(
          find.text('Tidak dapat menyimpan barang sendiri.'),
          findsOneWidget,
        );
      },
    );
  });

  group('FALLBACK 404 & DETAIL - PostRepository & refresh otomatis', () {
    testWidgets(
      'saat /add_items/api/barter/ 404, jatuh ke PostRepository untuk Read/Create/Edit/Delete',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        final repo = DemoProfilePostRepository(
          initialPosts: [
            ProfilePost(
              id: 'p-1',
              title: 'Kamera Analog',
              description: 'Masih mulus',
              thumbnail: 'https://placehold.co/600x400.png',
              itemLocation: 'Depok',
              locationCode: '3276',
              categoryCode: 'hobi',
              categoryLabel: 'Hobi',
              condition: PostCondition.good,
              conditionLabel: PostCondition.good.label,
              status: PostStatus.available,
              statusLabel: PostStatus.available.label,
              itemReplacement: 'Lensa 50mm',
              createdAt: DateTime(2025, 1, 1),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              material.DefaultMaterialLocalizations.delegate,
            ],
            home: BarterPage(
              service: serviceWith(
                (_) async => http.Response('Not Found', 404),
                loggedIn: true,
                username: 'noe',
              ),
              postRepository: repo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kamera Analog'), findsOneWidget);

        // Create via PostFormPage (foto kosong opsional + Domisili akun + autocomplete)
        await tester.tap(findCreateFab());
        await tester.pumpAndSettle();
        expect(find.byType(PostFormPage), findsOneWidget);

        final locationCtrl = tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('post_form_location')),
            )
            .controller;
        expect(locationCtrl?.text, 'Kota Depok, Jawa Barat');
        await tester.enterText(
          find.byKey(const ValueKey('post_form_location')),
          'Bandung',
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kota Bandung, Jawa Barat').first);
        await tester.pumpAndSettle();
        expect(locationCtrl?.text, 'Kota Bandung, Jawa Barat');
        await tester.tap(find.text('Domisili akun'));
        await tester.pumpAndSettle();
        expect(locationCtrl?.text, 'Kota Depok, Jawa Barat');

        await tester.enterText(
          find.byKey(const ValueKey('post_form_title')),
          'Sepeda Lipat',
        );
        await tester.enterText(
          find.byKey(const ValueKey('post_form_description')),
          'Sepeda lipat masih bagus',
        );
        final categoryField = find.byKey(const ValueKey('post_form_category'));
        await tester.ensureVisible(categoryField);
        await tester.tap(categoryField);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hobi').last);
        await tester.pumpAndSettle();

        final submitBtn = find.byKey(const ValueKey('post_form_submit'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('Sepeda Lipat'), findsOneWidget);

        // Edit via PostFormPage
        await tester.tap(find.byTooltip('Edit Barang').first);
        await tester.pumpAndSettle();
        expect(find.byType(PostFormPage), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('post_form_title')),
          'Sepeda Lipat Baru',
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('Sepeda Lipat Baru'), findsOneWidget);

        // Delete via fallback PostRepository
        await tester.tap(find.byTooltip('Hapus Barang').first);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
        await tester.pumpAndSettle();
        expect(find.text('Barang berhasil dihapus'), findsOneWidget);
      },
    );

    testWidgets(
      'saat /add_items/api/barter/ gagal CORS/jaringan (statusCode null), jatuh ke PostRepository',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        final repo = DemoProfilePostRepository(
          initialPosts: [
            ProfilePost(
              id: 'cors-1',
              title: 'Lampu Belajar CORS',
              description: 'Terang normal',
              thumbnail: defaultPostThumbnailUrl,
              itemLocation: 'Kota Depok, Jawa Barat',
              locationCode: '3276',
              categoryCode: 'perabot',
              categoryLabel: 'Perabot',
              condition: PostCondition.newCondition,
              conditionLabel: PostCondition.newCondition.label,
              status: PostStatus.available,
              statusLabel: PostStatus.available.label,
              itemReplacement: 'Stopkontak',
              createdAt: DateTime(2025, 2, 1),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: BarterPage(
              service: serviceWith(
                (_) async => throw http.ClientException('XMLHttpRequest error'),
                loggedIn: true,
                username: 'noe',
              ),
              postRepository: repo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lampu Belajar CORS'), findsOneWidget);
        expect(find.text('Kondisi: Baru'), findsOneWidget);

        // Edit barang membuka PostFormPage dengan default thumbnail dikosongkan.
        await tester.tap(find.byTooltip('Edit Barang').first);
        await tester.pumpAndSettle();
        expect(find.byType(PostFormPage), findsOneWidget);
        final thumbField = tester.widget<TextFormField>(
          find.byKey(const ValueKey('post_form_thumbnail')),
        );
        expect(thumbField.controller?.text, isEmpty);
        await tester.enterText(
          find.byKey(const ValueKey('post_form_title')),
          'Lampu Belajar Updated',
        );
        final submitBtn = find.byKey(const ValueKey('post_form_submit'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('Lampu Belajar Updated'), findsOneWidget);
      },
    );

    testWidgets(
      'membuka BarterDetailsPage lalu kembali memuat ulang daftar barang',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        var fetchCount = 0;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              material.DefaultMaterialLocalizations.delegate,
            ],
            home: BarterPage(
              service: serviceWith((req) async {
                if (req.url.path == '/add_items/api/barter/') {
                  fetchCount++;
                  return jsonResponse([
                    barterJson(
                      id: 'd-1',
                      title: 'Mouse Wireless',
                      percentage: 90,
                      owner: 'aishaaa',
                    ),
                  ], 200);
                }
                return http.Response('Not Found', 404);
              }),
              cartStore: CartStore(currentUserId: 'noe'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(fetchCount, 1);

        await tester.tap(find.text('Mouse Wireless'));
        await tester.pumpAndSettle();
        expect(find.byType(BarterDetailsPage), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
        await tester.pumpAndSettle();
        expect(fetchCount, 2);
      },
    );
  });

  group('INTEGRASI AUTH & DARK MODE', () {
    test('AccountApiService menyimpan currentProfile dan csrfToken', () async {
      final api = AccountApiService(
        baseUrl: _base,
        client: MockClient((req) async {
          if (req.url.path.endsWith('/csrf/')) {
            return jsonResponse({'csrfToken': 'csrf-123'}, 200);
          }
          if (req.url.path.endsWith('/login/')) {
            return http.Response(
              jsonEncode({
                'csrfToken': 'csrf-login',
                'profile': {
                  'username': 'noe',
                  'email': 'noe@example.com',
                  'full_name': 'Noe',
                  'domicile': 'Kota Depok',
                  'social_contact': '@noe',
                  'is_complete': true,
                },
              }),
              200,
              headers: {
                'content-type': 'application/json',
                'set-cookie': 'sessionid=sess-1; Path=/, csrftoken=csrf-login',
              },
            );
          }
          if (req.url.path.endsWith('/logout/')) {
            return jsonResponse({'detail': 'ok'}, 200);
          }
          return http.Response('', 404);
        }),
      );

      final profile = await api.login(username: 'noe', password: 'secret');
      expect(profile.username, 'noe');
      expect(api.currentProfile?.username, 'noe');
      expect(api.csrfToken, 'csrf-login');

      await api.logout();
      expect(api.currentProfile, isNull);
      expect(api.csrfToken, isNull);
    });

    testWidgets(
      'MyApp menghubungkan AccountApiService ke marketplace /forum/ + /posts/ dan PostFormPage tanpa /add_items/',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        var addItemsCalled = false;
        http.Request? postCreateReq;
        final ownPostsDb = <Map<String, dynamic>>[
          {
            'id': 'own-1',
            'owner': 1,
            'title': 'Headphone Studio',
            'description': 'Suara jernih',
            'thumbnail': 'https://placehold.co/300x300.png',
            'item_location': 'Kota Depok, Jawa Barat',
            'location_code': '3276',
            'category': 'elektronik',
            'category_label': 'Elektronik',
            'condition': 'GOOD',
            'condition_label': 'Bekas - Layak Pakai',
            'status': 'AVAILABLE',
            'status_label': 'Tersedia',
            'item_replacement': 'Mic condenser',
            'created_at': '2026-12-01T10:00:00Z',
            'offers_count': 0,
          },
        ];
        final forumDb = <Map<String, dynamic>>[
          {
            'id': 'forum-other-1',
            'title': 'Tas Selempang',
            'owner': 'aishaaa',
            'location_code': '3271',
            'location': 'Kota Bogor, Jawa Barat',
            'category_code': 'pakaian',
            'category_label': 'Pakaian',
            'preferred_barter': 'Buku Flutter',
            'status': 'Tersedia',
          },
          {
            'id': 'own-1',
            'title': 'Headphone Studio',
            'owner': 'noe',
            'location_code': '3276',
            'location': 'Kota Depok, Jawa Barat',
            'category_code': 'elektronik',
            'category_label': 'Elektronik',
            'preferred_barter': 'Mic condenser',
            'status': 'Tersedia',
          },
        ];

        final api = AccountApiService(
          baseUrl: _base,
          client: MockClient((req) async {
            final path = req.url.path;
            if (path.startsWith('/add_items/')) {
              addItemsCalled = true;
            }
            if (path.endsWith('/accounts/csrf/')) {
              return jsonResponse({'csrfToken': 'csrf-tok'}, 200);
            }
            if (path.endsWith('/accounts/login/')) {
              return http.Response(
                jsonEncode({
                  'csrfToken': 'csrf-tok',
                  'profile': {
                    'username': 'noe',
                    'email': 'noe@example.com',
                    'full_name': 'Noe',
                    'domicile': 'Kota Depok, Jawa Barat',
                    'domicile_code': '3276',
                    'social_contact': '@noe',
                    'is_complete': true,
                  },
                }),
                200,
                headers: {
                  'content-type': 'application/json',
                  'set-cookie': 'sessionid=sess-abc; Path=/',
                },
              );
            }
            if (path.endsWith('/accounts/profile/')) {
              return jsonResponse({
                'username': 'noe',
                'email': 'noe@example.com',
                'full_name': 'Noe',
                'domicile': 'Kota Depok, Jawa Barat',
                'domicile_code': '3276',
                'social_contact': '@noe',
                'is_complete': true,
              }, 200);
            }
            if (path == '/api/profile-post/posts/forum/' &&
                req.method == 'GET') {
              return jsonResponse({'forum_posts': forumDb}, 200);
            }
            if (path == '/api/profile-post/posts/' && req.method == 'GET') {
              return jsonResponse({
                'count': ownPostsDb.length,
                'next': null,
                'results': ownPostsDb,
              }, 200);
            }
            if (path == '/api/profile-post/posts/regions/' &&
                req.method == 'GET') {
              return jsonResponse({
                'results': [
                  {'code': '3276', 'name': 'Kota Depok, Jawa Barat'},
                ],
              }, 200);
            }
            if (path == '/api/profile-post/posts/' && req.method == 'POST') {
              postCreateReq = req;
              final body = jsonDecode(req.body) as Map<String, dynamic>;
              final created = {
                'id': 'own-2',
                'owner': 1,
                'title': body['title'],
                'description': body['description'],
                'thumbnail': (body['thumbnail'] ?? '').toString(),
                'item_location': body['item_location'],
                'location_code': body['location_code'] ?? '',
                'category': body['category'],
                'category_label': 'Hobi',
                'condition': body['condition'] ?? 'GOOD',
                'condition_label': 'Bekas - Layak Pakai',
                'status': 'AVAILABLE',
                'status_label': 'Tersedia',
                'item_replacement': body['item_replacement'] ?? '',
                'created_at': '2026-12-09T10:00:00Z',
                'offers_count': 0,
              };
              ownPostsDb.insert(0, created);
              forumDb.insert(0, {
                'id': 'own-2',
                'title': body['title'],
                'owner': 'noe',
                'location_code': body['location_code'] ?? '',
                'location': body['item_location'],
                'category_code': body['category'],
                'category_label': 'Hobi',
                'preferred_barter': body['item_replacement'] ?? '',
                'status': 'Tersedia',
              });
              return jsonResponse(created, 201);
            }
            return jsonResponse({'detail': 'Not Found'}, 404);
          }),
        );

        await api.login(username: 'noe', password: 'secret');
        await tester.pumpWidget(
          MyApp(
            accountService: api,
            postRepository: HttpProfilePostRepository(
              baseUrl: api.baseUrl,
              client: api.moduleClient(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(addItemsCalled, isFalse);
        expect(find.text('Tas Selempang'), findsOneWidget);
        expect(find.text('Headphone Studio'), findsOneWidget);

        final headerBottom = tester
            .getRect(find.byKey(const ValueKey('repair_header_bar')))
            .bottom;
        expect(
          tester.getRect(find.byType(TextField)).top,
          greaterThanOrEqualTo(headerBottom),
        );

        // Hanya Headphone Studio milik 'noe' yang punya tombol Edit/Hapus.
        expect(find.byTooltip('Edit Barang'), findsOneWidget);
        expect(find.byTooltip('Hapus Barang'), findsOneWidget);

        // Membuka item marketplace orang lain dari /forum/ menampilkan aksi visitor.
        await tester.tap(find.text('Tas Selempang'));
        await tester.pumpAndSettle();
        expect(find.byType(BarterDetailsPage), findsOneWidget);
        expect(find.text('Tambah ke Keranjang'), findsOneWidget);
        expect(find.text('Ajukan Penawaran'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
        await tester.pumpAndSettle();

        // FAB memakai gaya circular + seperti Profile Post dan membuka PostFormPage.
        final fabFinder = findCreateFab();
        expect(
          find.descendant(
            of: fabFinder,
            matching: find.byIcon(Icons.add_rounded),
          ),
          findsOneWidget,
        );
        await tester.tap(fabFinder);
        await tester.pumpAndSettle();
        expect(find.byType(PostFormPage), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('post_form_title')),
          'Sepeda Lipat',
        );
        await tester.enterText(
          find.byKey(const ValueKey('post_form_description')),
          'Sepeda lipat terawat',
        );
        final categoryField = find.byKey(const ValueKey('post_form_category'));
        await tester.ensureVisible(categoryField);
        await tester.tap(categoryField);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hobi').last);
        await tester.pumpAndSettle();

        final submitBtn = find.byKey(const ValueKey('post_form_submit'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        expect(addItemsCalled, isFalse);
        expect(postCreateReq, isNotNull);
        expect(
          postCreateReq!.headers['Cookie'],
          contains('sessionid=sess-abc'),
        );
        expect(postCreateReq!.headers['X-CSRFToken'], 'csrf-tok');
        final reqBody = jsonDecode(postCreateReq!.body) as Map<String, dynamic>;
        expect(reqBody['title'], 'Sepeda Lipat');
        expect(reqBody['category'], 'hobi');
        expect(reqBody.containsKey('item_year'), isFalse);
        expect(reqBody.containsKey('condition_percentage'), isFalse);
        expect(find.text('Sepeda Lipat'), findsOneWidget);
      },
    );

    testWidgets(
      'BarterFormDialog mendukung foto opsional, Domisili akun, dan autocomplete wilayah',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        Map<String, dynamic>? submittedPayload;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (_) => BarterFormDialog(
                          title: 'Post Barang',
                          submitLabel: 'Post Barang',
                          userSummary: const ProfileUserSummary(
                            displayName: 'Noe',
                            defaultLocationCode: '3276',
                            defaultLocationLabel: 'Kota Depok, Jawa Barat',
                          ),
                          onSearchRegions: (query) async => const [
                            RegionOption(
                              code: '3273',
                              name: 'Kota Bandung, Jawa Barat',
                            ),
                          ],
                          onSubmit: (payload) async {
                            submittedPayload = payload;
                            return payload;
                          },
                        ),
                      );
                    },
                    child: const Text('Buka Form'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Form'));
        await tester.pumpAndSettle();

        final locCtrl = tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('barter_location')),
            )
            .controller;
        expect(locCtrl?.text, 'Kota Depok, Jawa Barat');

        await tester.enterText(
          find.byKey(const ValueKey('barter_location')),
          'Bandung',
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kota Bandung, Jawa Barat').first);
        await tester.pumpAndSettle();
        expect(locCtrl?.text, 'Kota Bandung, Jawa Barat');

        await tester.tap(find.byKey(const ValueKey('barter_use_domicile')));
        await tester.pumpAndSettle();
        expect(locCtrl?.text, 'Kota Depok, Jawa Barat');

        await fillCreateForm(
          tester,
          thumbnail: '',
          location: 'Kota Depok, Jawa Barat',
        );
        await tapDialogButton(tester, 'Post Barang');
        await tester.pumpAndSettle();

        expect(submittedPayload, isNotNull);
        expect(submittedPayload!['title'], 'Sepeda Lipat');
        expect(submittedPayload!['thumbnail'], '');
        expect(submittedPayload!['category'], 'hobi');
        expect(submittedPayload!.containsKey('item_year'), isFalse);
        expect(submittedPayload!.containsKey('condition_percentage'), isFalse);
      },
    );

    testWidgets(
      'Emerald Pine Dark Mode menata Scaffold, Card, Banner, Form, dan Delete dialog tanpa overflow',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 700);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            darkTheme: RepairAppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: Scaffold(
              extendBodyBehindAppBar: true,
              appBar: const RepairHeaderBar(
                showBackButton: false,
                roundedBottom: true,
              ),
              body: BarterPage(
                showAppBar: false,
                service: serviceWith(
                  (_) async => jsonResponse([
                    barterJson(
                      id: 'dark-1',
                      title: 'Laptop Bekas',
                      percentage: 82,
                      isOwner: true,
                    ),
                  ], 200),
                  loggedIn: true,
                  username: 'noe',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final innerScaffold = tester.widget<Scaffold>(
          find
              .descendant(
                of: find.byType(BarterPage),
                matching: find.byType(Scaffold),
              )
              .first,
        );
        expect(innerScaffold.backgroundColor, RepairPalette.darkScaffold);

        final card = tester.widget<Card>(find.byType(Card).first);
        expect(card.color, RepairPalette.darkSurface);

        // Buka form Post Barang dalam dark mode.
        await tester.tap(findCreateFab());
        await tester.pumpAndSettle();
        final formDialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
        expect(formDialog.backgroundColor, RepairPalette.darkSurface);
        expect(find.byType(BarterFormDialog), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        // Buka dialog hapus dalam dark mode.
        await tester.tap(find.byTooltip('Hapus Barang'));
        await tester.pumpAndSettle();
        final deleteDialog = tester.widget<AlertDialog>(
          find.byType(AlertDialog),
        );
        expect(deleteDialog.backgroundColor, RepairPalette.darkSurface);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
