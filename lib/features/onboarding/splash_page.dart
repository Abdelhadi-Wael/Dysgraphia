import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_mascot.dart';

/// Brand splash screen matching Figma `S-00_Splash`:
/// soft pastel corner blobs, Qalloum owl mascot, Khatty wordmark with curved
/// golden brush underline, tagline, and three playful progress dots.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Scaffold(
      backgroundColor: KhattyColors.creamBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Soft pastel corner blobs from Figma S-00_Splash
          const Positioned(
            top: -54,
            left: -46,
            child: _Blob(color: KhattyColors.pastelPeach, size: 190),
          ),
          const Positioned(
            top: -40,
            right: -52,
            child: _Blob(color: KhattyColors.pastelLavender, size: 170),
          ),
          const Positioned(
            bottom: -60,
            left: -40,
            child: _Blob(color: KhattyColors.pastelMint, size: 200),
          ),
          const Positioned(
            bottom: -48,
            right: -46,
            child: _Blob(color: KhattyColors.pastelSky, size: 180),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const QalloumMascot(pose: QalloumPose.wave, height: 148),
                    const SizedBox(height: 16),
                    Text(
                      l.appName,
                      style: text.headlineLarge?.copyWith(
                        fontSize: 38,
                        color: KhattyColors.primaryDark,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const SizedBox(
                      width: 140,
                      height: 12,
                      child: CustomPaint(painter: _BrushUnderlinePainter()),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l.t(
                        'Write, play, and collect stars',
                        'اكتب والعب واجمع النجوم',
                      ),
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(
                        color: KhattyColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 36),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Dot(color: KhattyColors.primary),
                        SizedBox(width: 8),
                        _Dot(color: KhattyColors.amber),
                        SizedBox(width: 8),
                        _Dot(color: KhattyColors.success),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.72),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _BrushUnderlinePainter extends CustomPainter {
  const _BrushUnderlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(4, size.height * 0.7)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.05,
        size.width - 4,
        size.height * 0.6,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = KhattyColors.star
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
