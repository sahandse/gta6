import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/article.dart';

/// Loads the article index once, then one body file per section on demand.
class ArticleStore {
  ArticleIndex? index;
  String? error;

  final Map<String, Map<String, dynamic>> _bodies = {};
  final Map<String, String> _searchText = {};

  Future<void> load() async {
    try {
      final raw = await rootBundle.loadString('assets/library/index.json');
      index = ArticleIndex.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      error = null;
    } catch (_) {
      index = null;
      error = 'کتابخانهٔ مقاله‌ها بارگذاری نشد.';
    }
  }

  Future<ArticleBody?> body(Article article) async {
    final section = await _section(article.section);
    final row = section[article.id];
    if (row == null) return null;
    return ArticleBody.fromJson(row as Map<String, dynamic>);
  }

  /// Returns the IDs of every article whose title, summary or full text
  /// contains [query]. All sections are searched, not only the selected one.
  Future<Set<String>> search(String query) async {
    final needle = query.trim().toLowerCase();
    final index = this.index;
    if (needle.isEmpty || index == null) return const {};
    final hits = <String>{};
    for (final article in index.articles) {
      final text = _searchText[article.id] ??= await _searchable(article);
      if (text.contains(needle)) hits.add(article.id);
    }
    return hits;
  }

  Future<String> _searchable(Article article) async {
    final section = await _section(article.section);
    final row = section[article.id] as Map<String, dynamic>?;
    final body = row?['body'] as String? ?? '';
    return '${article.title} ${article.summary} $body'.toLowerCase();
  }

  Future<Map<String, dynamic>> _section(String section) async =>
      _bodies[section] ??=
          jsonDecode(
                await rootBundle.loadString('assets/library/$section.json'),
              )
              as Map<String, dynamic>;
}
