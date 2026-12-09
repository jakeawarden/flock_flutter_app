import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import '../theme.dart';
import 'common.dart';

class _Group {
  final List<Hotspot> items = [];
  void add(Hotspot h) => items.add(h);
  double get lat => items.fold(0.0, (s, h) => s + h.lat) / items.length;
  double get lng => items.fold(0.0, (s, h) => s + h.lng) / items.length;
  int get checklists => items.fold(0, (s, h) => s + h.checklists);
  LatLng get point => LatLng(lat, lng);
}

/// Map of the user's birding hotspots with a Clusters / Heatmap toggle.
class BirdingMapCard extends StatefulWidget {
  final List<Hotspot> hotspots;
  const BirdingMapCard({super.key, required this.hotspots});

  @override
  State<BirdingMapCard> createState() => _BirdingMapCardState();
}

class _BirdingMapCardState extends State<BirdingMapCard> {
  final MapController _controller = MapController();
  bool _heat = false;
  double _zoom = 4;

  void _syncZoom(double z) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if ((z - _zoom).abs() > 0.05) setState(() => _zoom = z);
    });
  }

  MapOptions _options(List<Hotspot> spots) {
    const flags = InteractiveFlag.all & ~InteractiveFlag.rotate;
    void onMove(MapCamera cam, bool gesture) => _syncZoom(cam.zoom);
    if (spots.length == 1) {
      return MapOptions(
        initialCenter: LatLng(spots.first.lat, spots.first.lng),
        initialZoom: 11,
        minZoom: 2,
        maxZoom: 18,
        interactionOptions: const InteractionOptions(flags: flags),
        onPositionChanged: onMove,
        onMapReady: () => _syncZoom(_controller.camera.zoom),
      );
    }
    final bounds =
        LatLngBounds.fromPoints(spots.map((h) => LatLng(h.lat, h.lng)).toList());
    return MapOptions(
      initialCameraFit: CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(56),
        maxZoom: 13,
      ),
      minZoom: 2,
      maxZoom: 18,
      interactionOptions: const InteractionOptions(flags: flags),
      onPositionChanged: onMove,
      onMapReady: () => _syncZoom(_controller.camera.zoom),
    );
  }

  /// Groups hotspots that would overlap on screen at the current zoom.
  List<_Group> _cluster(List<Hotspot> spots) {
    final cell = 360 / (256 * math.pow(2, _zoom)) * 56; // ~56px in degrees
    final groups = <String, _Group>{};
    for (final h in spots) {
      final key = '${(h.lat / cell).floor()}_${(h.lng / cell).floor()}';
      groups.putIfAbsent(key, () => _Group()).add(h);
    }
    return groups.values.toList();
  }

  void _zoomBy(double delta) {
    final cam = _controller.camera;
    _controller.move(cam.center, (cam.zoom + delta).clamp(2.0, 18.0));
  }

  void _onGroupTap(_Group g) {
    if (g.items.length > 1) {
      _controller.move(g.point, math.min(_controller.camera.zoom + 2, 18));
      return;
    }
    final h = g.items.first;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(h.name),
        content: Text(
          '${h.checklists} checklist${h.checklists == 1 ? '' : 's'}\n'
          '${h.species} species\n'
          '${h.birds} birds counted',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _bubble(int count, {double size = 44}) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.accent,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(
              color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Text('$count',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
    );
  }

  Widget _segment(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected
              ? const [BoxShadow(color: Color(0x14000000), blurRadius: 4)]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.ink : AppColors.muted,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spots = widget.hotspots;
    final groups = _heat ? const <_Group>[] : _cluster(spots);
    final maxBirds = spots.fold<int>(1, (m, h) => math.max(m, h.birds));

    final mapKey = ValueKey(
        '${spots.length}-${spots.fold<double>(0, (a, h) => a + h.lat + h.lng)}');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your birding map', style: serif(20)),
                      const SizedBox(height: 4),
                      const Text('Explore patterns across your favorite places',
                          style:
                              TextStyle(color: AppColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _segment('Clusters', !_heat,
                          () => setState(() => _heat = false)),
                      _segment('Heatmap', _heat,
                          () => setState(() => _heat = true)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 380,
            child: spots.isEmpty
                ? Container(
                    color: AppColors.mapLand.withOpacity(0.4),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(24),
                    child: const Text(
                      'Checklists with coordinates will appear here.\n'
                      'eBird imports include them automatically.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                : Stack(
                    children: [
                      FlutterMap(
                        key: mapKey,
                        mapController: _controller,
                        options: _options(spots),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'edu.cs318.flockbirdlog',
                          ),
                          if (_heat)
                            CircleLayer(
                              circles: [
                                for (final h in spots) ...[
                                  for (final f in [1.0, 0.65, 0.35])
                                    CircleMarker(
                                      point: LatLng(h.lat, h.lng),
                                      radius:
                                          (26 + 34 * h.birds / maxBirds) * f,
                                      color: AppColors.accent
                                          .withOpacity(0.16 + (1 - f) * 0.22),
                                    ),
                                ],
                              ],
                            )
                          else
                            MarkerLayer(
                              markers: [
                                for (final g in groups)
                                  Marker(
                                    point: g.point,
                                    width: 44,
                                    height: 44,
                                    child: GestureDetector(
                                      onTap: () => _onGroupTap(g),
                                      child: _bubble(g.checklists),
                                    ),
                                  ),
                              ],
                            ),
                          RichAttributionWidget(
                            alignment: AttributionAlignment.bottomLeft,
                            attributions: [
                              TextSourceAttribution('OpenStreetMap contributors'),
                              TextSourceAttribution('CARTO'),
                            ],
                          ),
                        ],
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.95),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _heat
                                ? '${spots.length} hotspot${spots.length == 1 ? '' : 's'}'
                                : '${groups.length} visible group${groups.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.muted),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(color: Color(0x22000000), blurRadius: 8),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.add),
                                onPressed: () => _zoomBy(1),
                              ),
                              Text('z${_zoom.round()}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.muted)),
                              IconButton(
                                icon: const Icon(Icons.remove),
                                onPressed: () => _zoomBy(-1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
