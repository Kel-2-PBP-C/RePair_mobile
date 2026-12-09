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
    expect(setup.contains('build_runner'), _usesBuildRunner());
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
    expect(commands.contains('build_runner'), _usesBuildRunner());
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
}
