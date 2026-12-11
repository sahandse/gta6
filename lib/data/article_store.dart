import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/article.dart';

/// Loads the article index once, then one body file per section on demand.
class ArticleStore {
  ArticleIndex? index;
  String? error;

  final Map<String, Map<String, dynamic>> _bodies = {};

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
    final section =
        _bodies[article.section] ??=
            jsonDecode(
                  await rootBundle.loadString(
                    'assets/library/${article.section}.json',
                  ),
                )
                as Map<String, dynamic>;
    final row = section[article.id];
    if (row == null) return null;
    return ArticleBody.fromJson(row as Map<String, dynamic>);
  }
}
