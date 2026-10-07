import 'dart:math' as math;

import 'package:anfilada/features/battles/territory/panorama/panorama_camera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('camera wraps longitude and clamps pitch and zoom', () {
    final camera = PanoramaCamera(yaw: 7 * math.pi, pitch: 4, fieldOfView: 8);
    expect(camera.yaw, closeTo(math.pi, 0.000001));
    expect(camera.pitch, lessThan(math.pi / 2));
    expect(camera.fieldOfView, closeTo(100 * math.pi / 180, 0.000001));
    expect(camera.zoom(100).fieldOfView, closeTo(35 * math.pi / 180, 0.000001));
  });

  test('turning wraps continuously and leaves the old view unchanged', () {
    final start = PanoramaCamera(yaw: 0.1, pitch: 0.2);
    final turned = start.turn(-0.2, 0.3);
    expect(turned.yaw, closeTo(2 * math.pi - 0.1, 0.000001));
    expect(turned.pitch, closeTo(0.5, 0.000001));
    expect(start.yaw, 0.1);
    expect(start.pitch, 0.2);
    expect(turned.turn(2 * math.pi, 0).yaw, closeTo(turned.yaw, 0.000001));
  });

  test('pinch zoom preserves heading and can be reversed before the limit', () {
    final start = PanoramaCamera(yaw: 1, pitch: -0.2);
    final zoomed = start.zoom(1.2);
    expect(zoomed.fieldOfView, lessThan(start.fieldOfView));
    expect(zoomed.yaw, start.yaw);
    expect(zoomed.pitch, start.pitch);
    expect(
        zoomed.zoom(1 / 1.2).fieldOfView, closeTo(start.fieldOfView, 0.000001));
  });
}
