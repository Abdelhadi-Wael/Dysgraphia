import 'dart:math' as math;

import 'assessment_result.dart';

/// Composite and per-task handwriting quality indicators (`0..1`) computed
/// from a completed [AssessmentResult]. These are practice/screening
/// indicators, never a medical diagnosis.
class AssessmentScore {
  const AssessmentScore({
    required this.overall,
    required this.taskScores,
    required this.completedCount,
    required this.totalCount,
  });

  final double overall;
  final Map<String, double> taskScores;
  final int completedCount;
  final int totalCount;

  Map<String, dynamic> toJson() => {
    'overall': _round(overall),
    'completedCount': completedCount,
    'totalCount': totalCount,
    'taskScores': {for (final e in taskScores.entries) e.key: _round(e.value)},
  };

  static double _round(double v) => (v * 1000).round() / 1000;
}

/// Computes reproducible handwriting quality indicators for each task in an
/// [AssessmentResult] using baseline alignment, height consistency, stroke
/// coverage, and writing fluency.
class AssessmentScorer {
  const AssessmentScorer();

  AssessmentScore score(AssessmentResult result) {
    final taskScores = <String, double>{};
    var completed = 0;
    var sum = 0.0;

    for (final taskResult in result.tasks) {
      final s = scoreTask(taskResult);
      taskScores[taskResult.task.id] = s;
      if (!taskResult.skipped) {
        completed++;
        sum += s;
      }
    }

    final overall = result.tasks.isEmpty
        ? 0.0
        : (sum / result.tasks.length).clamp(0.0, 1.0);

    return AssessmentScore(
      overall: overall,
      taskScores: taskScores,
      completedCount: completed,
      totalCount: result.tasks.length,
    );
  }

  /// Scores one [TaskResult] in `0..1`. Returns `0` when skipped.
  double scoreTask(TaskResult r) {
    if (r.skipped || r.drawing.isEmpty) return 0.0;
    final strokes = r.drawing.strokes;
    final bounds = r.drawing.bounds;
    if (bounds == null) return 0.0;

    final (minX, minY, maxX, maxY) = bounds;
    final width = (maxX - minX).abs();
    final height = (maxY - minY).abs();

    // 1. Stroke fluency: reasonable point density & smooth stroke lengths
    var totalPts = 0;
    var totalLen = 0.0;
    for (final s in strokes) {
      totalPts += s.points.length;
      for (var i = 1; i < s.points.length; i++) {
        totalLen += s.points[i - 1].distanceTo(s.points[i]);
      }
    }
    final avgLen = totalLen / math.max(1, strokes.length);
    final fluency =
        ((avgLen / 0.6).clamp(0.25, 1.0) * 0.6 +
                (totalPts / math.max(1, strokes.length * 4)).clamp(0.3, 1.0) *
                    0.4)
            .clamp(0.0, 1.0);

    // 2. Coverage: width roughly proportional to expected task span
    final expectedSpan = math.max(1.5, r.task.expectedChars * 0.45);
    final coverage = (width / expectedSpan).clamp(0.2, 1.0);

    if (!r.task.showGuides) {
      // Unlined shape copying: height balance + coverage + fluency
      final shapeHeightScore = (1.0 - ((height - 1.0).abs() / 1.4)).clamp(
        0.2,
        1.0,
      );
      return (shapeHeightScore * 0.35 + coverage * 0.35 + fluency * 0.30).clamp(
        0.0,
        1.0,
      );
    }

    // 3. Guided writing: baseline alignment & height consistency per stroke
    var baselineErrSum = 0.0;
    final heights = <double>[];
    for (final s in strokes) {
      if (s.points.isEmpty) continue;
      var sMinY = s.points.first.y;
      var sMaxY = s.points.first.y;
      for (final p in s.points.skip(1)) {
        if (p.y < sMinY) sMinY = p.y;
        if (p.y > sMaxY) sMaxY = p.y;
      }
      // In GuideGeometry, baseline is y = 0; descenders dip to +0.5.
      final bottom = sMaxY;
      final err = bottom > 0.5
          ? bottom - 0.5
          : (bottom < -0.2 ? -0.2 - bottom : 0.0);
      baselineErrSum += err;
      heights.add((sMaxY - sMinY).abs());
    }
    final meanBaselineErr = baselineErrSum / math.max(1, strokes.length);
    final baselineScore = (1.0 - meanBaselineErr / 0.55).clamp(0.15, 1.0);

    // Size consistency across strokes (expected lowercase height ~0.45..1.1)
    final meanH = heights.isEmpty
        ? height
        : heights.reduce((a, b) => a + b) / heights.length;
    final sizeScore = (1.0 - ((meanH - 0.65).abs() / 0.9)).clamp(0.2, 1.0);

    return (baselineScore * 0.35 +
            sizeScore * 0.25 +
            coverage * 0.20 +
            fluency * 0.20)
        .clamp(0.0, 1.0);
  }
}
