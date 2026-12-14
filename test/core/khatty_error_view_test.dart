import 'package:dysgraphia_app/app.dart';
import 'package:dysgraphia_app/core/widgets/khatty_error_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('KhattyErrorView renders friendly copy in English and Arabic', (
    tester,
  ) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: DysgraphiaApp.theme(Brightness.light),
        home: KhattyErrorView(onRetry: () => retried = true),
      ),
    );
    expect(find.text('Oops, something went wrong'), findsOneWidget);
    await tester.tap(find.byKey(const Key('error-retry')));
    expect(retried, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: DysgraphiaApp.theme(Brightness.light),
        home: const KhattyErrorView(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('عذراً، حدث خطأ غير متوقع'), findsOneWidget);
  });
}
