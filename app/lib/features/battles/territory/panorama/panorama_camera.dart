import 'dart:math' as math;

class PanoramaCamera {
  PanoramaCamera({double yaw = 0, double pitch = 0, double? fieldOfView})
      : yaw = yaw % (2 * math.pi),
        pitch = pitch.clamp(-math.pi * 0.49, math.pi * 0.49),
        fieldOfView = (fieldOfView ?? 75 * math.pi / 180)
            .clamp(35 * math.pi / 180, 100 * math.pi / 180);

  final double yaw;
  final double pitch;
  final double fieldOfView;

  PanoramaCamera turn(double horizontal, double vertical) => PanoramaCamera(
      yaw: yaw + horizontal, pitch: pitch + vertical, fieldOfView: fieldOfView);

  PanoramaCamera zoom(double scale) =>
      PanoramaCamera(yaw: yaw, pitch: pitch, fieldOfView: fieldOfView / scale);
}
