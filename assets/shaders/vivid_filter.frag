#version 300 es
precision mediump float;

layout(location = 0) uniform vec2 uSize;
layout(location = 1) uniform float uSaturation;
layout(location = 2) uniform float uBrightness; // -1..1
layout(location = 3) uniform float uContrast;   // 0..2

out vec4 fragColor;

vec3 applySaturation(vec3 color, float s) {
  const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
  float gray = dot(color, luma);
  return mix(vec3(gray), color, s);
}

vec3 applyContrast(vec3 color, float c) {
  return (color - 0.5) * c + 0.5;
}

vec3 applyBrightness(vec3 color, float b) {
  return color + vec3(b);
}

void main() {
  vec2 uv = gl_FragCoord.xy / uSize.xy;
  vec3 col = vec3(uv.x, uv.y, 1.0 - uv.x);

  col = applySaturation(col, uSaturation);
  col = applyContrast(col, uContrast);
  col = applyBrightness(col, uBrightness);

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}

