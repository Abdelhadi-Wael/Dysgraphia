import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/app_data.dart';
import '../../core/storage/progress_store.dart';
import '../canvas/canvas_playground_page.dart';
import '../export/drawing_exporter.dart';
import '../onboarding/onboarding_flow_page.dart';
import '../onboarding/splash_page.dart';
import '../templates/letter_gallery_page.dart';

/// Tools for development and testing, kept out of the way of normal use
/// (Settings → Developer tools, debug builds only).
class DevToolsPage extends ConsumerWidget {
  const DevToolsPage({super.key, this.exporter});

  /// Passed on to screens that save files; tests use a temp folder.
  final DrawingExporter? exporter;

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Developer tools')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          if (ref.watch(appDataProvider).value case final data?)
            SwitchListTile(
              key: const Key('unlock-all'),
              secondary: const Icon(Icons.lock_open),
              title: const Text('Unlock all challenges'),
              subtitle: const Text(
                'Open any journey challenge without finishing the ones '
                'before it. For testing and demos.',
              ),
              value: data.dev.unlockAll,
              onChanged: (v) => ref
                  .read(appDataProvider.notifier)
                  .setDevOptions(DevOptions(unlockAll: v)),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.gesture),
            title: const Text('Canvas test'),
            subtitle: const Text('Free writing, pen size, export a drawing'),
            onTap: () =>
                _push(context, CanvasPlaygroundPage(exporter: exporter)),
          ),
          ListTile(
            leading: const Icon(Icons.format_list_numbered),
            title: const Text('Letter gallery'),
            subtitle: const Text('All templates with stroke order'),
            onTap: () => _push(context, const LetterGalleryPage()),
          ),
          ListTile(
            leading: const Icon(Icons.auto_awesome_outlined),
            title: const Text('Preview splash screen'),
            subtitle: const Text('Khatty S-00 splash screen'),
            onTap: () => _push(
              context,
              Scaffold(
                appBar: AppBar(title: const Text('Splash preview')),
                body: const SplashPage(),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.slideshow_outlined),
            title: const Text('Preview onboarding flow'),
            subtitle: const Text('Welcome, consent, profile setup, hand-over'),
            onTap: () => _push(context, const OnboardingFlowPage()),
          ),
        ],
      ),
    );
  }
}
