import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../config.dart';
import '../models.dart';
import 'repo.dart';
import 'sample.dart';

/// In-memory backend with realistic sample data. Runs fully offline.
/// If API_URL is set, uploaded videos are analysed by the real AI.
class DemoRepo implements Repo {
  DemoRepo() {
    _seed();
  }

  @override
  bool get isDemo => true;

  Profile? _me;
  final _profiles = <String, Profile>{};
  final _analyses = <Analysis>[];
  final _trials = <Trial>[];
  final _shortlist = <String>{};
  int _counter = 0;

  static const _names = [
    ['Ali Raza', 16, 'Kamalia'],
    ['Hamza Iqbal', 17, 'Pir Mahal'],
    ['Usman Tariq', 15, 'Chichawatni'],
    ['Bilal Ahmed', 18, 'Sahiwal'],
    ['Zain Abbas', 16, 'Multan'],
    ['Faizan Ali', 19, 'Okara'],
    ['Haris Mehmood', 17, 'Bahawalpur'],
    ['Saad Nawaz', 15, 'Jhang'],
    ['Talha Yousaf', 18, 'Toba Tek Singh'],
    ['Abdullah Khan', 16, 'Mardan'],
    ['Waleed Anwar', 20, 'Vehari'],
    ['Arslan Javed', 17, 'Khanewal'],
    ['Nouman Saeed', 14, 'Lodhran'],
    ['Ahmad Hassan', 19, 'D.G. Khan'],
    ['Sameer Gul', 17, 'Quetta'],
    ['Rehan Baloch', 16, 'Sukkur'],
  ];
  static const _targets = [92, 81, 74, 68, 88, 59, 77, 63, 71, 84, 52, 66, 79, 57, 73, 61];

  void _seed() {
    final now = DateTime.now();
    for (var i = 0; i < _names.length; i++) {
      final n = _names[i];
      final d = findDistrict(n[2] as String)!;
      final id = 'p$i';
      final results = <Analysis>[];
      for (var k = 0; k < 3; k++) {
        final target = (_targets[i] - (2 - k) * 4).clamp(30, 97).toInt();
        final res = sampleResult(i * 10 + k, n[0] as String, target: target);
        results.add(Analysis(
          id: 'a$i-$k',
          playerId: id,
          status: 'done',
          talentScore: res['talent_score'] as int,
          result: AnalysisResult.fromJson(res),
          createdAt: now.subtract(Duration(days: (3 - k) * 9 + i)),
          isSample: true,
        ));
      }
      _analyses.addAll(results);
      final best = results.map((a) => a.talentScore!).reduce((a, b) => a > b ? a : b);
      _profiles[id] = Profile(
        id: id,
        role: 'player',
        fullName: n[0] as String,
        age: n[1] as int,
        district: d.name,
        lat: d.lat + (i % 3 - 1) * 0.04,
        lng: d.lng + (i % 2) * 0.05,
        bowlingArm: i % 5 == 2 ? 'left' : 'right',
        phone: '0300 00000${i.toString().padLeft(2, '0')}',
        bestScore: best,
      );
    }
    _profiles['acad1'] = const Profile(
        id: 'acad1', role: 'academy', fullName: 'Coach Imran', academyName: 'Lahore Pace Academy', verified: true);
    _profiles['acad2'] = const Profile(
        id: 'acad2', role: 'academy', fullName: 'Coach Asif', academyName: 'Karachi Fast Bowling Camp');
    _profiles['acad3'] = const Profile(
        id: 'acad3', role: 'academy', fullName: 'Coach Nadeem', academyName: 'Islamabad Cricket Hub');
    _trials.add(Trial(
      id: 't0',
      academyId: 'acad1',
      playerId: 'p4',
      message: 'We liked your action. Send us a full-pace spell for our selectors.',
      drill: 'Bowl 6 deliveries at full pace from your normal run-up.',
      status: 'invited',
      createdAt: now.subtract(const Duration(days: 1)),
    ));
    _trials.add(Trial(
      id: 't1',
      academyId: 'acad1',
      playerId: 'p0',
      message: 'Impressive score. We want to see you bowl to a target.',
      drill: 'Bowl 6 deliveries aiming at a cap on a good length.',
      status: 'submitted',
      analysisId: 'a0-2',
      createdAt: now.subtract(const Duration(days: 4)),
    ));
    _shortlist.addAll(['p0', 'p9']);
  }

  Trial _withPeople(Trial t) => Trial.fromJson({
        'id': t.id,
        'academy_id': t.academyId,
        'player_id': t.playerId,
        'message': t.message,
        'drill': t.drill,
        'status': t.status,
        'analysis_id': t.analysisId,
        'feedback': t.feedback,
        'created_at': t.createdAt.toIso8601String(),
      }, academy: _profiles[t.academyId], player: _profiles[t.playerId]);

  Future<void> _wait([int ms = 350]) => Future.delayed(Duration(milliseconds: ms));

  /// Demo sign-in: player = Zain (has a trial invite), academy = Lahore Pace Academy.
  Future<Profile> loginAs(String role) async {
    await _wait();
    _me = switch (role) {
      'academy' => _profiles['acad1'],
      'admin' => const Profile(id: 'admin', role: 'admin', fullName: 'Admin', verified: true),
      _ => _profiles['p4'],
    };
    return _me!;
  }

  @override
  Future<Profile?> restoreSession() async => _me;

  @override
  Future<Profile> signIn(String email, String password) =>
      loginAs(email.contains('academy') ? 'academy' : 'player');

  @override
  Future<Profile> signUp(
      {required String email,
      required String password,
      required String fullName,
      required String role,
      String? academyName}) async {
    await _wait();
    final id = 'u${_counter++}';
    _me = Profile(id: id, role: role, fullName: fullName, academyName: academyName);
    _profiles[id] = _me!;
    return _me!;
  }

  @override
  Future<void> signOut() async => _me = null;

  @override
  Future<Profile> saveProfile(Profile p) async {
    await _wait();
    _profiles[p.id] = p;
    _me = p;
    return p;
  }

  @override
  Future<List<Analysis>> myAnalyses() async {
    await _wait(200);
    return _analyses.where((a) => a.playerId == _me?.id).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Stream<Progress> submitVideo(XFile video, {String? trialId}) async* {
    final me = _me!;
    yield const Progress('uploading');
    Map<String, dynamic> res;
    Uint8List? img;
    var sample = true;
    if (Config.hasApi) {
      // Real AI on the uploaded video, stages shown while we wait.
      final future = analyzeDirect(video, name: me.firstName, age: me.age);
      var done = false;
      Object? error;
      Map<String, dynamic>? out;
      future.then((v) {
        out = v;
        done = true;
      }, onError: (Object e) {
        error = e;
        done = true;
      });
      for (final s in ['detecting', 'measuring', 'scoring', 'coaching']) {
        if (done) break;
        yield Progress(s);
        for (var i = 0; i < 8 && !done; i++) {
          await _wait(500);
        }
      }
      while (!done) {
        await _wait(300);
      }
      if (error != null) {
        yield Progress('failed', error: '$error');
        return;
      }
      res = out!;
      final b64 = res.remove('release_image_b64');
      if (b64 is String) img = base64Decode(b64);
      sample = false;
    } else {
      for (final s in ['detecting', 'measuring', 'scoring', 'coaching']) {
        await _wait(1300);
        yield Progress(s);
      }
      await _wait(900);
      res = sampleResult(DateTime.now().millisecond, me.fullName);
    }
    final a = Analysis(
      id: 'new${_counter++}',
      playerId: me.id,
      status: 'done',
      talentScore: res['talent_score'] as int,
      result: AnalysisResult.fromJson(res),
      createdAt: DateTime.now(),
      imageBytes: img,
      isSample: sample,
    );
    _analyses.add(a);
    final best = _analyses.where((x) => x.playerId == me.id && x.talentScore != null).map((x) => x.talentScore!);
    _me = me.copyWith(bestScore: best.reduce((x, y) => x > y ? x : y));
    _profiles[me.id] = _me!;
    if (trialId != null) {
      final i = _trials.indexWhere((t) => t.id == trialId);
      if (i >= 0) _trials[i] = _trials[i].copyWith(status: 'submitted', analysisId: a.id);
    }
    yield Progress('done', analysis: a);
  }

  @override
  Future<List<Trial>> myTrials() async {
    await _wait(200);
    return _trials.where((t) => t.playerId == _me?.id).map(_withPeople).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> respondToTrial(Trial t, bool accept) async {
    await _wait();
    final i = _trials.indexWhere((x) => x.id == t.id);
    if (i >= 0) _trials[i] = _trials[i].copyWith(status: accept ? 'accepted' : 'declined');
  }

  @override
  Future<List<Profile>> players() async {
    await _wait(250);
    return _profiles.values.where((p) => p.isPlayer && p.bestScore != null).toList()
      ..sort((a, b) => (b.bestScore ?? 0).compareTo(a.bestScore ?? 0));
  }

  @override
  Future<List<Analysis>> analysesFor(String playerId) async {
    await _wait(200);
    return _analyses.where((a) => a.playerId == playerId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Analysis?> analysis(String id) async {
    for (final a in _analyses) {
      if (a.id == id) return a;
    }
    return null;
  }

  @override
  Future<Set<String>> shortlist() async => {..._shortlist};

  @override
  Future<void> setShortlisted(String playerId, bool value) async {
    value ? _shortlist.add(playerId) : _shortlist.remove(playerId);
  }

  @override
  Future<List<Trial>> sentTrials() async {
    await _wait(200);
    return _trials.where((t) => t.academyId == _me?.id).map(_withPeople).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> inviteToTrial(String playerId, String message, String drill) async {
    await _wait();
    _trials.add(Trial(
      id: 't${_counter++}',
      academyId: _me!.id,
      playerId: playerId,
      message: message,
      drill: drill,
      status: 'invited',
      createdAt: DateTime.now(),
    ));
  }

  @override
  Future<void> reviewTrial(Trial t, String feedback) async {
    await _wait();
    final i = _trials.indexWhere((x) => x.id == t.id);
    if (i >= 0) _trials[i] = _trials[i].copyWith(status: 'reviewed', feedback: feedback);
  }

  @override
  Future<Uint8List?> releaseImage(Analysis a) async => a.imageBytes;

  @override
  Future<List<Profile>> academies() async => _profiles.values.where((p) => p.isAcademy).toList();

  @override
  Future<void> setVerified(String academyId, bool value) async {
    final p = _profiles[academyId];
    if (p != null) _profiles[academyId] = p.copyWith(verified: value);
  }

  @override
  Future<Map<String, int>> stats() async => {
        'players': _profiles.values.where((p) => p.isPlayer).length,
        'academies': _profiles.values.where((p) => p.isAcademy).length,
        'analyses': _analyses.length,
        'trials': _trials.length,
      };
}
