import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../activities/image_similarity.dart';

import '../studio/application/studio_controller.dart';
import '../studio/domain/studio_document.dart';

final copyControllerProvider = AsyncNotifierProvider.autoDispose
    .family<CopyController, StudioDocument, String>(CopyController.new);

final copyReferenceRatioProvider =
    FutureProvider.autoDispose.family<double, String>((ref, asset) async {
  final bytes = await rootBundle.load(asset);
  final image = await decodeComparisonImage(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
  try {
    return image.width / image.height;
  } finally {
    image.dispose();
  }
});

class CopyController
    extends AutoDisposeFamilyAsyncNotifier<StudioDocument, String> {
  bool saving = false;

  @override
  Future<StudioDocument> build(String arg) async =>
      await ref.watch(studioStoreProvider).load('copy:$arg') ??
      StudioDocument.empty();

  Future<bool> change(List<StudioStroke> strokes) async {
    final current = state.valueOrNull;
    if (current == null || saving || strokes.length > 80) return false;
    saving = true;
    final store = ref.read(studioStoreProvider);
    final link = ref.keepAlive();
    final document = current.copyWith(strokes: strokes);
    state = AsyncData(document);
    try {
      await store.save('copy:$arg', document, draft: true);
      if (store != ref.read(studioStoreProvider)) return false;
      return true;
    } finally {
      saving = false;
      link.close();
    }
  }

  Future<bool> retry() async {
    final document = state.valueOrNull;
    return document == null ? false : change(document.strokes);
  }
}
