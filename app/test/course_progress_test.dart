import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:anfilada/features/visit/course_screen.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

void main() {
  testWidgets(
      'course counts completed and remaining steps and offers the next task',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
        overrides: [
          ...fixtureOverrides,
          localeProvider.overrideWith((ref) => 'en')
        ],
        child: MaterialApp(
            theme: buildAppTheme(),
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: const CourseScreen(slug: 'demo.course'))));
    await tester.pumpAndSettle();
    expect(find.text('Course progress'), findsOneWidget);
    expect(find.text('Completed 0 of 5 · 0%'), findsOneWidget);
    expect(find.text('Steps remaining: 5'), findsOneWidget);
    expect(find.text('Continue course'), findsOneWidget);
    expect(
        find.text('Find the crab. What fell over next to it?'), findsOneWidget);
  });
}
