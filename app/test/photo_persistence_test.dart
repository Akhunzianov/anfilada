import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/quests/photo_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'successful photo scores persist, keep the best score and isolate owners',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      ProviderContainer open(String owner) => ProviderContainer(
            overrides: [
              preferencesProvider.overrideWithValue(preferences),
              photoOwnerProvider.overrideWithValue(owner),
            ],
          );
      final first = open('one');
      await first.read(savePhotoScoreProvider)('painting', 90);
      await first.read(savePhotoScoreProvider)('painting', 75);
      first.dispose();
      final reopened = open('one');
      addTearDown(reopened.dispose);
      expect(reopened.read(photoScoresProvider), {'painting': 90});
      final other = open('two');
      addTearDown(other.dispose);
      expect(other.read(photoScoresProvider), isEmpty);
    },
  );
}
