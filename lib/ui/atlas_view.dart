import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';
import 'entry_artwork.dart';

/// The official poster and the source's registered interactive cartography are
/// intentionally different frames. No point is projected onto the poster.
class AtlasView extends StatefulWidget {
  const AtlasView({
    super.key,
    required this.entries,
    required this.onOpen,
    this.focus,
    this.revealSpoilers = false,
  });
  final List<CatalogEntry> entries;
  final ValueChanged<CatalogEntry> onOpen;
  final CatalogEntry? focus;
  final bool revealSpoilers;
  @override
  State<AtlasView> createState() => _AtlasViewState();
}

class _AtlasViewState extends State<AtlasView> {
  final transform = TransformationController();
  bool official = true, initialized = false;
  String query = '', category = 'all';
  CatalogEntry? selected;
  Size? viewport;
  ImageStream? iconStream;
  ImageInfo? icons;
  late final ImageStreamListener iconListener = ImageStreamListener((info, _) {
    if (!mounted) {
      info.dispose();
      return;
    }
    final old = icons;
    setState(() {
      icons = info;
    });
    old?.dispose();
  });
  Size get canvasSize =>
      official ? const Size(2000, 2000 * 7900 / 5775) : const Size(2000, 2000);
  double get fit => viewport == null
      ? 0.15
      : math.min(
          viewport!.width / canvasSize.width,
          viewport!.height / canvasSize.height,
        );
  @override
  void initState() {
    super.initState();
    selected = widget.focus;
    if (selected?.onGameMap ?? false) official = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (iconStream == null) {
      iconStream = const AssetImage(
        'assets/map/game-icons.webp',
      ).resolve(createLocalImageConfiguration(context));
      iconStream!.addListener(iconListener);
    }
  }

  @override
  void didUpdateWidget(covariant AtlasView old) {
    super.didUpdateWidget(old);
    if (widget.focus?.id != old.focus?.id && widget.focus?.onGameMap == true) {
      selected = widget.focus;
      official = false;
      category = 'all';
      query = '';
      if (viewport != null) centerOn(widget.focus!.position!, .9);
    }
  }

  @override
  void dispose() {
    transform.dispose();
    iconStream?.removeListener(iconListener);
    icons?.dispose();
    super.dispose();
  }

  void setView(double scale, double dx, double dy) {
    transform.value = Matrix4.identity()
      ..setEntry(0, 0, scale)
      ..setEntry(1, 1, scale)
      ..setEntry(0, 3, dx)
      ..setEntry(1, 3, dy);
  }

  void reset() {
    final s = viewport!, c = canvasSize;
    final points = widget.entries
        .where((e) => e.onGameMap)
        .map((e) => e.position!)
        .toList();
    if (!official && points.isNotEmpty) {
      final left = points.map((p) => p.x).reduce(math.min) - .035,
          right = points.map((p) => p.x).reduce(math.max) + .035,
          top = points.map((p) => p.y).reduce(math.min) - .035,
          bottom = points.map((p) => p.y).reduce(math.max) + .035;
      final scale = math.min(
        (s.width - 20) / ((right - left) * 2000),
        (s.height - 20) / ((bottom - top) * 2000),
      );
      setView(
        scale,
        s.width / 2 - (left + right) * 1000 * scale,
        s.height / 2 - (top + bottom) * 1000 * scale,
      );
      return;
    }
    setView(
      fit,
      (s.width - c.width * fit) / 2,
      (s.height - c.height * fit) / 2,
    );
  }

  void centerOn(MapPosition p, double scale) {
    final s = viewport!, c = canvasSize;
    setView(
      scale,
      s.width / 2 - p.x * c.width * scale,
      s.height / 2 - p.y * c.height * scale,
    );
  }

  void mode(bool value) {
    setState(() {
      official = value;
      selected = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && viewport != null) reset();
    });
  }

  void zoom(double factor) {
    final s = viewport!,
        center = Offset(s.width / 2, s.height / 2),
        point = transform.toScene(center);
    final scale = (transform.value.getMaxScaleOnAxis() * factor).clamp(
      fit,
      12.0,
    );
    setView(scale, center.dx - point.dx * scale, center.dy - point.dy * scale);
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.entries
        .where(
          (e) =>
              e.onGameMap &&
              e.visibleInGuide &&
              (!e.spoiler || widget.revealSpoilers),
        )
        .toList();
    final categories = all.map((e) => e.category).toSet().toList()..sort();
    final entries = all
        .where(
          (e) =>
              (category == 'all' || e.category == category) && e.matches(query),
        )
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('نقشهٔ رسمی'),
                icon: Icon(Icons.map_outlined),
              ),
              ButtonSegment(
                value: false,
                label: Text('مکان‌های بازی'),
                icon: Icon(Icons.place_outlined),
              ),
            ],
            selected: {official},
            onSelectionChanged: (s) => mode(s.first),
          ),
        ),
        if (!official) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (q) => setState(() {
                query = q;
                selected = null;
              }),
              decoration: const InputDecoration(
                hintText: 'جست‌وجوی مکان، فروشگاه، آیتم…',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: category,
                    items: [
                      const DropdownMenuItem(
                        value: 'all',
                        child: Text('همهٔ دسته‌ها'),
                      ),
                      ...categories.map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() {
                      category = v!;
                      selected = null;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Text('${entries.length} نشان'),
              ],
            ),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              '${all.length} نشان در حالت «مکان‌های بازی»',
              style: const TextStyle(fontSize: 11),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(
            official
                ? 'فایل رسمی Rockstar؛ نشان‌های منبع دیگر روی آن حدس زده نشده‌اند.'
                : 'مکان‌ها و دسته‌ها از Open GTA 6 Map؛ جای‌گذاری‌ها تأیید مستقل نشده‌اند.',
            style: const TextStyle(fontSize: 10),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final size = Size(c.maxWidth, c.maxHeight);
              if (viewport != size) {
                viewport = size;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    if (!initialized && selected?.onGameMap == true) {
                      centerOn(selected!.position!, .9);
                    } else {
                      reset();
                    }
                    initialized = true;
                  }
                });
              }
              return ClipRect(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(
                        color: const Color(0xff10222c),
                        child: InteractiveViewer(
                          transformationController: transform,
                          constrained: false,
                          minScale: math.min(.04, fit),
                          maxScale: 12,
                          boundaryMargin: const EdgeInsets.all(3000),
                          child: GestureDetector(
                            onTapUp: official
                                ? null
                                : (details) {
                                    final clusters = mapClusters(
                                      entries,
                                      transform.value.getMaxScaleOnAxis(),
                                    );
                                    MapCluster? nearest;
                                    double best =
                                        28 /
                                        transform.value.getMaxScaleOnAxis();
                                    for (final group in clusters) {
                                      final d =
                                          (group.center - details.localPosition)
                                              .distance;
                                      if (d < best) {
                                        best = d;
                                        nearest = group;
                                      }
                                    }
                                    if (nearest == null) {
                                      setState(() {
                                        selected = null;
                                      });
                                      return;
                                    }
                                    if (nearest.entries.length > 1) {
                                      centerOn(
                                        MapPosition(
                                          nearest.center.dx / 2000,
                                          nearest.center.dy / 2000,
                                          'open-gta-map-1024',
                                          'source-reported',
                                        ),
                                        (transform.value.getMaxScaleOnAxis() *
                                                2)
                                            .clamp(fit, 12.0),
                                      );
                                    } else {
                                      setState(() {
                                        selected = nearest!.entries.single;
                                      });
                                    }
                                  },
                            child: SizedBox(
                              width: canvasSize.width,
                              height: canvasSize.height,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: Image.asset(
                                      official
                                          ? 'assets/map/official-leonida.webp'
                                          : 'assets/map/gameplay.webp',
                                      fit: BoxFit.contain,
                                      excludeFromSemantics: true,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Text(
                                          'بارگذاری تصویر نقشه انجام نشد',
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (!official)
                                    Positioned.fill(
                                      child: ValueListenableBuilder<Matrix4>(
                                        valueListenable: transform,
                                        builder: (context, value, _) =>
                                            CustomPaint(
                                              painter: GameMarkerPainter(
                                                entries: entries,
                                                scale: value
                                                    .getMaxScaleOnAxis(),
                                                icons: icons,
                                                selectedId: selected?.id,
                                              ),
                                            ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Card(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'بزرگ‌نمایی',
                              onPressed: () => zoom(1.5),
                              icon: const Icon(Icons.add),
                            ),
                            IconButton(
                              tooltip: 'کوچک‌نمایی',
                              onPressed: () => zoom(1 / 1.5),
                              icon: const Icon(Icons.remove),
                            ),
                            IconButton(
                              tooltip: 'نمای کامل نقشه',
                              onPressed: reset,
                              icon: const Icon(Icons.fit_screen),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (selected case final e? when !official)
                      Positioned(
                        bottom: 48,
                        left: 12,
                        right: 12,
                        child: Card(
                          child: ListTile(
                            leading: SizedBox(
                              width: 50,
                              height: 50,
                              child: EntryArtwork(
                                entry: e,
                                hidden: e.spoiler && !widget.revealSpoilers,
                                showCaption: false,
                              ),
                            ),
                            title: Text(
                              e.spoiler && !widget.revealSpoilers
                                  ? 'آیتم دارای اسپویل'
                                  : e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              e.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => widget.onOpen(e),
                            trailing: IconButton(
                              onPressed: () => setState(() {
                                selected = null;
                              }),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: ColoredBox(
                        color: const Color(0xea101820),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(
                            official
                                ? 'Official Leonida Map © Rockstar Games / Take-Two\nPublic downloadable poster; not a CC BY asset'
                                : 'Open GTA 6 Map (fbritoferreira) · CC BY 4.0\nSource-reported positions · category pins / Lucide ISC',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 9,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class MapCluster {
  MapCluster(this.entries)
    : center = Offset(
        entries.map((e) => e.position!.x * 2000).reduce((a, b) => a + b) /
            entries.length,
        entries.map((e) => e.position!.y * 2000).reduce((a, b) => a + b) /
            entries.length,
      );
  final List<CatalogEntry> entries;
  final Offset center;
}

List<MapCluster> mapClusters(List<CatalogEntry> entries, double scale) {
  final buckets = <(int, int), List<CatalogEntry>>{};
  final cell = 36 / scale;
  for (final e in entries.where((e) => e.onGameMap)) {
    final p = e.position!;
    final key = ((p.x * 2000 / cell).floor(), (p.y * 2000 / cell).floor());
    buckets.putIfAbsent(key, () => []).add(e);
  }
  return buckets.values.map(MapCluster.new).toList();
}

class GameMarkerPainter extends CustomPainter {
  const GameMarkerPainter({
    required this.entries,
    required this.scale,
    required this.icons,
    required this.selectedId,
  });
  final List<CatalogEntry> entries;
  final double scale;
  final ImageInfo? icons;
  final String? selectedId;
  @override
  void paint(Canvas canvas, Size size) {
    for (final group in mapClusters(entries, scale)) {
      final point = group.center, side = 26 / scale;
      if (group.entries.length > 1) {
        canvas.drawCircle(
          point,
          13 / scale,
          Paint()..color = const Color(0xee102733),
        );
        canvas.drawCircle(
          point,
          13 / scale,
          Paint()
            ..color = const Color(0xffefbdce)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1 / scale,
        );
        final text = TextPainter(
          text: TextSpan(
            text: '${group.entries.length}',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10 / scale,
              fontFamily: 'Vazirmatn',
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, point - Offset(text.width / 2, text.height / 2));
      } else {
        final e = group.entries.single, crop = e.details['iconCrop'] as List?;
        if (icons != null && crop != null) {
          canvas.drawImageRect(
            icons!.image,
            Rect.fromLTWH(
              (crop[0] as num).toDouble(),
              (crop[1] as num).toDouble(),
              (crop[2] as num).toDouble(),
              (crop[3] as num).toDouble(),
            ),
            Rect.fromLTWH(point.dx - side / 2, point.dy - side, side, side),
            Paint()..filterQuality = FilterQuality.low,
          );
        } else {
          canvas.drawCircle(
            point,
            5 / scale,
            Paint()..color = const Color(0xffffb5ce),
          );
        }
        if (e.id == selectedId) {
          canvas.drawCircle(
            point,
            17 / scale,
            Paint()
              ..color = const Color(0xffffdc7b)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2 / scale,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant GameMarkerPainter old) =>
      old.entries != entries ||
      old.scale != scale ||
      old.icons != icons ||
      old.selectedId != selectedId;
}
