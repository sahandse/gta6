import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/catalog.dart';
import 'entry_artwork.dart';

class AtlasView extends StatefulWidget {
  const AtlasView({
    super.key,
    required this.entries,
    required this.onOpen,
    this.focus,
  });
  final List<CatalogEntry> entries;
  final ValueChanged<CatalogEntry> onOpen;
  final CatalogEntry? focus;
  @override
  State<AtlasView> createState() => _AtlasViewState();
}

class _AtlasViewState extends State<AtlasView> {
  final transform = TransformationController();
  static const extent = 2000.0;
  String query = '', category = 'all';
  CatalogEntry? selected;
  Size? viewport;
  double fit = 0.15;
  bool initialized = false;
  @override
  void initState() {
    super.initState();
    selected = widget.focus;
  }

  @override
  void didUpdateWidget(covariant AtlasView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focus?.id != oldWidget.focus?.id && widget.focus != null) {
      selected = widget.focus;
      category = 'all';
      query = '';
      if (viewport != null) centerOn(widget.focus!);
    }
  }

  @override
  void dispose() {
    transform.dispose();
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
    final s = viewport!;
    setView(fit, (s.width - extent * fit) / 2, (s.height - extent * fit) / 2);
  }

  void centerOn(CatalogEntry e) {
    final p = e.position!, s = viewport!, scale = math.max(fit, 0.8);
    setView(
      scale,
      s.width / 2 - p.x * extent * scale,
      s.height / 2 - p.y * extent * scale,
    );
  }

  void zoom(double factor) {
    final s = viewport!,
        center = Offset(s.width / 2, s.height / 2),
        point = transform.toScene(center);
    final scale = (transform.value.getMaxScaleOnAxis() * factor).clamp(
      fit,
      3.0,
    );
    setView(scale, center.dx - point.dx * scale, center.dy - point.dy * scale);
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.entries.where((e) => e.onAtlas).toList();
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
          child: TextField(
            onChanged: (v) => setState(() {
              query = v;
              selected = null;
            }),
            decoration: const InputDecoration(
              hintText: 'جست‌وجوی مکان روی اطلس…',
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
                      child: Text('همهٔ مکان‌ها'),
                    ),
                    ...categories.map(
                      (e) => DropdownMenuItem(value: e, child: Text(e)),
                    ),
                  ],
                  onChanged: (v) => setState(() {
                    category = v!;
                    selected = null;
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Text('${entries.length} نشان'),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(
            'نقشهٔ تقریبی جامعهٔ کاربران · همهٔ جای‌گذاری‌ها تقریبی‌اند',
            style: TextStyle(fontSize: 11),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final size = Size(c.maxWidth, c.maxHeight);
              if (viewport != size) {
                viewport = size;
                fit = math.min(size.width, size.height) / extent;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    if (!initialized && selected != null) {
                      centerOn(selected!);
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
                        color: const Color(0xff182732),
                        child: InteractiveViewer(
                          transformationController: transform,
                          constrained: false,
                          minScale: math.min(0.05, fit),
                          maxScale: 3,
                          boundaryMargin: const EdgeInsets.all(2000),
                          child: GestureDetector(
                            onTapUp: (details) {
                              final local = details.localPosition,
                                  scale = transform.value.getMaxScaleOnAxis();
                              CatalogEntry? nearest;
                              double distance = 22 / scale;
                              for (final e in entries) {
                                final p = e.position!,
                                    d =
                                        (Offset(p.x * extent, p.y * extent) -
                                                local)
                                            .distance;
                                if (d < distance) {
                                  distance = d;
                                  nearest = e;
                                }
                              }
                              setState(() {
                                selected = nearest;
                              });
                            },
                            child: SizedBox(
                              width: extent,
                              height: extent,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: Image.asset(
                                      'assets/map/basemap.webp',
                                      fit: BoxFit.fill,
                                      filterQuality: FilterQuality.medium,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Text('تصویر نقشه بارگذاری نشد'),
                                      ),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: MarkerPainter(
                                        entries: entries,
                                        selectedId: selected?.id,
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
                      top: 12,
                      left: 12,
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
                    if (entries.isEmpty)
                      const Center(
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('مکانی با این فیلتر پیدا نشد'),
                          ),
                        ),
                      ),
                    if (selected case final e?)
                      Positioned(
                        bottom: 40,
                        left: 12,
                        right: 12,
                        child: Card(
                          child: ListTile(
                            leading: SizedBox(
                              width: 54,
                              height: 54,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: EntryArtwork(
                                  entry: e,
                                  showCaption: false,
                                ),
                              ),
                            ),
                            title: Text(
                              e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: const Text(
                              'جای‌گذاری تقریبی · برای جزئیات لمس کن',
                            ),
                            trailing: IconButton(
                              tooltip: 'بستن انتخاب',
                              onPressed: () => setState(() {
                                selected = null;
                              }),
                              icon: const Icon(Icons.close),
                            ),
                            onTap: () => widget.onOpen(e),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: ColoredBox(
                        color: const Color(0xdd101820),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(
                            'Yanis v16 / GTADB & contributors · CC BY 4.0\nLeonida Atlas · resized presentation · community reconstruction',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 9,
                              color: Colors.white,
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

class MarkerPainter extends CustomPainter {
  const MarkerPainter({required this.entries, required this.selectedId});
  final List<CatalogEntry> entries;
  final String? selectedId;
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = const Color(0xffe790bc),
        edge = Paint()
          ..color = const Color(0xff311a35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1;
    for (final e in entries) {
      final p = e.position!,
          point = Offset(p.x * size.width, p.y * size.height);
      canvas.drawCircle(point, 3.5, fill);
      canvas.drawCircle(point, 3.5, edge);
    }
    for (final e in entries.where((e) => e.id == selectedId)) {
      final p = e.position!,
          point = Offset(p.x * size.width, p.y * size.height);
      canvas.drawCircle(
        point,
        15,
        Paint()
          ..color = const Color(0xffffd976)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant MarkerPainter oldDelegate) =>
      oldDelegate.entries != entries || oldDelegate.selectedId != selectedId;
}
