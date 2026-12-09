import 'package:flutter_test/flutter_test.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/profile-post/services/demo_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';

void main() {
  group('DemoProfilePostRepository', () {
    late DemoProfilePostRepository repo;

    setUp(() {
      repo = DemoProfilePostRepository();
    });

    test('paginates posts and filters by query, condition, status, location, and sort', () async {
      final page1 = await repo.fetchPosts(const PostFilterQuery(page: 1));
      expect(page1.count, 6);
      expect(page1.results.length, 5);
      expect(page1.hasNext, isTrue);

      final page2 = await repo.fetchPosts(const PostFilterQuery(page: 2));
      expect(page2.results.length, 1);
      expect(page2.hasNext, isFalse);

      final searchRes = await repo.fetchPosts(
        const PostFilterQuery(query: 'backpack'),
      );
      expect(searchRes.results.single.title, contains('Eiger Backpack'));

      final repairRes = await repo.fetchPosts(
        const PostFilterQuery(condition: PostCondition.repair),
      );
      expect(repairRes.results.single.status, PostStatus.bartered);

      final offerSorted = await repo.fetchPosts(
        const PostFilterQuery(sort: PostSortOrder.offer),
      );
      expect(offerSorted.results.first.offersCount, 2);
    });

    test(
      'create, edit, and delete enforce AVAILABLE status and category rules',
      () async {
        await expectLater(
          repo.createPost(
            const PostDraft(
              title: 'Tanpa Kategori',
              description: 'Deskripsi',
              condition: PostCondition.good,
            ),
          ),
          throwsA(isA<ProfilePostException>()),
        );

        final created = await repo.createPost(
          const PostDraft(
            title: 'Sepeda Lipat',
            description: 'Siap gowes',
            category: 'hobi',
            condition: PostCondition.good,
            itemReplacement: 'Monitor 24 inch',
          ),
        );
        expect(created.status, PostStatus.available);
        expect(created.itemLocation, 'Kota Depok, Jawa Barat');

        final updated = await repo.updatePost(
          created.id,
          const PostDraft(
            title: 'Sepeda Lipat Polygon',
            description: 'Siap gowes harian',
            category: 'hobi',
            condition: PostCondition.newCondition,
            itemReplacement: 'Monitor',
          ),
        );
        expect(updated.title, 'Sepeda Lipat Polygon');
        expect(updated.condition, PostCondition.newCondition);

        await repo.deletePost(created.id);
        await expectLater(
          repo.fetchPostDetail(created.id),
          throwsA(isA<ProfilePostException>()),
        );

        // Negotiating post cannot be edited or deleted.
        await expectLater(
          repo.deletePost('demo-post-2'),
          throwsA(isA<ProfilePostException>()),
        );
        await expectLater(
          repo.updatePost(
            'demo-post-2',
            const PostDraft(
              title: 'Blocked',
              description: 'Blocked',
              category: 'perabot',
              condition: PostCondition.newCondition,
            ),
          ),
          throwsA(isA<ProfilePostException>()),
        );
      },
    );

    test('negotiation lock, cancel, complete, and review lifecycle transitions work', () async {
      final offers = await repo.fetchOffers('demo-post-1');
      expect(offers.length, 2);

      await repo.selectOffer('demo-post-1', offers.first.id);
      var post = await repo.fetchPostDetail('demo-post-1');
      expect(post.status, PostStatus.negotiating);
      expect(post.selectedOffer?.offererName, offers.first.offererName);

      await repo.cancelNegotiation('demo-post-1');
      post = await repo.fetchPostDetail('demo-post-1');
      expect(post.status, PostStatus.available);
      expect(post.selectedOffer, isNull);

      await repo.selectOffer('demo-post-1', offers.last.id);
      await repo.completeBarter('demo-post-1');
      post = await repo.fetchPostDetail('demo-post-1');
      expect(post.status, PostStatus.bartered);

      final review = await repo.submitReview(
        'demo-post-1',
        rating: 5,
        comment: 'Penawar sangat kooperatif',
      );
      expect(review.rating, 5);
      post = await repo.fetchPostDetail('demo-post-1');
      expect(post.reviews.toOfferer?.comment, 'Penawar sangat kooperatif');
    });

    test('fetchStats calculates all-time and period deltas', () async {
      final allStats = await repo.fetchStats(StatsPeriod.all);
      expect(allStats.showDelta, isFalse);
      expect(allStats.posts.value, 6);
      expect(allStats.rating.value, 4.5);

      final monthStats = await repo.fetchStats(StatsPeriod.month);
      expect(monthStats.showDelta, isTrue);
      expect(monthStats.posts.value, 5);
    });
  });
}
