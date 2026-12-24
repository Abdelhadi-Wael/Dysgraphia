import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/models/guide_geometry.dart';
import '../../core/models/stroke.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../canvas/guide_lines.dart';
import 'letter_templates.dart';
import 'stroke_timeline.dart';

/// Draws a letter template on guide lines with stroke-order hints: a
/// numbered dot where each stroke starts and an arrow showing its direction.
/// This is what a child sees to learn how a letter is written.
///
/// With [seconds] and [timeline], shows the letter part-way through the
/// "watch" animation: a faint full letter underneath, finished strokes in
/// ink, the current stroke growing with a pen dot at its tip.
class LetterTemplateView extends StatelessWidget {
  const LetterTemplateView({
    super.key,
    required this.template,
    this.seconds,
    this.timeline,
    this.showHints = true,
  }) : assert(seconds == null || timeline != null);

  final LetterTemplate template;
  final double? seconds;
  final StrokeTimeline? timeline;

  /// Numbered start dots and direction arrows. Off for a clean model to
  /// copy from.
  final bool showHints;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final paint = CustomPaint(
      size: Size.infinite,
      painter: _TemplatePainter(
        template,
        seconds: seconds,
        timeline: timeline,
        showHints: showHints,
        ink: isLight ? KhattyColors.canvasInk : scheme.primary,
        hint: scheme.primary,
        onHint: scheme.onPrimary,
        guide: KhattyColors.canvasGuide,
        zone: KhattyColors.canvasGuide,
      ),
    );
    if (seconds == null || template.drawing.strokes.isEmpty) return paint;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (size.isEmpty) return paint;
        final qalloum = _buildQalloum(size, seconds!, timeline!);
        return Stack(fit: StackFit.expand, children: [paint, ?qalloum]);
      },
    );
  }

  Widget? _buildQalloum(Size size, double s, StrokeTimeline tl) {
    final layout = _templateLayout(size, template);
    final unit = layout.g.unit;
    if (unit <= 0) return null;

    Offset px(StrokePoint p) => Offset(
      layout.left + p.x * unit,
      layout.topOffset + layout.g.baselineY + p.y * unit,
    );

    final strokes = template.drawing.strokes;
    final h = (unit * 0.55).clamp(76.0, 140.0);
    final w = h * (240 / 260);

    // Finished: Qalloum celebrates in the bottom-right corner.
    if (s >= tl.totalSeconds) {
      return Positioned(
        right: 16,
        bottom: 12,
        child: QalloumMascot(pose: QalloumPose.celebrate, height: h),
      );
    }

    // Pencil tip inside QalloumMascot (viewBox 254.992x260, BoxFit.contain).
    const tipFracX = 0.803;
    const tipFracY = 0.706;
    final pivot = Alignment(tipFracX * 2 - 1, tipFracY * 2 - 1);

    Offset? tip;
    var angle = 0.0;

    // 1. Currently writing a stroke.
    for (var i = 0; i < strokes.length; i++) {
      final f = tl.drawn(i, s);
      if (f > 0 && f < 1) {
        tip = _pointAt(strokes[i], f, px);
        angle = math.sin(s * 18) * 0.06;
        break;
      }
    }

    // 2. Lifting and hopping between strokes.
    if (tip == null) {
      final pause = tl.pauseAt(s);
      if (pause != null) {
        final from = px(strokes[pause.from].end);
        final to = px(strokes[pause.to].start);
        final u = Curves.easeInOutCubic.transform(pause.t);
        final arcLift = math.sin(pause.t * math.pi) * unit * 0.22;
        tip = Offset.lerp(from, to, u)! - Offset(0, arcLift);
        angle = math.sin(pause.t * math.pi) * -0.14;
      } else {
        tip = px(strokes.first.start);
      }
    }

    return Positioned(
      left: tip.dx - w * tipFracX,
      top: tip.dy - h * tipFracY,
      child: IgnorePointer(
        child: Transform.rotate(
          angle: angle,
          alignment: pivot,
          child: QalloumMascot(pose: QalloumPose.idle, height: h),
        ),
      ),
    );
  }
}

({GuideGeometry g, Size boxSize, double left, double topOffset})
_templateLayout(Size size, LetterTemplate template) {
  // Shrink the writing band vertically when a wide template (e.g. a word on
  // a portrait screen) would overflow horizontally, and centre it.
  const horizontalMargin = 0.5;
  final maxUnit = size.width / (template.width + horizontalMargin);
  final boxHeight = math.min(size.height, GuideGeometry.heightForUnit(maxUnit));
  final boxSize = Size(size.width, boxHeight);
  final topOffset = (size.height - boxHeight) / 2;
  final g = GuideGeometry(boxSize);
  final left = size.width / 2 - template.width / 2 * g.unit;
  return (g: g, boxSize: boxSize, left: left, topOffset: topOffset);
}

Offset _pointAt(Stroke s, double fraction, Offset Function(StrokePoint) px) {
  if (s.points.length <= 1 || fraction <= 0) return px(s.start);
  if (fraction >= 1) return px(s.end);
  final limit = s.length * fraction;
  var travelled = 0.0;
  for (var i = 1; i < s.points.length; i++) {
    final seg = s.points[i - 1].distanceTo(s.points[i]);
    if (travelled + seg >= limit) {
      final t = seg == 0 ? 1.0 : (limit - travelled) / seg;
      return Offset.lerp(px(s.points[i - 1]), px(s.points[i]), t)!;
    }
    travelled += seg;
  }
  return px(s.end);
}

class _TemplatePainter extends CustomPainter {
  _TemplatePainter(
    this.template, {
    required this.seconds,
    required this.timeline,
    required this.showHints,
    required this.ink,
    required this.hint,
    required this.onHint,
    required this.guide,
    required this.zone,
  });

  final LetterTemplate template;
  final double? seconds;
  final StrokeTimeline? timeline;
  final bool showHints;
  final Color ink, hint, onHint, guide, zone;

  bool get _animating => seconds != null;
  double _drawn(int i) => _animating ? timeline!.drawn(i, seconds!) : 1;
  bool _started(int i) => !_animating || timeline!.started(i, seconds!);

  @override
  void paint(Canvas canvas, Size size) {
    final layout = _templateLayout(size, template);
    final boxSize = layout.boxSize;
    final topOffset = layout.topOffset;

    canvas.save();
    canvas.translate(0, topOffset);

    final g = layout.g;
    final unit = g.unit;
    paintGuideLines(
      canvas,
      boxSize,
      g,
      guideColor: guide,
      zoneColor: zone,
      scale: (boxSize.height / 200).clamp(0.55, 1.0),
    );

    // Centre the letter horizontally; y follows the guide lines.
    final left = layout.left;
    Offset px(StrokePoint p) =>
        Offset(left + p.x * unit, g.baselineY + p.y * unit);

    final width = math.max(2.0, unit * 0.06);
    final strokes = template.drawing.strokes;

    if (_animating) {
      final faint = ink.withValues(alpha: 0.15);
      for (final s in strokes) {
        _drawStroke(canvas, s, 1, px, faint, width);
      }
    }

    Offset? pen;
    for (var i = 0; i < strokes.length; i++) {
      final f = _drawn(i);
      if (f == 0) continue;
      final tip = _drawStroke(canvas, strokes[i], f, px, ink, width);
      if (f == 1) {
        if (showHints) _arrow(canvas, strokes[i], px, unit);
      } else {
        pen = tip;
      }
    }
    if (!showHints) {
      canvas.restore();
      return;
    }

    // Numbered start dots on top, each appearing when its stroke starts.
    final r = math.max(7.0, unit * 0.07);
    final placed = <Offset>[];
    for (var i = 0; i < strokes.length; i++) {
      final c = _clearOf(placed, px(strokes[i].start), r);
      placed.add(c);
      if (!_started(i)) continue;
      canvas.drawCircle(c, r, Paint()..color = hint);
      final label = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: onHint,
            fontSize: r * 1.3,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, c - Offset(label.width / 2, label.height / 2));
    }

    if (pen != null) {
      _drawSparkles(canvas, pen, unit, seconds!);
    }

    canvas.restore();
  }

  /// Small golden 4-point sparkles popping around Qalloum's pencil tip.
  void _drawSparkles(Canvas canvas, Offset tip, double unit, double s) {
    const sparkleColor = Color(0xFFFFD84D);
    final spread = math.max(10.0, unit * 0.08);
    for (var i = 0; i < 4; i++) {
      final phase = (s * 2.4 + i * 0.25) % 1.0;
      final angle = i * (math.pi / 2) + s * 1.8;
      final dist = spread * (0.4 + phase * 0.9);
      final c = tip + Offset(math.cos(angle) * dist, math.sin(angle) * dist);
      final r = math.max(3.0, unit * 0.028) * (1 - phase * 0.6);
      final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0);
      final path = Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r * 0.3, c.dy - r * 0.3)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx + r * 0.3, c.dy + r * 0.3)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r * 0.3, c.dy + r * 0.3)
        ..lineTo(c.dx - r, c.dy)
        ..lineTo(c.dx - r * 0.3, c.dy - r * 0.3)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = sparkleColor.withValues(alpha: alpha),
      );
    }
  }

  /// Draws the first [fraction] of [s] (by length); returns where it ends.
  Offset _drawStroke(
    Canvas canvas,
    Stroke s,
    double fraction,
    Offset Function(StrokePoint) px,
    Color color,
    double width,
  ) {
    if (s.points.length == 1) {
      canvas.drawCircle(px(s.start), width, Paint()..color = color);
      return px(s.start);
    }
    final limit = s.length * fraction;
    var travelled = 0.0;
    var tip = px(s.start);
    final path = Path()..moveTo(tip.dx, tip.dy);
    for (var i = 1; i < s.points.length; i++) {
      final seg = s.points[i - 1].distanceTo(s.points[i]);
      if (travelled + seg >= limit) {
        final t = seg == 0 ? 1.0 : (limit - travelled) / seg;
        tip = Offset.lerp(px(s.points[i - 1]), px(s.points[i]), t)!;
        path.lineTo(tip.dx, tip.dy);
        break;
      }
      travelled += seg;
      tip = px(s.points[i]);
      path.lineTo(tip.dx, tip.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    return tip;
  }

  /// Moves a badge away from earlier ones it would cover (e.g. "a", where the
  /// circle and the line start close together), so every number stays
  /// readable. Earlier badges keep their exact start points.
  static Offset _clearOf(List<Offset> placed, Offset c, double r) {
    final minGap = r * 2.1;
    for (final p in placed) {
      final d = c - p;
      if (d.distance >= minGap) continue;
      final dir = d.distance > 0
          ? d / d.distance
          : const Offset(1, -1) / math.sqrt2;
      c = p + dir * minGap;
    }
    return c;
  }

  /// Arrowhead about 60% along the stroke, pointing the way it is written.
  void _arrow(
    Canvas canvas,
    Stroke s,
    Offset Function(StrokePoint) px,
    double unit,
  ) {
    if (s.points.length < 2) return;
    final target = s.length * 0.6;
    var travelled = 0.0;
    for (var i = 1; i < s.points.length; i++) {
      travelled += s.points[i - 1].distanceTo(s.points[i]);
      if (travelled < target) continue;
      final from = px(s.points[math.max(0, i - 2)]);
      final to = px(s.points[math.min(s.points.length - 1, i + 1)]);
      final d = to - from;
      if (d.distance == 0) return;
      final dir = d / d.distance;
      final normal = Offset(-dir.dy, dir.dx);
      final size = math.max(6.0, unit * 0.09);
      final tip = px(s.points[i]) + dir * size * 0.6;
      final a = tip - dir * size + normal * size * 0.6;
      final b = tip - dir * size - normal * size * 0.6;
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..close(),
        Paint()..color = hint,
      );
      return;
    }
  }

  @override
  bool shouldRepaint(_TemplatePainter old) =>
      old.template != template ||
      old.seconds != seconds ||
      old.showHints != showHints ||
      old.ink != ink ||
      old.hint != hint;
}
