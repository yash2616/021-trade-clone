import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Enforces the dependency rules described in
/// docs/decisions/006-clean-architecture.md by reading every import in lib/.
void main() {
  const package = 'package:zto_trade_clone/';

  /// Which other features each feature may import. Market is upstream of
  /// everything; holdings projects trading's account. No cycles.
  const allowed = {
    'market': <String>{},
    'watchlist': {'market'},
    'trading': {'market'},
    'holdings': {'market', 'trading'},
  };

  final imports = <String, List<String>>{};
  for (final file in Directory('lib').listSync(recursive: true)) {
    if (file is! File || !file.path.endsWith('.dart')) continue;
    final from = p.posix.joinAll(p.split(file.path));
    imports[from] = [
      for (final match in RegExp(
        r'''^(?:import|export)\s+'([^']+)'(?:\s|;)''',
        multiLine: true,
      ).allMatches(file.readAsStringSync()))
        _resolve(from, match.group(1)!, package),
    ];
  }

  String? featureOf(String path) =>
      RegExp(r'^lib/features/([^/]+)/').firstMatch(path)?.group(1);
  String? layerOf(String path) =>
      RegExp(r'^lib/features/[^/]+/(domain|data|presentation)/')
          .firstMatch(path)
          ?.group(1);

  List<String> violations(bool Function(String from, String to) broken) => [
    for (final MapEntry(key: from, value: targets) in imports.entries)
      for (final to in targets)
        if (broken(from, to)) '$from -> $to',
  ];

  test('core depends on no feature and not on the app', () {
    expect(
      violations(
        (from, to) =>
            from.startsWith('lib/core/') &&
            (to.startsWith('lib/features/') || to.startsWith('lib/app/')),
      ),
      isEmpty,
    );
  });

  test('domain code is plain Dart with no data or UI dependencies', () {
    expect(
      violations(
        (from, to) =>
            layerOf(from) == 'domain' &&
            (to.startsWith('package:flutter') ||
                to.startsWith('package:flutter_bloc') ||
                to.startsWith('package:sqflite') ||
                to.startsWith('lib/app/') ||
                to.startsWith('lib/core/presentation/') ||
                to.startsWith('lib/core/services/') ||
                layerOf(to) == 'data' ||
                layerOf(to) == 'presentation'),
      ),
      isEmpty,
    );
  });

  test('data code never reaches into presentation or the app', () {
    expect(
      violations(
        (from, to) =>
            layerOf(from) == 'data' &&
            (to.startsWith('package:flutter/') ||
                to.startsWith('lib/app/') ||
                layerOf(to) == 'presentation'),
      ),
      isEmpty,
    );
  });

  test('features depend on each other only along the allowed graph', () {
    expect(
      violations((from, to) {
        final source = featureOf(from), target = featureOf(to);
        if (source == null || target == null || source == target) {
          return false;
        }
        return !allowed[source]!.contains(target) ||
            // Another feature's storage is always private.
            layerOf(to) == 'data';
      }),
      isEmpty,
    );
    expect(
      violations(
        (from, to) => featureOf(from) != null && to.startsWith('lib/app/'),
      ),
      isEmpty,
    );
    expect(
      imports.keys.map(featureOf).nonNulls.toSet(),
      allowed.keys.toSet(),
      reason: 'Add new features to the allowed graph',
    );
  });

  test('state is managed by blocs with explicit events and states', () {
    final presentation = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.contains('/presentation/bloc/'));
    for (final file in presentation) {
      final source = file.readAsStringSync();
      expect(
        source,
        isNot(contains(RegExp(r'\bCubit\b'))),
        reason: '${file.path}: use a Bloc with events and states',
      );
    }
    final blocs = presentation.where((f) => f.path.endsWith('_bloc.dart'));
    expect(blocs, isNotEmpty);
    for (final bloc in blocs) {
      final base = bloc.path.substring(
        0,
        bloc.path.length - '_bloc.dart'.length,
      );
      for (final part in ['event', 'state']) {
        expect(
          File('${base}_$part.dart').existsSync(),
          isTrue,
          reason: '${bloc.path} needs its ${part}s in ${base}_$part.dart',
        );
      }
    }
  });
}

/// Turns a package or relative import into a `lib/...` path; other
/// packages and dart: libraries are returned unchanged.
String _resolve(String from, String uri, String package) {
  if (uri.startsWith(package)) return 'lib/${uri.substring(package.length)}';
  if (uri.contains(':')) return uri;
  return p.posix.normalize(p.posix.join(p.posix.dirname(from), uri));
}
