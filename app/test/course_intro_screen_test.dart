import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/features/visit/course_intro_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';

void main() {
  testWidgets('shows every intro card, the unverified banner and the way on',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppL10n.localizationsDelegates,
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
