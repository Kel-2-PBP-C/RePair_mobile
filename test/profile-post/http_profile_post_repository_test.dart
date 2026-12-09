import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/profile-post/services/http_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';

void main() {
  group('HttpProfilePostRepository', () {
    test(
      'fetchPosts forwards filter query params and parses pagination',
      () async {
        late Uri capturedUri;
        final client = MockClient((request) async {
          if (request.url.path == '/api/v1/bids/') {
            return http.Response('[]', 200);
          }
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
      },
    );

    test(
      'createPost, updatePost, and deletePost forward cookies and CSRF token',
      () async {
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
      },
    );

    test(
      'offers, negotiation actions, reviews, stats, and regions work',
      () async {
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
          if (path.endsWith('/cancel-negotiation/') ||
              path.endsWith('/complete/')) {
            return http.Response(jsonEncode({'status': 'success'}), 200);
          }
          if (path.endsWith('/reviews/')) {
            return http.Response(
              jsonEncode({
                'id': 1,
                'rating': 5,
                'comment': 'Mantap',
                'role': 'OWNER_TO_OFFERER',
              }),
              201,
            );
          }
          if (path.endsWith('/stats/')) {
            return http.Response(
              jsonEncode({
                'period': 'M',
                'show_delta': true,
                'rating': {
                  'value': 4.8,
                  'diff': 0.3,
                  'pct': 6.7,
                  'direction': 'up',
                },
                'posts': {
                  'value': 12,
                  'diff': 4,
                  'pct': 50.0,
                  'direction': 'up',
                },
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
        final review = await repo.submitReview(
          'uuid-1',
          rating: 5,
          comment: 'Mantap',
        );
        expect(review.rating, 5);
        expect(review.comment, 'Mantap');

        final stats = await repo.fetchStats(StatsPeriod.month);
        expect(stats.showDelta, isTrue);
        expect(stats.posts.value, 12);
        expect(stats.rating.value, 4.8);

        final regions = await repo.searchRegions('depok');
        expect(regions.single.code, '3276');
      },
    );

    test(
      'surfaces auth errors and DRF field validation errors clearly',
      () async {
        final authClient = MockClient(
          (_) async => http.Response(
            '{"detail": "Authentication credentials were not provided."}',
            403,
          ),
        );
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
        final validationRepo = HttpProfilePostRepository(
          client: validationClient,
        );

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
                .having(
                  (e) => e.fieldErrors['category'],
                  'category error',
                  'This field is required.',
                ),
          ),
        );
      },
    );

    test('fetchUserSummary parses live accounts profile response', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'username': 'rasyanoe',
            'full_name': 'Rasya Noe Aisha',
            'domicile': 'Kota Depok, Jawa Barat',
            'domicile_code': '3276',
          }),
          200,
        );
      });

      final repo = HttpProfilePostRepository(
        baseUrl: 'https://noe-andrew-repair.pws.cs.ui.ac.id/',
        client: client,
      );
      final summary = await repo.fetchUserSummary();

      expect(capturedRequest.method, 'GET');
      expect(
        capturedRequest.url.toString(),
        'https://noe-andrew-repair.pws.cs.ui.ac.id/api/accounts/profile/',
      );
      expect(summary.displayName, 'Rasya Noe Aisha');
      expect(summary.subtitle, '@rasyanoe');
      expect(summary.defaultLocationCode, '3276');
      expect(summary.defaultLocationLabel, 'Kota Depok, Jawa Barat');
    });

    test('fetchUserSummary falls back to username and preserves manual domicile without code', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'username': 'aishap',
            'full_name': '',
            'domicile': 'Jl. Margonda Raya',
            'domicile_code': '',
          }),
          200,
        );
      });

      final repo = HttpProfilePostRepository(
        client: client,
        fallbackUserSummary: const ProfileUserSummary(
          displayName: 'Fallback User',
          defaultLocationCode: '3276',
          defaultLocationLabel: 'Kota Depok, Jawa Barat',
        ),
      );
      final summary = await repo.fetchUserSummary();

      expect(summary.displayName, 'aishap');
      expect(summary.subtitle, '@aishap');
      expect(summary.defaultLocationCode, '');
      expect(summary.defaultLocationLabel, 'Jl. Margonda Raya');
    });

    test('fetchUserSummary returns fallback on unauthorized response or client error', () async {
      const fallback = ProfileUserSummary(
        displayName: 'Pengguna RePair',
        defaultLocationCode: '3174',
        defaultLocationLabel: 'Jakarta Selatan',
      );

      final unauthorizedRepo = HttpProfilePostRepository(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'detail': 'Authentication credentials were not provided.',
            }),
            401,
          ),
        ),
        fallbackUserSummary: fallback,
      );
      final unauthorizedSummary = await unauthorizedRepo.fetchUserSummary();

      expect(unauthorizedSummary.displayName, fallback.displayName);
      expect(unauthorizedSummary.subtitle, '');
      expect(
        unauthorizedSummary.defaultLocationCode,
        fallback.defaultLocationCode,
      );
      expect(
        unauthorizedSummary.defaultLocationLabel,
        fallback.defaultLocationLabel,
      );

      final failingRepo = HttpProfilePostRepository(
        client: MockClient(
          (_) async => throw http.ClientException('network down'),
        ),
        fallbackUserSummary: fallback,
      );
      final failingSummary = await failingRepo.fetchUserSummary();

      expect(failingSummary.displayName, fallback.displayName);
      expect(failingSummary.subtitle, '');
      expect(failingSummary.defaultLocationCode, fallback.defaultLocationCode);
      expect(
        failingSummary.defaultLocationLabel,
        fallback.defaultLocationLabel,
      );
    });

    test('fetchPosts and fetchPostDetail merge incoming /api/v1/bids/ counts and accepted bid summary', () async {
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/profile-post/posts/') {
          return http.Response(
            jsonEncode({
              'count': 2,
              'next': null,
              'results': [
                {
                  'id': 'post-1',
                  'owner': 1,
                  'title': 'Kamera Analog',
                  'description': 'Mulus',
                  'thumbnail': '',
                  'item_location': 'Kota Depok, Jawa Barat',
                  'location_code': '3276',
                  'category': 'elektronik',
                  'category_label': 'Elektronik',
                  'condition': 'GOOD',
                  'condition_label': 'Bekas - Layak Pakai',
                  'status': 'AVAILABLE',
                  'status_label': 'Tersedia',
                  'item_replacement': 'Lensa',
                  'selected_offer': null,
                  'offers_count': 0,
                  'created_at': '2026-12-09T10:00:00Z',
                },
                {
                  'id': 'post-2',
                  'owner': 1,
                  'title': 'Sepeda Lipat',
                  'description': 'Siap gowes',
                  'thumbnail': '',
                  'item_location': 'Kota Depok, Jawa Barat',
                  'location_code': '3276',
                  'category': 'hobi',
                  'category_label': 'Hobi',
                  'condition': 'GOOD',
                  'condition_label': 'Bekas - Layak Pakai',
                  'status': 'BARTERED',
                  'status_label': 'Sudah Dibarter',
                  'item_replacement': 'Monitor',
                  'selected_offer': null,
                  'offers_count': 0,
                  'created_at': '2026-12-08T10:00:00Z',
                },
              ],
            }),
            200,
          );
        }
        if (path == '/api/profile-post/posts/post-2/') {
          return http.Response(
            jsonEncode({
              'id': 'post-2',
              'owner': 1,
              'title': 'Sepeda Lipat',
              'description': 'Siap gowes',
              'thumbnail': '',
              'item_location': 'Kota Depok, Jawa Barat',
              'location_code': '3276',
              'category': 'hobi',
              'category_label': 'Hobi',
              'condition': 'GOOD',
              'condition_label': 'Bekas - Layak Pakai',
              'status': 'BARTERED',
              'status_label': 'Sudah Dibarter',
              'item_replacement': 'Monitor',
              'selected_offer': null,
              'offers_count': 0,
              'created_at': '2026-12-08T10:00:00Z',
            }),
            200,
          );
        }
        if (path == '/api/v1/bids/') {
          final target = request.url.queryParameters['target'];
          final allBids = [
            {
              'id': 'bid-1',
              'target': 'post-1',
              'bidder': 9,
              'replacement_item': 'Tripod',
              'replacement_description': 'Kokoh',
              'status': 'pending',
            },
            {
              'id': 'bid-2',
              'target': 'post-1',
              'bidder': 10,
              'replacement_item': 'Tas Kamera',
              'replacement_description': 'Anti air',
              'status': 'rejected',
            },
            {
              'id': 'bid-3',
              'target': 'post-2',
              'bidder': 11,
              'replacement_item': 'Monitor 24"',
              'replacement_description': 'IPS Full HD',
              'status': 'accepted',
            },
            {
              'id': 'bid-other',
              'target': 'somebody-elses-post',
              'bidder': 1,
              'replacement_item': 'Mouse',
              'replacement_description': 'Bagus',
              'status': 'pending',
            },
          ];
          final filtered = target == null
              ? allBids
              : allBids.where((b) => b['target'] == target).toList();
          return http.Response(jsonEncode(filtered), 200);
        }
        return http.Response('Not Found', 404);
      });

      final repo = HttpProfilePostRepository(client: client);
      final page = await repo.fetchPosts(
        const PostFilterQuery(sort: PostSortOrder.offer),
      );
      expect(page.results.length, 2);
      expect(page.results.firstWhere((p) => p.id == 'post-1').offersCount, 1);
      expect(page.results.firstWhere((p) => p.id == 'post-2').offersCount, 1);

      final detail = await repo.fetchPostDetail('post-2');
      expect(detail.offersCount, 1);
      expect(detail.selectedOffer, isNotNull);
      expect(detail.selectedOffer!.offeredItemTitle, 'Monitor 24"');
      expect(detail.selectedOffer!.offererName, 'Penawar #11');
    });

    test('fetchOffers combines legacy offers with /api/v1/bids/ and selectOffer calls /accept/ for bids', () async {
      final acceptCalls = <http.Request>[];
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/profile-post/posts/post-1/offers/') {
          return http.Response(
            jsonEncode({
              'post_title': 'Kamera Analog',
              'offers': [
                {
                  'id': 5,
                  'offerer_name': 'Aisha',
                  'offerer_domicile': 'Jakarta Selatan',
                  'offerer_contact': '@aisha',
                  'offered_item_title': 'Flash Eksternal',
                  'offered_item_description': 'Masih nyala terang',
                  'is_selected': false,
                  'created_at': '2026-12-09T11:00:00Z',
                },
              ],
            }),
            200,
          );
        }
        if (path == '/api/v1/bids/') {
          expect(request.url.queryParameters['target'], 'post-1');
          return http.Response(
            jsonEncode([
              // Duplicate synced offer matching Flash Eksternal should be deduped.
              {
                'id': 'bid-dup',
                'target': 'post-1',
                'bidder': 4,
                'replacement_item': 'Flash Eksternal',
                'replacement_description': 'Masih nyala terang',
                'status': 'pending',
                'created_at': '2026-12-09T11:00:02Z',
              },
              {
                'id': 'bid-uuid-99',
                'target': 'post-1',
                'bidder': 7,
                'replacement_item': 'Lensa 35mm',
                'replacement_description': 'Tajam dan bebas jamur',
                'replacement_location': 'Kota Bandung',
                'condition': 'GOOD',
                'status': 'pending',
                'created_at': '2026-12-09T12:00:00Z',
              },
            ]),
            200,
          );
        }
        if (path == '/api/v1/bids/bid-uuid-99/accept/') {
          acceptCalls.add(request);
          return http.Response(jsonEncode({'status': 'accepted'}), 200);
        }
        return http.Response('Not Found', 404);
      });

      final repo = HttpProfilePostRepository(
        client: client,
        cookieProvider: () => {'sessionid': 'sess-1', 'csrftoken': 'csrf-1'},
      );
      final offers = await repo.fetchOffers('post-1');

      expect(offers.length, 2);
      expect(offers.first.isBid, isFalse);
      expect(offers.first.offeredItemTitle, 'Flash Eksternal');
      expect(offers.last.isBid, isTrue);
      expect(offers.last.bidId, 'bid-uuid-99');
      expect(offers.last.offererDomicile, 'Kota Bandung');
      expect(offers.last.offeredItemTitle, 'Lensa 35mm');

      await repo.selectOffer('post-1', offers.last.id);
      expect(acceptCalls.length, 1);
      expect(acceptCalls.single.method, 'POST');
      expect(acceptCalls.single.headers['X-CSRFToken'], 'csrf-1');
    });

    test(
      'fetchPosts and fetchPostDetail merge incoming /api/v1/bids/ counts and accepted bid summary',
      () async {
        final client = MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/profile-post/posts/') {
            return http.Response(
              jsonEncode({
                'count': 2,
                'next': null,
                'results': [
                  {
                    'id': 'post-1',
                    'owner': 1,
                    'title': 'Kamera Analog',
                    'description': 'Mulus',
                    'thumbnail': '',
                    'item_location': 'Kota Depok, Jawa Barat',
                    'location_code': '3276',
                    'category': 'elektronik',
                    'category_label': 'Elektronik',
                    'condition': 'GOOD',
                    'condition_label': 'Bekas - Layak Pakai',
                    'status': 'AVAILABLE',
                    'status_label': 'Tersedia',
                    'item_replacement': 'Lensa',
                    'selected_offer': null,
                    'offers_count': 0,
                    'created_at': '2026-12-09T10:00:00Z',
                  },
                  {
                    'id': 'post-2',
                    'owner': 1,
                    'title': 'Sepeda Lipat',
                    'description': 'Siap gowes',
                    'thumbnail': '',
                    'item_location': 'Kota Depok, Jawa Barat',
                    'location_code': '3276',
                    'category': 'hobi',
                    'category_label': 'Hobi',
                    'condition': 'GOOD',
                    'condition_label': 'Bekas - Layak Pakai',
                    'status': 'BARTERED',
                    'status_label': 'Sudah Dibarter',
                    'item_replacement': 'Monitor',
                    'selected_offer': null,
                    'offers_count': 0,
                    'created_at': '2026-12-08T10:00:00Z',
                  },
                ],
              }),
              200,
            );
          }
          if (path == '/api/profile-post/posts/post-2/') {
            return http.Response(
              jsonEncode({
                'id': 'post-2',
                'owner': 1,
                'title': 'Sepeda Lipat',
                'description': 'Siap gowes',
                'thumbnail': '',
                'item_location': 'Kota Depok, Jawa Barat',
                'location_code': '3276',
                'category': 'hobi',
                'category_label': 'Hobi',
                'condition': 'GOOD',
                'condition_label': 'Bekas - Layak Pakai',
                'status': 'BARTERED',
                'status_label': 'Sudah Dibarter',
                'item_replacement': 'Monitor',
                'selected_offer': null,
                'offers_count': 0,
                'created_at': '2026-12-08T10:00:00Z',
              }),
              200,
            );
          }
          if (path == '/api/v1/bids/') {
            final target = request.url.queryParameters['target'];
            final allBids = [
              {
                'id': 'bid-1',
                'target': 'post-1',
                'bidder': 9,
                'replacement_item': 'Tripod',
                'replacement_description': 'Kokoh',
                'status': 'pending',
              },
              {
                'id': 'bid-2',
                'target': 'post-1',
                'bidder': 10,
                'replacement_item': 'Tas Kamera',
                'replacement_description': 'Anti air',
                'status': 'rejected',
              },
              {
                'id': 'bid-3',
                'target': 'post-2',
                'bidder': 11,
                'replacement_item': 'Monitor 24"',
                'replacement_description': 'IPS Full HD',
                'status': 'accepted',
              },
              {
                'id': 'bid-other',
                'target': 'somebody-elses-post',
                'bidder': 1,
                'replacement_item': 'Mouse',
                'replacement_description': 'Bagus',
                'status': 'pending',
              },
            ];
            final filtered = target == null
                ? allBids
                : allBids.where((b) => b['target'] == target).toList();
            return http.Response(jsonEncode(filtered), 200);
          }
          return http.Response('Not Found', 404);
        });

        final repo = HttpProfilePostRepository(client: client);
        final page = await repo.fetchPosts(
          const PostFilterQuery(sort: PostSortOrder.offer),
        );
        expect(page.results.length, 2);
        expect(page.results.firstWhere((p) => p.id == 'post-1').offersCount, 1);
        expect(page.results.firstWhere((p) => p.id == 'post-2').offersCount, 1);

        final detail = await repo.fetchPostDetail('post-2');
        expect(detail.offersCount, 1);
        expect(detail.selectedOffer, isNotNull);
        expect(detail.selectedOffer!.offeredItemTitle, 'Monitor 24"');
        expect(detail.selectedOffer!.offererName, 'Penawar #11');
      },
    );

    test(
      'fetchOffers combines legacy offers with /api/v1/bids/ and selectOffer calls /accept/ for bids',
      () async {
        final acceptCalls = <http.Request>[];
        final client = MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/profile-post/posts/post-1/offers/') {
            return http.Response(
              jsonEncode({
                'post_title': 'Kamera Analog',
                'offers': [
                  {
                    'id': 5,
                    'offerer_name': 'Aisha',
                    'offerer_domicile': 'Jakarta Selatan',
                    'offerer_contact': '@aisha',
                    'offered_item_title': 'Flash Eksternal',
                    'offered_item_description': 'Masih nyala terang',
                    'is_selected': false,
                    'created_at': '2026-12-09T11:00:00Z',
                  },
                ],
              }),
              200,
            );
          }
          if (path == '/api/v1/bids/') {
            expect(request.url.queryParameters['target'], 'post-1');
            return http.Response(
              jsonEncode([
                // Duplicate synced offer matching Flash Eksternal should be deduped.
                {
                  'id': 'bid-dup',
                  'target': 'post-1',
                  'bidder': 4,
                  'replacement_item': 'Flash Eksternal',
                  'replacement_description': 'Masih nyala terang',
                  'status': 'pending',
                  'created_at': '2026-12-09T11:00:02Z',
                },
                {
                  'id': 'bid-uuid-99',
                  'target': 'post-1',
                  'bidder': 7,
                  'replacement_item': 'Lensa 35mm',
                  'replacement_description': 'Tajam dan bebas jamur',
                  'replacement_location': 'Kota Bandung',
                  'condition': 'GOOD',
                  'status': 'pending',
                  'created_at': '2026-12-09T12:00:00Z',
                },
              ]),
              200,
            );
          }
          if (path == '/api/v1/bids/bid-uuid-99/accept/') {
            acceptCalls.add(request);
            return http.Response(jsonEncode({'status': 'accepted'}), 200);
          }
          return http.Response('Not Found', 404);
        });

        final repo = HttpProfilePostRepository(
          client: client,
          cookieProvider: () => {
            'sessionid': 'sess-1',
            'csrftoken': 'csrf-1',
          },
        );
        final offers = await repo.fetchOffers('post-1');

        expect(offers.length, 2);
        expect(offers.first.isBid, isFalse);
        expect(offers.first.offeredItemTitle, 'Flash Eksternal');
        expect(offers.last.isBid, isTrue);
        expect(offers.last.bidId, 'bid-uuid-99');
        expect(offers.last.offererDomicile, 'Kota Bandung');
        expect(offers.last.offeredItemTitle, 'Lensa 35mm');

        await repo.selectOffer('post-1', offers.last.id);
        expect(acceptCalls.length, 1);
        expect(acceptCalls.single.method, 'POST');
        expect(acceptCalls.single.headers['X-CSRFToken'], 'csrf-1');
      },
    );
  });
}
