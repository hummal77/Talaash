import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Spinning cricket ball, used for all loading states.
class BallLoader extends StatefulWidget {
  final double size;
  const BallLoader({super.key, this.size = 44});
  @override
  State<BallLoader> createState() => _BallLoaderState();
}

class _BallLoaderState extends State<BallLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
        turns: _c,
        child: CustomPaint(size: Size.square(widget.size), painter: _BallPainter()),
      );
}

class _BallPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFC62828));
    canvas.drawCircle(c + Offset(-r * .3, -r * .3), r * .35, Paint()..color = Colors.white.withValues(alpha: .18));
    final seam = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .09;
    canvas.drawArc(Rect.fromCircle(center: c + Offset(-r * 1.1, 0), radius: r * 1.05), -.62, 1.24, false, seam);
    canvas.drawArc(Rect.fromCircle(center: c + Offset(r * 1.1, 0), radius: r * 1.05), pi - .62, 1.24, false, seam);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final bool blur;
  final Gradient? gradient;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.color,
    this.blur = false,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    Widget card = Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: BoxDecoration(
          color: gradient == null ? (color ?? Brand.card) : null,
          gradient: gradient,
          borderRadius: radius,
          border: Border.all(color: Brand.line),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (blur) {
      card = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20), child: card),
      );
    }
    return card;
  }
}

/// Deep navy page with soft mint and gold glows. Wraps the whole app.
class GlowBackground extends StatelessWidget {
  final Widget child;
  const GlowBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    Widget glow(Color c, double size) => IgnorePointer(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)]),
            ),
          ),
        );
    return Stack(children: [
      const Positioned.fill(child: ColoredBox(color: Brand.bg)),
      Positioned(top: -220, left: -120, child: glow(Brand.green.withValues(alpha: .07), 520)),
      Positioned.fill(child: child),
    ]);
  }
}

/// Text painted with the mint-to-gold gradient.
class GradientText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final Gradient gradient;
  const GradientText(this.text, {super.key, this.style, this.gradient = Brand.accentGradient});
  @override
  Widget build(BuildContext context) => Text(text, style: style);
}

/// Main call-to-action with the mint-to-gold gradient.
class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  const GradientButton({super.key, required this.label, this.icon, this.onPressed});
  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: Ink(
          height: 58,
          decoration: BoxDecoration(color: Brand.green, borderRadius: BorderRadius.circular(18)),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onPressed,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, color: Brand.onAccent, size: 22), const SizedBox(width: 10)],
              Text(label, style: const TextStyle(color: Brand.onAccent, fontSize: 16.5, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );
}

/// Small uppercase label used above sections and hero numbers.
class Kicker extends StatelessWidget {
  final String text;
  final Color color;
  const Kicker(this.text, {super.key, this.color = Brand.muted});
  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(),
      style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 1.8));
}

/// Icon inside a soft tinted rounded square.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBadge(this.icon, {super.key, this.color = Brand.green, this.size = 46});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(size * .32),
          border: Border.all(color: color.withValues(alpha: .25)),
        ),
        child: Icon(icon, color: color, size: size * .5),
      );
}

/// Floating frosted-glass bottom navigation.
class GlassNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<(IconData, String)> items;
  const GlassNavBar({super.key, required this.index, required this.onTap, required this.items});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xB3111A2B),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Brand.line),
            ),
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      decoration: BoxDecoration(
                        color: i == index ? Brand.greenSoft : null,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(items[i].$1, size: 21, color: i == index ? Brand.green : Brand.muted),
                        if (i == index) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(items[i].$2,
                                maxLines: 1,
                                overflow: TextOverflow.fade,
                                softWrap: false,
                                style: const TextStyle(
                                    color: Brand.green, fontWeight: FontWeight.w600, fontSize: 13.5)),
                          ),
                        ],
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Animated circular score from 0 to [score].
class ScoreRing extends StatelessWidget {
  final int? score;
  final double size;
  final double stroke;
  final bool animate;
  final String? caption;
  const ScoreRing({super.key, required this.score, this.size = 150, this.stroke = 12, this.animate = true, this.caption});

  @override
  Widget build(BuildContext context) {
    final target = (score ?? 0).toDouble();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0 : target, end: target),
      duration: Duration(milliseconds: animate ? 1400 : 1),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(v / 100, Brand.forScore(score), stroke),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(score == null ? '–' : v.round().toString(),
                  style: TextStyle(fontSize: size * .3, fontWeight: FontWeight.w700, color: Brand.ink, height: 1, letterSpacing: -1)),
              if (caption != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(caption!, style: TextStyle(fontSize: max(10, size * .085), color: Brand.muted)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final double stroke;
  _RingPainter(this.value, this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2 + 2);
    canvas.drawArc(r, 0, 2 * pi, false,
        Paint()
          ..color = Brand.line
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke);
    final sweep = 2 * pi * value.clamp(0.0, 1.0).toDouble();
    if (sweep <= 0) return;
    final shader = SweepGradient(
      colors: const [Brand.green, Color(0xFF9BEA6A), Brand.gold, Brand.green],
      stops: const [0, .45, .8, 1],
      transform: const GradientRotation(-pi / 2),
    ).createShader(rect);
    canvas.drawArc(
        r,
        -pi / 2,
        sweep,
        false,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value || old.color != color;
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const Pill(this.text, {super.key, required this.color, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ]),
      );
}

class TierPill extends StatelessWidget {
  final int? score;
  const TierPill(this.score, {super.key});
  @override
  Widget build(BuildContext context) =>
      Pill(Brand.tierFor(score), color: Brand.forScore(score), icon: (score ?? 0) >= 85 ? Icons.star_rounded : null);
}

class Avatar extends StatelessWidget {
  final String initials;
  final double size;
  final Color? color;
  const Avatar(this.initials, {super.key, this.size = 44, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.green;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.withValues(alpha: .14), shape: BoxShape.circle),
      child: Text(initials, style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: size * .36)),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
        child: Row(children: [
          Expanded(child: Kicker(text)),
          if (trailing != null) trailing!,
        ]),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(color: Brand.greenSoft, shape: BoxShape.circle),
              child: Icon(icon, size: 36, color: Brand.green),
            ),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ]),
        ),
      );
}

class Banner2 extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const Banner2({super.key, required this.icon, required this.text, this.color = Brand.ok});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, color: Brand.ink, height: 1.4))),
        ]),
      );
}

/// Bar showing a 0-100 sub-score.
class ScoreBar extends StatelessWidget {
  final int? score;
  final Color color;
  const ScoreBar({super.key, required this.score, required this.color});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (score ?? 0) / 100),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => LinearProgressIndicator(
            value: v,
            minHeight: 5,
            backgroundColor: Brand.line,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      );
}

/// Button that shows a spinner while its async action runs.
class BusyButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Future<void> Function()? onPressed;
  final bool outlined;
  const BusyButton({super.key, required this.label, this.icon, this.onPressed, this.outlined = false});
  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy || widget.onPressed == null) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = _busy
        ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Brand.onAccent))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (widget.icon != null) ...[Icon(widget.icon, size: 20), const SizedBox(width: 8)],
            Flexible(child: Text(widget.label, overflow: TextOverflow.ellipsis)),
          ]);
    final onPressed = widget.onPressed == null ? null : _run;
    if (widget.outlined) {
      return OutlinedButton(
          onPressed: onPressed,
          child: _busy ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5)) : child);
    }
    return FilledButton(onPressed: onPressed, child: child);
  }
}

void toast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message, style: TextStyle(color: error ? Brand.onAccent : Brand.ink, fontWeight: FontWeight.w600)),
      backgroundColor: error ? Brand.work : Brand.card2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
}

Future<void> infoSheet(BuildContext context, String title, String body) => showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Brand.surface,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Text(body, style: Theme.of(context).textTheme.bodyLarge),
        ]),
      ),
    );

String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes} min ago';
  if (diff.inDays < 1) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]}';
}

/// Centers content and limits width on tablets / web.
class MaxWidth extends StatelessWidget {
  final double width;
  final Widget child;
  const MaxWidth({super.key, this.width = 720, required this.child});
  @override
  Widget build(BuildContext context) =>
      Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: width), child: child));
}
