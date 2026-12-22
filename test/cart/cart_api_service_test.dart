import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repair_mobile/cart/cart_module.dart';

void main() {
  group('CartItem.fromApiJson & fallback payload', () {
    test('parses CartItemSerializer payload and resolves labels and relative media', () {
      final item = CartItem.fromApiJson({
        'id': 42,
        'barter_id': '50332fa2-1760-47d1-b31b-3e1e1586457f',
        'is_favorite': true,
        'owner_username': 'aishaaa',
        'owner_name': 'Aisha',
        'owner_contact': '@aishaaa',
        'barter': {
          'id': '50332fa2-1760-47d1-b31b-3e1e1586457f',
          'owner': 7,
          'title': 'Kamera Mirrorless',
          'description': 'Body mulus, shutter count rendah.',
          'thumbnail': '/media/items/kamera.jpg',
          'condition': 'GOOD',
          'item_location': 'Kota Depok, Jawa Barat',
          'location_code': '3276',
          'category': 'elektronik',
          'category_label': 'Elektronik',
          'status': 'AVAILABLE',
          'status_label': 'Tersedia',
          'item_replacement': 'Lensa 35mm',
        },
      }, baseUrl: 'https://repair.example.com/');

      expect(item.id, '50332fa2-1760-47d1-b31b-3e1e1586457f');
      expect(item.ownerId, 'aishaaa');
      expect(item.ownerName, 'Aisha');
      expect(item.ownerContact, '@aishaaa');
      expect(item.name, 'Kamera Mirrorless');
      expect(item.condition, 'Bekas - Layak Pakai');
      expect(item.category, 'Elektronik');
      expect(item.status, 'Tersedia');
      expect(item.itemReplacement, 'Lensa 35mm');
      expect(item.locationCode, '3276');
      expect(
        item.imageUrl,
        'https://repair.example.com/media/items/kamera.jpg',
      );

      final fallback = item.toFallbackBarterJson();
      expect(fallback['id'], item.id);
      expect(fallback['source'], 'forum');
      expect(fallback['owner_username'], 'aishaaa');
      expect(fallback['owner_name'], 'Aisha');
      expect(fallback['owner_contact'], '@aishaaa');
      expect(fallback['is_owner'], isFalse);
      expect(fallback['item_replacement'], 'Lensa 35mm');
      expect(fallback['condition_label'], 'Bekas - Layak Pakai');
    });

    test(
      'maps NEW and REPAIR conditions and status codes when labels omitted',
      () {
        final newItem = CartItem.fromApiJson({
          'barter_id': 'b-1',
          'barter': {
            'title': 'Jaket',
            'condition': 'NEW',
            'status': 'NEGOTIATING',
            'category': 'pakaian',
          },
        });
        final repairItem = CartItem.fromApiJson({
          'barter_id': 'b-2',
          'barter': {
            'title': 'Radio Antik',
            'condition': 'REPAIR',
            'status': 'BARTERED',
          },
        });

        expect(newItem.condition, 'Baru');
        expect(newItem.status, 'Dalam Negosiasi');
        expect(newItem.category, 'Pakaian');
        expect(repairItem.condition, 'Butuh Perbaikan');
        expect(repairItem.status, 'Sudah Dibarter');
      },
    );
  });

  group('CartStore server reconciliation', () {
    test('replaceFromServer clears stale items, deduplicates, guards ownership, and syncs favorites', () {
      final store = CartStore(currentUserId: 'noe')
        ..addItem(
          const CartItem(
            id: 'stale-item',
            ownerId: 'old-seller',
            name: 'Barang Lama',
            description: '',
            category: 'Hobi',
            location: 'Depok',
            condition: 'Baru',
            status: 'Tersedia',
          ),
        );

      var notifications = 0;
      store.addListener(() => notifications++);

      const serverItem = CartItem(
        id: 'server-1',
        ownerId: 'budi',
        name: 'Sepeda',
        description: 'Mulus',
        category: 'Hobi',
        location: 'Bandung',
        condition: 'Bekas - Layak Pakai',
        status: 'Tersedia',
      );
      const duplicateItem = CartItem(
        id: 'server-1',
        ownerId: 'budi',
        name: 'Sepeda Duplikat',
        description: '',
        category: 'Hobi',
        location: 'Bandung',
        condition: 'Baru',
        status: 'Tersedia',
      );
      const ownItem = CartItem(
        id: 'own-server',
        ownerId: 'noe',
        name: 'Milik Sendiri',
        description: '',
        category: 'Hobi',
        location: 'Depok',
        condition: 'Baru',
        status: 'Tersedia',
      );

      store.replaceFromServer(
        [serverItem, duplicateItem, ownItem],
        favoriteIds: {'server-1'},
      );

      expect(store.items.map((item) => item.id).toList(), ['server-1']);
      expect(store.isFavorite('server-1'), isTrue);
      expect(store.favoriteCount, 1);
      expect(notifications, 1);

      store.setFavorite('server-1', true);
      expect(notifications, 1);

      store.setFavorite('server-1', false);
      expect(store.isFavorite('server-1'), isFalse);
      expect(notifications, 2);
    });
  });

  group('CartApiService', () {
    test('fetchItems, setFavorite, and removeItem call expected endpoints with token header', () async {
      final requests = <http.Request>[];
      final client = MockClient((req) async {
        requests.add(req);
        if (req.method == 'GET' && req.url.path == '/api/v1/cart/') {
          return http.Response(
            jsonEncode([
              {
                'id': 9,
                'barter_id': 'uuid-1',
                'is_favorite': true,
                'owner_username': 'seller1',
                'barter': {
                  'id': 'uuid-1',
                  'title': 'Gitar Akustik',
                  'description': 'Suara nyaring',
                  'condition': 'GOOD',
                  'item_location': 'Kota Bogor',
                  'category': 'hobi',
                  'category_label': 'Hobi',
                  'status': 'AVAILABLE',
                  'status_label': 'Tersedia',
                },
              },
            ]),
            200,
          );
        }
        if (req.method == 'POST' &&
            req.url.path == '/api/v1/cart/uuid-1/favorite/') {
          expect(jsonDecode(req.body), {'is_favorite': false});
          return http.Response(
            jsonEncode({'success': true, 'is_favorite': false}),
            200,
          );
        }
        if (req.method == 'DELETE' && req.url.path == '/api/v1/cart/uuid-1/') {
          return http.Response('', 204);
        }
        return http.Response('Not Found', 404);
      });

      final service = CartApiService(
        baseUrl: 'https://repair.example.com/',
        client: client,
        getToken: () async => 'tok-123',
      );

      final fetched = await service.fetchItems();
      expect(fetched, hasLength(1));
      expect(fetched.single.item.name, 'Gitar Akustik');
      expect(fetched.single.isFavorite, isTrue);

      final favResult = await service.setFavorite('uuid-1', isFavorite: false);
      expect(favResult, isFalse);

      await service.removeItem('uuid-1');

      expect(requests, hasLength(3));
      for (final req in requests) {
        expect(req.headers['Authorization'], 'Token tok-123');
      }
    });

    test(
      'surfaces 401 auth errors, invalid HTML responses, and timeouts clearly',
      () async {
        final unauthService = CartApiService(
          baseUrl: 'https://repair.example.com',
          client: MockClient(
            (_) async => http.Response('{"detail":"Auth needed"}', 401),
          ),
        );
        await expectLater(
          unauthService.fetchItems(),
          throwsA(
            isA<CartApiException>()
                .having((e) => e.isAuthError, 'isAuthError', isTrue)
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.message, 'message', 'Auth needed'),
          ),
        );

        final htmlService = CartApiService(
          baseUrl: 'https://repair.example.com',
          client: MockClient(
            (_) async => http.Response('<html>Login</html>', 200),
          ),
        );
        await expectLater(
          htmlService.fetchItems(),
          throwsA(
            isA<CartApiException>().having(
              (e) => e.message,
              'message',
              'Format data keranjang server tidak valid.',
            ),
          ),
        );

        final timeoutService = CartApiService(
          baseUrl: 'https://repair.example.com',
          client: MockClient((_) => throw TimeoutException('slow')),
        );
        await expectLater(
          timeoutService.removeItem('uuid-1'),
          throwsA(
            isA<CartApiException>().having(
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
