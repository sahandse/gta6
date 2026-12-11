import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:leonida_guide/models/catalog.dart';
import 'package:leonida_guide/ui/atlas_view.dart';

void main() {
  final data =
      jsonDecode(File('assets/data/game_map_catalog.json').readAsStringSync())
          as Map<String, dynamic>;
  final catalog = Catalog.fromJson(data);
  test(
    'Source map has registered coordinates and no removed or explicitly unverified IDs',
    () {
      final manifest =
          jsonDecode(
                File('assets/data/game_map_manifest.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final excluded = (manifest['excludedIds'] as List).toSet();
      expect(catalog.entries.length, 6753);
      expect(catalog.entries.map((e) => e.id).toSet().length, 6753);
      for (final e in catalog.entries) {
        expect(e.onGameMap, isTrue);
        expect(e.sourceVerified, isFalse);
        expect(excluded, isNot(contains(e.details['sourceId'])));
        expect(e.details['sourceConfidence'], isNot('unverified'));
        expect(e.position!.x, inInclusiveRange(0, 1));
        expect(e.position!.y, inInclusiveRange(0, 1));
      }
    },
  );
  test('Cluster counts conserve source records at every tested zoom', () {
    for (final scale in [.1, .5, 1.0, 4.0, 12.0]) {
      final clusters = mapClusters(catalog.entries, scale);
      expect(
        clusters.expand((c) => c.entries).map((e) => e.id).toSet().length,
        6753,
      );
    }
  });
  test('Old coordinate frames can never be clustered into the new map', () {
    final old = Catalog.fromJson(
      jsonDecode(File('assets/data/catalog.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    expect(mapClusters(old.entries, .5), isEmpty);
  });
  test(
    'Declared source screenshots exist and have bounded atlas rectangles',
    () {
      final photos = catalog.entries.where((e) => e.image != null).toList();
      expect(photos.length, 1466);
      for (final e in photos) {
        final im = e.image!, crop = im['crop'] as List;
        expect(File(im['path'] as String).existsSync(), isTrue);
        expect((crop[0] as num) + (crop[2] as num), lessThanOrEqualTo(1024));
        expect((crop[1] as num) + (crop[3] as num), lessThanOrEqualTo(576));
        expect(im['type'], 'source-linked-game-screenshot');
      }
    },
  );
  test(
    'Speculative and obsolete reconstructed records are not shown as real guide data',
    () {
      final old = Catalog.fromJson(
        jsonDecode(File('assets/data/catalog.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      expect(
        old.visibleEntries.where(
          (e) =>
              e.speculative || e.sourceId == 'atlas' || e.sourceId == 'players',
        ),
        isEmpty,
      );
    },
  );
}
