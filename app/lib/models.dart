import 'dart:typed_data';

T? _as<T>(dynamic v) => v is T ? v : null;
num? _num(dynamic v) => v is num ? v : (v is String ? num.tryParse(v) : null);
List<Map<String, dynamic>> _maps(dynamic v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <Map<String, dynamic>>[];
List<String> _strings(dynamic v) => v is List ? v.map((e) => '$e').toList() : <String>[];

class Profile {
  final String id;
  final String role; // player | academy | admin
  final String fullName;
  final String? phone;
  final int? age;
  final String? district;
  final double? lat;
  final double? lng;
  final String? bowlingArm;
  final String? academyName;
  final bool verified;
  final int? bestScore;

  const Profile({
    required this.id,
    required this.role,
    required this.fullName,
    this.phone,
    this.age,
    this.district,
    this.lat,
    this.lng,
    this.bowlingArm,
    this.academyName,
    this.verified = false,
    this.bestScore,
  });

  bool get isPlayer => role == 'player';
  bool get isAcademy => role == 'academy';
  bool get isAdmin => role == 'admin';
  bool get isComplete => !isPlayer || (fullName.trim().isNotEmpty && age != null && district != null);
  String get firstName => fullName.trim().isEmpty ? 'Player' : fullName.trim().split(' ').first;
  String get displayName => isAcademy ? (academyName?.isNotEmpty == true ? academyName! : fullName) : fullName;
  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: '${j['id']}',
        role: _as<String>(j['role']) ?? 'player',
        fullName: _as<String>(j['full_name']) ?? '',
        phone: _as<String>(j['phone']),
        age: _num(j['age'])?.toInt(),
        district: _as<String>(j['district']),
        lat: _num(j['lat'])?.toDouble(),
        lng: _num(j['lng'])?.toDouble(),
        bowlingArm: _as<String>(j['bowling_arm']),
        academyName: _as<String>(j['academy_name']),
        verified: j['verified'] == true,
        bestScore: _num(j['best_score'])?.toInt(),
      );

  /// Only the fields a user may edit.
  Map<String, dynamic> toEditableJson() => {
        'full_name': fullName,
        'phone': phone,
        'age': age,
        'district': district,
        'lat': lat,
        'lng': lng,
        'bowling_arm': bowlingArm,
        'academy_name': academyName,
      };

  Profile copyWith({
    String? fullName,
    String? phone,
    int? age,
    String? district,
    double? lat,
    double? lng,
    String? bowlingArm,
    String? academyName,
    bool? verified,
    int? bestScore,
  }) =>
      Profile(
        id: id,
        role: role,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        age: age ?? this.age,
        district: district ?? this.district,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        bowlingArm: bowlingArm ?? this.bowlingArm,
        academyName: academyName ?? this.academyName,
        verified: verified ?? this.verified,
        bestScore: bestScore ?? this.bestScore,
      );
}

class SubScore {
  final String key, name, nameUr, what, status, display;
  final int? score;
  final double weight;
  SubScore.fromJson(Map<String, dynamic> j)
      : key = '${j['key']}',
        name = _as<String>(j['name']) ?? '',
        nameUr = _as<String>(j['name_ur']) ?? '',
        what = _as<String>(j['what']) ?? '',
        status = _as<String>(j['status']) ?? 'ok',
        display = _as<String>(j['display']) ?? '',
        score = _num(j['score'])?.toInt(),
        weight = _num(j['weight'])?.toDouble() ?? 0;
  bool get measured => score != null;
}

class Fault {
  final String key, text, severity;
  Fault.fromJson(Map<String, dynamic> j)
      : key = '${j['key']}',
        text = _as<String>(j['text']) ?? '',
        severity = _as<String>(j['severity']) ?? 'medium';
}

class Drill {
  final String title, titleUr, how, reps;
  Drill.fromJson(Map<String, dynamic> j)
      : title = _as<String>(j['title']) ?? '',
        titleUr = _as<String>(j['title_ur']) ?? '',
        how = _as<String>(j['how']) ?? '',
        reps = _as<String>(j['reps']) ?? '';
}

class CoachNote {
  final String summaryEn, summaryUr;
  final List<String> tipsEn, tipsUr;
  final String source;
  CoachNote.fromJson(Map<String, dynamic> j)
      : summaryEn = _as<String>(j['summary_en']) ?? '',
        summaryUr = _as<String>(j['summary_ur']) ?? '',
        tipsEn = _strings(j['tips_en']),
        tipsUr = _strings(j['tips_ur']),
        source = _as<String>(j['source']) ?? 'template';
}

class AnalysisResult {
  final int talentScore;
  final String tier, tierUr;
  final int confidence;
  final List<SubScore> subScores;
  final List<Fault> faults;
  final List<Drill> drills;
  final CoachNote coach;
  final List<String> warnings;
  final String bowlingArm;
  final double? processingSeconds;
  final Map<String, dynamic> raw;

  AnalysisResult.fromJson(Map<String, dynamic> j)
      : raw = j,
        talentScore = _num(j['talent_score'])?.toInt() ?? 0,
        tier = _as<String>((j['tier'] as Map?)?['label']) ?? '',
        tierUr = _as<String>((j['tier'] as Map?)?['label_ur']) ?? '',
        confidence = _num(j['confidence'])?.toInt() ?? 0,
        subScores = _maps(j['sub_scores']).map(SubScore.fromJson).toList(),
        faults = _maps(j['faults']).map(Fault.fromJson).toList(),
        drills = _maps(j['drills']).map(Drill.fromJson).toList(),
        coach = CoachNote.fromJson(Map<String, dynamic>.from((j['coach'] as Map?) ?? {})),
        warnings = _strings(j['warnings']),
        bowlingArm = _as<String>((j['events'] as Map?)?['bowling_arm']) ?? 'right',
        processingSeconds = _num(j['processing_seconds'])?.toDouble();
}

class Analysis {
  final String id;
  final String playerId;
  final String status; // queued | processing | done | failed
  final String? stage;
  final int? talentScore;
  final AnalysisResult? result;
  final String? error;
  final String? imagePath;
  final DateTime createdAt;
  final Uint8List? imageBytes; // demo mode keeps the image in memory
  final bool isSample;

  const Analysis({
    required this.id,
    required this.playerId,
    required this.status,
    required this.createdAt,
    this.stage,
    this.talentScore,
    this.result,
    this.error,
    this.imagePath,
    this.imageBytes,
    this.isSample = false,
  });

  bool get isDone => status == 'done' && result != null;
  bool get isFailed => status == 'failed';
  bool get isRunning => status == 'queued' || status == 'processing';

  factory Analysis.fromJson(Map<String, dynamic> j) => Analysis(
        id: '${j['id']}',
        playerId: '${j['player_id']}',
        status: _as<String>(j['status']) ?? 'queued',
        stage: _as<String>(j['stage']),
        talentScore: _num(j['talent_score'])?.toInt(),
        result: j['result'] is Map ? AnalysisResult.fromJson(Map<String, dynamic>.from(j['result'])) : null,
        error: _as<String>(j['error']),
        imagePath: _as<String>(j['image_path']),
        createdAt: DateTime.tryParse('${j['created_at']}') ?? DateTime.now(),
      );
}

class Trial {
  final String id, academyId, playerId, message, drill, status;
  final String? analysisId, feedback;
  final DateTime createdAt;
  final Profile? academy;
  final Profile? player;

  const Trial({
    required this.id,
    required this.academyId,
    required this.playerId,
    required this.message,
    required this.drill,
    required this.status,
    required this.createdAt,
    this.analysisId,
    this.feedback,
    this.academy,
    this.player,
  });

  factory Trial.fromJson(Map<String, dynamic> j, {Profile? academy, Profile? player}) => Trial(
        id: '${j['id']}',
        academyId: '${j['academy_id']}',
        playerId: '${j['player_id']}',
        message: _as<String>(j['message']) ?? '',
        drill: _as<String>(j['drill']) ?? '',
        status: _as<String>(j['status']) ?? 'invited',
        analysisId: _as<String>(j['analysis_id']),
        feedback: _as<String>(j['feedback']),
        createdAt: DateTime.tryParse('${j['created_at']}') ?? DateTime.now(),
        academy: academy,
        player: player,
      );

  Trial copyWith({String? status, String? analysisId, String? feedback}) => Trial(
        id: id,
        academyId: academyId,
        playerId: playerId,
        message: message,
        drill: drill,
        status: status ?? this.status,
        createdAt: createdAt,
        analysisId: analysisId ?? this.analysisId,
        feedback: feedback ?? this.feedback,
        academy: academy,
        player: player,
      );
}

/// Live progress while a video is analysed.
class Progress {
  final String stage; // uploading | detecting | measuring | scoring | coaching | done | failed
  final Analysis? analysis;
  final String? error;
  const Progress(this.stage, {this.analysis, this.error});
}
