import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'screens/academy/academy_shell.dart';
import 'screens/admin/admin_screen.dart';
import 'screens/player/player_shell.dart';
import 'screens/player/profile_setup.dart';
import 'screens/welcome.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Config.hasSupabase) {
    await Supabase.initialize(url: Config.supabaseUrl, anonKey: Config.supabaseAnonKey);
  }
  final state = AppState();
  state.boot();
  runApp(ChangeNotifierProvider.value(value: state, child: const TalaashApp()));
}

class TalaashApp extends StatelessWidget {
  const TalaashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Talaash',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) => GlowBackground(child: child ?? const SizedBox()),
      home: const Root(),
    );
  }
}

/// Picks the right home screen for whoever is signed in.
class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final me = s.me;
    final Widget child;
    if (s.booting) {
      child = const Scaffold(body: Center(child: BallLoader()));
    } else if (me == null) {
      child = const WelcomeScreen();
    } else if (me.isPlayer && !me.isComplete) {
      child = const ProfileSetupScreen();
    } else if (me.isPlayer) {
      child = const PlayerShell();
    } else if (me.isAcademy) {
      child = const AcademyShell();
    } else {
      child = const AdminScreen();
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 350), child: KeyedSubtree(key: ValueKey(me?.id ?? s.booting), child: child));
  }
}
