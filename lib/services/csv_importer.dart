import 'dart:math' as math;

import '../models.dart';

class ParsedImport {
  final List<Checklist> checklists;
  final int skippedRows;
  const ParsedImport(this.checklists, this.skippedRows);
}

/// Minimal RFC-4180 style CSV parser (handles quotes, commas and newlines
/// inside quoted fields, CRLF line endings and a UTF-8 BOM).
List<List<String>> parseCsv(String input) {
  final text = input.startsWith('﻿') ? input.substring(1) : input;
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(ch);
      }
    } else {
      if (ch == '"') {
        inQuotes = true;
      } else if (ch == ',') {
        row.add(field.toString());
        field.clear();
      } else if (ch == '\n' || ch == '\r') {
        if (ch == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        row.add(field.toString());
        field.clear();
        rows.add(row);
        row = <String>[];
      } else {
        field.write(ch);
      }
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

DateTime? _parseDate(String s) {
  final iso = DateTime.tryParse(s);
  if (iso != null) return iso;
  final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(s);
  if (m != null) {
    return DateTime(int.parse(m[3]!), int.parse(m[1]!), int.parse(m[2]!));
  }
  return null;
}

class _Draft {
  final String submissionId;
  final String location;
  final double? lat;
  final double? lng;
  final DateTime date;
  final String comments;
  final List<Observation> observations = [];
  _Draft(this.submissionId, this.location, this.lat, this.lng, this.date,
      this.comments);
}

/// Parses an eBird "My Data" export (MyEBirdData.csv). eBird has one row per
/// species per checklist, so rows are grouped by Submission ID.
ParsedImport parseEbirdCsv(String text, String userId) {
  final rows = parseCsv(text)
      .where((r) => r.any((c) => c.trim().isNotEmpty))
      .toList();
  if (rows.length < 2) {
    throw const FormatException('That file looks empty.');
  }

  final header = rows.first.map((h) => h.trim().toLowerCase()).toList();
  int col(String name) => header.indexOf(name);

  final iSub = col('submission id');
  final iName = col('common name');
  final iSci = col('scientific name');
  final iCount = col('count');
  final iLoc = col('location');
  final iLat = col('latitude');
  final iLng = col('longitude');
  final iDate = col('date');
  final iComments = col('checklist comments');

  if (iSub < 0 || iName < 0 || iDate < 0) {
    throw const FormatException(
        'This doesn\'t look like an eBird "My Data" CSV. It needs the '
        'Submission ID, Common Name and Date columns.');
  }

  String cell(List<String> r, int i) =>
      (i >= 0 && i < r.length) ? r[i].trim() : '';

  final drafts = <String, _Draft>{};
  var skipped = 0;

  for (final r in rows.skip(1)) {
    final sub = cell(r, iSub);
    final name = cell(r, iName);
    final date = _parseDate(cell(r, iDate));
    if (sub.isEmpty || name.isEmpty || date == null) {
      skipped++;
      continue;
    }
    final draft = drafts.putIfAbsent(
      sub,
      () => _Draft(
        sub,
        cell(r, iLoc).isEmpty ? 'Unknown location' : cell(r, iLoc),
        double.tryParse(cell(r, iLat)),
        double.tryParse(cell(r, iLng)),
        date,
        cell(r, iComments),
      ),
    );
    // eBird writes "X" when a species was present but not counted.
    final count = math.max(1, int.tryParse(cell(r, iCount)) ?? 1);
    draft.observations.add(Observation(
      commonName: name,
      scientificName: cell(r, iSci),
      count: count,
    ));
  }

  final checklists = drafts.values
      .map((d) => Checklist(
            submissionId: d.submissionId,
            userId: userId,
            location: d.location,
            latitude: d.lat,
            longitude: d.lng,
            date: d.date,
            source: 'ebird',
            comments: d.comments,
            observations: d.observations,
          ))
      .toList();

  return ParsedImport(checklists, skipped);
}
