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
      backgroundColor: Brand.surface,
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
                      style: TextStyle(color: Brand.ink, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.3)),
                  const Spacer(),
                  if (!Config.hasSupabase)
                    const Pill('Demo mode', color: Brand.gold, icon: Icons.science_rounded),
                ]),
                const SizedBox(height: 36),
                Text('Every village\nhas a', style: text.displaySmall),
                Text('star.', style: text.displaySmall!.copyWith(color: Brand.green)),
                const SizedBox(height: 8),
                Text('AI talent scouting for cricket, from your phone.', style: text.bodyLarge),
                Expanded(
                  child: PageView.builder(
                    controller: _page,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) {
                      final s = _slides[i];
                      return Center(
                        child: AppCard(
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                color: Brand.greenSoft,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(color: Brand.green.withValues(alpha: .25)),
                              ),
                              child: Icon(s.$1, color: Brand.green, size: 40),
                            ),
                            const SizedBox(height: 20),
                            Kicker('Step ${i + 1} of ${_slides.length}', color: Brand.green),
                            const SizedBox(height: 8),
                            Text(s.$2, style: text.titleLarge, textAlign: TextAlign.center),
                            const SizedBox(height: 8),
                            Text(s.$3, style: text.bodyMedium, textAlign: TextAlign.center),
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
                        color: i == _index ? Brand.green : Brand.line,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ]),
                const SizedBox(height: 28),
                if (_busy)
                  const Center(child: Padding(padding: EdgeInsets.all(14), child: BallLoader(size: 36)))
                else ...[
                  GradientButton(
                    onPressed: () => _choose('player'),
                    icon: Icons.sports_cricket_rounded,
                    label: 'I’m a player',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _choose('academy'),
                    icon: const Icon(Icons.school_rounded),
                    label: const Text('I’m an academy or coach'),
                  ),
                ],
                TextButton(
                  onPressed: _demoSheet,
                  child: Text(Config.hasSupabase ? 'Just looking? Explore the demo' : 'Admin demo and other roles',
                      style: const TextStyle(color: Brand.muted)),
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
