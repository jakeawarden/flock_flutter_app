import 'package:flutter/material.dart';

import 'models.dart';
import 'services/csv_importer.dart';
import 'services/db_helper.dart';

/// A birding location, aggregated across all checklists logged there.
class Hotspot {
  final String name;
  final double lat;
  final double lng;
  final int checklists;
  final int species;
  final int birds;
  const Hotspot({
    required this.name,
    required this.lat,
    required this.lng,
    required this.checklists,
    required this.species,
    required this.birds,
  });
}

/// A badge the user earns from their birding stats.
class FieldBadge {
  final String title;
  final String description;
  final IconData icon;
  final int current;
  final int target;
  const FieldBadge(
      this.title, this.description, this.icon, this.current, this.target);

  bool get earned => current >= target;
  double get progress => (current / target).clamp(0.0, 1.0).toDouble();
}

class ImportSummary {
  final int added;
  final int duplicates;
  final int skippedRows;
  const ImportSummary(this.added, this.duplicates, this.skippedRows);
}

class AppState extends ChangeNotifier {
  String? _uid;
  List<Checklist> _all = [];
  bool _loading = false;

  bool get loading => _loading;
  List<Checklist> get checklists => _all;

  Future<void> loadFor(String uid) async {
    _uid = uid;
    _loading = true;
    notifyListeners();
    _all = await DbHelper.instance.getChecklists(uid);
    _loading = false;
    notifyListeners();
  }

  Future<void> _reload() async {
    if (_uid == null) return;
    _all = await DbHelper.instance.getChecklists(_uid!);
    notifyListeners();
  }

  // ---- stats -------------------------------------------------------------

  int get uniqueSpecies => {
        for (final c in _all)
          for (final o in c.observations) o.commonName.toLowerCase()
      }.length;

  int get totalBirds => _all.fold(0, (sum, c) => sum + c.birdCount);

  int get hotspotCount =>
      _all.map((c) => c.location.trim().toLowerCase()).toSet().length;

  bool get isSample =>
      _all.isNotEmpty && _all.every((c) => c.submissionId.startsWith('sample-'));

  /// Locations that have coordinates, aggregated for the map.
  List<Hotspot> get hotspots {
    final groups = <String, List<Checklist>>{};
    for (final c in _all) {
      if (!c.hasCoords) continue;
      groups.putIfAbsent(c.location.trim().toLowerCase(), () => []).add(c);
    }
    return groups.values.map((list) {
      final first = list.first;
      final species = {
        for (final c in list)
          for (final o in c.observations) o.commonName.toLowerCase()
      };
      return Hotspot(
        name: first.location,
        lat: first.latitude!,
        lng: first.longitude!,
        checklists: list.length,
        species: species.length,
        birds: list.fold(0, (s, c) => s + c.birdCount),
      );
    }).toList();
  }

  List<FieldBadge> get badges => [
        FieldBadge('First Flight', 'Log your first checklist',
            Icons.workspace_premium_outlined, _all.length, 1),
        FieldBadge('Flock Finder', 'Spot 10 unique species', Icons.flutter_dash,
            uniqueSpecies, 10),
        FieldBadge('Century Club', 'Count 100 individual birds',
            Icons.emoji_events_outlined, totalBirds, 100),
        FieldBadge('Trail Regular', 'Visit 5 birding hotspots',
            Icons.explore_outlined, hotspotCount, 5),
        FieldBadge('Seasoned Birder', 'Log 10 checklists',
            Icons.event_available_outlined, _all.length, 10),
        FieldBadge('Life List Legend', 'Spot 50 unique species',
            Icons.auto_awesome_outlined, uniqueSpecies, 50),
      ];

  // ---- search ------------------------------------------------------------

  List<Checklist> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all
        .where((c) =>
            c.location.toLowerCase().contains(q) ||
            c.observations.any((o) =>
                o.commonName.toLowerCase().contains(q) ||
                o.scientificName.toLowerCase().contains(q)))
        .toList();
  }

  // ---- mutations ---------------------------------------------------------

  Future<ImportSummary> importCsv(String csvText) async {
    final uid = _uid;
    if (uid == null) throw StateError('Not signed in');
    final parsed = parseEbirdCsv(csvText, uid);
    final added =
        await DbHelper.instance.importChecklists(uid, parsed.checklists);
    await _reload();
    return ImportSummary(
        added, parsed.checklists.length - added, parsed.skippedRows);
  }

  Future<void> addManual({
    required String location,
    required DateTime date,
    double? lat,
    double? lng,
    String comments = '',
    required List<Observation> observations,
  }) async {
    final uid = _uid;
    if (uid == null) return;
    await DbHelper.instance.importChecklists(uid, [
      Checklist(
        submissionId: 'manual-${DateTime.now().microsecondsSinceEpoch}',
        userId: uid,
        location: location,
        latitude: lat,
        longitude: lng,
        date: date,
        source: 'manual',
        comments: comments,
        observations: observations,
      ),
    ]);
    await _reload();
  }

  Future<void> deleteChecklist(Checklist c) async {
    if (c.id == null) return;
    await DbHelper.instance.deleteChecklist(c.id!);
    await _reload();
  }

  Future<void> clearAll() async {
    if (_uid == null) return;
    await DbHelper.instance.deleteAllForUser(_uid!);
    await _reload();
  }

  /// Demo data matching the design mockups: 4 checklists, 14 species,
  /// 50 birds, 4 hotspots.
  Future<void> loadSample() async {
    final uid = _uid;
    if (uid == null) return;
    Observation o(String n, int c) => Observation(commonName: n, count: c);
    final sample = [
      Checklist(
        submissionId: 'sample-1',
        userId: uid,
        location: 'Willow Creek Preserve',
        latitude: 43.05,
        longitude: -89.45,
        date: DateTime(2026, 4, 19),
        source: 'ebird',
        observations: [
          o('Black-capped Chickadee', 6),
          o('Red-breasted Nuthatch', 3),
          o('Great Blue Heron', 2),
          o('Song Sparrow', 1),
        ],
      ),
      Checklist(
        submissionId: 'sample-2',
        userId: uid,
        location: 'Pine Ridge Trail',
        latitude: 43.12,
        longitude: -89.30,
        date: DateTime(2026, 4, 14),
        observations: [
          o('Eastern Bluebird', 4),
          o('Pileated Woodpecker', 1),
          o('Tufted Titmouse', 3),
        ],
      ),
      Checklist(
        submissionId: 'sample-3',
        userId: uid,
        location: 'Saltmarsh Point',
        latitude: 42.95,
        longitude: -89.60,
        date: DateTime(2026, 4, 5),
        source: 'ebird',
        observations: [
          o('American Oystercatcher', 4),
          o('Snowy Egret', 5),
          o('Osprey', 2),
          o('Clapper Rail', 3),
        ],
      ),
      Checklist(
        submissionId: 'sample-4',
        userId: uid,
        location: 'Lake Juniper',
        latitude: 43.20,
        longitude: -89.55,
        date: DateTime(2026, 3, 26),
        observations: [
          o('Belted Kingfisher', 3),
          o('Wood Duck', 6),
          o('Golden-crowned Kinglet', 7),
        ],
      ),
    ];
    await DbHelper.instance.importChecklists(uid, sample);
    await _reload();
  }
}
