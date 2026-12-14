import '../../core/models/history.dart';
import '../../core/models/profile.dart';
import '../progress/practice_plan.dart' as plan;
import '../words/word_templates.dart';

/// One daily aggregated point in the multi-session progress trend chart.
class TrendPoint {
  const TrendPoint({required this.day, required this.score});

  final DateTime day;

  /// Average handwriting indicator (`0..1`) for [day].
  final double score;

  String get shortLabel => '${day.month}/${day.day}';
}

/// Aggregated handwriting quality and practice metrics computed from a
/// learner's [History], used by Parent Results and parent/therapist exports.
class HandwritingSummary {
  const HandwritingSummary({
    required this.hasData,
    required this.shape,
    required this.size,
    required this.baseline,
    required this.strokes,
    required this.consistency,
    required this.lettersPractised,
    required this.wordsPractised,
    required this.totalStars,
    required this.avgStars,
    required this.streak,
    required this.checksCompleted,
    required this.recentCheckCompletionRate,
    required this.recentCheckScore,
    required this.trend,
  });

  final bool hasData;
  final double shape;
  final double size;
  final double baseline;
  final double strokes;
  final double consistency;
  final int lettersPractised;
  final int wordsPractised;
  final int totalStars;
  final double avgStars;
  final int streak;
  final int checksCompleted;
  final double? recentCheckCompletionRate;
  final double? recentCheckScore;
  final List<TrendPoint> trend;

  List<double> get radarValues => [shape, size, baseline, strokes, consistency];

  static const radarLabels = ['Shape', 'Size', 'Baseline', 'Strokes', 'Habit'];

  bool get onTrack => avgStars >= 2.2 && lettersPractised >= 3;

  factory HandwritingSummary.fromHistory(History h) {
    final best = plan.bestStars(h);
    final stars = plan.totalStars(h);
    final streak = plan.streakDays(h);
    final wordsDone = plan.bestStarsFor(h, practiceWords.keys).length;
    final avgStars = best.isEmpty
        ? 0.0
        : best.values.reduce((a, b) => a + b) / best.length;

    double meanOf(Iterable<double> xs) {
      final list = xs.toList();
      if (list.isEmpty) return 0.0;
      return (list.reduce((a, b) => a + b) / list.length).clamp(0.0, 1.0);
    }

    final shapeScores = <double>[];
    final sizeScores = <double>[];
    final baselineScores = <double>[];
    final movementScores = <double>[];

    for (final a in h.attempts) {
      final s = a.score;
      final looks = (s['looks'] as num?)?.toDouble();
      final size = (s['size'] as num?)?.toDouble();
      final pos =
          (s['position'] as num?)?.toDouble() ??
          (s['baseline'] as num?)?.toDouble();
      final move = (s['movement'] as num?)?.toDouble();
      if (looks != null) shapeScores.add(looks);
      if (size != null) sizeScores.add(size);
      if (pos != null) baselineScores.add(pos);
      if (move != null) movementScores.add(move);
    }

    final hasData =
        h.attempts.isNotEmpty || h.checks.isNotEmpty || h.challenges.isNotEmpty;

    final consistency = hasData
        ? ((streak / 7).clamp(0.0, 1.0) * 0.45 +
                  (best.length / 26).clamp(0.0, 1.0) * 0.35 +
                  (h.checks.isNotEmpty ? 0.20 : 0.0))
              .clamp(0.0, 1.0)
        : 0.0;

    double? recentCheckRate;
    double? recentCheckScore;
    if (h.checks.isNotEmpty) {
      final last = h.checks.last;
      if (last.tasks > 0) {
        recentCheckRate = ((last.tasks - last.skipped) / last.tasks).clamp(
          0.0,
          1.0,
        );
      }
      recentCheckScore = last.overallScore;
    }

    // Group scored attempts & checks by local calendar day for the trend line.
    final dailyBuckets = <DateTime, List<double>>{};
    void addBucket(DateTime at, double score) {
      final local = at.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      dailyBuckets.putIfAbsent(day, () => []).add(score.clamp(0.0, 1.0));
    }

    for (final a in h.attempts) {
      addBucket(a.at, a.overall);
    }
    for (final c in h.checks) {
      if (c.overallScore != null) addBucket(c.at, c.overallScore!);
    }
    final sortedDays = dailyBuckets.keys.toList()..sort();
    final recentDays = sortedDays.length > 10
        ? sortedDays.sublist(sortedDays.length - 10)
        : sortedDays;
    final trend = [
      for (final d in recentDays)
        TrendPoint(day: d, score: meanOf(dailyBuckets[d]!)),
    ];

    return HandwritingSummary(
      hasData: hasData,
      shape: meanOf(shapeScores),
      size: meanOf(sizeScores),
      baseline: meanOf(baselineScores),
      strokes: meanOf(movementScores),
      consistency: consistency,
      lettersPractised: best.length,
      wordsPractised: wordsDone,
      totalStars: stars,
      avgStars: avgStars,
      streak: streak,
      checksCompleted: h.checks.length,
      recentCheckCompletionRate: recentCheckRate,
      recentCheckScore: recentCheckScore,
      trend: trend,
    );
  }

  /// Formats a human-readable progress report suitable for sharing with a
  /// parent, teacher, or occupational therapist.
  String toTextReport(Profile profile, {DateTime? generatedAt}) {
    final when = (generatedAt ?? DateTime.now()).toIso8601String();
    String pct(double v) => '${(v * 100).round()}%';
    final buf = StringBuffer()
      ..writeln('Khatty · Handwriting Progress Report')
      ..writeln('====================================')
      ..writeln('Generated: $when')
      ..writeln(
        'Learner: ${profile.researchCode != null ? '${profile.name} (Code ${profile.researchCode})' : profile.name}',
      )
      ..writeln(
        'Profile: ${profile.mode == ProfileMode.kid ? 'Child' : 'Adult'} · '
        '${profile.hand == Hand.left ? 'Left' : 'Right'}-handed',
      )
      ..writeln()
      ..writeln('Practice Summary')
      ..writeln('----------------')
      ..writeln('Letters copied: $lettersPractised / 26')
      ..writeln('Words practised: $wordsPractised / ${practiceWords.length}')
      ..writeln('Total stars earned: $totalStars')
      ..writeln(
        'Average letter stars: ${lettersPractised == 0 ? 'N/A' : avgStars.toStringAsFixed(1)} / 3.0',
      )
      ..writeln('Active streak: $streak ${streak == 1 ? 'day' : 'days'}')
      ..writeln('Writing checks completed: $checksCompleted');

    if (recentCheckCompletionRate != null) {
      buf.writeln(
        'Latest check completion: ${pct(recentCheckCompletionRate!)}'
        '${recentCheckScore != null ? ' · Indicator: ${pct(recentCheckScore!)}' : ''}',
      );
    }

    buf
      ..writeln()
      ..writeln('Handwriting Skill Breakdown')
      ..writeln('---------------------------');
    if (!hasData) {
      buf.writeln('No scored practice sessions yet.');
    } else {
      buf
        ..writeln('Shape clarity: ${pct(shape)}')
        ..writeln('Letter size control: ${pct(size)}')
        ..writeln('Baseline alignment: ${pct(baseline)}')
        ..writeln('Stroke order & direction: ${pct(strokes)}')
        ..writeln('Practice habit: ${pct(consistency)}');
    }

    buf
      ..writeln()
      ..writeln(
        'Note: These metrics are practice indicators to support learning '
        'and do not constitute a medical diagnosis.',
      );
    return buf.toString();
  }
}
