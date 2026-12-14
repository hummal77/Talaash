import 'package:flutter/foundation.dart';

import 'config.dart';
import 'data/demo_repo.dart';
import 'data/repo.dart';
import 'data/supabase_repo.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  AppState() : repo = Config.hasSupabase ? SupabaseRepo() : DemoRepo();

  Repo repo;
  Profile? me;
  bool booting = true;

  /// Bumped whenever data changes, so screens can reload.
  int version = 0;

  Future<void> boot() async {
    me = await repo.restoreSession();
    booting = false;
    notifyListeners();
  }

  Future<void> startDemo(String role) async {
    final demo = repo is DemoRepo ? repo as DemoRepo : DemoRepo();
    repo = demo;
    me = await demo.loginAs(role);
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    me = await repo.signIn(email, password);
    notifyListeners();
  }

  Future<void> signUp(String email, String password, String name, String role, String? academyName) async {
    me = await repo.signUp(
        email: email, password: password, fullName: name, role: role, academyName: academyName);
    notifyListeners();
  }

  Future<void> signOut() async {
    await repo.signOut();
    me = null;
    if (Config.hasSupabase && repo.isDemo) repo = SupabaseRepo();
    notifyListeners();
  }

  Future<void> saveProfile(Profile p) async {
    me = await repo.saveProfile(p);
    notifyListeners();
  }

  void dataChanged({Profile? updatedMe}) {
    if (updatedMe != null) me = updatedMe;
    version++;
    notifyListeners();
  }

  Future<void> refreshMe() async {
    final p = await repo.restoreSession();
    if (p != null) me = p;
    version++;
    notifyListeners();
  }
}
