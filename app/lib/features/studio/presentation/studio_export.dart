import 'dart:typed_data';
import 'dart:ui' as ui;

import '../domain/studio_catalog.dart';
import '../domain/studio_document.dart';
import 'studio_painter.dart';

Future<Uint8List> renderStudioPng(
    StudioDocument document, StudioPalette palette) async {
  final recorder = ui.PictureRecorder();
  StudioPainter(document: document, palette: palette)
      .paint(ui.Canvas(recorder), const ui.Size(1600, 1200));
  final picture = recorder.endRecording();
  final image = await picture.toImage(1600, 1200);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('PNG unavailable');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}
