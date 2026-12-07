import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/region_service.dart';

const _completedProfile = {
  'username': 'noe_andrew',
  'email': 'noe@example.com',
  'full_name': '',
  'domicile': 'Kota Depok, Jawa Barat',
  'domicile_code': '32.76',
  'social_contact': '',
  'preferred_categories': ['buku', 'hobi'],
  'is_complete': true,
};

http.Response _json(Object body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  late List<http.Request> requests;

  AccountApiService serviceWith(
    http.Response Function(http.Request request) handler,
  ) {
    requests = [];
    return AccountApiService(
      baseUrl: 'http://test.local',
      client: MockClient((request) async {
        requests.add(request);
        return handler(request);
      }),
    );
  }

  http.Response django(http.Request request) => switch (request.url.path) {
    '/api/accounts/csrf/' => _json({'csrfToken': 'token-1'}),
    '/api/accounts/regions/' => _json({
      'results': [
        {'code': '32.76', 'label': 'Kota Depok, Jawa Barat'},
      ],
    }),
    _ => _json(_completedProfile),
  };

  test('searchRegions asks Django for BogorTech cities', () async {
    final RegionService service = serviceWith(django);

    final cities = await service.searchRegions('depok');

    expect(requests.single.method, 'GET');
    expect(requests.single.url.path, '/api/accounts/regions/');
    expect(requests.single.url.queryParameters, {'q': 'depok'});
    expect(cities.single.code, '32.76');
    expect(cities.single.label, 'Kota Depok, Jawa Barat');
  });

  test('a region outage shows the message from Django', () async {
    const message = 'Daftar kota sementara tidak tersedia. Coba lagi sebentar.';
    final service = serviceWith((_) => _json({'detail': message}, status: 503));

    expect(
      () => service.searchRegions('depok'),
      throwsA(
        isA<AccountApiException>().having((e) => e.message, 'message', message),
      ),
    );
  });

  test('completeProfile posts the chosen fields with the CSRF token', () async {
    final service = serviceWith(django);

    final profile = await service.completeProfile(
      username: 'noe_andrew',
      domicile: 'Kota Depok, Jawa Barat',
      domicileCode: '32.76',
      categories: ['buku', 'hobi'],
    );

    final save = requests.last;
    expect(save.method, 'POST');
    expect(save.url.path, '/api/accounts/profile/complete/');
    expect(save.headers['X-CSRFToken'], 'token-1');
    expect(jsonDecode(save.body), {
      'username': 'noe_andrew',
      'domicile': 'Kota Depok, Jawa Barat',
      'domicile_code': '32.76',
      'preferred_categories': ['buku', 'hobi'],
    });
    expect(profile.domicileCode, '32.76');
    expect(profile.preferredCategories, ['buku', 'hobi']);
    expect(profile.isComplete, isTrue);
  });

  test('skipProfileCompletion posts to /profile/skip/', () async {
    final service = serviceWith(django);

    final profile = await service.skipProfileCompletion();

    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, '/api/accounts/profile/skip/');
    expect(requests.last.headers['X-CSRFToken'], 'token-1');
    expect(profile.isComplete, isTrue);
  });

  test('a profile from an older server without the new fields still loads', () {
    final profile = AccountProfile.fromJson({
      'username': 'lama',
      'email': 'lama@example.com',
      'full_name': '',
      'domicile': 'Depok',
      'social_contact': '',
      'is_complete': false,
    });

    expect(profile.domicileCode, '');
    expect(profile.preferredCategories, isEmpty);
  });
}
