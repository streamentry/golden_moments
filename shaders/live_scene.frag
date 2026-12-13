#version 460 core

// Live scene (pilot, seaside-bay). One pass over the painted scene:
// depth parallax, wind on leaves and flowers, ripples and glints on the sea,
// drifting sky and mist, a wave that washes up the sand every 6 seconds, and
// a slow warm breathing of the light. Every keyed period divides 24 seconds.

#include <flutter/runtime_effect.glsl>

uniform vec4 uDest;   // where the image is drawn: x, y, w, h (logical px)
uniform float uTime;  // seconds
uniform vec2 uCam;    // camera drift in uv units
uniform float uMotion; // 0 still .. 1 full

uniform sampler2D uBase; // scene without the dolphin and the buoy
uniform sampler2D uFx;   // R water, G wind, B sky (1) / mist (~0.43)
uniform sampler2D uAux;  // R waterline band (0.5 = edge), G depth

out vec4 fragColor;

const float TAU = 6.2831853;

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
  vec2 uv0 = (FlutterFragCoord().xy - uDest.xy) / uDest.zw;
  float t = uTime;
  float m = uMotion;

  // Parallax: near things slide further than far things.
  float depth = texture(uAux, uv0).g;
  vec2 uv = uv0 + uCam * (depth - 0.35) * m;

  vec3 fx = texture(uFx, uv).rgb;
  float water = fx.r;
  float wind = fx.g;
  float sky = smoothstep(0.6, 0.9, fx.b);
  float mist = smoothstep(0.15, 0.45, fx.b) * (1.0 - sky);

  // Wind: a slow gust envelope (12 s) over a 4 s sway, plus flutter.
  float gust = 0.55 + 0.45 * sin(TAU * t / 12.0);
  float sway = sin(TAU * t / 4.0 + uv.y * 14.0 + uv.x * 5.0) * 0.65
             + sin(TAU * t / 3.0 + uv.y * 37.0) * 0.35;
  uv.x += wind * sway * gust * 0.0028 * m;
  uv.y += wind * sin(TAU * t / 2.0 + uv.x * 40.0) * 0.0007 * m;

  // Sea: ripples grow toward the viewer.
  float near = smoothstep(0.27, 0.75, uv.y);
  float rip = sin(uv.y * 380.0 - t * 2.4 + sin(uv.x * 26.0 + t * 0.6) * 2.2);
  uv.x += water * rip * 0.0011 * (0.35 + near) * m;
  uv.y += water * sin(uv.x * 110.0 + t * 1.7) * 0.0005 * (0.35 + near) * m;

  // Sky drifts and breathes; the mist slides along the headland.
  uv.x += sky * (sin(TAU * t / 24.0) * 0.006 + (noise(uv * 6.0 + t * 0.05) - 0.5) * 0.004) * m;
  uv.x += mist * sin(TAU * t / 24.0 + 1.3) * 0.010 * m;

  vec4 col = texture(uBase, uv);

  // Mist thickens and thins.
  float mistN = noise(vec2(uv.x * 9.0 - t * 0.06, uv.y * 22.0));
  col.rgb = mix(col.rgb, vec3(0.93, 0.94, 0.95), mist * mistN * 0.22 * m);

  // Glints on the sea, only on bright water.
  float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
  // Glints: stretched value noise, two layers drifting apart, so they
  // twinkle without any regular pattern.
  float g1 = noise(vec2(uv.x * 150.0 + t * 0.35, uv.y * 640.0 - t * 0.9));
  float g2 = noise(vec2(uv.x * 210.0 - t * 0.25, uv.y * 800.0 + t * 0.7) + 17.0);
  float g = smoothstep(0.72, 0.97, g1 * g2 * 1.6);
  col.rgb += water * g * 0.32 * smoothstep(0.55, 0.9, lum) * (0.4 + near) * m;

  // The wave washing up the sand: 3 s in, 3 s out.
  float s = (texture(uAux, uv0).r - 0.5) * 2.0; // -1 sand .. 0 edge .. 1 sea
  float p = fract(t / 6.0);
  float rise = p < 0.5 ? sin(p * 3.14159265) : 1.0;
  float fall = p < 0.5 ? 0.0 : smoothstep(0.5, 1.0, p);
  float front = mix(0.25, -0.55, rise * (1.0 - fall));
  float band = 1.0 - smoothstep(0.35, 0.7, abs(s)); // only near the edge
  float sheet = smoothstep(front - 0.03, front + 0.06, s) * band * (1.0 - smoothstep(0.0, 0.25, s));
  float drain = 1.0 - fall * 0.8;
  col.rgb = mix(col.rgb, col.rgb * 0.9 + vec3(0.05, 0.08, 0.10), 0.5 * sheet * drain * m);
  float foamN = noise(vec2(uv.x * 140.0, uv.y * 140.0 + t * 0.4));
  float foam = exp(-pow((s - front) / 0.045, 2.0)) * band * smoothstep(0.35, 0.8, foamN);
  col.rgb += vec3(0.30) * foam * drain * m;

  // Warm light breathing over 24 s.
  col.rgb *= 1.0 + 0.022 * sin(TAU * t / 24.0) * m;

  fragColor = vec4(col.rgb, 1.0);
}
