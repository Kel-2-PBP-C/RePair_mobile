import 'package:flutter/foundation.dart';

/// Alamat PWS kelompok (sama dengan yang dipakai modul accounts).
const String barterProductionBaseUrl =
    'https://noe-andrew-repair.pws.cs.ui.ac.id';

/// Base URL backend Django untuk Main Page, dengan aturan yang sama seperti
/// `AccountApiService.defaultBaseUrl` milik modul accounts:
/// 1. `--dart-define=API_BASE_URL=...` selalu dipakai kalau diisi.
/// 2. Build release (APK) memakai PWS kelompok.
/// 3. Debug di Android emulator memakai `10.0.2.2` (laptop dari emulator).
/// 4. Selain itu (Chrome/desktop) memakai `runserver` lokal.
String get barterDefaultBaseUrl => resolveBarterBaseUrl(
      fromEnvironment: const String.fromEnvironment('API_BASE_URL'),
      isRelease: kReleaseMode,
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
    );

@visibleForTesting
String resolveBarterBaseUrl({
  required String fromEnvironment,
  required bool isRelease,
  required bool isWeb,
  required TargetPlatform platform,
}) {
  if (fromEnvironment.isNotEmpty) return fromEnvironment;
  if (isRelease) return barterProductionBaseUrl;
  if (!isWeb && platform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://localhost:8000';
}
