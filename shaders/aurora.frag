#version 320 es
#include <flutter/runtime_effect.glsl>

uniform float uWidth;
uniform float uHeight;
uniform float uTime;
uniform float uBands[32];
uniform vec4 uColorA;
uniform vec4 uColorB;

out vec4 fragColor;

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 uv = vec2(p.x / max(uWidth, 1.0), p.y / max(uHeight, 1.0));
  int band = int(clamp(floor(uv.x * 32.0), 0.0, 31.0));
  float amp = uBands[band];
  float y = 1.0 - uv.y;
  float wave = 0.5 + 0.5 * sin(uv.x * 9.0 + uTime * 0.9 + amp * 3.0);
  float crest = 0.08 + amp * 0.52 + wave * 0.05;
  float body = smoothstep(crest, crest - 0.20, y);
  float glow = exp(-abs(y - crest) * 9.0) * (0.20 + amp * 0.55);
  float rays = 0.5 + 0.5 * sin(uv.x * 40.0 + uTime * 1.3);
  vec3 col = mix(uColorA.rgb, uColorB.rgb, clamp(amp * 1.3, 0.0, 1.0));
  float alpha = (body * 0.13 + glow * 0.28 + rays * glow * 0.08) * uColorA.a;
  fragColor = vec4(col * alpha, alpha);
}
