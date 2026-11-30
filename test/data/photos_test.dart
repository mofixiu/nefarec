import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nefarec/features/library/domain/library_data.dart';

void main() {
  late List<LibraryRecord> records;

  setUpAll(() {
    records = LibraryData.parse(File('assets/exercises/library.json').readAsStringSync()).records;
  });

  test('every movement with photos has a bundled picture for lists', () {
    final missing = [
      for (final r in records)
        if (r.images.isNotEmpty && !File(listPhotoAsset(r) ?? '').existsSync()) r.id,
    ];
    expect(missing, isEmpty);
  });

  test('curated lifts use their demo frame, the rest the small photo', () {
    final curated = records.firstWhere((r) => r.curated && r.images.isNotEmpty);
    final other = records.firstWhere((r) => !r.curated && r.images.isNotEmpty);
    expect(listPhotoAsset(curated), startsWith('assets/exercises/demos/'));
    expect(bundledThumbAsset(curated), isNull);
    expect(listPhotoAsset(other), 'assets/exercises/thumbs/${other.id}.jpg');
  });

  test('movements without photos get none', () {
    for (final r in records.where((r) => r.images.isEmpty)) {
      expect(listPhotoAsset(r), isNull, reason: r.id);
    }
  });

  test('no stray thumbnails', () {
    final ids = {for (final r in records) r.id};
    final stray = [
      for (final f in Directory('assets/exercises/thumbs').listSync().whereType<File>())
        if (!ids.contains(f.uri.pathSegments.last.replaceAll('.jpg', ''))) f.path,
    ];
    expect(stray, isEmpty);
  });
}
