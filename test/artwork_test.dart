import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:leonida_guide/models/catalog.dart';
import 'package:leonida_guide/ui/entry_artwork.dart';

void main() {
  final catalog = Catalog.combine([
    for (final p in ['catalog', 'town_catalog', 'game_map_catalog'])
      jsonDecode(File('assets/data/$p.json').readAsStringSync())
          as Map<String, dynamic>,
  ]);
  test('No synthetic category artwork is used as an item image', () {
    for (final entry in catalog.entries) {
      final visual = EntryVisualSpec.resolve(entry);
      expect(visual.caption, isNotEmpty);
      if (visual.path case final path?) {
        expect(File(path).existsSync(), isTrue, reason: entry.id);
        expect(path.startsWith('assets/art/'), isFalse);
        expect(path.startsWith('http'), isFalse);
      }
      if (visual.position != null) expect(entry.onGameMap, isTrue);
      if (entry.image != null) {
        expect(visual.path, entry.image!['path']);
        expect(entry.image!['sourceUrl'], startsWith('https://'));
        expect(entry.image!['credit'], isNotEmpty);
      }
    }
  });
  test('Hidden spoilers contain neither a photograph nor a map position', () {
    for (final entry in catalog.entries) {
      final hidden = EntryVisualSpec.resolve(entry, hidden: true);
      expect(hidden.path, isNull);
      expect(hidden.position, isNull);
      expect(hidden.caption, 'اسپویل پنهان');
    }
  });
  test(
    'Legacy and unrelated coordinate frames do not become a game-map photo',
    () {
      for (final entry in catalog.entries.where(
        (e) => e.position != null && !e.onGameMap,
      )) {
        expect(EntryVisualSpec.resolve(entry).position, isNull);
      }
    },
  );
}
