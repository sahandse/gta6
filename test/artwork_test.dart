import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:leonida_guide/models/catalog.dart';
import 'package:leonida_guide/ui/entry_artwork.dart';

void main() {
  final base =
      jsonDecode(File('assets/data/catalog.json').readAsStringSync())
          as Map<String, dynamic>;
  final town =
      jsonDecode(File('assets/data/town_catalog.json').readAsStringSync())
          as Map<String, dynamic>;
  final catalog = Catalog.fromJson({
    ...base,
    'records': [...(base['records'] as List), ...(town['records'] as List)],
    'sources': [...(base['sources'] as List), ...(town['sources'] as List)],
  });
  test('Every record resolves to a shipped image with an honest caption', () {
    expect(catalog.entries.length, 4558);
    for (final entry in catalog.entries) {
      final visual = EntryVisualSpec.resolve(entry);
      expect(File(visual.path).existsSync(), isTrue, reason: entry.id);
      expect(visual.caption, isNotEmpty);
      expect(visual.path.startsWith('http'), isFalse);
      expect(visual.position != null, entry.onAtlas);
    }
  });
  test(
    'Hidden spoilers never expose item imagery or a registered map position',
    () {
      for (final entry in catalog.entries) {
        final hidden = EntryVisualSpec.resolve(entry, hidden: true);
        expect(hidden.path, 'assets/art/dossier.webp');
        expect(hidden.position, isNull);
        expect(hidden.caption, 'اسپویل پنهان');
      }
    },
  );
  test(
    'Unregistered coordinates stay category art rather than a guessed map crop',
    () {
      for (final entry in catalog.entries.where(
        (e) => e.position != null && !e.onAtlas,
      )) {
        expect(EntryVisualSpec.resolve(entry).position, isNull);
        expect(EntryVisualSpec.resolve(entry).caption, 'کاور موضوعی');
      }
    },
  );
}
