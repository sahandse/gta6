/// One article of the GTA6 LIFE corpus: a guide, a news item or a wiki page.
class ArticleSource {
  ArticleSource.fromJson(Map<String, dynamic> json)
    : name = json['title'] as String? ?? '',
      url = json['url'] as String? ?? '',
      level = (json['level'] as num?)?.toInt();

  final String name, url;
  final int? level;

  String get label => level == null ? name : 'منبع سطح $level · $name';
}

class ArticleBody {
  ArticleBody.fromJson(Map<String, dynamic> json)
    : body = json['body'] as String? ?? '',
      sources = ((json['sources'] as List?) ?? const [])
          .map((e) => ArticleSource.fromJson(e as Map<String, dynamic>))
          .toList();

  final String body;
  final List<ArticleSource> sources;
}

class Article {
  Article.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      title = json['title'] as String,
      section = json['section'] as String,
      published = json['published'] as String? ?? '',
      summary = json['summary'] as String? ?? '',
      category = json['category'] as String? ?? '',
      url = json['url'] as String? ?? '',
      image = json['image'] as String? ?? '',
      words = (json['words'] as num?)?.toInt() ?? 0,
      specs = {
        for (final row in (json['specs'] as List?) ?? const [])
          (row as List)[0] as String: row[1] as String,
      };

  final String id, title, section, published, summary, category, url, image;
  final int words;
  final Map<String, String> specs;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '$title $summary $category'.toLowerCase().contains(q);
  }
}

class ArticleIndex {
  ArticleIndex.fromJson(Map<String, dynamic> json)
    : generated = json['generated'] as String? ?? '',
      articles = (json['articles'] as List)
          .map((e) => Article.fromJson(e as Map<String, dynamic>))
          .toList() {
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported library version');
    }
    if (articles.map((a) => a.id).toSet().length != articles.length) {
      throw const FormatException('Duplicate article ID');
    }
  }

  final String generated;
  final List<Article> articles;

  Map<String, int> get counts {
    final out = <String, int>{};
    for (final article in articles) {
      out[article.section] = (out[article.section] ?? 0) + 1;
    }
    return out;
  }
}
