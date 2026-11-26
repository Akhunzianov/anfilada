import 'package:anfilada/features/expeditions/task_feedback.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'coach reveals optional reasoning steps and resets for another question',
      (tester) async {
    Future<void> show(String id) async {
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
              localizationsDelegates: appLocalizationDelegates,
              supportedLocales: AppL10n.supportedLocales,
              locale: const Locale('en'),
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: ProgressiveHint(
                id: id,
                hint: 'Inspect the outline',
                wrong: true,
                feedback: 'Compare your selected area',
                steps: const ['Compare the contours', 'Check both clues'],
              ))))));
      await tester.pumpAndSettle();
    }

    await show('first');
    expect(find.text('Compare the contours'), findsNothing);
    for (final text in [
      'Inspect the outline',
      'Compare the contours',
      'Check both clues'
    ]) {
      await tester.ensureVisible(find.byKey(const ValueKey('hint-next-first')));
      await tester.tap(find.byKey(const ValueKey('hint-next-first')));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    }
    await show('second');
    expect(find.text('Check both clues'), findsNothing);
    expect(find.text('Compare your selected area'), findsOneWidget);
  });
}
