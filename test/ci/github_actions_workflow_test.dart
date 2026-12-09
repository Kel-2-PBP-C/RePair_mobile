import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

/// Spesifikasi CI/CD GitHub Actions dari Tutorial (Bagian 5): job `build`
/// memakai very_good_workflows untuk format, analyze, dan test; job
/// `build_apk` membangun APK release setelah `build` berhasil lalu
/// mengunggahnya sebagai artefak `app-release-apk`.
const _workflowPath = '.github/workflows/main.yaml';

/// Flutter yang dipakai mengembangkan dan menguji app ini. Stable terbaru
/// (3.50) menandai `package:flutter/material.dart` sebagai deprecated, sehingga
/// `flutter analyze` di CI merah; CI dikunci ke versi ini sampai seluruh modul
/// pindah ke `package:material_ui`.
const _flutterVersion = '3.47.9';

YamlMap _workflow() {
  final file = File(_workflowPath);
  if (!file.existsSync()) {
    fail('$_workflowPath belum ada. Buat workflow CI/CD GitHub Actions.');
  }
  return loadYaml(file.readAsStringSync()) as YamlMap;
}

YamlMap _job(String name) {
  final jobs = _workflow()['jobs'] as YamlMap?;
  final job = jobs?[name];
  if (job is! YamlMap) fail('Job `$name` belum ada di $_workflowPath.');
  return job;
}

List<YamlMap> _steps(String job) =>
    ((_job(job)['steps'] as YamlList?) ?? YamlList()).cast<YamlMap>().toList();

/// Semua perintah `run:` di job, digabung agar mudah dicari.
String _commands(String job) =>
    _steps(job).map((step) => step['run']).whereType<String>().join('\n');

/// The tutorial's `build_runner` steps only work when pubspec depends on it.
bool _usesBuildRunner() =>
    File('pubspec.yaml')
        .readAsStringSync()
        .contains(RegExp(r'^\s+build_runner:', multiLine: true));

YamlMap _stepUsing(String job, String action) {
  for (final step in _steps(job)) {
    if ('${step['uses']}'.startsWith(action)) return step;
  }
  fail('Job `$job` belum memakai `$action`.');
}

/// Perintah build_runner dari tutorial. File `.g.dart` ikut di-commit, jadi
/// output lama harus boleh ditimpa agar build_runner tidak berhenti.
const _buildRunner = 'dart run build_runner build --delete-conflicting-outputs';

/// Commands contain [_buildRunner] after `flutter pub get` and before the
/// APK build when the app uses build_runner, and no build_runner otherwise.
void _expectBuildRunnerBeforeApk(String commands) {
  if (!_usesBuildRunner()) {
    expect(commands.contains('build_runner'), isFalse);
    return;
  }
  expect(commands, contains(_buildRunner));
  expect(
    commands.indexOf('flutter pub get'),
    lessThan(commands.indexOf(_buildRunner)),
  );
  expect(
    commands.indexOf(_buildRunner),
    lessThan(commands.indexOf('flutter build apk')),
  );
}

void main() {
  test('CI runs on pushes to main and on every pull request', () {
    final workflow = _workflow();
    // YAML membaca kunci `on` sebagai teks "on".
    final on = workflow['on'] as YamlMap;

    expect(workflow['name'], 'CI');
    expect((on['push'] as YamlMap)['branches'], ['main']);
    expect(on.containsKey('pull_request'), isTrue);

    // Push baru ke branch/PR yang sama membatalkan run lama.
    final concurrency = workflow['concurrency'] as YamlMap;
    expect(concurrency['group'], r'${{ github.workflow }}-${{ github.ref }}');
    expect(concurrency['cancel-in-progress'], isTrue);
  });

  test('build checks format, analysis and tests with very_good_workflows', () {
    final build = _job('build');
    final inputs = build['with'] as YamlMap;

    expect(
      build['uses'],
      'VeryGoodOpenSource/very_good_workflows/.github/workflows/'
      'flutter_package.yml@v2',
    );
    expect(inputs['coverage_excludes'], '**/*.g.dart');
    expect(inputs['min_coverage'], 0);
    expect(inputs['timeout_minutes'], 15);
  });

  test('build only runs build_runner when the app depends on it', () {
    final setup = '${(_job('build')['with'] as YamlMap)['setup'] ?? ''}';

    // Tanpa build_runner di pubspec, `dart run build_runner` membuat CI merah.
    expect(setup, _usesBuildRunner() ? _buildRunner : isEmpty);
  });

  test('build_apk waits for build and runs on Ubuntu', () {
    final apk = _job('build_apk');

    expect(apk['needs'], 'build');
    expect(apk['runs-on'], 'ubuntu-latest');
    expect(
      _stepUsing('build_apk', 'actions/checkout@')['uses'],
      'actions/checkout@v4',
    );

    final flutter = _stepUsing('build_apk', 'subosito/flutter-action@');
    expect(flutter['uses'], 'subosito/flutter-action@v2');
    expect((flutter['with'] as YamlMap)['channel'], 'stable');
    expect((flutter['with'] as YamlMap)['cache'], isTrue);
  });

  test('both jobs use the same pinned Flutter version as development', () {
    final build = _job('build')['with'] as YamlMap;
    final apk =
        _stepUsing('build_apk', 'subosito/flutter-action@')['with'] as YamlMap;

    expect(build['flutter_channel'] ?? 'stable', 'stable');
    expect(build['flutter_version'], _flutterVersion);
    expect(apk['flutter-version'], _flutterVersion);
  });

  test('build_apk builds a release APK for the deployed Django backend', () {
    final commands = _commands('build_apk');

    expect(commands, contains('flutter pub get'));
    expect(
      commands,
      contains(
        r'flutter build apk --release '
        r'--dart-define=API_BASE_URL=${{ vars.API_BASE_URL }}',
      ),
    );
    _expectBuildRunnerBeforeApk(commands);
    // `flutter pub get` harus jalan sebelum APK dibangun.
    expect(
      commands.indexOf('flutter pub get'),
      lessThan(commands.indexOf('flutter build apk')),
    );
  });

  test('build_apk uploads the APK as the app-release-apk artifact', () {
    final upload = _stepUsing('build_apk', 'actions/upload-artifact@');
    final inputs = upload['with'] as YamlMap;

    expect(upload['uses'], 'actions/upload-artifact@v4');
    expect(inputs['name'], 'app-release-apk');
    expect(inputs['path'], 'build/app/outputs/flutter-apk/app-release.apk');
    // Gagal jika APK tidak terbentuk, bukan diam-diam tanpa artefak.
    expect(inputs['if-no-files-found'], 'error');
  });

  test('CI only builds the APK; releasing lives in its own workflow', () {
    // Satu merge ke main = satu rilis, dari release-apk-on-merge.yml.
    expect((_workflow()['jobs'] as YamlMap).keys, ['build', 'build_apk']);
  });

  group('release-apk-on-merge.yml (APK di halaman Releases repo)', () {
    const path = '.github/workflows/release-apk-on-merge.yml';

    YamlMap release() {
      final file = File(path);
      if (!file.existsSync()) {
        fail('$path belum ada. Buat workflow rilis APK dari tutorial asdos.');
      }
      return loadYaml(file.readAsStringSync()) as YamlMap;
    }

    YamlMap job() =>
        (release()['jobs'] as YamlMap)['build-and-release'] as YamlMap;

    List<YamlMap> steps() =>
        (job()['steps'] as YamlList).cast<YamlMap>().toList();

    YamlMap stepUsing(String action) => steps().firstWhere(
      (step) => '${step['uses']}'.startsWith(action),
      orElse: () => fail('build-and-release belum memakai `$action`.'),
    );

    String commands() =>
        steps().map((step) => step['run']).whereType<String>().join('\n');

    test('runs only when something is merged or pushed to main', () {
      final workflow = release();
      final on = workflow['on'] as YamlMap;

      expect(workflow['name'], 'Release Android APK on Merge to Main');
      expect(on.keys, ['push']);
      expect((on['push'] as YamlMap)['branches'], ['main']);
      // Izin menulis untuk membuat Release (selain itu read-only).
      expect(workflow['permissions'], {'contents': 'write'});
      expect(job()['runs-on'], 'ubuntu-latest');
    });

    test('sets up Java 17 and the team\'s Flutter version', () {
      expect(stepUsing('actions/checkout@')['uses'], 'actions/checkout@v4');

      final java = stepUsing('actions/setup-java@');
      expect(java['uses'], 'actions/setup-java@v4');
      expect(java['with'], {'distribution': 'temurin', 'java-version': '17'});

      final flutter = stepUsing('subosito/flutter-action@')['with'] as YamlMap;
      expect(flutter['channel'], 'stable');
      expect(flutter['flutter-version'], _flutterVersion);
    });

    test('restores the signing keystore from GitHub Secrets', () {
      final run = commands();

      expect(
        run,
        contains(
          r'echo "${{ secrets.KEYSTORE_BASE64 }}" | base64 --decode '
          '> android/app/upload-keystore.jks',
        ),
      );
      for (final line in [
        r'storePassword=${{ secrets.STORE_PASSWORD }}',
        r'keyPassword=${{ secrets.KEY_PASSWORD }}',
        r'keyAlias=${{ secrets.KEY_ALIAS }}',
        'storeFile=upload-keystore.jks',
      ]) {
        expect(run, contains(line));
      }
      expect(run, contains('> android/key.properties'));
    });

    test('builds a signed, versioned APK for the deployed Django', () {
      final run = commands();
      final build = run.substring(run.indexOf('flutter build apk'));

      expect(run.indexOf('flutter pub get'), greaterThanOrEqualTo(0));
      // .g.dart dibuat ulang sama seperti di CI.
      _expectBuildRunnerBeforeApk(run);
      expect(build, contains('--release'));
      expect(build, contains(r'--build-name=1.0.${{ github.run_number }}'));
      expect(build, contains(r'--build-number=${{ github.run_number }}'));
      // App membaca API_BASE_URL; secret-nya bernama API_URL seperti tutorial.
      expect(
        build,
        contains(r'--dart-define=API_BASE_URL=${{ secrets.API_URL }}'),
      );
      expect(
        run.indexOf('android/key.properties'),
        lessThan(run.indexOf('flutter build apk')),
      );
    });

    test('publishes app-release.apk as a GitHub Release', () {
      final publish = stepUsing('softprops/action-gh-release@');
      final inputs = publish['with'] as YamlMap;

      expect(publish['uses'], 'softprops/action-gh-release@v2');
      expect(inputs['tag_name'], r'v1.0.${{ github.run_number }}');
      expect(inputs['name'], r'Release v1.0.${{ github.run_number }}');
      // Nama aset tetap: /releases/latest/download/app-release.apk.
      expect(inputs['files'], 'build/app/outputs/flutter-apk/app-release.apk');
      expect(inputs['generate_release_notes'], isTrue);
    });

    test('Gradle signs release with key.properties when it exists', () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();

      expect(gradle, contains('rootProject.file("key.properties")'));
      expect(gradle, contains('create("release")'));
      // Tanpa key.properties (laptop, job build_apk di PR) tetap bisa build
      // dengan kunci debug, bukan gagal karena keystore tidak ada.
      expect(
        gradle,
        contains(
          'if (keystorePropertiesFile.exists()) signingConfigs.getByName('
          '"release") else signingConfigs.getByName("debug")',
        ),
      );
    });

    test('keystore and key.properties are never committed', () {
      final ignored = File('.gitignore').readAsStringSync();

      expect(ignored, contains('**/android/key.properties'));
      expect(ignored, contains('**/*.jks'));
    });

    test('README links to the APK on the latest release', () {
      expect(
        File('README.md').readAsStringSync(),
        contains(
          'https://github.com/Kel-2-PBP-C/RePair_mobile/releases/latest',
        ),
      );
    });
  });
}
