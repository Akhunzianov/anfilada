#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uYaw;
uniform float uPitch;
uniform float uFieldOfView;
uniform float uCubeAtlas;
uniform float uFaceWidth;
uniform sampler2D uPanorama;
out vec4 fragColor;

void main() {
    const float pi = 3.141592653589793;
    vec2 screen = 2.0 * FlutterFragCoord().xy / uSize - 1.0;
    float tangent = tan(uFieldOfView * 0.5);
    vec3 ray = vec3(screen.x * uSize.x / uSize.y * tangent,
                    -screen.y * tangent, 1.0);
    vec3 tilted = vec3(ray.x,
                      ray.y * cos(uPitch) + ray.z * sin(uPitch),
                      ray.z * cos(uPitch) - ray.y * sin(uPitch));
    vec3 direction = normalize(vec3(
        tilted.x * cos(uYaw) + tilted.z * sin(uYaw),
        tilted.y,
        tilted.z * cos(uYaw) - tilted.x * sin(uYaw)));
    vec2 uv = vec2(fract(0.5 + atan(direction.x, direction.z) / (2.0 * pi)),
                   0.5 - asin(clamp(direction.y, -1.0, 1.0)) / pi);
    if (uCubeAtlas > 0.5) {
        vec3 a = abs(direction);
        float face;
        vec2 square;
        if (a.z >= a.x && a.z >= a.y) {
            if (direction.z > 0.0) {
                face = 0.0;
                square = vec2(direction.x, -direction.y) / a.z;
            } else {
                face = 2.0;
                square = vec2(-direction.x, -direction.y) / a.z;
            }
        } else if (a.x >= a.y) {
            if (direction.x > 0.0) {
                face = 1.0;
                square = vec2(-direction.z, -direction.y) / a.x;
            } else {
                face = 3.0;
                square = vec2(direction.z, -direction.y) / a.x;
            }
        } else if (direction.y > 0.0) {
            face = 4.0;
            square = vec2(direction.x, direction.z) / a.y;
        } else {
            face = 5.0;
            square = vec2(direction.x, -direction.z) / a.y;
        }
        float inset = 0.5 / uFaceWidth;
        vec2 localUV = clamp(square * 0.5 + 0.5, inset, 1.0 - inset);
        uv = vec2((face + localUV.x) / 6.0, localUV.y);
    }
    fragColor = texture(uPanorama, uv);
}
