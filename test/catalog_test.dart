import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:leonida_guide/models/catalog.dart';

void main() {
  final json =
      jsonDecode(File('assets/data/catalog.json').readAsStringSync())
          as Map<String, dynamic>;
  final catalog = Catalog.fromJson(json);
  test('Imported records have unique IDs and attributable sources', () {
    expect(catalog.entries.length, 3599);
    expect(
      catalog.entries.map((e) => e.id).toSet().length,
      catalog.entries.length,
    );
    final sources = catalog.sources.map((s) => s.id).toSet();
    for (final entry in catalog.entries) {
      expect(sources, contains(entry.sourceId));
      expect(Uri.parse(entry.sourceUrl).scheme, 'https');
      if (entry.position case final position?) {
        expect(position.x, inInclusiveRange(0, 1));
        expect(position.y, inInclusiveRange(0, 1));
      }
    }
  });
  test('Unregistered coordinates cannot appear on the Atlas', () {
    expect(
      catalog.entries.where((e) => e.sourceId == 'players' && e.onAtlas),
      isEmpty,
    );
    expect(
      catalog.entries.where((e) => e.sourceId == 'api' && e.onAtlas),
      isEmpty,
    );
    expect(catalog.entries.where((e) => e.onAtlas).length, 3340);
  });
  test('No missions invented; speculative records stay speculative', () {
    expect(
      catalog.entries.where(
        (e) => e.kind == 'missions' || e.kind == 'side_missions',
      ),
      isEmpty,
    );
    for (final e in catalog.entries.where(
      (e) => e.sourceId == 'api' && !e.sourceVerified,
    )) {
      expect(e.speculative, isTrue);
    }
  });
  test('Unknown landmark names remain unknown', () {
    final unknown = catalog.entries.firstWhere((e) => e.id == 'atlas:L1');
    expect(unknown.name, isNull);
    expect(unknown.title, contains('L1'));
  });
}
