import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:leonida_guide/models/article.dart';

Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final index = ArticleIndex.fromJson(readJson('assets/library/index.json'));

  test('The library holds every English page of the source site', () {
    expect(index.articles.length, greaterThanOrEqualTo(1680));
    expect(index.counts['guides'], greaterThanOrEqualTo(599));
    expect(index.counts['news'], greaterThanOrEqualTo(77));
    expect(index.counts['in_brief'], greaterThanOrEqualTo(13));
    expect(index.counts['deals'], greaterThanOrEqualTo(9));
    expect(index.counts['tools'], greaterThanOrEqualTo(4));
    expect(index.counts['map_categories'], greaterThanOrEqualTo(23));
    expect(index.counts['topics'], greaterThanOrEqualTo(16));
    expect(index.counts['site_pages'], greaterThanOrEqualTo(4));
    expect(index.counts['wiki_vehicles'], greaterThanOrEqualTo(497));
    expect(index.counts['wiki_weapons'], greaterThanOrEqualTo(172));
    expect(index.counts['wiki_animals'], greaterThanOrEqualTo(255));
    expect(index.counts['wiki_pages'], greaterThanOrEqualTo(54));
  });

  test('Every article has a cover image on the source site', () {
    final without = index.articles
        .where((a) => !a.image.startsWith('https://'))
        .map((a) => a.id)
        .toList();
    expect(without, isEmpty);
  });

  test('Every article has a title, a source link and its full text', () {
    final seen = <String>{};
    final bodies = <String, Map<String, dynamic>>{};
    for (final article in index.articles) {
      expect(seen.add(article.id), isTrue, reason: article.id);
      expect(article.title.trim(), isNotEmpty);
      expect(
        article.url.startsWith('https://gta6-life.com/en/'),
        isTrue,
        reason: article.url,
      );
      final section = bodies[article.section] ??= readJson(
        'assets/library/${article.section}.json',
      );
      final row = section[article.id] as Map<String, dynamic>?;
      expect(row, isNotNull, reason: article.id);
      expect((row!['body'] as String).trim(), isNotEmpty, reason: article.id);
    }
  });

  test('Guide articles keep their source list', () {
    final guides = readJson('assets/library/guides.json');
    final withSources = guides.values
        .where((row) => ((row as Map)['sources'] as List).isNotEmpty)
        .length;
    expect(withSources, greaterThan(guides.length * 0.5));
  });
}
