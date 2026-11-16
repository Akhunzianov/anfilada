import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/story/presentation/story_panorama.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('home panorama decodes the shipped room image without a fake provider',
      () async {
    final content = await rootBundle.loadString('assets/content.json');
    final container = ProviderContainer(overrides: [
      bundledContentProvider
          .overrideWithValue(BundledContent.fromJsonString(content))
    ]);
    final subscription = container.listen(storyPanoramaProvider, (_, __) {});
    try {
      await container.read(storyDocumentProvider.future);
      final image = await container.read(storyPanoramaProvider.future);
      expect(image.width, 3072);
      expect(image.width, image.height * 6);
    } finally {
      subscription.close();
      container.dispose();
    }
  });
}
