import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models.dart';
import 'repo.dart';

/// Real backend: Supabase (auth, database, storage, realtime) + Talaash AI API.
class SupabaseRepo implements Repo {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  bool get isDemo => false;

  String get _uid => _db.auth.currentUser!.id;

  Future<Profile> _loadProfile(String id) async {
    // The profile row is created by a database trigger; retry briefly after sign-up.
    for (var i = 0; i < 5; i++) {
      final row = await _db.from('profiles').select().eq('id', id).maybeSingle();
      if (row != null) return Profile.fromJson(row);
      await Future.delayed(const Duration(milliseconds: 600));
    }
    throw RepoError('Your profile could not be loaded. Please try again.');
  }

  String _friendly(Object e) {
    if (e is AuthException) {
      final m = e.message.toLowerCase();
      if (m.contains('invalid login')) return 'Wrong email or password.';
      if (m.contains('already registered')) return 'An account with this email already exists. Sign in instead.';
      if (m.contains('password')) return 'Password must be at least 6 characters.';
      if (m.contains('email not confirmed')) return 'Please confirm your email first, then sign in.';
      return e.message;
    }
    if (e is RepoError) return e.message;
    return 'No connection. Check your internet and try again.';
  }

  @override
  Future<Profile?> restoreSession() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;
    try {
      return await _loadProfile(user.id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Profile> signIn(String email, String password) async {
    try {
      final res = await _db.auth.signInWithPassword(email: email.trim(), password: password);
      return await _loadProfile(res.user!.id);
    } catch (e) {
      throw RepoError(_friendly(e));
    }
  }

  @override
  Future<Profile> signUp(
      {required String email,
      required String password,
      required String fullName,
      required String role,
      String? academyName}) async {
    try {
      final res = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim(), 'role': role, 'academy_name': academyName},
      );
      if (res.session == null) {
        throw RepoError('Account created. Check your email to confirm it, then sign in.');
      }
      return await _loadProfile(res.user!.id);
    } catch (e) {
      throw RepoError(_friendly(e));
    }
  }

  @override
  Future<void> signOut() => _db.auth.signOut();

  @override
  Future<Profile> saveProfile(Profile p) async {
    try {
      final row = await _db.from('profiles').update(p.toEditableJson()).eq('id', p.id).select().single();
      return Profile.fromJson(row);
    } catch (e) {
      throw RepoError(_friendly(e));
    }
  }

  @override
  Future<List<Analysis>> myAnalyses() => analysesFor(_uid);

  @override
  Stream<Progress> submitVideo(XFile video, {String? trialId}) async* {
    yield const Progress('uploading');
    final String analysisId;
    try {
      final bytes = await video.readAsBytes();
      final ext = (video.name.contains('.') ? video.name.split('.').last : 'mp4').toLowerCase();
      final path = '$_uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _db.storage.from('videos').uploadBinary(path, bytes,
          fileOptions: FileOptions(contentType: video.mimeType ?? 'video/$ext'));
      final row = await _db
          .from('analyses')
          .insert({'player_id': _uid, 'video_path': path, 'status': 'queued', 'trial_id': trialId})
          .select()
          .single();
      analysisId = '${row['id']}';
      final res = await http.post(
        Uri.parse('${Config.apiUrl}/jobs'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${_db.auth.currentSession!.accessToken}',
        },
        body: jsonEncode({'analysis_id': analysisId}),
      );
      if (res.statusCode != 202) {
        throw RepoError('The analysis server is not responding. Try again in a minute.');
      }
    } catch (e) {
      yield Progress('failed', error: _friendly(e));
      return;
    }

    // Follow the row live until the server finishes.
    final controller = StreamController<Progress>();
    final channel = _db.channel('analysis-$analysisId');
    var finished = false;

    Future<void> handle(Map<String, dynamic> row) async {
      if (finished) return;
      final a = Analysis.fromJson(row);
      if (a.status == 'done') {
        finished = true;
        if (trialId != null) {
          await _db.from('trials').update({'status': 'submitted', 'analysis_id': a.id}).eq('id', trialId);
        }
        controller.add(Progress('done', analysis: a));
        await controller.close();
      } else if (a.status == 'failed') {
        finished = true;
        controller.add(Progress('failed', error: a.error ?? 'Analysis failed.'));
        await controller.close();
      } else if (a.stage != null) {
        controller.add(Progress(a.stage!));
      }
    }

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'analyses',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: analysisId),
          callback: (payload) => handle(payload.newRecord),
        )
        .subscribe();
    // Polling backup in case realtime is blocked on the network.
    final poll = Timer.periodic(const Duration(seconds: 4), (_) async {
      try {
        final row = await _db.from('analyses').select().eq('id', analysisId).single();
        await handle(row);
      } catch (_) {}
    });
    // Show progress through the stages even if the server is quick.
    controller.add(const Progress('detecting'));

    try {
      yield* controller.stream.timeout(const Duration(minutes: 6), onTimeout: (sink) {
        sink.add(const Progress('failed', error: 'This is taking too long. Check your history in a few minutes.'));
        sink.close();
      });
    } finally {
      poll.cancel();
      await _db.removeChannel(channel);
    }
  }

  Future<List<Trial>> _trials(String column) async {
    final rows = await _db.from('trials').select().eq(column, _uid).order('created_at', ascending: false);
    final ids = <String>{for (final r in rows) '${r['academy_id']}', for (final r in rows) '${r['player_id']}'};
    final people = <String, Profile>{};
    if (ids.isNotEmpty) {
      final ps = await _db.from('profiles').select().inFilter('id', ids.toList());
      for (final p in ps) {
        people['${p['id']}'] = Profile.fromJson(p);
      }
    }
    return [
      for (final r in rows)
        Trial.fromJson(r, academy: people['${r['academy_id']}'], player: people['${r['player_id']}'])
    ];
  }

  @override
  Future<List<Trial>> myTrials() => _trials('player_id');

  @override
  Future<void> respondToTrial(Trial t, bool accept) async {
    await _db.from('trials').update({'status': accept ? 'accepted' : 'declined'}).eq('id', t.id);
  }

  @override
  Future<List<Profile>> players() async {
    final rows = await _db
        .from('profiles')
        .select()
        .eq('role', 'player')
        .not('best_score', 'is', null)
        .order('best_score', ascending: false);
    return rows.map(Profile.fromJson).toList();
  }

  @override
  Future<List<Analysis>> analysesFor(String playerId) async {
    final rows =
        await _db.from('analyses').select().eq('player_id', playerId).order('created_at', ascending: false);
    return rows.map(Analysis.fromJson).toList();
  }

  @override
  Future<Analysis?> analysis(String id) async {
    final row = await _db.from('analyses').select().eq('id', id).maybeSingle();
    return row == null ? null : Analysis.fromJson(row);
  }

  @override
  Future<Set<String>> shortlist() async {
    final rows = await _db.from('shortlists').select('player_id').eq('academy_id', _uid);
    return {for (final r in rows) '${r['player_id']}'};
  }

  @override
  Future<void> setShortlisted(String playerId, bool value) async {
    if (value) {
      await _db.from('shortlists').upsert({'academy_id': _uid, 'player_id': playerId});
    } else {
      await _db.from('shortlists').delete().eq('academy_id', _uid).eq('player_id', playerId);
    }
  }

  @override
  Future<List<Trial>> sentTrials() => _trials('academy_id');

  @override
  Future<void> inviteToTrial(String playerId, String message, String drill) async {
    await _db.from('trials').insert({'academy_id': _uid, 'player_id': playerId, 'message': message, 'drill': drill});
  }

  @override
  Future<void> reviewTrial(Trial t, String feedback) async {
    await _db.from('trials').update({'status': 'reviewed', 'feedback': feedback}).eq('id', t.id);
  }

  @override
  Future<Uint8List?> releaseImage(Analysis a) async {
    if (a.imagePath == null) return null;
    try {
      return await _db.storage.from('frames').download(a.imagePath!);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Profile>> academies() async {
    final rows = await _db.from('profiles').select().eq('role', 'academy').order('created_at');
    return rows.map(Profile.fromJson).toList();
  }

  @override
  Future<void> setVerified(String academyId, bool value) async {
    await _db.from('profiles').update({'verified': value}).eq('id', academyId);
  }

  @override
  Future<Map<String, int>> stats() async {
    Future<int> count(String table, [String? role]) async {
      var q = _db.from(table).select('id');
      if (role != null) q = q.eq('role', role);
      final rows = await q;
      return rows.length;
    }

    return {
      'players': await count('profiles', 'player'),
      'academies': await count('profiles', 'academy'),
      'analyses': await count('analyses'),
      'trials': await count('trials'),
    };
  }
}
