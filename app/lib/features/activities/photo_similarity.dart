import 'dart:math' as math;
import 'dart:typed_data';

import 'image_similarity.dart';

// Local contrast reduces the effect of uneven museum lighting and white balance.
// This score describes visual matching, not a probability of correct attribution.
double photoSimilarity(Uint8List reference, Uint8List candidate) {
  if (reference.length != comparisonSide * comparisonSide * 4 ||
      candidate.length != reference.length) {
    throw ArgumentError('Expected 24 by 24 RGBA samples');
  }
  List<double> contrast(Uint8List samples) {
    final values = [
      for (var i = 0; i < comparisonSide * comparisonSide; i++)
        .299 * samples[i * 4] +
            .587 * samples[i * 4 + 1] +
            .114 * samples[i * 4 + 2]
    ];
    return [
      for (var y = 0; y < comparisonSide; y++)
        for (var x = 0; x < comparisonSide; x++)
          (() {
            var sum = 0.0;
            var count = 0;
            for (var dy = -2; dy <= 2; dy++) {
              for (var dx = -2; dx <= 2; dx++) {
                final xx = x + dx, yy = y + dy;
                if (xx >= 0 &&
                    xx < comparisonSide &&
                    yy >= 0 &&
                    yy < comparisonSide) {
                  sum += values[yy * comparisonSide + xx];
                  count++;
                }
              }
            }
            return values[y * comparisonSide + x] - sum / count;
          })()
    ];
  }

  final original = contrast(reference), photo = contrast(candidate);
  if (photo.fold<double>(0, (sum, value) => sum + value * value) < 100) {
    return 0;
  }
  var best = -1.0;
  for (var dy = -1; dy <= 1; dy++) {
    for (var dx = -1; dx <= 1; dx++) {
      var product = 0.0, originalEnergy = 0.0, photoEnergy = 0.0;
      for (var y = 2; y < comparisonSide - 2; y++) {
        for (var x = 2; x < comparisonSide - 2; x++) {
          final a = original[y * comparisonSide + x];
          final b = photo[(y + dy) * comparisonSide + x + dx];
          product += a * b;
          originalEnergy += a * a;
          photoEnergy += b * b;
        }
      }
      if (originalEnergy > 0 && photoEnergy > 0) {
        best =
            math.max(best, product / math.sqrt(originalEnergy * photoEnergy));
      }
    }
  }
  return (100 * best.clamp(0, 1)).toDouble();
}
