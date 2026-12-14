import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/radar.dart';

/// Full analysis of one delivery. Used by players and academies.
class ResultScreen extends StatefulWidget {
  final Analysis analysis;
  final bool celebrate;
  final String? playerName;
  const ResultScreen({super.key, required this.analysis, this.celebrate = false, this.playerName});
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  int _tab = 0;
  bool _urdu = false;
  final _done = <int>{};
  late final Future<Uint8List?> _image = context.read<AppState>().repo.releaseImage(widget.analysis);

  @override
  Widget build(BuildContext context) {
    final r = widget.analysis.result!;
    final text = Theme.of(context).textTheme;
    final measured = r.subScores.where((s) => s.measured).toList();
    final best = measured.isEmpty ? null : measured.reduce((a, b) => (a.score ?? 0) >= (b.score ?? 0) ? a : b);
    return Scaffold(
      appBar: AppBar(title: Text(widget.playerName ?? (widget.celebrate ? 'Your result' : 'Delivery analysis'))),
      body: SafeArea(
        child: MaxWidth(
          width: 640,
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
            // ---------- Hero ----------
            if (widget.celebrate)
              Padding(
                padding: const EdgeInsets.only(bottom: 10, top: 4),
                child: Text(r.talentScore >= 70 ? 'BRILLIANT DELIVERY' : 'YOUR REPORT IS READY',
                    style: const TextStyle(
                        color: Brand.green, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
              ),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: r.talentScore.toDouble()),
                duration: const Duration(milliseconds: 1300),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => Text('${v.round()}',
                    style: text.displayLarge!.copyWith(color: Brand.forScore(r.talentScore))),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.tier, style: text.titleLarge),
                  const SizedBox(height: 4),
                  Text('${r.bowlingArm == 'left' ? 'Left' : 'Right'}-arm · ${r.confidence}% confidence',
                      style: text.bodySmall),
                  if (best != null) ...[
                    const SizedBox(height: 8),
                    Pill('Best: ${best.name}', color: Brand.green, icon: Icons.bolt_rounded),
                  ],
                ]),
              ),
            ]),
            if (widget.analysis.isSample)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Sample analysis (offline demo)', style: text.bodySmall),
              ),
            for (final w in r.warnings) ...[
              const SizedBox(height: 10),
              Banner2(icon: Icons.info_rounded, text: w),
            ],
            const SizedBox(height: 18),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Breakdown')),
                ButtonSegment(value: 1, label: Text('Coach')),
                ButtonSegment(value: 2, label: Text('Drills')),
              ],
              selected: {_tab},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _tab = v.first),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: switch (_tab) {
                  0 => _breakdown(r),
                  1 => _coach(r),
                  _ => _drills(r),
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _breakdown(AnalysisResult r) {
    final text = Theme.of(context).textTheme;
    final focus = r.faults.isEmpty ? null : r.faults.first;
    final cols = MediaQuery.sizeOf(context).width >= 560 ? 3 : 2;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (focus != null) ...[
        AppCard(
          color: Brand.goldSoft,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(color: Brand.ok, shape: BoxShape.circle),
              child: const Icon(Icons.gps_fixed_rounded, color: Brand.onAccent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Fix this first', style: text.titleMedium),
                const SizedBox(height: 4),
                Text(focus.text, style: text.bodyMedium),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
      ],
      GridView.count(
        crossAxisCount: cols,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.35,
        children: [
          for (final s in r.subScores)
            AppCard(
              padding: const EdgeInsets.all(14),
              onTap: () => infoSheet(context, s.name,
                  '${s.what}\n\nMeasured: ${s.display}\nWeight in talent score: ${(s.weight * 100).round()}%'
                  '${r.faults.any((f) => f.key == s.key) ? '\n\n${r.faults.firstWhere((f) => f.key == s.key).text}' : ''}'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(s.name, style: text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  const Icon(Icons.info_outline_rounded, size: 15, color: Brand.muted),
                ]),
                const Spacer(),
                Text(s.score?.toString() ?? '–',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: s.measured ? Brand.forStatus(s.status) : Brand.muted, height: 1)),
                const SizedBox(height: 4),
                Text(s.display, style: text.bodySmall, maxLines: 1),
                const SizedBox(height: 8),
                ScoreBar(score: s.score, color: Brand.forStatus(s.status)),
              ]),
            ),
        ],
      ),
      const SizedBox(height: 12),
      AppCard(child: Center(child: Radar(scores: r.subScores, size: 280))),
      const SizedBox(height: 12),
      FutureBuilder<Uint8List?>(
        future: _image,
        builder: (_, snap) {
          final bytes = snap.data;
          if (bytes == null) return const SizedBox.shrink();
          return AppCard(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                child: Text('Your release point', style: text.titleMedium),
              ),
              ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(bytes, fit: BoxFit.cover)),
              const SizedBox(height: 8),
              Text('Green: your body as the AI sees it. Orange: the joints to work on.', style: text.bodySmall),
            ]),
          );
        },
      ),
    ]);
  }

  Widget _coach(AnalysisResult r) {
    final c = r.coach;
    final tips = _urdu ? c.tipsUr : c.tipsEn;
    final dir = _urdu ? TextDirection.rtl : TextDirection.ltr;
    final style = TextStyle(fontSize: _urdu ? 18 : 15.5, height: _urdu ? 1.9 : 1.5, color: Brand.ink);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Avatar('TC', color: Brand.gold),
        const SizedBox(width: 12),
        const Expanded(child: Text('Talaash Coach', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        SegmentedButton<bool>(
          segments: const [ButtonSegment(value: false, label: Text('EN')), ButtonSegment(value: true, label: Text('اردو'))],
          selected: {_urdu},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() => _urdu = v.first),
        ),
      ]),
      const SizedBox(height: 14),
      AppCard(
        color: Brand.greenSoft,
        child: Text(_urdu ? c.summaryUr : c.summaryEn, textDirection: dir, style: style.copyWith(fontWeight: FontWeight.w600)),
      ),
      const SizedBox(height: 12),
      for (var i = 0; i < tips.length; i++) ...[
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Row(textDirection: dir, crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
                radius: 13,
                backgroundColor: Brand.green,
                child: Text('${i + 1}', style: const TextStyle(color: Brand.onAccent, fontSize: 13, fontWeight: FontWeight.w700))),
            const SizedBox(width: 12),
            Expanded(child: Text(tips[i], textDirection: dir, style: style)),
          ]),
        ),
        const SizedBox(height: 10),
      ],
      Text(
        c.source == 'template' || c.source == 'sample'
            ? 'Coaching is generated from your measurements.'
            : 'Coaching is written by AI from your measurements. Always train safely.',
        style: Theme.of(context).textTheme.bodySmall,
        textAlign: TextAlign.center,
      ),
    ]);
  }

  Widget _drills(AnalysisResult r) {
    final text = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Your plan for this week', style: text.titleMedium),
      const SizedBox(height: 4),
      Text('Do these 4–5 days a week, then record again to see your progress.', style: text.bodySmall),
      const SizedBox(height: 14),
      for (var i = 0; i < r.drills.length; i++) ...[
        AppCard(
          padding: const EdgeInsets.all(16),
          onTap: () => setState(() => _done.contains(i) ? _done.remove(i) : _done.add(i)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: _done.contains(i) ? Brand.good : Brand.card2,
                shape: BoxShape.circle,
                border: Border.all(color: _done.contains(i) ? Brand.good : Brand.line, width: 2),
              ),
              child: _done.contains(i) ? const Icon(Icons.check_rounded, color: Brand.onAccent, size: 18) : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(r.drills[i].title, style: text.titleMedium)),
                  Text(r.drills[i].titleUr, textDirection: TextDirection.rtl, style: text.bodySmall),
                ]),
                const SizedBox(height: 6),
                Text(r.drills[i].how, style: text.bodyMedium),
                const SizedBox(height: 8),
                Pill(r.drills[i].reps, color: Brand.green, icon: Icons.repeat_rounded),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 10),
      ],
    ]);
  }
}
