class MapPosition {
  const MapPosition(this.x, this.y, this.frame, this.precision);
  final double x, y;
  final String frame, precision;
  factory MapPosition.fromJson(Map<String, dynamic> json) => MapPosition(
    (json['x'] as num).toDouble(),
    (json['y'] as num).toDouble(),
    json['frame'] as String,
    json['precision'] as String,
  );
}

class CatalogEntry {
  CatalogEntry.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      kind = json['kind'] as String,
      name = json['name'] as String?,
      description = json['description'] as String,
      category = json['category'] as String,
      region = json['region'] as String,
      sourceId = json['sourceId'] as String,
      verification = json['verification'] as String,
      sourceVerified = json['sourceVerified'] as bool,
      sourceUrl = json['sourceUrl'] as String,
      details = json['details'] as Map<String, dynamic>,
      sourceSpoiler = json['spoiler'] as bool? ?? false,
      image = json['image'] as Map<String, dynamic>?,
      position = json['position'] == null
          ? null
          : MapPosition.fromJson(json['position'] as Map<String, dynamic>);
  final String id,
      kind,
      description,
      category,
      region,
      sourceId,
      verification,
      sourceUrl;
  final String? name;
  final bool sourceVerified;
  final bool sourceSpoiler;
  final Map<String, dynamic> details;
  final MapPosition? position;
  final Map<String, dynamic>? image;
  String get title => name ?? 'نام نامشخص · ${id.split(':').last}';
  bool get speculative => verification == 'speculative';
  bool get spoiler =>
      sourceSpoiler ||
      const [
        'secrets',
        'missions',
        'side_missions',
        'story_tasks',
        'collectibles',
      ].contains(kind);
  bool get onAtlas => position?.frame == 'atlas-v16';
  bool get onGameMap => position?.frame == 'open-gta-map-1024';
  bool get visibleInGuide =>
      !speculative &&
      name != null &&
      name!.trim().isNotEmpty &&
      !const ['atlas', 'players'].contains(sourceId) &&
      (sourceId != 'api' ||
          (sourceVerified &&
              const ['characters', 'locations', 'radio'].contains(kind)));

  String get status => switch (verification) {
    'source_supported' => 'مستند در منبع',
    'published' => 'گزارش منبع منتشرشده',
    'source_map' => 'ثبت‌شده در منبع نقشه',
    'speculative' => 'حدسی و تأییدنشده',
    _ => 'گزارش جامعهٔ کاربران',
  };
  bool matches(String query) =>
      '$title $description $category $region ${details['mapKind'] ?? ''} ${details['sourceType'] ?? ''}'
          .toLowerCase()
          .contains(query.trim().toLowerCase());
}

class DataSource {
  DataSource.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      url = json['url'] as String,
      revision = json['revision'] as String,
      license = json['license'] as String,
      attribution = json['attribution'] as String;
  final String id, url, revision, license, attribution;
}

class Catalog {
  Catalog.fromJson(Map<String, dynamic> json)
    : entries = (json['records'] as List)
          .map((e) => CatalogEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      sources = (json['sources'] as List)
          .map((e) => DataSource.fromJson(e as Map<String, dynamic>))
          .toList() {
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported catalog version');
    }
    if (entries.map((e) => e.id).toSet().length != entries.length) {
      throw const FormatException('Duplicate ID');
    }
  }
  static Catalog combine(
    List<Map<String, dynamic>> snapshots, {
    Map<String, dynamic> imageOverrides = const {},
  }) {
    final records = <dynamic>[], sources = <dynamic>[];
    final images = <String, dynamic>{};
    for (final snapshot in snapshots) {
      records.addAll(snapshot['records'] as List);
      sources.addAll(snapshot['sources'] as List);
      images.addAll(
        (snapshot['imageOverrides'] as Map<String, dynamic>?) ?? {},
      );
    }
    images.addAll(imageOverrides);
    return Catalog.fromJson({
      'schemaVersion': 1,
      'sources': sources,
      'records': records.map((dynamic row) {
        final r = row as Map<String, dynamic>;
        return {
          ...r,
          if (images.containsKey(r['id'])) 'image': images[r['id']],
        };
      }).toList(),
    });
  }

  late final List<CatalogEntry> visibleEntries = entries
      .where((e) => e.visibleInGuide)
      .toList(growable: false);
  final List<CatalogEntry> entries;
  final List<DataSource> sources;
}
