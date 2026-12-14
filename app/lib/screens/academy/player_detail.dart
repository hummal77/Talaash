import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/radar.dart';
import '../player/player_shell.dart' show AnalysisTile;

class PlayerDetailScreen extends StatelessWidget {
  final Profile player;
  const PlayerDetailScreen({super.key, required this.player});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final text = Theme.of(context).textTheme;
    final p = player;
    return Scaffold(
      appBar: AppBar(title: Text(p.fullName)),
      body: FutureBuilder(
        key: ValueKey(s.version),
        future: Future.wait([s.repo.analysesFor(p.id), s.repo.shortlist()]),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: BallLoader());
          final analyses = (snap.data![0] as List<Analysis>).where((a) => a.isDone).toList();
          final starred = (snap.data![1] as Set<String>).contains(p.id);
          final latest = analyses.isEmpty ? null : analyses.first;
          final wide = MediaQuery.sizeOf(context).width >= 900;

          final header = AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Row(children: [
                ScoreRing(score: p.bestScore, size: 110, stroke: 10, caption: 'best'),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.fullName, style: text.titleLarge),
                    const SizedBox(height: 4),
                    Text('${p.age ?? '–'} years · ${p.district ?? ''}', style: text.bodyMedium),
                    Text('${p.bowlingArm == 'left' ? 'Left' : 'Right'}-arm pace · ${analyses.length} deliveries',
                        style: text.bodySmall),
                    const SizedBox(height: 10),
                    TierPill(p.bestScore),
                  ]),
                ),
              ]),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: BusyButton(
                    label: starred ? 'Starred' : 'Shortlist',
                    icon: starred ? Icons.star_rounded : Icons.star_outline_rounded,
                    outlined: true,
                    onPressed: () async {
                      await s.repo.setShortlisted(p.id, !starred);
                      s.dataChanged();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _invite(context, p),
                    icon: const Icon(Icons.send_rounded, size: 20),
                    label: const Text('Invite to trial'),
                  ),
                ),
              ]),
              if (p.phone != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () => launchUrl(Uri.parse('tel:${p.phone!.replaceAll(' ', '')}')),
                    icon: const Icon(Icons.phone_rounded),
                    label: Text('Call ${p.firstName} · ${p.phone}'),
                  ),
                ),
              ],
            ]),
          );

          final latestCard = latest == null
              ? const AppCard(
                  child: EmptyState(icon: Icons.videocam_off_rounded, title: 'No analysed deliveries', message: ''))
              : AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Latest delivery · ${latest.talentScore}', style: text.titleMedium),
                    Text(timeAgo(latest.createdAt), style: text.bodySmall),
                    Center(child: Radar(scores: latest.result!.subScores, size: 270)),
                    Text(latest.result!.coach.summaryEn, style: text.bodyMedium),
                    if (latest.result!.faults.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      for (final f in latest.result!.faults.take(3))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(Icons.circle, size: 8, color: f.severity == 'high' ? Brand.work : Brand.ok),
                            const SizedBox(width: 8),
                            Expanded(child: Text(f.text, style: text.bodySmall)),
                          ]),
                        ),
                    ],
                  ]),
                );

          final history = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (analyses.length >= 2) ...[
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Progress', style: text.titleMedium),
                  const SizedBox(height: 4),
                  Text(_trend(analyses), style: text.bodySmall),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 90,
                    width: double.infinity,
                    child: CustomPaint(
                        painter: _Spark(analyses.reversed.map((a) => (a.talentScore ?? 0).toDouble()).toList())),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
            ],
            for (final a in analyses) ...[AnalysisTile(a), const SizedBox(height: 10)],
          ]);

          if (wide) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: MaxWidth(
                width: 1200,
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Column(children: [header, const SizedBox(height: 16), latestCard])),
                  const SizedBox(width: 20),
                  Expanded(child: history),
                ]),
              ),
            );
          }
          return MaxWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
              header,
              const SizedBox(height: 14),
              latestCard,
              const SectionTitle('All deliveries'),
              history,
            ]),
          );
        },
      ),
    );
  }

  String _trend(List<Analysis> a) {
    final first = a.last.talentScore ?? 0, last = a.first.talentScore ?? 0;
    final d = last - first;
    if (d > 0) return 'Up $d points since the first video';
    if (d < 0) return 'Down ${-d} points since the first video';
    return 'Steady since the first video';
  }

  Future<void> _invite(BuildContext context, Profile p) async {
    final s = context.read<AppState>();
    final msg = TextEditingController(text: 'We liked your bowling action. Show us a full-pace spell.');
    final drill = TextEditingController(text: 'Bowl 6 deliveries at full pace from your normal run-up.');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Invite ${p.firstName} to a trial'),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: msg, maxLines: 3, decoration: field('Message')),
            const SizedBox(height: 12),
            TextField(controller: drill, maxLines: 2, decoration: field('What should they record?')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send invite'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await s.repo.inviteToTrial(p.id, msg.text.trim(), drill.text.trim());
      s.dataChanged();
      if (context.mounted) toast(context, 'Invitation sent to ${p.firstName}');
    } catch (e) {
      if (context.mounted) toast(context, 'Could not send the invitation. Try again.', error: true);
    }
  }
}

class _Spark extends CustomPainter {
  final List<double> v;
  _Spark(this.v);
  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    const lo = 0.0, hi = 100.0;
    Offset at(int i) =>
        Offset(size.width * i / (v.length - 1), size.height - (v[i] - lo) / (hi - lo) * size.height);
    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < v.length; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = Brand.green.withValues(alpha: .1));
    canvas.drawPath(
        line,
        Paint()
          ..color = Brand.green
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round);
    for (var i = 0; i < v.length; i++) {
      canvas.drawCircle(at(i), 5, Paint()..color = Brand.card);
      canvas.drawCircle(at(i), 3.5, Paint()..color = Brand.green);
    }
  }

  @override
  bool shouldRepaint(covariant _Spark old) => old.v != v;
}
