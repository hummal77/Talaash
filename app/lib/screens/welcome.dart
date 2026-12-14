import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'auth_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _page = PageController();
  int _index = 0;
  bool _busy = false;

  static const _slides = [
    (Icons.videocam_rounded, 'Record one delivery', 'Use any phone. Just 15 seconds of your bowling, side-on.'),
    (Icons.auto_graph_rounded, 'AI reads your action', 'Your elbow, front knee, balance and arm speed, measured frame by frame.'),
    (Icons.emoji_events_rounded, 'Get seen by academies', 'Top academies search for talent like yours. No trip to the city needed.'),
  ];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _choose(String role) async {
    if (!Config.hasSupabase) {
      setState(() => _busy = true);
      await context.read<AppState>().startDemo(role);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => AuthScreen(role: role)));
  }

  void _demoSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Brand.card,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text('Explore with sample data. Nothing is saved.', style: TextStyle(color: Brand.muted)),
          ),
          for (final r in const [
            ('player', Icons.sports_cricket_rounded, 'Player demo'),
            ('academy', Icons.school_rounded, 'Academy demo'),
            ('admin', Icons.admin_panel_settings_rounded, 'Admin demo'),
          ])
            ListTile(
              leading: Icon(r.$2, color: Brand.green),
              title: Text(r.$3, style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(ctx);
                context.read<AppState>().startDemo(r.$1);
              },
            ),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.9, -0.9),
            radius: 1.3,
            colors: [Color(0xFF1E2A0C), Brand.bg],
          ),
        ),
        child: SafeArea(
          child: MaxWidth(
            width: 520,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 20),
                Row(children: [
                  GestureDetector(onLongPress: _demoSheet, child: const BallLoaderStatic()),
                  const SizedBox(width: 10),
                  const Text('Talaash',
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: .3)),
                  const Spacer(),
                  if (!Config.hasSupabase)
                    const Pill('Demo mode', color: Brand.gold, icon: Icons.science_rounded),
                ]),
                const SizedBox(height: 36),
                Text.rich(
                  const TextSpan(children: [
                    TextSpan(text: 'Every village has a '),
                    TextSpan(text: 'star.', style: TextStyle(color: Brand.green)),
                    TextSpan(text: '\nLet’s find yours.'),
                  ]),
                  style: text.displaySmall,
                ),
                const SizedBox(height: 8),
                Text('AI talent scouting for cricket, from your phone.',
                    style: text.bodyLarge!.copyWith(color: Colors.white.withValues(alpha: .8))),
                Expanded(
                  child: PageView.builder(
                    controller: _page,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) {
                      final s = _slides[i];
                      return Center(
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Brand.card,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Brand.line),
                          ),
                          child: Row(children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: const BoxDecoration(color: Brand.green, shape: BoxShape.circle),
                              child: Icon(s.$1, color: Brand.onAccent, size: 28),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${i + 1}. ${s.$2}', style: text.titleMedium!.copyWith(color: Colors.white)),
                                const SizedBox(height: 4),
                                Text(s.$3, style: TextStyle(color: Colors.white.withValues(alpha: .85), height: 1.4)),
                              ]),
                            ),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _index ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? Brand.green : Colors.white.withValues(alpha: .4),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ]),
                const SizedBox(height: 28),
                if (_busy)
                  const Center(child: Padding(padding: EdgeInsets.all(14), child: BallLoader(size: 36)))
                else ...[
                  FilledButton.icon(
                    onPressed: () => _choose('player'),
                    icon: const Icon(Icons.sports_cricket_rounded),
                    label: const Text('I’m a player'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white, side: BorderSide(color: Colors.white.withValues(alpha: .5))),
                    onPressed: () => _choose('academy'),
                    icon: const Icon(Icons.school_rounded),
                    label: const Text('I’m an academy or coach'),
                  ),
                ],
                TextButton(
                  onPressed: _demoSheet,
                  child: Text(Config.hasSupabase ? 'Just looking? Explore the demo' : 'Admin demo and other roles',
                      style: TextStyle(color: Colors.white.withValues(alpha: .85))),
                ),
                const SizedBox(height: 8),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Static ball logo.
class BallLoaderStatic extends StatelessWidget {
  const BallLoaderStatic({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 38,
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: Image.asset('assets/icon_fg.png', errorBuilder: (_, __, ___) => const Icon(Icons.sports_cricket)),
      );
}
