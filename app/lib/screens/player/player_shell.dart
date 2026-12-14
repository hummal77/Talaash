import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'profile_setup.dart';
import 'record_guide.dart';
import 'result_screen.dart';

class PlayerShell extends StatefulWidget {
  const PlayerShell({super.key});
  @override
  State<PlayerShell> createState() => _PlayerShellState();
}

class _PlayerShellState extends State<PlayerShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      PlayerHome(onOpenTrials: () => setState(() => _tab = 1)),
      const PlayerTrials(),
      const PlayerProfile(),
    ];
    return Scaffold(
      extendBody: true,
      body: SafeArea(bottom: false, child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: GlassNavBar(
        index: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          (Icons.home_rounded, 'Home'),
          (Icons.emoji_events_rounded, 'Trials'),
          (Icons.person_rounded, 'Profile'),
        ],
      ),
    );
  }
}

class PlayerHome extends StatelessWidget {
  final VoidCallback onOpenTrials;
  const PlayerHome({super.key, required this.onOpenTrials});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final me = s.me!;
    final text = Theme.of(context).textTheme;
    return FutureBuilder(
      key: ValueKey(s.version),
      future: Future.wait([s.repo.myAnalyses(), s.repo.myTrials()]),
      builder: (context, snap) {
        final analyses = (snap.data?[0] as List<Analysis>?) ?? const <Analysis>[];
        final trials = (snap.data?[1] as List<Trial>?) ?? const <Trial>[];
        final invites = trials.where((t) => t.status == 'invited').toList();
        final latest = analyses.where((a) => a.isDone).firstOrNull;
        return RefreshIndicator(
          onRefresh: () => s.refreshMe(),
          child: MaxWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 120), children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Salam,', style: text.bodySmall),
                    Text(me.fullName, style: text.headlineSmall),
                    const SizedBox(height: 2),
                    Text('${me.district ?? ''} · ${me.bowlingArm == 'left' ? 'Left' : 'Right'}-arm pace',
                        style: text.bodySmall),
                  ]),
                ),
                if (s.repo.isDemo) const Pill('Demo', color: Brand.ok, icon: Icons.science_rounded),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: const BoxDecoration(color: Brand.line, shape: BoxShape.circle),
                  child: Container(
                    decoration: const BoxDecoration(color: Brand.bg, shape: BoxShape.circle),
                    child: Avatar(me.initials, size: 44),
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              if (invites.isNotEmpty) ...[
                AppCard(
                  color: Brand.goldSoft,
                  onTap: onOpenTrials,
                  child: Row(children: [
                    const Icon(Icons.emoji_events_rounded, color: Brand.gold, size: 30),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                            invites.length == 1
                                ? '${invites.first.academy?.displayName ?? 'An academy'} invited you to a trial'
                                : '${invites.length} academies invited you to a trial',
                            style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text('Tap to see what they want you to bowl.', style: text.bodySmall),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ]),
                ),
                const SizedBox(height: 16),
              ],
              _ScoreHero(best: me.bestScore, latest: latest, analyses: analyses, invites: invites.length),
              const SizedBox(height: 14),
              _AnalyseCta(onTap: () => startAnalysis(context)),
              SectionTitle('Your deliveries',
                  trailing: analyses.isEmpty ? null : Text('${analyses.length}', style: text.bodySmall)),
              if (snap.connectionState == ConnectionState.waiting && analyses.isEmpty)
                const Padding(padding: EdgeInsets.all(40), child: Center(child: BallLoader()))
              else if (snap.hasError)
                Banner2(icon: Icons.wifi_off_rounded, text: 'Could not load your history. Pull down to retry.')
              else if (analyses.isEmpty)
                const AppCard(
                  child: EmptyState(
                    icon: Icons.sports_cricket_rounded,
                    title: 'No deliveries yet',
                    message: 'Record your first delivery to get your talent score and personal coaching.',
                  ),
                )
              else
                for (final a in analyses) ...[AnalysisTile(a), const SizedBox(height: 10)],
            ]),
          ),
        );
      },
    );
  }
}

class _ScoreHero extends StatelessWidget {
  final int? best;
  final Analysis? latest;
  final List<Analysis> analyses;
  final int invites;
  const _ScoreHero({required this.best, required this.latest, required this.analyses, required this.invites});

  @override
  Widget build(BuildContext context) {
    final done = analyses.where((a) => a.isDone && a.talentScore != null).toList();
    final change = done.length >= 2 ? done.first.talentScore! - done.last.talentScore! : null;
    Widget stat(String value, String label, {Color? color}) => Expanded(
          child: Column(children: [
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color ?? Brand.ink)),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ]),
        );
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
      onTap: latest == null
          ? null
          : () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResultScreen(analysis: latest!))),
      child: Column(children: [
        const Kicker('Talent score'),
        const SizedBox(height: 16),
        ScoreRing(score: best, size: 180, stroke: 11, caption: best == null ? 'record a video' : 'of 100'),
        const SizedBox(height: 14),
        best == null
            ? Text('Your first score is one video away', style: Theme.of(context).textTheme.bodySmall)
            : TierPill(best),
        const SizedBox(height: 18),
        Container(height: 1, color: Brand.line),
        const SizedBox(height: 14),
        Row(children: [
          stat('${done.length}', 'deliveries'),
          stat(change == null ? '–' : (change >= 0 ? '+$change' : '$change'), 'since first',
              color: change == null ? null : (change >= 0 ? Brand.green : Brand.work)),
          stat('$invites', invites == 1 ? 'invite' : 'invites', color: invites > 0 ? Brand.gold : null),
        ]),
      ]),
    );
  }
}

class _AnalyseCta extends StatelessWidget {
  final VoidCallback onTap;
  const _AnalyseCta({required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: BoxDecoration(color: Brand.green, borderRadius: BorderRadius.circular(22)),
          child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(color: Brand.onAccent, shape: BoxShape.circle),
                child: const Icon(Icons.videocam_rounded, color: Brand.green),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Analyse a delivery',
                      style: TextStyle(color: Brand.onAccent, fontSize: 18, fontWeight: FontWeight.w700)),
                  SizedBox(height: 2),
                  Text('15 seconds, filmed side-on', style: TextStyle(color: Color(0xB304140D), fontSize: 13.5)),
                ]),
              ),
              const Icon(Icons.arrow_forward_rounded, color: Brand.onAccent),
            ]),
          ),
        ),
        ),
      );
}

class AnalysisTile extends StatelessWidget {
  final Analysis a;
  final bool showPlayer;
  const AnalysisTile(this.a, {super.key, this.showPlayer = false});

  @override
  Widget build(BuildContext context) {
    final r = a.result;
    final Widget lead;
    final String title;
    final String sub;
    if (a.isDone) {
      lead = ScoreRing(score: a.talentScore, size: 52, stroke: 5, animate: false);
      final res = r!;
      title = res.tier;
      final top = res.faults.isEmpty
          ? 'Clean action'
          : 'Work on: ${res.subScores.firstWhere((s) => s.key == res.faults.first.key).name.toLowerCase()}';
      sub = '${timeAgo(a.createdAt)} · $top';
    } else if (a.isFailed) {
      lead = const CircleAvatar(radius: 26, backgroundColor: Color(0x33FF6B5B), child: Icon(Icons.error_outline_rounded, color: Brand.work));
      title = 'Could not analyse';
      sub = a.error ?? 'Please record again.';
    } else {
      lead = const SizedBox.square(dimension: 52, child: Center(child: BallLoader(size: 30)));
      title = 'Analysing…';
      sub = 'Usually takes about a minute';
    }
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: a.isDone ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResultScreen(analysis: a))) : null,
      child: Row(children: [
        lead,
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(sub, style: Theme.of(context).textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        ),
        if (a.isDone) const Icon(Icons.chevron_right_rounded, color: Brand.muted),
      ]),
    );
  }
}

class PlayerTrials extends StatelessWidget {
  const PlayerTrials({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final text = Theme.of(context).textTheme;
    return FutureBuilder<List<Trial>>(
      key: ValueKey(s.version),
      future: s.repo.myTrials(),
      builder: (context, snap) {
        final trials = snap.data ?? const <Trial>[];
        return MaxWidth(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 120), children: [
            Text('Trials', style: text.headlineSmall),
            const SizedBox(height: 4),
            Text('Academies invite you here. Upload the drill they ask for, from home.', style: text.bodySmall),
            const SizedBox(height: 16),
            if (snap.connectionState == ConnectionState.waiting && trials.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: BallLoader()))
            else if (trials.isEmpty)
              const AppCard(
                child: EmptyState(
                  icon: Icons.emoji_events_rounded,
                  title: 'No invitations yet',
                  message: 'Keep improving your score. Academies search for players above 70 first.',
                ),
              )
            else
              for (final t in trials) ...[_TrialCard(t), const SizedBox(height: 12)],
          ]),
        );
      },
    );
  }
}

String trialStatusLabel(String s) => switch (s) {
      'invited' => 'New invitation',
      'accepted' => 'Accepted · upload your drill',
      'submitted' => 'Submitted · waiting for review',
      'reviewed' => 'Reviewed',
      'declined' => 'Declined',
      _ => s,
    };

Color trialStatusColor(String s) => switch (s) {
      'invited' => Brand.gold,
      'accepted' => Brand.blue,
      'submitted' => Brand.green,
      'reviewed' => Brand.good,
      _ => Brand.muted,
    };

class _TrialCard extends StatelessWidget {
  final Trial t;
  const _TrialCard(this.t);

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final text = Theme.of(context).textTheme;
    final academy = t.academy;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Avatar(academy?.initials ?? 'A', color: Brand.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(academy?.displayName ?? 'Academy', style: text.titleMedium)),
                if (academy?.verified == true) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.verified_rounded, color: Brand.blue, size: 18),
                ],
              ]),
              Text(timeAgo(t.createdAt), style: text.bodySmall),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Pill(trialStatusLabel(t.status), color: trialStatusColor(t.status)),
        const SizedBox(height: 12),
        if (t.message.isNotEmpty) Text('“${t.message}”', style: text.bodyMedium),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Brand.bg, borderRadius: BorderRadius.circular(12)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.assignment_rounded, size: 18, color: Brand.green),
            const SizedBox(width: 8),
            Expanded(child: Text(t.drill, style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
        ),
        if (t.feedback != null) ...[
          const SizedBox(height: 10),
          Banner2(icon: Icons.chat_rounded, text: 'Feedback: ${t.feedback}', color: Brand.good),
        ],
        if (t.status == 'invited') ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: BusyButton(
                label: 'Decline',
                outlined: true,
                onPressed: () async {
                  await s.repo.respondToTrial(t, false);
                  s.dataChanged();
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: BusyButton(
                label: 'Accept',
                onPressed: () async {
                  await s.repo.respondToTrial(t, true);
                  s.dataChanged();
                  if (context.mounted) startAnalysis(context, trial: t);
                },
              ),
            ),
          ]),
        ],
        if (t.status == 'accepted') ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => startAnalysis(context, trial: t),
              icon: const Icon(Icons.upload_rounded),
              label: const Text('Upload trial video'),
            ),
          ),
        ],
      ]),
    );
  }
}

class PlayerProfile extends StatelessWidget {
  const PlayerProfile({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final me = s.me!;
    final text = Theme.of(context).textTheme;
    Widget row(IconData i, String k, String v) => ListTile(
          leading: Icon(i, color: Brand.green),
          title: Text(k, style: text.bodySmall),
          subtitle: Text(v, style: text.titleMedium),
        );
    return MaxWidth(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 120), children: [
        Center(child: Avatar(me.initials, size: 84)),
        const SizedBox(height: 12),
        Center(child: Text(me.fullName, style: text.headlineSmall)),
        const SizedBox(height: 6),
        Center(child: TierPill(me.bestScore)),
        const SizedBox(height: 20),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            row(Icons.cake_rounded, 'Age', '${me.age ?? '–'} years'),
            row(Icons.location_on_rounded, 'District', me.district ?? '–'),
            row(Icons.sports_cricket_rounded, 'Bowling', '${me.bowlingArm == 'left' ? 'Left' : 'Right'}-arm pace'),
            row(Icons.phone_rounded, 'Phone', me.phone ?? 'Not added'),
          ]),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileSetupScreen(editing: true))),
          icon: const Icon(Icons.edit_rounded),
          label: const Text('Edit profile'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => infoSheet(
            context,
            'How your score works',
            'Talaash finds 17 points on your body in every frame of your video. It measures six things: '
                'elbow action, front-knee brace, hip–shoulder separation, run-up rhythm, balance at release and arm speed. '
                'Each gets a score out of 100, and the talent score is their weighted average.\n\n'
                'The score compares your action with what coaches look for. It is a guide, not a final selection.',
          ),
          icon: const Icon(Icons.help_outline_rounded),
          label: const Text('How scoring works'),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => s.signOut(),
          icon: const Icon(Icons.logout_rounded, color: Brand.work),
          label: const Text('Sign out', style: TextStyle(color: Brand.work)),
        ),
      ]),
    );
  }
}
