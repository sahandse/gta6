import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:leonida_guide/models/catalog.dart';

void main() {
  final data = Catalog.fromJson(
    jsonDecode(File('assets/data/town_catalog.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  test(
    'Public feeds retain license and distinguish story tasks from main missions',
    () {
      expect(data.entries.length, 959);
      expect(data.sources.single.license, 'CC BY 4.0');
      for (final pair in {
        'missions': 92,
        'side_missions': 76,
        'story_tasks': 29,
        'vehicles': 560,
        'weapons': 202,
      }.entries) {
        expect(
          data.entries.where((e) => e.kind == pair.key).length,
          pair.value,
        );
      }
      final task = data.entries.firstWhere(
        (e) => e.id == 'town:missions:deposit-cash-into-buckme',
      );
      expect(task.kind, 'story_tasks');
      expect(task.details['order'], isNull);
    },
  );
  test('Published claims are never upgraded to independent verification', () {
    for (final e in data.entries) {
      expect(e.sourceVerified, isFalse);
      expect(e.verification, 'published');
      expect(e.position, isNull);
    }
  });
  test('Unknown speed stays unknown and source spoiler flags survive', () {
    final car = data.entries.firstWhere(
      (e) => e.id == 'town:vehicles:bravado-buffalo-07',
    );
    expect(car.details['top_speed_mph'], isNull);
    expect(car.details['speed'], 5.2);
    for (final e in data.entries.where((e) => e.sourceSpoiler)) {
      expect(e.spoiler, isTrue);
    }
  });
}
