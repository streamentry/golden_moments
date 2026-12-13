#version 460 core
// Pilot (exp/moments-live-scene): the beach layer. Every 6 s a thin sheet of
// water runs up the sand with a foam edge and slides back; the shallow water
// ripples. Rocks, the boat and dry sand stay still.
#include <flutter/runtime_effect.glsl>

uniform vec4 uDest;    // beach layer rect on screen: x, y, w, h
uniform float uTime;
uniform float uMotion; // 0 = still
uniform sampler2D uBeach;
uniform sampler2D uWater; // R: distance to waterline, G: ripples, B: bare sand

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
  vec4 w = texture(uWater, uv);
  float s = (w.r * 255.0 - 128.0) * 2.0; // canvas px, > 0 in the water
  float rip = w.g * m;

  // Ripples in the shallow water only.
  float w1 = sin(uv.y * 260.0 - t * 1.6 + sin(uv.x * 14.0 + t * 0.5) * 1.4);
  float n = noise(vec2(uv.x * 60.0, uv.y * 200.0 - t * 0.7)) - 0.5;
  vec2 d = vec2(w1 * 0.0013 + n * 0.0011, w1 * 0.0005) * rip;
  vec4 col = texture(uBeach, uv + d);

  // Wash: 3 s up the sand, 3 s back; the reach varies along the shore.
  float phase = 0.5 - 0.5 * cos(6.2831853 * t / 6.0);
  float along = noise(vec2(uv.x * 6.0 + uv.y * 4.0, t * 0.05));
  // Shorter run-up far away (top of the layer), longer close to us.
  float persp = mix(0.3, 1.0, smoothstep(0.1, 0.85, uv.y));
  float reach = (10.0 + 42.0 * phase) * (0.7 + 0.6 * along) * persp * m;
  float front = s + reach; // 0 at the edge of the running water
  // A thin, bright sheet of water over the sand, soft at both ends.
  // Water only runs over bare sand, never over the boat, rocks or flip-flops.
  float sand = smoothstep(4.0, -10.0, s) * w.b;
  float sheet = smoothstep(-8.0, 12.0, front) * sand;
  vec3 film = col.rgb * vec3(0.86, 0.94, 1.0) + vec3(0.07, 0.09, 0.11) * col.a;
  col.rgb = mix(col.rgb, film, sheet * 0.55);
  // Foam edge, broken up so it reads as lace, brightest as the wave tops out.
  float lace = noise(vec2(uv.x * 180.0, uv.y * 180.0 + t * 0.3));
  float foam = (1.0 - smoothstep(0.0, 9.0, abs(front))) *
               smoothstep(0.3, 0.7, lace) * (0.4 + 0.6 * phase) * sand * m;
  col.rgb = mix(col.rgb, vec3(1.0) * col.a, foam * 0.6);
  // Damp sand left behind as the water slides back, fading softly.
  float damp = smoothstep(0.0, 14.0, -s) * (1.0 - smoothstep(20.0, 90.0, -s));
  col.rgb *= 1.0 - damp * (1.0 - phase) * 0.06 * m;

  fragColor = col;
}
