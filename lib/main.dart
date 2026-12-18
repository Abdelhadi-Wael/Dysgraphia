import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/widgets/khatty_error_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorBoundary();
  runApp(const ProviderScope(child: DysgraphiaApp()));
}
