import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/audio/app_audio.dart';
import 'core/app_info.dart';
import 'core/models/profile.dart';
import 'core/state/app_data.dart';
import 'core/theme/khatty_theme.dart';
import 'core/widgets/writing_hand_scope.dart';
import 'features/home/start_gate.dart';

/// The device's speech and sound effects, shared by the whole app.
final appAudioProvider = Provider<DeviceAudio>((ref) {
  final audio = DeviceAudio();
  ref.onDispose(audio.stop);
  return audio;
});

class DysgraphiaApp extends ConsumerWidget {
  const DysgraphiaApp({super.key});

  /// Khatty design system theme: warm cream paper surface, Cairo typography,
  /// soft rounded cards and child-friendly pill buttons.
  static ThemeData theme(Brightness b) => KhattyTheme.build(b);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(effectiveLanguageProvider);
    return MaterialApp(
      title: language.isArabic ? 'خطي' : AppInfo.displayName,
      debugShowCheckedModeBanner: false,
      locale: language.locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      // Light even when the device is in dark mode: easier to read, and
      // closer to paper. The dark theme stays available for later.
      themeMode: ThemeMode.light,
      builder: (context, child) =>
          _AudioBinder(child: SystemBarsArea(child: child!)),
      home: const StartGate(),
    );
  }
}

/// Applies the current profile's audio settings and offers the audio to
/// every screen through [AppAudioScope].
class _AudioBinder extends ConsumerWidget {
  const _AudioBinder({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(appAudioProvider);
    final profile = ref.watch(appDataProvider).value?.current;
    final language = ref.watch(effectiveLanguageProvider);
    audio
      ..speech = profile?.readAloud ?? false
      ..sounds = profile?.sounds ?? false
      ..language = language;
    return WritingHandScope(
      hand: profile?.hand ?? Hand.right,
      child: AppAudioScope(audio: audio, child: child),
    );
  }
}

/// Keeps every screen clear of the phone's system bars. Newer Android
/// versions draw apps edge to edge, under the status bar and the navigation
/// bar (the |||  O  < buttons), which hid the buttons at the bottom of the
/// exercise screens. The bar areas get the app's background colour, with
/// dark icons so they stay readable on the light theme.
class SystemBarsArea extends StatelessWidget {
  const SystemBarsArea({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).colorScheme.surface;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: ColoredBox(
        color: background,
        child: SafeArea(child: child),
      ),
    );
  }
}
