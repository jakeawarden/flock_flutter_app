/// One species line inside a checklist.
class Observation {
  final String commonName;
  final String scientificName;
  final int count;

  const Observation({
    required this.commonName,
    this.scientificName = '',
    this.count = 1,
  });

  Map<String, Object?> toMap(int checklistId) => {
        'checklist_id': checklistId,
        'common_name': commonName,
        'scientific_name': scientificName,
        'count': count,
      };

  factory Observation.fromMap(Map<String, Object?> m) => Observation(
        commonName: m['common_name'] as String,
        scientificName: (m['scientific_name'] as String?) ?? '',
        count: (m['count'] as int?) ?? 1,
      );

  /// "Black-capped Chickadee" -> "BC"
  String get initials {
    final words = commonName.trim().split(RegExp(r'\s+'));
    if (words.length >= 2) {
      return (words[0][0] + words[1][0]).toUpperCase();
    }
    return commonName.isEmpty ? '?' : commonName[0].toUpperCase();
  }
}

/// One birding outing (an eBird checklist or a manual entry).
class Checklist {
  final int? id;
  final String submissionId;
  final String userId;
  final String location;
  final double? latitude;
  final double? longitude;
  final DateTime date;
  final String source; // 'ebird' or 'manual'
  final String comments;
  final List<Observation> observations;

  const Checklist({
    this.id,
    required this.submissionId,
    required this.userId,
    required this.location,
    this.latitude,
    this.longitude,
    required this.date,
    this.source = 'manual',
    this.comments = '',
    this.observations = const [],
  });

  int get speciesCount => observations.length;
  int get birdCount => observations.fold(0, (sum, o) => sum + o.count);
  bool get hasCoords => latitude != null && longitude != null;
  bool get isEbird => source == 'ebird';

  Map<String, Object?> toMap() => {
        'submission_id': submissionId,
        'user_id': userId,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'date': date.toIso8601String(),
        'source': source,
        'comments': comments,
      };

  factory Checklist.fromMap(Map<String, Object?> m, List<Observation> obs) {
    return Checklist(
      id: m['id'] as int?,
      submissionId: m['submission_id'] as String,
      userId: m['user_id'] as String,
      location: m['location'] as String,
      latitude: (m['latitude'] as num?)?.toDouble(),
      longitude: (m['longitude'] as num?)?.toDouble(),
      date: DateTime.parse(m['date'] as String),
      source: (m['source'] as String?) ?? 'manual',
      comments: (m['comments'] as String?) ?? '',
      observations: obs,
    );
  }
}
