import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_page.dart';
import 'package:repair_mobile/profile-post/post_page.dart';
import 'package:repair_mobile/profile-post/services/demo_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/http_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';
import 'package:repair_mobile/profile-post/widgets/repair_bottom_navbar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

Widget _wrapPage(Widget child) {
  return MaterialApp(home: child);
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required ProfilePostRepository repository,
  Size size = const Size(400, 820),
  double textScale = 1.0,
  ValueChanged<RepairNavTab>? onNavTabSelected,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  await tester.pumpWidget(
    _wrapPage(
      PostPage(repository: repository, onNavTabSelected: onNavTabSelected),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  final scrollables = find.ancestor(
    of: finder,
    matching: find.byType(Scrollable),
  );
  if (scrollables.evaluate().isNotEmpty) {
    // Keep tapped controls clear of the floating RepairHeaderBar and
    // RepairBottomNavBar instead of aligning them to y = 0 under the header.
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.35);
  } else {
    await tester.ensureVisible(finder);
  }
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'renders header, banner, grid, navbar, and supports search + filter + pagination',
    (tester) async {
      final repo = DemoProfilePostRepository();
      RepairNavTab? tappedTab;
      await _pumpPage(
        tester,
        repository: repo,
        onNavTabSelected: (tab) => tappedTab = tab,
      );

      expect(find.text('Rasya Noe Aisha'), findsOneWidget);
      expect(find.text('6 posts'), findsOneWidget);
      expect(find.text('Barang yang Anda Unggah'), findsOneWidget);
      expect(find.text('Eiger Backpack 25L'), findsOneWidget);

      // 4-tab web navbar items present.
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Cart'), findsOneWidget);
      expect(find.text('Posts'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav_tab_cart')));
      await tester.pumpAndSettle();
      expect(tappedTab, RepairNavTab.cart);

      // Period stats switch works.
      await tester.tap(find.byKey(const ValueKey('stats_period_M')));
      await tester.pumpAndSettle();
      expect(find.text('5 posts'), findsOneWidget);

      // Scroll CustomScrollView down to trigger infinite-scroll / page 2 load.
      final mainScrollable = find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Raket Badminton Carbon'),
        220,
        scrollable: mainScrollable.first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Raket Badminton Carbon'), findsOneWidget);

      // Scroll back up to filter controls and open Filter sheet.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
      await tester.pumpAndSettle();
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('open_filter_sheet_btn')),
      );
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('filter_status_NEGOTIATING')),
      );
      await _tapVisible(tester, find.byKey(const ValueKey('filter_apply_btn')));

      expect(find.text('Botol Minum Insulated 750ml'), findsOneWidget);
      expect(find.text('Eiger Backpack 25L'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'supports create, edit, and delete post with confirmation modal and toast',
    (tester) async {
      final repo = DemoProfilePostRepository();
      await _pumpPage(tester, repository: repo);

      // Open Add form via FAB.
      await tester.tap(find.byKey(const ValueKey('create_post_fab')));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Barang'), findsOneWidget);

      // Empty submit shows validators.
      await _tapVisible(tester, find.byKey(const ValueKey('post_form_submit')));
      expect(find.text('Nama barang wajib diisi.'), findsOneWidget);

      // Fill valid fields matching server requirements.
      await tester.enterText(
        find.byKey(const ValueKey('post_form_title')),
        'Mousepad Deskmat',
      );
      await tester.enterText(
        find.byKey(const ValueKey('post_form_description')),
        'Ukuran 90x40cm masih sangat bersih',
      );
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('post_form_category')),
      );
      await _tapVisible(tester, find.text('Elektronik').last);
      await tester.enterText(
        find.byKey(const ValueKey('post_form_replacement')),
        'Keycaps PBT',
      );
      await _tapVisible(tester, find.byKey(const ValueKey('post_form_submit')));

      expect(find.textContaining('berhasil ditambahkan'), findsOneWidget);
      // Let the floating toast clear before tapping the top post card.
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Mousepad Deskmat'), findsOneWidget);
      expect(find.text('7 posts'), findsOneWidget);

      // Open detail of created post and edit it.
      await _tapVisible(tester, find.text('Mousepad Deskmat'));
      await _tapVisible(tester, find.byKey(const ValueKey('detail_edit_btn')));
      expect(find.text('Edit Barang'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('post_form_title')),
        'Deskmat XXL',
      );
      await _tapVisible(tester, find.byKey(const ValueKey('post_form_submit')));
      expect(find.textContaining('berhasil diperbarui'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Deskmat XXL'), findsOneWidget);

      // Delete via Confirmation Modal.
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('detail_delete_btn')),
      );
      expect(
        find.text('Apakah anda yakin ingin menghapus barang ini?'),
        findsOneWidget,
      );
      expect(
        find.text('Barang yang sudah dihapus tidak dapat dikembalikan.'),
        findsOneWidget,
      );

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('confirm_dialog_submit')),
      );
      expect(find.text('Deskmat XXL'), findsNothing);
      // Scroll back up so the profile banner stats are visible.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('6 posts'), findsOneWidget);

      // Pump past toast duration so no timer stays active.
      await tester.pump(const Duration(seconds: 4));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('supports lock offer, complete barter, and review submission', (
    tester,
  ) async {
    final repo = DemoProfilePostRepository();
    await _pumpPage(tester, repository: repo);

    await _tapVisible(tester, find.text('Eiger Backpack 25L'));
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('detail_lock_barter_btn')),
    );
    expect(find.text('Pilih Penawar'), findsOneWidget);
    expect(find.text('Noe Andrew'), findsOneWidget);

    await _tapVisible(tester, find.byKey(const ValueKey('select_offer_101')));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Penawar Terpilih'), findsOneWidget);

    await _tapVisible(
      tester,
      find.byKey(const ValueKey('detail_complete_btn')),
    );
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('confirm_dialog_submit')),
    );
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Sudah Dibarter'), findsOneWidget);

    await _tapVisible(
      tester,
      find.byKey(const ValueKey('detail_open_review_btn')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('review_comment_input')),
      'Transaksi lancar!',
    );
    await _tapVisible(tester, find.byKey(const ValueKey('review_submit_btn')));
    expect(find.text('Transaksi lancar!'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'handles narrow phone layout without overflow and shows auth error state',
    (tester) async {
      await _pumpPage(
        tester,
        repository: DemoProfilePostRepository(),
        size: const Size(320, 640),
        textScale: 1.3,
      );
      expect(find.text('Eiger Backpack 25L'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final authClient = MockClient(
        (_) async => http.Response('Forbidden', 403),
      );
      await _pumpPage(
        tester,
        repository: HttpProfilePostRepository(client: authClient),
      );
      expect(
        find.text(
          'Silakan login terlebih dahulu untuk mengakses daftar post Anda.',
        ),
        findsOneWidget,
      );
      expect(find.text('Buka Pengaturan Akun'), findsOneWidget);
    },
  );

  testWidgets(
    'keeps bottom navbar centered and width-capped on wide viewports',
    (tester) async {
      await _pumpPage(
        tester,
        repository: DemoProfilePostRepository(),
        size: const Size(1024, 800),
      );

      final navRow = find.descendant(
        of: find.byType(RepairBottomNavBar),
        matching: find.byType(Row),
      );
      expect(navRow, findsOneWidget);
      final rowRect = tester.getRect(navRow);
      // 8px horizontal padding + 4 * 112px max tab width = 456px.
      expect(rowRect.width, lessThanOrEqualTo(456));
      expect(rowRect.center.dx, closeTo(512, 1));
    },
  );

  testWidgets('renders PostPage cleanly in Emerald Pine dark mode', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 820);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: RepairAppTheme.light(),
        darkTheme: RepairAppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: PostPage(repository: DemoProfilePostRepository()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
      RepairPalette.darkScaffold,
    );
    expect(find.text('Eiger Backpack 25L'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'PostPage opens unified BarterDetailsPage directly without 404 and shows creator actions only',
    (tester) async {
      final requestedUris = <Uri>[];
      final mockClient = MockClient((request) async {
        requestedUris.add(request.url);
        final path = request.url.path;
        if (path == '/api/accounts/profile/') {
          return http.Response(
            jsonEncode({
              'username': 'dzaki',
              'full_name': 'Dzaki',
              'domicile': 'Kota Depok, Jawa Barat',
              'domicile_code': '3276',
            }),
            200,
          );
        }
        if (path == '/api/profile-post/posts/stats/') {
          return http.Response(
            jsonEncode({
              'period': 'ALL',
              'show_delta': false,
              'rating': {'value': 5.0},
              'posts': {'value': 1},
            }),
            200,
          );
        }
        if (path == '/api/profile-post/posts/') {
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'previous': null,
              'results': [
                {
                  'id': 'post-1',
                  'owner': 1,
                  'title': 'Kamera Analog',
                  'description': 'Berfungsi normal',
                  'thumbnail': '',
                  'item_location': 'Kota Depok, Jawa Barat',
                  'location_code': '3276',
                  'category': 'elektronik',
                  'category_label': 'Elektronik',
                  'condition': 'GOOD',
                  'condition_label': 'Bekas - Layak Pakai',
                  'status': 'AVAILABLE',
                  'status_label': 'Tersedia',
                  'item_replacement': 'Lensa 50mm',
                  'selected_offer': null,
                  'reviews': {'to_offerer': null, 'to_owner': null},
                  'completed_at': null,
                  'created_at': '2026-11-20T10:00:00Z',
                  'updated_at': '2026-11-20T10:00:00Z',
                  'offers_count': 2,
                },
              ],
            }),
            200,
          );
        }
        if (path == '/api/profile-post/posts/post-1/') {
          return http.Response(
            jsonEncode({
              'id': 'post-1',
              'owner': 1,
              'title': 'Kamera Analog',
              'description': 'Berfungsi normal',
              'thumbnail': '',
              'item_location': 'Kota Depok, Jawa Barat',
              'location_code': '3276',
              'category': 'elektronik',
              'category_label': 'Elektronik',
              'condition': 'GOOD',
              'condition_label': 'Bekas - Layak Pakai',
              'status': 'AVAILABLE',
              'status_label': 'Tersedia',
              'item_replacement': 'Lensa 50mm',
              'selected_offer': null,
              'reviews': {'to_offerer': null, 'to_owner': null},
              'completed_at': null,
              'created_at': '2026-11-20T10:00:00Z',
              'updated_at': '2026-11-20T10:00:00Z',
              'offers_count': 2,
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final repo = HttpProfilePostRepository(
        baseUrl: 'https://repair.test',
        client: mockClient,
      );
      await _pumpPage(tester, repository: repo);

      await _tapVisible(tester, find.text('Kamera Analog'));

      expect(find.byType(BarterDetailsPage), findsOneWidget);
      expect(find.text('Barang Lain dari Dzaki'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('detail_lock_barter_btn')),
        findsOneWidget,
      );
      expect(find.text('Lock Barter (2 tawaran)'), findsOneWidget);
      expect(find.byKey(const ValueKey('detail_edit_btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('detail_delete_btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('detail_add_to_cart_btn')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('detail_make_offer_btn')), findsNothing);
      expect(
        requestedUris.where((uri) => uri.path == '/api/v1/barters/post-1/'),
        isEmpty,
      );

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(PostPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'BarterDetailsPage shows visitor actions for non-owner and falls back on 404 for owner',
    (tester) async {
      final visitorClient = MockClient((request) async {
        if (request.url.path == '/api/v1/barters/other-1/') {
          return http.Response(
            jsonEncode({
              'barter': {
                'id': 'other-1',
                'title': 'Keyboard Mechanical',
                'description': 'Switch red masih mulus',
                'thumbnail': '',
                'condition': 'GOOD',
                'item_replacement': 'Mouse Wireless',
                'item_location': 'Jakarta',
              },
              'owner': {
                'id': '2',
                'username': 'rasya',
                'name': 'Rasya',
                'initials': 'RA',
                'rating': 4.9,
                'review_count': 3,
              },
              'is_owner': false,
              'other_items': [],
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      await tester.pumpWidget(
        _wrapPage(
          BarterDetailsPage(
            barterId: 'other-1',
            baseUrl: 'https://repair.test',
            client: visitorClient,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Keyboard Mechanical'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('detail_add_to_cart_btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('detail_make_offer_btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('detail_lock_barter_btn')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('detail_edit_btn')), findsNothing);
      expect(find.byKey(const ValueKey('detail_delete_btn')), findsNothing);

      final ownerFallbackClient = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/v1/barters/post-1/') {
          return http.Response('Not Found', 404);
        }
        if (path == '/api/profile-post/posts/post-1/') {
          return http.Response(
            jsonEncode({
              'id': 'post-1',
              'owner': 1,
              'title': 'Kamera Analog',
              'description': 'Berfungsi normal',
              'thumbnail': '',
              'item_location': 'Kota Depok, Jawa Barat',
              'location_code': '3276',
              'category': 'elektronik',
              'category_label': 'Elektronik',
              'condition': 'GOOD',
              'condition_label': 'Bekas - Layak Pakai',
              'status': 'AVAILABLE',
              'status_label': 'Tersedia',
              'item_replacement': 'Lensa 50mm',
              'selected_offer': null,
              'reviews': {'to_offerer': null, 'to_owner': null},
              'completed_at': null,
              'created_at': '2026-11-20T10:00:00Z',
              'updated_at': '2026-11-20T10:00:00Z',
              'offers_count': 1,
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      await tester.pumpWidget(
        _wrapPage(
          BarterDetailsPage(
            barterId: 'post-1',
            baseUrl: 'https://repair.test',
            client: ownerFallbackClient,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kamera Analog'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('detail_lock_barter_btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('detail_edit_btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('detail_delete_btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('detail_add_to_cart_btn')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('detail_make_offer_btn')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PostPage and BarterDetailsPage display and accept bids from /api/v1/bids/ when offers_count is 0',
    (tester) async {
      var bidAccepted = false;
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/accounts/profile/') {
          return http.Response(
            jsonEncode({
              'username': 'dzaki',
              'full_name': 'Dzaki',
              'domicile': 'Kota Depok, Jawa Barat',
              'domicile_code': '3276',
            }),
            200,
          );
        }
        if (path == '/api/profile-post/posts/stats/') {
          return http.Response(
            jsonEncode({
              'period': 'A',
              'show_delta': false,
              'rating': {'value': 5.0},
              'posts': {'value': 1},
            }),
            200,
          );
        }
        if (path == '/api/profile-post/posts/') {
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'results': [
                {
                  'id': 'post-bid-1',
                  'owner': 1,
                  'title': 'Mouse Wireless',
                  'description': 'Normal jaya',
                  'thumbnail': '',
                  'item_location': 'Kota Depok, Jawa Barat',
                  'location_code': '3276',
                  'category': 'elektronik',
                  'category_label': 'Elektronik',
                  'condition': 'GOOD',
                  'condition_label': 'Bekas - Layak Pakai',
                  'status': bidAccepted ? 'BARTERED' : 'AVAILABLE',
                  'status_label': bidAccepted ? 'Sudah Dibarter' : 'Tersedia',
                  'item_replacement': 'Keyboard',
                  'selected_offer': null,
                  'reviews': {'to_offerer': null, 'to_owner': null},
                  'completed_at': null,
                  'created_at': '2026-12-09T10:00:00Z',
                  'updated_at': '2026-12-09T10:00:00Z',
                  'offers_count': 0,
                },
              ],
            }),
            200,
          );
        }
        if (path == '/api/profile-post/posts/post-bid-1/') {
          return http.Response(
            jsonEncode({
              'id': 'post-bid-1',
              'owner': 1,
              'title': 'Mouse Wireless',
              'description': 'Normal jaya',
              'thumbnail': '',
              'item_location': 'Kota Depok, Jawa Barat',
              'location_code': '3276',
              'category': 'elektronik',
              'category_label': 'Elektronik',
              'condition': 'GOOD',
              'condition_label': 'Bekas - Layak Pakai',
              'status': bidAccepted ? 'BARTERED' : 'AVAILABLE',
              'status_label': bidAccepted ? 'Sudah Dibarter' : 'Tersedia',
              'item_replacement': 'Keyboard',
              'selected_offer': null,
              'reviews': {'to_offerer': null, 'to_owner': null},
              'completed_at': null,
              'created_at': '2026-12-09T10:00:00Z',
              'updated_at': '2026-12-09T10:00:00Z',
              'offers_count': 0,
            }),
            200,
          );
        }
        if (path == '/api/profile-post/posts/post-bid-1/offers/') {
          return http.Response(
            jsonEncode({'post_title': 'Mouse Wireless', 'offers': const []}),
            200,
          );
        }
        if (path == '/api/v1/bids/') {
          return http.Response(
            jsonEncode([
              {
                'id': 'bid-uuid-1',
                'target': 'post-bid-1',
                'bidder': 42,
                'replacement_item': 'Keyboard Mechanical',
                'replacement_description': 'Switch brown lengkap box',
                'replacement_location': 'Kota Bogor',
                'condition': 'GOOD',
                'status': bidAccepted ? 'accepted' : 'pending',
                'created_at': '2026-12-09T12:00:00Z',
              },
            ]),
            200,
          );
        }
        if (path == '/api/v1/bids/bid-uuid-1/accept/') {
          bidAccepted = true;
          return http.Response(jsonEncode({'status': 'accepted'}), 200);
        }
        return http.Response('Not Found', 404);
      });

      final repo = HttpProfilePostRepository(
        baseUrl: 'https://repair.test',
        client: client,
      );
      await _pumpPage(tester, repository: repo);

      expect(find.text('1 tawaran'), findsOneWidget);

      await _tapVisible(tester, find.text('Mouse Wireless'));
      expect(find.text('Lock Barter (1 tawaran)'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('detail_lock_barter_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Penawar'), findsOneWidget);
      expect(find.text('Keyboard Mechanical'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Pilih'));
      await tester.pumpAndSettle();

      expect(bidAccepted, isTrue);
      expect(find.text('Sudah Dibarter'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
