import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/app_data.dart';
import '../onboarding/onboarding_flow_page.dart';
import '../onboarding/splash_page.dart';
import '../profiles/profile_picker_page.dart';
import 'main_shell.dart';

/// Decides the first screen after showing the Khatty splash briefly:
/// onboarding (no profiles yet), "Who's practising?" (several profiles, none
/// chosen) or the home screen.
class StartGate extends ConsumerStatefulWidget {
  const StartGate({
    super.key,
    this.splashDuration = const Duration(milliseconds: 1200),
  });

  final Duration splashDuration;

  @override
  ConsumerState<StartGate> createState() => _StartGateState();
}

class _StartGateState extends ConsumerState<StartGate> {
  Timer? _timer;
  late var _splashDone = widget.splashDuration == Duration.zero;

  @override
  void initState() {
    super.initState();
    if (!_splashDone) {
      _timer = Timer(widget.splashDuration, () {
        if (mounted) setState(() => _splashDone = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    if (!_splashDone) return const SplashPage();

    return data.when(
      loading: () => const SplashPage(),
      error: (e, _) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Couldn't load your saved data."),
              const SizedBox(height: 8),
              Text('$e', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.invalidate(appDataProvider),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
      data: (d) => d.profiles.isEmpty
          ? const OnboardingFlowPage()
          : d.current == null
          ? ProfilePickerPage(profiles: d.profiles)
          : const MainShell(),
    );
  }
}
