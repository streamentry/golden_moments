#version 460 core
// Pilot (exp/moments-live-scene): the sea layer only. Gentle ripples that
// grow toward the viewer and soft glints on bright water. Every other layer
// moves as a whole piece or bends on a mesh in Dart; nothing else is warped.
#include <flutter/runtime_effect.glsl>

uniform vec4 uDest;   // sea layer rect on screen: x, y, w, h
uniform float uTime;
uniform float uMotion; // 0 = still (Reduce Motion or "Still")
uniform sampler2D uSea;

out vec4 fragColor;

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x),
             mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void main() {
  vec2 uv = (FlutterFragCoord().xy - uDest.xy) / uDest.zw;
  float m = uMotion;
  float t = uTime;
  // 0 at the horizon, 1 at the bottom of the layer.
  float near = clamp(uv.y, 0.0, 1.0);
  float amp = (0.15 + 0.85 * near * near) * m;

  // Ripples: two slow wave trains plus a little noise, mostly horizontal.
  float w1 = sin(uv.y * 210.0 - t * 1.3 + sin(uv.x * 9.0 + t * 0.4) * 1.5);
  float w2 = sin(uv.y * 130.0 + uv.x * 25.0 - t * 0.9);
  float n = noise(vec2(uv.x * 40.0, uv.y * 160.0 - t * 0.6)) - 0.5;
  vec2 d = vec2((w1 * 0.6 + w2 * 0.4) * 0.0016 + n * 0.0012,
                (w1 * 0.5) * 0.0007) * amp;
  vec4 col = texture(uSea, uv + d);

  // Glints: stretched noise in two layers drifting apart.
  float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
  float g1 = noise(vec2(uv.x * 140.0 + t * 0.30, uv.y * 520.0 - t * 0.8));
  float g2 = noise(vec2(uv.x * 190.0 - t * 0.22, uv.y * 700.0 + t * 0.6) + 17.0);
  float g = smoothstep(0.74, 0.97, g1 * g2 * 1.6);
  col.rgb += g * 0.28 * smoothstep(0.55, 0.9, lum) * (0.35 + near) * m * col.a;

  fragColor = col;
}
