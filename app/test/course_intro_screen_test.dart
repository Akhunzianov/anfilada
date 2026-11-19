import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/features/visit/course_intro_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';

import 'fixtures.dart';

void main() {
  testWidgets('shows every intro card, the unverified banner and the way on',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: fixtureOverrides,
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: CourseIntroScreen(slug: 'demo.course'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Demo intro, part one'), findsOneWidget);
    expect(find.text('Demo intro, part two'), findsOneWidget);
    expect(find.text('This content has not been verified yet'), findsOneWidget);
    expect(find.text('Go to the halls'), findsOneWidget);
  });
}
