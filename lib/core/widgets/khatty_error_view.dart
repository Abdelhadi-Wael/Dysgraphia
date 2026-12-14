import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n/l10n.dart';
import '../theme/khatty_theme.dart';
import 'khatty_components.dart';
import 'khatty_mascot.dart';

/// Installs release-safe global error handling so unexpected errors log cleanly
/// and show a friendly Qalloum recovery view instead of a blank grey screen.
void installErrorBoundary() {
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    previousOnError?.call(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled platform error: $error\n$stack');
    return true;
  };

  if (kReleaseMode) {
    ErrorWidget.builder = (details) =>
        KhattyErrorView(details: details.exceptionAsString());
  }
}

/// Calm, child-friendly fallback shown if a widget fails to render in release
/// mode. Works even if rendered outside a full [Scaffold].
class KhattyErrorView extends StatelessWidget {
  const KhattyErrorView({super.key, this.details, this.onRetry});

  final String? details;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Material(
      color: KhattyColors.creamBg,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: KhattyPastelCard(
                background: KhattyColors.surfaceCard,
                borderColor: KhattyColors.surfaceBorder,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const QalloumMascot(pose: QalloumPose.wave, height: 84),
                    const SizedBox(height: 14),
                    Text(
                      l.t(
                        'Oops, something went wrong',
                        'عذراً، حدث خطأ غير متوقع',
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: KhattyColors.childInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.t(
                        'Your saved progress is safe. Try going back or restarting the app.',
                        'تقدّمك المحفوظ بأمان. حاول العودة أو إعادة فتح التطبيق.',
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: KhattyColors.textMuted),
                    ),
                    if (onRetry != null) ...[
                      const SizedBox(height: 18),
                      FilledButton(
                        key: const Key('error-retry'),
                        onPressed: onRetry,
                        child: Text(l.tryAgain),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
