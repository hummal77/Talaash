import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'result_screen.dart';

void startAnalysis(BuildContext context, {Trial? trial}) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => RecordGuideScreen(trial: trial)));
}

class RecordGuideScreen extends StatefulWidget {
  final Trial? trial;
  const RecordGuideScreen({super.key, this.trial});
  @override
  State<RecordGuideScreen> createState() => _RecordGuideScreenState();
}

class _RecordGuideScreenState extends State<RecordGuideScreen> {
  static const _tips = [
    (Icons.switch_video_rounded, 'Film from the side', 'Stand level with the crease so we see your arm and front leg clearly.'),
    (Icons.straighten_rounded, 'About 10 metres away', 'Your whole body, head to feet, must stay in the frame.'),
    (Icons.directions_run_rounded, 'Include your run-up', 'Start filming 3–4 steps before you jump. 10–20 seconds is perfect.'),
    (Icons.wb_sunny_rounded, 'Daylight, steady phone', 'Ask a friend to hold it still, or rest it on a bag or wall.'),
  ];

  Future<void> _pick(ImageSource source) async {
    final picker = ImagePicker();
    final XFile? video;
    try {
      video = await picker.pickVideo(source: source, maxDuration: const Duration(seconds: 60));
    } catch (e) {
      if (mounted) toast(context, 'Could not open the ${source == ImageSource.camera ? 'camera' : 'gallery'}.', error: true);
      return;
    }
    if (video == null || !mounted) return;
    final size = await video.length();
    if (size > 80 * 1024 * 1024) {
      if (mounted) toast(context, 'This video is over 80 MB. Record a shorter clip (under 30 seconds).', error: true);
      return;
    }
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => AnalyzingScreen(video: video!, trial: widget.trial)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.trial == null ? 'New delivery' : 'Trial video')),
      body: SafeArea(
        child: MaxWidth(
          width: 560,
          child: Column(children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
                if (widget.trial != null) ...[
                  Banner2(
                    icon: Icons.assignment_rounded,
                    color: Brand.blue,
                    text: '${widget.trial!.academy?.displayName ?? 'The academy'} asked for: ${widget.trial!.drill}',
                  ),
                  const SizedBox(height: 16),
                ],
                Text('Four steps to an accurate score', style: text.titleLarge),
                const SizedBox(height: 4),
                Text('The AI can only measure what it can see.', style: text.bodySmall),
                const SizedBox(height: 16),
                const _FramingPreview(),
                const SizedBox(height: 16),
                for (var i = 0; i < _tips.length; i++) ...[
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: Brand.greenSoft, borderRadius: BorderRadius.circular(12)),
                        child: Icon(_tips[i].$1, color: Brand.green),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_tips[i].$2, style: text.titleMedium),
                          const SizedBox(height: 2),
                          Text(_tips[i].$3, style: text.bodySmall),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                ],
              ]),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(color: Brand.bg, border: Border(top: BorderSide(color: Brand.line))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (!kIsWeb) ...[
                  FilledButton.icon(
                    onPressed: () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.videocam_rounded),
                    label: const Text('Record now'),
                  ),
                  const SizedBox(height: 10),
                ],
                OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.video_library_rounded),
                  label: const Text('Choose a saved video'),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Illustration of a correctly framed, side-on video.
class _FramingPreview extends StatelessWidget {
  const _FramingPreview();
  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF15233A), Color(0xFF1B2B22), Color(0xFF1F4D2B)],
              stops: [0, .6, .6],
            ),
          ),
          child: CustomPaint(painter: _FramePainter()),
        ),
      );
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // pitch strip
    canvas.drawRect(Rect.fromLTWH(0, h * .6, w, h * .1), Paint()..color = const Color(0xFF6B5B34));
    // stumps
    final stump = Paint()
      ..color = Colors.white
      ..strokeWidth = 3;
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(Offset(w * .82 + i * 5, h * .42), Offset(w * .82 + i * 5, h * .66), stump);
    }
    // stick bowler at release
    final body = Paint()
      ..color = Brand.ink
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final hip = Offset(w * .5, h * .5);
    final sh = Offset(w * .52, h * .33);
    canvas.drawCircle(Offset(w * .535, h * .26), h * .045, Paint()..color = Brand.ink);
    canvas.drawLine(hip, sh, body);
    canvas.drawLine(sh, Offset(w * .54, h * .2), body..color = Brand.green); // bowling arm up
    canvas.drawLine(Offset(w * .54, h * .2), Offset(w * .545, h * .1), body);
    body.color = Brand.ink;
    canvas.drawLine(sh, Offset(w * .45, h * .4), body);
    canvas.drawLine(hip, Offset(w * .58, h * .66), body..color = Brand.green); // braced front leg
    body.color = Brand.ink;
    canvas.drawLine(hip, Offset(w * .44, h * .56), body);
    canvas.drawLine(Offset(w * .44, h * .56), Offset(w * .4, h * .66), body);
    // framing corners
    final frame = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final r = Rect.fromLTWH(w * .3, h * .06, w * .44, h * .66);
    const l = 18.0;
    for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      final dx = c.dx == r.left ? l : -l;
      final dy = c.dy == r.top ? l : -l;
      canvas.drawLine(c, c + Offset(dx, 0), frame);
      canvas.drawLine(c, c + Offset(0, dy), frame);
    }
    final tp = TextPainter(
      text: const TextSpan(
          text: 'Head to feet in frame',
          style: TextStyle(color: Brand.green, fontSize: 12, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(w * .3, h * .76));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AnalyzingScreen extends StatefulWidget {
  final XFile video;
  final Trial? trial;
  const AnalyzingScreen({super.key, required this.video, this.trial});
  @override
  State<AnalyzingScreen> createState() => _AnalyzingScreenState();
}

class _AnalyzingScreenState extends State<AnalyzingScreen> {
  static const _stages = [
    ('uploading', 'Uploading your video', Icons.cloud_upload_rounded),
    ('detecting', 'Finding you in every frame', Icons.person_search_rounded),
    ('measuring', 'Measuring your action', Icons.straighten_rounded),
    ('scoring', 'Calculating your talent score', Icons.insights_rounded),
    ('coaching', 'Writing your coaching plan', Icons.record_voice_over_rounded),
  ];
  static const _facts = [
    'The ICC allows a bowler’s elbow to straighten by up to 15°.',
    'A braced front leg helps turn run-up speed into ball speed.',
    'Many fast bowlers were found playing tape-ball cricket in the street.',
    'Consistency matters: record every week to see your progress.',
  ];

  StreamSubscription<Progress>? _sub;
  String _stage = 'uploading';
  String? _error;
  int _fact = 0;
  Timer? _factTimer;

  @override
  void initState() {
    super.initState();
    _start(first: true);
    _factTimer = Timer.periodic(const Duration(seconds: 5), (_) => setState(() => _fact = (_fact + 1) % _facts.length));
  }

  void _start({bool first = false}) {
    final s = context.read<AppState>();
    if (!first) {
      setState(() {
        _error = null;
        _stage = 'uploading';
      });
    }
    _sub?.cancel();
    _sub = s.repo.submitVideo(widget.video, trialId: widget.trial?.id).listen((p) async {
      if (!mounted) return;
      if (p.stage == 'done' && p.analysis != null) {
        await s.refreshMe();
        if (!mounted) return;
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => ResultScreen(analysis: p.analysis!, celebrate: true)));
      } else if (p.stage == 'failed') {
        setState(() => _error = p.error ?? 'Something went wrong.');
      } else {
        setState(() => _stage = p.stage);
      }
    }, onError: (Object e) {
      if (mounted) setState(() => _error = '$e');
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _factTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = _stages.indexWhere((x) => x.$1 == _stage);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: MaxWidth(
          width: 520,
          child: _error != null
              ? _ErrorView(message: _error!, onRetry: () => _start())
              : ListView(padding: const EdgeInsets.all(24), children: [
                  const Center(child: BallLoader(size: 64)),
                  const SizedBox(height: 24),
                  Text('Analysing your delivery', style: text.headlineSmall, textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  Text('This usually takes under a minute.', style: text.bodySmall, textAlign: TextAlign.center),
                  const SizedBox(height: 28),
                  for (var i = 0; i < _stages.length; i++)
                    _StageRow(
                      icon: _stages[i].$3,
                      label: _stages[i].$2,
                      state: i < current ? 2 : (i == current ? 1 : 0),
                    ),
                  const SizedBox(height: 24),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: Banner2(
                      key: ValueKey(_fact),
                      icon: Icons.lightbulb_rounded,
                      color: Brand.green,
                      text: _facts[_fact],
                    ),
                  ),
                ]),
        ),
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final int state; // 0 waiting, 1 active, 2 done
  const _StageRow({required this.icon, required this.label, required this.state});

  @override
  Widget build(BuildContext context) {
    final color = state == 0 ? Brand.muted.withValues(alpha: .5) : (state == 2 ? Brand.good : Brand.green);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: state == 1 ? Brand.greenSoft : Brand.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: state == 1 ? Brand.green : Brand.line),
      ),
      child: Row(children: [
        Icon(icon, color: color),
        const SizedBox(width: 14),
        Expanded(
          child: Text(label,
              style: TextStyle(
                  fontWeight: state == 1 ? FontWeight.w800 : FontWeight.w600,
                  color: state == 0 ? Brand.muted : Brand.ink)),
        ),
        if (state == 2)
          const Icon(Icons.check_circle_rounded, color: Brand.good)
        else if (state == 1)
          const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.4)),
      ]),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(24), children: [
        const SizedBox(height: 20),
        const EmptyState(
          icon: Icons.videocam_off_rounded,
          title: 'We couldn’t score this video',
          message: 'Nothing is wrong with you. The camera just needs a clearer view.',
        ),
        Banner2(icon: Icons.info_rounded, text: message, color: Brand.work),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (_) => const RecordGuideScreen())),
          icon: const Icon(Icons.videocam_rounded),
          label: const Text('Record a new video'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: onRetry, child: const Text('Try the same video again')),
      ]);
}
