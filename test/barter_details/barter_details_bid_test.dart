import 'dart:async';
import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    as material
    show DefaultMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter_details/models/barter_response.dart';
import 'package:repair_mobile/barter_details/models/bid_response.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_page.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_screen.dart';
import 'package:repair_mobile/barter_details/screens/bid_form_screen.dart';
import 'package:repair_mobile/barter_details/screens/bid_repository.dart';
import 'package:repair_mobile/barter_details/screens/cart_repository.dart';
import 'package:repair_mobile/profile-post/services/demo_profile_post_repository.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

const _base = 'http://test.local';

void main() {
  group('BidRepository', () {
    test('menggunakan /api/v1/bids/ bila tersedia (201)', () async {
      late http.Request captured;
      final repo = BidRepository(
        baseUrl: '$_base/',
        getToken: () async => 'tok-123',
        client: MockClient((req) async {
          captured = req;
          return http.Response(
            jsonEncode({
              'id': 'bid-1',
              'target': 'target-1',
              'replacement_item': 'Mouse Gaming',
              'replacement_description': 'Masih mulus',
              'condition': 'GOOD',
              'status': 'pending',
            }),
            201,
          );
        }),
      );

      final bid = await repo.submit(
        const BidRequest(
          target: 'target-1',
          replacementItem: 'Mouse Gaming',
          replacementDescription: 'Masih mulus',
          condition: BidCondition.good,
        ),
      );

      expect(captured.url.toString(), '$_base/api/v1/bids/');
      expect(captured.headers['Authorization'], 'Token tok-123');
      expect(bid.id, 'bid-1');
      expect(bid.status, BidStatus.pending);
    });

    test('saat /api/v1/bids/ mengembalikan 404, fallback ke /barter/<id>/bid/ dan sukses (201)', () async {
      final paths = <String>[];
      late http.Request fallbackReq;
      final repo = BidRepository(
        baseUrl: _base,
        client: MockClient((req) async {
          paths.add(req.url.path);
          if (req.url.path == '/api/v1/bids/') {
            return http.Response('Not Found', 404);
          }
          if (req.url.path == '/barter/target-uuid-1/bid/') {
            fallbackReq = req;
            return http.Response(
              jsonEncode({'message': 'Penawaran berhasil diajukan!'}),
              201,
            );
          }
          return http.Response('Not Found', 404);
        }),
      );

      final bid = await repo.submit(
        const BidRequest(
          target: 'target-uuid-1',
          replacementItem: 'Keyboard Mechanical',
          replacementDescription: 'Switch brown lengkap dus',
          replacementCategory: 'elektronik',
          replacementLocation: 'Kota Depok, Jawa Barat',
          replacementLocationCode: '3276',
          condition: BidCondition.good,
        ),
      );

      expect(paths, ['/api/v1/bids/', '/barter/target-uuid-1/bid/']);
      expect(fallbackReq.method, 'POST');
      expect(fallbackReq.bodyFields['replacement_item'], 'Keyboard Mechanical');
      expect(fallbackReq.bodyFields['replacement_category'], 'elektronik');
      expect(fallbackReq.bodyFields['replacement_location_code'], '3276');
      expect(fallbackReq.bodyFields['condition'], 'GOOD');
      expect(bid.target, 'target-uuid-1');
      expect(bid.status, BidStatus.pending);
    });

    test(
      'menguraikan error validasi Django BidForm dari fallback 400',
      () async {
        final repo = BidRepository(
          baseUrl: _base,
          client: MockClient((req) async {
            if (req.url.path == '/api/v1/bids/') {
              return http.Response('Not Found', 404);
            }
            return http.Response(
              jsonEncode({
                'errors': {
                  'replacement_location': [
                    {'message': 'Pilih wilayah dari daftar.'},
                  ],
                },
              }),
              400,
            );
          }),
        );

        await expectLater(
          repo.submit(
            const BidRequest(
              target: 't-1',
              replacementItem: 'Barang',
              replacementDescription: 'Deskripsi',
            ),
          ),
          throwsA(
            isA<BidException>().having(
              (e) => e.message,
              'message',
              'replacement_location: Pilih wilayah dari daftar.',
            ),
          ),
        );
      },
    );
  });

  group('BarterDetails & BidFormScreen UI', () {
    testWidgets(
      'BarterDetailsScreen tidak lagi menampilkan info tahun barang',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            home: const BarterDetailsScreen(
              data: BarterDetailData(
                title: 'Kamera Mirrorless',
                thumbnailUrl: '',
                brand: 'Tripod',
                condition: 'GOOD',
                location: 'Kota Depok',
                description: 'Kondisi bagus',
                ownerName: 'Aisha',
                ownerAvatarUrl: '',
                ownerRating: 5,
              ),
              otherItems: [
                OtherItemData(
                  title: 'Lensa 50mm',
                  thumbnailUrl: '',
                  brand: 'Tas Kamera',
                  condition: 'NEW',
                  location: 'Bogor',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.calendar_month_outlined), findsNothing);
        expect(find.text('Kamera Mirrorless'), findsOneWidget);
        expect(find.text('Lensa 50mm'), findsOneWidget);
      },
    );

    testWidgets(
      'BidFormScreen mengikuti Emerald Pine Dark Mode dan kirim penawaran via fallback 404',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 740);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var submittedViaAjax = false;
        final client = MockClient((req) async {
          if (req.url.path == '/api/v1/barters/item-1/') {
            return http.Response(
              jsonEncode({
                'barter': {
                  'id': 'item-1',
                  'title': 'Sepeda Lipat',
                  'description': 'Terawat',
                  'thumbnail': '',
                  'condition': 'GOOD',
                  'item_year': 2021,
                  'item_replacement': 'Kamera',
                  'item_location': 'Kota Depok',
                  'status': 'AVAILABLE',
                },
                'owner': {
                  'id': '2',
                  'username': 'aishaaa',
                  'name': 'Aisha',
                  'initials': 'AI',
                  'contact': '@aishaaa',
                  'rating': 5.0,
                  'review_count': 1,
                },
                'is_owner': false,
                'other_items': const [],
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/bids/') {
            return http.Response('Not Found', 404);
          }
          if (req.url.path == '/barter/item-1/bid/') {
            submittedViaAjax = true;
            return http.Response(
              jsonEncode({'message': 'Penawaran berhasil diajukan!'}),
              201,
            );
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            darkTheme: RepairAppTheme.dark(),
            themeMode: ThemeMode.dark,
            localizationsDelegates: const [
              material.DefaultMaterialLocalizations.delegate,
            ],
            home: BarterDetailsPage(
              barterId: 'item-1',
              baseUrl: _base,
              client: client,
              postRepository: DemoProfilePostRepository(initialPosts: const []),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tahun barang (2021 / ikon kalender) tidak muncul di detail barang.
        expect(find.byIcon(Icons.calendar_month_outlined), findsNothing);
        expect(find.text('2021'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('detail_make_offer_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(BidFormScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('bid_form_percent')), findsNothing);
        expect(
          find.byKey(const ValueKey('bid_form_condition')),
          findsOneWidget,
        );
        expect(find.byType(RepairHeaderBar), findsOneWidget);
        final bidScaffold = tester.widget<Scaffold>(
          find
              .descendant(
                of: find.byType(BidFormScreen),
                matching: find.byType(Scaffold),
              )
              .first,
        );
        expect(bidScaffold.backgroundColor, RepairPalette.darkScaffold);

        await tester.enterText(
          find.byKey(const ValueKey('bid_form_name')),
          'Kamera Sony',
        );
        await tester.enterText(
          find.byKey(const ValueKey('bid_form_description')),
          'Lensa kit lengkap',
        );
        final saveBtn = find.widgetWithText(ElevatedButton, 'Simpan');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(submittedViaAjax, isTrue);
        expect(find.byType(BidFormScreen), findsNothing);
        expect(find.text('Penawaran berhasil diajukan.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BarterDetailsPage fallback ke /api/profile-post/posts/forum/ saat detail endpoint 404 dan memetakan kondisi GOOD',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final client = MockClient((req) async {
          if (req.url.path == '/api/profile-post/posts/forum/') {
            return http.Response(
              jsonEncode({
                'forum_posts': [
                  {
                    'id': 'forum-post-404',
                    'owner': 'budi',
                    'owner_contact': '@budi_wa',
                    'title': 'Headset Wireless',
                    'description': 'Baterai awet, jarang dipakai.',
                    'thumbnail': '/media/items/headset.jpg',
                    'condition': 'GOOD',
                    'location': 'Bandung',
                    'location_code': '3273',
                    'category_code': 'elektronik',
                    'category_label': 'Elektronik',
                    'preferred_barter': 'Mousepad Besar',
                    'status': 'Tersedia',
                  },
                ],
              }),
              200,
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
            home: BarterDetailsPage(
              barterId: 'forum-post-404',
              baseUrl: _base,
              client: client,
              postRepository: DemoProfilePostRepository(initialPosts: const []),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Headset Wireless'), findsOneWidget);
        expect(find.text('Bekas - Layak Pakai'), findsOneWidget);
        expect(find.text('@budi_wa'), findsOneWidget);
        expect(find.text('Bandung'), findsOneWidget);
        expect(find.text('Ajukan Penawaran'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BarterDetailsPage mengembalikan changed=true saat Tambah ke Keranjang berhasil',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        bool? poppedChanged;
        final client = MockClient((req) async {
          if (req.url.path == '/api/v1/barters/item-cart-1/') {
            return http.Response(
              jsonEncode({
                'barter': {
                  'id': 'item-cart-1',
                  'title': 'Lampu Meja LED',
                  'description': 'Terang dan hemat',
                  'thumbnail': '',
                  'condition': 'NEW',
                  'item_replacement': 'Kabel USB-C',
                  'item_location': 'Kota Depok',
                  'status': 'AVAILABLE',
                },
                'owner': {
                  'id': '9',
                  'username': 'rina',
                  'name': 'Rina',
                  'initials': 'RI',
                },
                'is_owner': false,
                'other_items': const [],
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/cart/' && req.method == 'POST') {
            return http.Response(jsonEncode({'detail': 'ok'}), 201);
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      poppedChanged = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BarterDetailsPage(
                            barterId: 'item-cart-1',
                            baseUrl: _base,
                            client: client,
                          ),
                        ),
                      );
                    },
                    child: const Text('Buka'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka'));
        await tester.pumpAndSettle();

        expect(find.text('Baru'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('detail_add_to_cart_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Ditambahkan ke keranjang.'), findsOneWidget);
        // Wait for auto-dismiss timer so the toast clears before tapping Back.
        await tester.pump(const Duration(seconds: 4));

        await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
        await tester.pumpAndSettle();
        expect(poppedChanged, isTrue);
      },
    );

    testWidgets(
      'pengunjung yang sudah menawar melihat Sudah di Keranjang, Ubah Penawaran terisi awal, dan Batalkan Penawaran',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        String? patchedItem;
        bool cancelled = false;
        final client = MockClient((req) async {
          if (req.url.path == '/api/v1/barters/item-offered-1/') {
            return http.Response(
              jsonEncode({
                'barter': {
                  'id': 'item-offered-1',
                  'title': 'Gitar Akustik',
                  'description': 'Suara jernih',
                  'thumbnail': '',
                  'condition': 'GOOD',
                  'item_replacement': 'Keyboard',
                  'item_location': 'Kota Depok',
                  'status': 'AVAILABLE',
                },
                'owner': {
                  'id': '5',
                  'username': 'dina',
                  'name': 'Dina',
                  'initials': 'DI',
                  'contact': '@dina_wa',
                },
                'is_owner': false,
                'in_cart': true,
                'user_has_offered': true,
                'my_offer': {
                  'id': 'bid-uuid-1',
                  'target': 'item-offered-1',
                  'replacement_item': 'Keyboard Mini',
                  'replacement_description': 'Masih lengkap dus',
                  'replacement_category': 'hobi',
                  'replacement_location': 'Kota Depok, Jawa Barat',
                  'replacement_location_code': '3276',
                  'condition': 'NEW',
                  'status': 'pending',
                },
                'other_items': const [],
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/bids/bid-uuid-1/' &&
              req.method == 'PATCH') {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            patchedItem = body['replacement_item']?.toString();
            expect(body.containsKey('condition_percentage'), isFalse);
            return http.Response(
              jsonEncode({
                'id': 'bid-uuid-1',
                'target': 'item-offered-1',
                'replacement_item': patchedItem,
                'replacement_description': body['replacement_description'],
                'condition': body['condition'],
                'status': 'pending',
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/bids/bid-uuid-1/' &&
              req.method == 'DELETE') {
            cancelled = true;
            return http.Response('', 204);
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            localizationsDelegates: const [
              material.DefaultMaterialLocalizations.delegate,
            ],
            home: BarterDetailsPage(
              barterId: 'item-offered-1',
              baseUrl: _base,
              client: client,
              postRepository: DemoProfilePostRepository(initialPosts: const []),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('detail_offer_submitted_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('detail_already_in_cart_btn')),
          findsOneWidget,
        );
        expect(find.text('Ubah Penawaran'), findsOneWidget);
        expect(find.text('Batalkan Penawaran'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('detail_make_offer_btn')));
        await tester.pumpAndSettle();

        expect(
          find.widgetWithText(BidFormScreen, 'Ubah Penawaran'),
          findsOneWidget,
        );
        expect(find.text('Keyboard Mini'), findsOneWidget);
        expect(find.text('Baru'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('bid_form_name')),
          'Keyboard Mechanical',
        );
        final saveBtn = find.widgetWithText(ElevatedButton, 'Simpan');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(patchedItem, 'Keyboard Mechanical');
        expect(find.text('Penawaran berhasil diperbarui.'), findsOneWidget);
        expect(find.textContaining('Keyboard Mechanical'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));

        await tester.tap(find.byKey(const ValueKey('detail_cancel_offer_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Batalkan'));
        await tester.pumpAndSettle();

        expect(cancelled, isTrue);
        expect(find.text('Penawaran berhasil dibatalkan.'), findsOneWidget);
        expect(find.text('Ajukan Penawaran'), findsOneWidget);
      },
    );

    testWidgets(
      'barang BARTERED menampilkan tombol Beri Ulasan untuk penawar terpilih dan menyembunyikan tombol penawaran/keranjang',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        bool postedReview = false;
        final client = MockClient((req) async {
          if (req.url.path == '/api/v1/barters/item-bartered-1/') {
            return http.Response(
              jsonEncode({
                'barter': {
                  'id': 'item-bartered-1',
                  'title': 'Komik Koleksi',
                  'description': 'Lengkap 1 set',
                  'thumbnail': '',
                  'condition': 'GOOD',
                  'item_replacement': 'Novel',
                  'item_location': 'Kota Depok',
                  'status': 'BARTERED',
                },
                'owner': {
                  'id': '8',
                  'username': 'rina',
                  'name': 'Rina',
                  'initials': 'RI',
                  'contact': '@rina_wa',
                },
                'is_owner': false,
                'in_cart': true,
                'is_selected_offerer': true,
                'reviews': {'to_offerer': null, 'to_owner': null},
                'other_items': const [],
              }),
              200,
            );
          }
          if (req.url.path ==
                  '/api/profile-post/posts/item-bartered-1/reviews/' &&
              req.method == 'POST') {
            postedReview = true;
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'id': 99,
                'rating': body['rating'],
                'comment': body['comment'],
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
            home: BarterDetailsPage(
              barterId: 'item-bartered-1',
              baseUrl: _base,
              client: client,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('detail_make_offer_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('detail_add_to_cart_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('detail_offerer_bartered_card')),
          findsOneWidget,
        );
        final reviewBtn = find.byKey(const ValueKey('detail_open_review_btn'));
        expect(reviewBtn, findsOneWidget);

        await tester.ensureVisible(reviewBtn);
        await tester.tap(reviewBtn);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('review_comment_input')),
          'Barang mulus sesuai foto!',
        );
        await tester.tap(find.byKey(const ValueKey('review_submit_btn')));
        await tester.pumpAndSettle();

        expect(postedReview, isTrue);
        expect(find.text('Barang mulus sesuai foto!'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('detail_open_review_btn')),
          findsNothing,
        );
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'barang BARTERED untuk pengunjung non-pemenang menyembunyikan tombol penawaran/keranjang',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final client = MockClient((req) async {
          if (req.url.path == '/api/v1/barters/item-bartered-other/') {
            return http.Response(
              jsonEncode({
                'barter': {
                  'id': 'item-bartered-other',
                  'title': 'Sepeda Lipat',
                  'description': 'Mulus',
                  'thumbnail': '',
                  'condition': 'GOOD',
                  'item_replacement': 'Helm',
                  'item_location': 'Bogor',
                  'status': 'BARTERED',
                },
                'owner': {
                  'id': '8',
                  'username': 'rina',
                  'name': 'Rina',
                  'initials': 'RI',
                },
                'is_owner': false,
                'is_selected_offerer': false,
                'other_items': const [],
              }),
              200,
            );
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: RepairAppTheme.light(),
            home: BarterDetailsPage(
              barterId: 'item-bartered-other',
              baseUrl: _base,
              client: client,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('detail_make_offer_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('detail_add_to_cart_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('detail_unavailable_bartered_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('detail_open_review_btn')),
          findsNothing,
        );
      },
    );
  });

  group('BarterItem & CartRepository hardening', () {
    test('BarterItem.conditionText maps codes cleanly without percentage', () {
      expect(
        const BarterItem(id: '1', title: 'A', condition: 'NEW').conditionText,
        'Baru',
      );
      expect(
        const BarterItem(id: '2', title: 'B', condition: 'good').conditionText,
        'Bekas - Layak Pakai',
      );
      expect(
        const BarterItem(
          id: '3',
          title: 'C',
          condition: 'REPAIR',
        ).conditionText,
        'Butuh Perbaikan',
      );
      expect(
        const BarterItem(
          id: '4',
          title: 'D',
          condition: 'GOOD',
          conditionPercentage: 85,
        ).conditionText,
        'Bekas - Layak Pakai',
      );
    });

    test(
      'BidRepository handles timeout and invalid HTML responses clearly',
      () async {
        final timeoutRepo = BidRepository(
          baseUrl: _base,
          client: MockClient((_) => throw TimeoutException('slow')),
        );
        await expectLater(
          timeoutRepo.submit(
            const BidRequest(
              target: 't-1',
              replacementItem: 'Item',
              replacementDescription: 'Desc',
            ),
          ),
          throwsA(
            isA<BidException>().having(
              (e) => e.message,
              'message',
              'Koneksi ke server habis waktu. Silakan coba lagi.',
            ),
          ),
        );

        final htmlRepo = BidRepository(
          baseUrl: _base,
          client: MockClient(
            (_) async => http.Response('<html>Login</html>', 200),
          ),
        );
        await expectLater(
          htmlRepo.submit(
            const BidRequest(
              target: 't-1',
              replacementItem: 'Item',
              replacementDescription: 'Desc',
            ),
          ),
          throwsA(
            isA<BidException>().having(
              (e) => e.message,
              'message',
              'Respon server tidak valid. Silakan login kembali.',
            ),
          ),
        );
      },
    );

    test(
      'CartRepository normalizes trailing slash and handles 409/timeout',
      () async {
        late http.Request captured;
        final okRepo = CartRepository(
          baseUrl: '$_base/',
          getToken: () async => 'tok-cart',
          client: MockClient((req) async {
            captured = req;
            return http.Response(jsonEncode({'detail': 'ok'}), 201);
          }),
        );
        await okRepo.add('uuid-55');
        expect(captured.url.toString(), '$_base/api/v1/cart/');
        expect(captured.headers['Authorization'], 'Token tok-cart');

        final conflictRepo = CartRepository(
          baseUrl: _base,
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'detail': 'Barang ini sudah tidak tersedia.'}),
              409,
            ),
          ),
        );
        await expectLater(
          conflictRepo.add('uuid-55'),
          throwsA(
            isA<CartException>().having(
              (e) => e.message,
              'message',
              'Barang ini sudah tidak tersedia.',
            ),
          ),
        );

        final timeoutRepo = CartRepository(
          baseUrl: _base,
          client: MockClient((_) => throw TimeoutException('slow')),
        );
        await expectLater(
          timeoutRepo.add('uuid-55'),
          throwsA(
            isA<CartException>().having(
              (e) => e.message,
              'message',
              'Koneksi ke server habis waktu. Silakan coba lagi.',
            ),
          ),
        );
      },
    );
  });
}
