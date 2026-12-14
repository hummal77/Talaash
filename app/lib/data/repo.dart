import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../config.dart';
import '../models.dart';

/// Everything the UI needs from the backend. Two implementations:
/// [SupabaseRepo] (real) and [DemoRepo] (sample data, works offline).
abstract class Repo {
  bool get isDemo;

  Future<Profile?> restoreSession();
  Future<Profile> signIn(String email, String password);
  Future<Profile> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? academyName,
  });
  Future<void> signOut();
  Future<Profile> saveProfile(Profile p);

  // Player
  Future<List<Analysis>> myAnalyses();
  Stream<Progress> submitVideo(XFile video, {String? trialId});
  Future<List<Trial>> myTrials();
  Future<void> respondToTrial(Trial t, bool accept);

  // Academy
  Future<List<Profile>> players();
  Future<List<Analysis>> analysesFor(String playerId);
  Future<Analysis?> analysis(String id);
  Future<Set<String>> shortlist();
  Future<void> setShortlisted(String playerId, bool value);
  Future<List<Trial>> sentTrials();
  Future<void> inviteToTrial(String playerId, String message, String drill);
  Future<void> reviewTrial(Trial t, String feedback);

  // Shared
  Future<Uint8List?> releaseImage(Analysis a);

  // Admin
  Future<List<Profile>> academies();
  Future<void> setVerified(String academyId, bool value);
  Future<Map<String, int>> stats();
}

/// Calls the AI API directly with the video file (used by demo mode
/// when API_URL is set, so the real AI runs even without Supabase).
Future<Map<String, dynamic>> analyzeDirect(XFile video, {String name = '', int? age}) async {
  final req = http.MultipartRequest('POST', Uri.parse('${Config.apiUrl}/analyze'));
  req.fields['name'] = name;
  if (age != null) req.fields['age'] = '$age';
  req.files.add(http.MultipartFile.fromBytes('video', await video.readAsBytes(),
      filename: video.name.isEmpty ? 'delivery.mp4' : video.name));
  final res = await http.Response.fromStream(await req.send().timeout(const Duration(minutes: 5)));
  final body = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body);
  if (res.statusCode == 200) return Map<String, dynamic>.from(body);
  final detail = body is Map ? body['detail'] : null;
  throw RepoError(detail is String ? detail : 'The analysis server returned an error (${res.statusCode}).');
}

class RepoError implements Exception {
  final String message;
  RepoError(this.message);
  @override
  String toString() => message;
}
