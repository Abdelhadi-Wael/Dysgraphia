import 'dart:math' as math;

import '../../core/models/history.dart';

/// Result returned by the offline, app-calibrated handwriting screening rubric.
class AiScreeningResult {
  const AiScreeningResult({
    required this.riskScore,
    required this.riskLevel,
    required this.topFactors,
    required this.meanVelocity,
    required this.smoothness,
    required this.midStrokeStops,
    required this.fineMotor,
    required this.visualMotor,
    required this.spatial,
    required this.fluency,
    required this.weakestDomain,
  });

  /// 0.0 (no concern) .. 1.0 (high concern), calibrated to Khatty exercises.
  final double riskScore;
  final String riskLevel; // 'low' | 'moderate' | 'high'
  final List<String> topFactors;
  final double meanVelocity;
  final double smoothness;
  final int midStrokeStops;

  /// Clinical/developmental domain scores (0.0 .. 1.0).
  final double fineMotor;
  final double visualMotor;
  final double spatial;
  final double fluency;

  /// Weakest domain below 0.75 (`fine_motor`, `visual_motor`, `spatial`,
  /// `fluency`), or `null` when all domains are strong.
  final String? weakestDomain;
}

class AiScreeningException implements Exception {
  const AiScreeningException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Offline, app-calibrated handwriting & motor fluency screening rubric.
///
/// Combines Khatty's observable spatial measures (`looks`, `size`, `position`,
/// `movement`) with on-surface stroke kinematics (`smoothness`, speed, and
/// mid-stroke stops) — inspired by structured clinical rubrics (BHK /
/// ScribbleSense) without penalizing normal breaks between taught strokes.
class AiScreeningClient {
  const AiScreeningClient();

  static const int minAttempts = 5;
  static const double _lowCutoff = 0.30;
  static const double _highCutoff = 0.55;

  /// Synchronous evaluation for instant rendering on Parent Results.
  /// Returns `null` when fewer than [minAttempts] writing exercises exist.
  AiScreeningResult? analyzeSync(History history) {
    final attempts = history.attempts
        .where(
          (a) => a.kind != PracticeKind.game && a.drawing.strokes.isNotEmpty,
        )
        .toList();
    if (attempts.length < minAttempts) return null;

    final looks = <double>[];
    final sizes = <double>[];
    final positions = <double>[];
    final movements = <double>[];

    double totalPath = 0.0;
    double totalDownSec = 0.0;
    int midStrokeStops = 0;
    final strokeSmoothness = <double>[];

    for (final a in attempts) {
      final s = a.score;
      final l = (s['looks'] as num?)?.toDouble();
      final sz = (s['size'] as num?)?.toDouble();
      final pos = (s['position'] as num?)?.toDouble();
      final mov = (s['movement'] as num?)?.toDouble();
      if (l != null) looks.add(l.clamp(0.0, 1.0));
      if (sz != null) sizes.add(sz.clamp(0.0, 1.0));
      if (pos != null) positions.add(pos.clamp(0.0, 1.0));
      if (mov != null) movements.add(mov.clamp(0.0, 1.0));

      for (final stroke in a.drawing.strokes) {
        final pts = stroke.points;
        if (pts.length < 3) continue;

        final speeds = <double>[];
        double strokePath = 0.0;
        double strokeSec = 0.0;

        for (var i = 1; i < pts.length; i++) {
          final dtMs = pts[i].t - pts[i - 1].t;
          if (dtMs <= 0) continue;
          final dist = _hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y);
          final dtSec = dtMs / 1000.0;
          final v = dist / dtSec;

          strokePath += dist;
          strokeSec += dtSec;
          speeds.add(v);

          if (dtMs >= 300 && dist < 0.015) {
            midStrokeStops++;
          }
        }

        totalPath += strokePath;
        totalDownSec += strokeSec;

        if (speeds.length >= 4) {
          final meanV = _mean(speeds);
          if (meanV > 1e-4) {
            final cv = _std(speeds, meanV) / meanV;
            final stability = (1.0 - (cv - 0.45) / 1.0).clamp(0.0, 1.0);
            strokeSmoothness.add(stability);
          }
        }
      }
    }

    final avgLooks = looks.isEmpty ? 0.75 : _mean(looks);
    final avgSize = sizes.isEmpty ? 0.75 : _mean(sizes);
    final avgPos = positions.isEmpty ? 0.75 : _mean(positions);
    final avgMov = movements.isEmpty ? 0.75 : _mean(movements);
    final avgSmooth = strokeSmoothness.isEmpty ? 0.75 : _mean(strokeSmoothness);

    final stopPenalty = math.min(
      0.15,
      (midStrokeStops / attempts.length) * 0.15,
    );
    final meanVel = totalDownSec > 0 ? totalPath / totalDownSec : 0.0;
    // Pace score: comfortable tablet writing ~0.8..4.5 u/s scores 1.0,
    // very hesitant (<0.3 u/s) falls toward 0.
    final paceScore = (meanVel / 0.8).clamp(0.0, 1.0);

    final fineMotor = (avgSmooth - stopPenalty).clamp(0.0, 1.0);
    final visualMotor = (0.60 * avgLooks + 0.40 * avgMov).clamp(0.0, 1.0);
    final spatial = (0.50 * avgSize + 0.50 * avgPos).clamp(0.0, 1.0);
    final fluency = (0.55 * avgSmooth + 0.45 * paceScore).clamp(0.0, 1.0);

    final health =
        (0.30 * fineMotor +
                0.30 * visualMotor +
                0.25 * spatial +
                0.15 * fluency)
            .clamp(0.0, 1.0);
    final risk = (1.0 - health).clamp(0.0, 1.0);

    final level = risk < _lowCutoff
        ? 'low'
        : risk < _highCutoff
        ? 'moderate'
        : 'high';

    final domains = <(double, String)>[
      (fineMotor, 'fine_motor'),
      (visualMotor, 'visual_motor'),
      (spatial, 'spatial'),
      (fluency, 'fluency'),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    final factors = <String>[];
    for (final (score, key) in domains) {
      if (score < 0.72 && factors.length < 3) {
        factors.add('low_$key');
      }
    }

    final weakest = domains.first.$1 < 0.75 ? domains.first.$2 : null;

    return AiScreeningResult(
      riskScore: double.parse(risk.toStringAsFixed(2)),
      riskLevel: level,
      topFactors: factors,
      meanVelocity: double.parse(meanVel.toStringAsFixed(2)),
      smoothness: double.parse(avgSmooth.toStringAsFixed(2)),
      midStrokeStops: midStrokeStops,
      fineMotor: fineMotor,
      visualMotor: visualMotor,
      spatial: spatial,
      fluency: fluency,
      weakestDomain: weakest,
    );
  }

  Future<AiScreeningResult> analyze(History history) async {
    final res = analyzeSync(history);
    if (res == null) {
      throw const AiScreeningException(
        'Complete at least $minAttempts letter or word exercises to run screening.',
      );
    }
    return res;
  }

  static double _mean(List<double> xs) =>
      xs.isEmpty ? 0.0 : xs.reduce((a, b) => a + b) / xs.length;

  static double _std(List<double> xs, double mean) {
    if (xs.length < 2) return 0.0;
    double sq = 0.0;
    for (final x in xs) {
      final d = x - mean;
      sq += d * d;
    }
    return math.sqrt(sq / xs.length);
  }

  static double _hypot(double a, double b) => math.sqrt(a * a + b * b);
}
