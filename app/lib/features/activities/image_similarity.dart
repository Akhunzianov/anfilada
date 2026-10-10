import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

const comparisonSide = 24;

Future<Uint8List> imageSamples(ui.Image image) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawColor(const ui.Color(0xffffffff), ui.BlendMode.src);
  canvas.drawImageRect(
    image,
    ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    const ui.Rect.fromLTWH(0, 0, 24, 24),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  final resized = await picture.toImage(comparisonSide, comparisonSide);
  try {
    final bytes = await resized.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bytes == null) throw StateError('Image has no pixels');
    return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
  } finally {
    resized.dispose();
    picture.dispose();
  }
}

Future<ui.Image> decodeComparisonImage(Uint8List bytes) async {
  if (bytes.length > 20 * 1024 * 1024) {
    throw const FormatException('Image too large');
  }
  final codec = await ui.instantiateImageCodec(
    bytes,
    targetWidth: 768,
    allowUpscaling: false,
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

double imageSimilarity(Uint8List reference, Uint8List candidate) {
  if (reference.length != comparisonSide * comparisonSide * 4 ||
      candidate.length != reference.length) {
    throw ArgumentError('Expected 24 by 24 RGBA samples');
  }
  double difference = 0;
  double edges = 0;
  double candidateEdges = 0;
  for (var pixel = 0; pixel < comparisonSide * comparisonSide; pixel++) {
    for (var channel = 0; channel < 3; channel++) {
      final index = pixel * 4 + channel;
      difference += (reference[index] - candidate[index]).abs() / 255;
      if (pixel % comparisonSide > 0) {
        final originalEdge = reference[index] - reference[index - 4];
        final copiedEdge = candidate[index] - candidate[index - 4];
        edges += (originalEdge - copiedEdge).abs() / 510;
        candidateEdges += copiedEdge.abs();
      }
    }
  }
  if (candidateEdges < 100) return 0;
  final colorScore = 1 - difference / (comparisonSide * comparisonSide * 3);
  final structureScore =
      1 - edges / (comparisonSide * (comparisonSide - 1) * 3);
  return (100 *
          math.pow(colorScore.clamp(0, 1), 3) *
          math.pow(structureScore.clamp(0, 1), 2))
      .clamp(0, 100)
      .toDouble();
}
