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

  (double, double)? project(
      double directionYaw, double directionPitch, double width, double height) {
    final vx = math.sin(directionYaw) * math.cos(directionPitch);
    final vy = math.sin(directionPitch);
    final vz = math.cos(directionYaw) * math.cos(directionPitch);
    final x = vx * math.cos(yaw) - vz * math.sin(yaw);
    final forward = vx * math.sin(yaw) + vz * math.cos(yaw);
    final y = vy * math.cos(pitch) - forward * math.sin(pitch);
    final z = forward * math.cos(pitch) + vy * math.sin(pitch);
    if (z <= 0) return null;
    final tangent = math.tan(fieldOfView / 2);
    final screenX = width / 2 + x / (z * tangent) * height / 2;
    final screenY = height / 2 - y / (z * tangent) * height / 2;
    return screenX < 0 || screenX > width || screenY < 0 || screenY > height
        ? null
        : (screenX, screenY);
  }

  PanoramaCamera turn(double horizontal, double vertical) => PanoramaCamera(
      yaw: yaw + horizontal, pitch: pitch + vertical, fieldOfView: fieldOfView);

  PanoramaCamera zoom(double scale) =>
      PanoramaCamera(yaw: yaw, pitch: pitch, fieldOfView: fieldOfView / scale);
}
