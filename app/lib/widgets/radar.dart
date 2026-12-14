import 'dart:math';

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

/// Six-axis radar of the sub-scores. Unmeasured axes are drawn dashed at 0.
class Radar extends StatelessWidget {
  final List<SubScore> scores;
  final double size;
  const Radar({super.key, required this.scores, this.size = 260});

  static const _short = {
    'elbow': 'Elbow',
    'knee': 'Front knee',
    'separation': 'Separation',
    'runup': 'Run-up',
    'balance': 'Balance',
    'arm_speed': 'Arm speed',
  };

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutBack,
      builder: (_, t, __) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _RadarPainter(scores, t, _short)),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<SubScore> scores;
  final double t;
  final Map<String, String> labels;
  _RadarPainter(this.scores, this.t, this.labels);

  @override
  void paint(Canvas canvas, Size size) {
    final n = scores.length;
    if (n < 3) return;
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 38;
    Offset at(int i, double f) {
      final a = -pi / 2 + 2 * pi * i / n;
      return c + Offset(cos(a), sin(a)) * r * f;
    }

    final grid = Paint()
      ..color = Brand.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final f in [.25, .5, .75, 1.0]) {
      final p = Path();
      for (var i = 0; i < n; i++) {
        final o = at(i, f);
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(p..close(), grid);
    }
    for (var i = 0; i < n; i++) {
      canvas.drawLine(c, at(i, 1), grid);
    }

    final shape = Path();
    for (var i = 0; i < n; i++) {
      final v = ((scores[i].score ?? 0) / 100 * t).clamp(0.0, 1.0).toDouble();
      final o = at(i, v);
      i == 0 ? shape.moveTo(o.dx, o.dy) : shape.lineTo(o.dx, o.dy);
    }
    shape.close();
    canvas.drawPath(shape, Paint()..color = Brand.green.withValues(alpha: .18));
    canvas.drawPath(
        shape,
        Paint()
          ..color = Brand.green
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round);
    for (var i = 0; i < n; i++) {
      final s = scores[i];
      final v = ((s.score ?? 0) / 100 * t).clamp(0.0, 1.0).toDouble();
      canvas.drawCircle(at(i, v), 4.5, Paint()..color = s.measured ? Brand.forStatus(s.status) : Brand.muted);
      final tp = TextPainter(
        text: TextSpan(children: [
          TextSpan(
              text: '${labels[s.key] ?? s.name}\n',
              style: const TextStyle(fontSize: 11, color: Brand.muted, fontWeight: FontWeight.w600)),
          TextSpan(
              text: s.score?.toString() ?? '–',
              style: const TextStyle(fontSize: 13, color: Brand.ink, fontWeight: FontWeight.w800)),
        ]),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 80);
      final o = at(i, 1.0) + (at(i, 1.0) - c) / r * 22;
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.t != t || old.scores != scores;
}
