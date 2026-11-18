import 'package:flutter_test/flutter_test.dart';
import 'package:repair_mobile/accounts/services/demo_account_store.dart';

void main() {
  late DemoAccountStore store;

  setUp(() {
    store = DemoAccountStore();
  });

  void registerNoe() {
    store.register(
      username: ' Noe ',
      email: ' noe@example.com ',
      password: 'password123',
    );
  }

  test('registration requires login and normalizes account identity', () {
    registerNoe();
    expect(store.currentUser, isNull);

    store.login(username: ' NOE ', password: 'password123');
    expect(store.currentUser?.username, 'Noe');
    expect(store.currentUser?.email, 'noe@example.com');
    expect(store.currentUser?.isComplete, isFalse);
  });

  test('duplicate usernames cannot overwrite an existing account', () {
    registerNoe();

    expect(
      () => store.register(
        username: 'noe',
        email: 'someone@example.com',
        password: 'another-password',
      ),
      throwsA(isA<AccountException>()),
    );

    store.login(username: 'Noe', password: 'password123');
    expect(store.currentUser?.email, 'noe@example.com');
  });

  test('wrong credentials do not create a session', () {
    registerNoe();

    expect(
      () => store.login(username: 'Noe', password: 'incorrect'),
      throwsA(isA<AccountException>()),
    );
    expect(
      () => store.login(username: 'unknown', password: 'password123'),
      throwsA(isA<AccountException>()),
    );
    expect(store.currentUser, isNull);
  });

  test('logout ends the session and preserves the local account profile', () {
    registerNoe();
    store.login(username: 'Noe', password: 'password123');
    store.updateProfile(
      fullName: ' Noe Andrew ',
      domicile: ' Depok ',
      socialContact: ' @noe ',
    );
    final previousProfile = store.currentUser!;
    expect(previousProfile.isComplete, isTrue);

    store.logout();
    expect(store.currentUser, isNull);
    expect(
      () => store.updateProfile(
        fullName: 'Changed',
        domicile: 'Jakarta',
        socialContact: '@changed',
      ),
      throwsA(isA<AccountException>()),
    );

    store.login(username: 'noe', password: 'password123');
    expect(store.currentUser?.fullName, 'Noe Andrew');
    expect(store.currentUser?.domicile, 'Depok');
    expect(store.currentUser?.socialContact, '@noe');

    store.updateProfile(
      fullName: 'Noe Andrew',
      domicile: 'Bogor',
      socialContact: '@noe',
    );
    expect(previousProfile.domicile, 'Depok');
    expect(store.currentUser?.domicile, 'Bogor');
  });

  test('profile changes remain isolated between accounts', () {
    registerNoe();
    store.register(
      username: 'Naila',
      email: 'naila@example.com',
      password: 'naila-password',
    );

    store.login(username: 'Noe', password: 'password123');
    store.updateProfile(
      fullName: 'Noe Andrew',
      domicile: 'Depok',
      socialContact: '@noe',
    );
    store.logout();

    store.login(username: 'Naila', password: 'naila-password');
    expect(store.currentUser?.isComplete, isFalse);
    expect(store.currentUser?.fullName, isEmpty);
    store.updateProfile(
      fullName: 'Naila',
      domicile: 'Jakarta',
      socialContact: '@naila',
    );
    store.logout();

    store.login(username: 'Noe', password: 'password123');
    expect(store.currentUser?.fullName, 'Noe Andrew');
    expect(store.currentUser?.domicile, 'Depok');
    expect(store.currentUser?.socialContact, '@noe');
  });

  test('invalid registration data does not reserve a username', () {
    for (final input in [
      (username: ' ', email: 'noe@example.com', password: 'password123'),
      (username: 'Noe', email: 'invalid-email', password: 'password123'),
      (username: 'Noe', email: 'noe@example.com', password: 'short'),
      (username: 'Noe', email: 'noe@example.com', password: '        '),
    ]) {
      expect(
        () => store.register(
          username: input.username,
          email: input.email,
          password: input.password,
        ),
        throwsA(isA<AccountException>()),
      );
    }
    registerNoe();
    store.login(username: 'noe', password: 'password123');
    expect(store.currentUser?.username, 'Noe');
  });

  test('an incomplete profile update does not replace saved data', () {
    registerNoe();
    store.login(username: 'Noe', password: 'password123');
    store.updateProfile(
      fullName: 'Noe Andrew',
      domicile: 'Depok',
      socialContact: '@noe',
    );

    expect(
      () => store.updateProfile(
        fullName: 'Noe Andrew',
        domicile: ' ',
        socialContact: '@noe',
      ),
      throwsA(isA<AccountException>()),
    );
    expect(store.currentUser?.domicile, 'Depok');
    expect(store.currentUser?.isComplete, isTrue);
  });
}
