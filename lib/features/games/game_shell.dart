import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';

/// Shared celebration card shown at the end of a Khatty mini-game.
class GameCelebrationCard extends StatelessWidget {
  const GameCelebrationCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.stars,
    required this.onPlayAgain,
    required this.onDone,
  });

  final String title;
  final String subtitle;
  final int stars;
  final VoidCallback onPlayAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: KhattyPastelCard(
            background: KhattyColors.starSoft,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const QalloumMascot(pose: QalloumPose.celebrate, height: 96),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: text.headlineSmall?.copyWith(
                    color: KhattyColors.childInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: KhattyColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                KhattyStarRow(stars: stars, size: 42, spacing: 8),
                const SizedBox(height: 22),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('game-play-again'),
                      onPressed: onPlayAgain,
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(context.l10n.playAgain),
                    ),
                    FilledButton.icon(
                      key: const Key('game-done'),
                      onPressed: onDone,
                      icon: const Icon(Icons.check_rounded),
                      label: Text(context.l10n.backToGames),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Optional short 3-2-1 countdown overlay matching Figma `G-03`.
class GameCountdownOverlay extends StatefulWidget {
  const GameCountdownOverlay({
    super.key,
    required this.onFinished,
    this.stepDuration = const Duration(milliseconds: 550),
  });

  final VoidCallback onFinished;
  final Duration stepDuration;

  @override
  State<GameCountdownOverlay> createState() => _GameCountdownOverlayState();
}

class _GameCountdownOverlayState extends State<GameCountdownOverlay> {
  var _count = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.stepDuration, (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_count <= 1) {
        t.cancel();
        widget.onFinished();
      } else {
        setState(() => _count--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        _timer?.cancel();
        widget.onFinished();
      },
      child: ColoredBox(
        color: KhattyColors.surfaceScrim.withValues(alpha: 0.42),
        child: Center(
          child: Container(
            width: 132,
            height: 132,
            decoration: const BoxDecoration(
              color: KhattyColors.surfaceCard,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$_count',
                  key: const Key('game-countdown-number'),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontSize: 48,
                    color: KhattyColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  context.l10n.t('Get ready!', 'استعد!'),
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: KhattyColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows the Figma `G-11` Daily Goal celebration modal when the child hits
/// 3 completed activities today.
Future<void> showDailyGoalDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final l = ctx.l10n;
      return Dialog(
        backgroundColor: KhattyColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KhattyRadii.childCard),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const QalloumMascot(pose: QalloumPose.celebrate, height: 96),
                const SizedBox(height: 12),
                Text(
                  l.t("You reached today's goal!", 'حقّقت هدف اليوم!'),
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    color: KhattyColors.childInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l.t(
                    'Three activities done today — amazing effort!',
                    'أنجزت ثلاثة أنشطة اليوم — عمل رائع!',
                  ),
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodyMedium
                      ?.copyWith(color: KhattyColors.textMuted),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(l.t('Awesome!', 'رائع!')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
