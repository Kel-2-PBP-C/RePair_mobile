import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/profile-post/services/http_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';

void main() {
  group('HttpProfilePostRepository', () {
    test('fetchPosts forwards filter query params and parses pagination', () async {
      late Uri capturedUri;
      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'count': 6,
            'next': 'https://noe-andrew-repair.pws.cs.ui.ac.id/api/profile-post/posts/?page=2',
            'previous': null,
            'results': [
              {
                'id': 'uuid-1',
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
      });

      final repo = HttpProfilePostRepository(client: client);
      final result = await repo.fetchPosts(
        const PostFilterQuery(
          query: 'kamera',
          locationCode: '3276',
          condition: PostCondition.good,
          status: PostStatus.available,
          sort: PostSortOrder.offer,
          page: 1,
        ),
      );

      expect(capturedUri.path, '/api/profile-post/posts/');
      expect(capturedUri.queryParameters['q'], 'kamera');
      expect(capturedUri.queryParameters['location_code'], '3276');
      expect(capturedUri.queryParameters['condition'], 'GOOD');
      expect(capturedUri.queryParameters['status'], 'AVAILABLE');
      expect(capturedUri.queryParameters['sort'], 'offer');
      expect(capturedUri.queryParameters['page'], '1');

      expect(result.count, 6);
      expect(result.hasNext, isTrue);
      expect(result.results.single.title, 'Kamera Analog');
      expect(result.results.single.thumbnail, defaultPostThumbnailUrl);
      expect(result.results.single.offersCount, 2);
    });

    test('createPost, updatePost, and deletePost forward cookies and CSRF token', () async {
      final calls = <http.Request>[];
      final client = MockClient((request) async {
        calls.add(request);
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'id': 'uuid-new',
              'title': 'Gitar Akustik',
              'description': 'Suara jernih',
              'thumbnail': 'https://example.com/guitar.jpg',
              'item_location': 'Kota Depok, Jawa Barat',
              'location_code': '3276',
              'category': 'hobi',
              'category_label': 'Hobi',
              'condition': 'GOOD',
              'condition_label': 'Bekas - Layak Pakai',
              'status': 'AVAILABLE',
              'status_label': 'Tersedia',
              'item_replacement': 'Ukulele',
              'created_at': '2026-11-20T10:00:00Z',
              'offers_count': 0,
            }),
            201,
          );
        }
        if (request.method == 'PATCH') {
          return http.Response(
            jsonEncode({
              'id': 'uuid-new',
              'title': 'Gitar Yamaha',
              'description': 'Suara jernih',
              'thumbnail': 'https://example.com/guitar.jpg',
              'item_location': 'Kota Depok, Jawa Barat',
              'location_code': '3276',
              'category': 'hobi',
              'category_label': 'Hobi',
              'condition': 'GOOD',
              'condition_label': 'Bekas - Layak Pakai',
              'status': 'AVAILABLE',
              'status_label': 'Tersedia',
              'item_replacement': 'Ukulele',
              'created_at': '2026-11-20T10:00:00Z',
              'offers_count': 0,
            }),
            200,
          );
        }
        return http.Response('', 204);
      });

      final repo = HttpProfilePostRepository(
        client: client,
        cookieProvider: () => {
          'sessionid': 'abc-session',
          'csrftoken': 'xyz-csrf',
        },
      );

      final created = await repo.createPost(
        const PostDraft(
          title: 'Gitar Akustik',
          description: 'Suara jernih',
          thumbnail: 'https://example.com/guitar.jpg',
          itemLocation: 'Kota Depok, Jawa Barat',
          locationCode: '3276',
          category: 'hobi',
          condition: PostCondition.good,
          itemReplacement: 'Ukulele',
        ),
      );
      expect(created.id, 'uuid-new');

      final updated = await repo.updatePost(
        'uuid-new',
        const PostDraft(
          title: 'Gitar Yamaha',
          description: 'Suara jernih',
          category: 'hobi',
          condition: PostCondition.good,
        ),
      );
      expect(updated.title, 'Gitar Yamaha');

      await repo.deletePost('uuid-new');

      expect(calls.length, 3);
      for (final req in calls) {
        expect(req.headers['Cookie'], contains('sessionid=abc-session'));
        expect(req.headers['X-CSRFToken'], 'xyz-csrf');
      }
      expect(calls[0].method, 'POST');
      expect(calls[1].method, 'PATCH');
      expect(calls[1].url.path, '/api/profile-post/posts/uuid-new/');
      expect(calls[2].method, 'DELETE');
      expect(calls[2].url.path, '/api/profile-post/posts/uuid-new/');
    });

    test('offers, negotiation actions, reviews, stats, and regions work', () async {
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/offers/')) {
          return http.Response(
            jsonEncode({
              'post_title': 'Barang',
              'offers': [
                {
                  'id': 7,
                  'offerer_name': 'Noe',
                  'offerer_domicile': 'Kota Depok, Jawa Barat',
                  'offerer_contact': '@noe',
                  'offered_item_title': 'Mouse',
                  'offered_item_description': 'Mulus',
                  'is_selected': false,
                },
              ],
            }),
            200,
          );
        }
        if (path.endsWith('/select-offer/')) {
          expect(jsonDecode(request.body), {'offer_id': 7});
          return http.Response(jsonEncode({'status': 'success'}), 200);
        }
        if (path.endsWith('/cancel-negotiation/') || path.endsWith('/complete/')) {
          return http.Response(jsonEncode({'status': 'success'}), 200);
        }
        if (path.endsWith('/reviews/')) {
          return http.Response(
            jsonEncode({'id': 1, 'rating': 5, 'comment': 'Mantap', 'role': 'OWNER_TO_OFFERER'}),
            201,
          );
        }
        if (path.endsWith('/stats/')) {
          return http.Response(
            jsonEncode({
              'period': 'M',
              'show_delta': true,
              'rating': {'value': 4.8, 'diff': 0.3, 'pct': 6.7, 'direction': 'up'},
              'posts': {'value': 12, 'diff': 4, 'pct': 50.0, 'direction': 'up'},
            }),
            200,
          );
        }
        if (path.endsWith('/regions/')) {
          return http.Response(
            jsonEncode({
              'results': [
                {'code': '3276', 'name': 'Kota Depok, Jawa Barat'},
              ],
            }),
            200,
          );
        }
        return http.Response('', 404);
      });

      final repo = HttpProfilePostRepository(client: client);
      final offers = await repo.fetchOffers('uuid-1');
      expect(offers.single.offererDomicile, 'Kota Depok, Jawa Barat');

      await repo.selectOffer('uuid-1', 7);
      await repo.cancelNegotiation('uuid-1');
      await repo.completeBarter('uuid-1');
      final review = await repo.submitReview('uuid-1', rating: 5, comment: 'Mantap');
      expect(review.rating, 5);
      expect(review.comment, 'Mantap');

      final stats = await repo.fetchStats(StatsPeriod.month);
      expect(stats.showDelta, isTrue);
      expect(stats.posts.value, 12);
      expect(stats.rating.value, 4.8);

      final regions = await repo.searchRegions('depok');
      expect(regions.single.code, '3276');
    });

    test('surfaces auth errors and DRF field validation errors clearly', () async {
      final authClient = MockClient((_) async => http.Response('{"detail": "Authentication credentials were not provided."}', 403));
      final authRepo = HttpProfilePostRepository(client: authClient);

      await expectLater(
        authRepo.fetchPosts(const PostFilterQuery()),
        throwsA(
          isA<ProfilePostException>()
              .having((e) => e.isAuthError, 'isAuthError', isTrue)
              .having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      final validationClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'category': ['This field is required.'],
          }),
          400,
        ),
      );
      final validationRepo = HttpProfilePostRepository(client: validationClient);

      await expectLater(
        validationRepo.createPost(
          const PostDraft(
            title: 'Test',
            description: 'Desc',
            condition: PostCondition.good,
          ),
        ),
        throwsA(
          isA<ProfilePostException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.fieldErrors['category'], 'category error', 'This field is required.'),
        ),
      );
    });
  });
}
