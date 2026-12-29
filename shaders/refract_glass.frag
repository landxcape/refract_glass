#include <flutter/runtime_effect.glsl>

// Uniform float index layout (keep strictly synced with lib/src/refract_glass.dart):
//   0..1   uSize            (vec2, auto-bound by Impeller ImageFilter.shader)
//   2..5   uCardRect        (vec4: x, y, width, height in top-down physical px)
//   6..9   uCornerRadii     (vec4: topLeft, topRight, bottomRight, bottomLeft px)
//   10     uBevelWidth      (float: physical px, clamped to [4*dpr, minDim*0.28])
//   11     uRefractStrength (float: physical px, clamped to [0, bevelW*0.90])
//   12     uDpr             (float: device pixel ratio >= 1.0)
//   13     uDispersion      (float: edge R/B chromatic dispersion, 0..0.25)
//   14     uGrainStrength   (float: sandblasted grain contrast, 0..0.15)
//   15     uGrainCellSize   (float: logical dp per grain cell, default 0.65)
//   16     uBaseOpacity     (float: tint opacity before grain modulation, 0..1)
//   17     uSpecularScale   (float: directional rim glint intensity, 0..1.5)
//   18     uVibrancy        (float: backdrop saturation multiplier, default 1.28)
//   19..20 uLightDir        (vec2: key light direction, default (-0.55, -0.83))
//   21..23 uTintRgb         (vec3: surface tint RGB, 0..1)
//   24..26 uSpecularRgb     (vec3: specular highlight RGB, 0..1)
//   27     uBlurRadius      (float: physical px for gated 5-tap blur; <= 0.05 disables)
uniform vec2 uSize;
uniform vec4 uCardRect;
uniform vec4 uCornerRadii;
uniform float uBevelWidth;
uniform float uRefractStrength;
uniform float uDpr;
uniform float uDispersion;
uniform float uGrainStrength;
uniform float uGrainCellSize;
uniform float uBaseOpacity;
uniform float uSpecularScale;
uniform float uVibrancy;
uniform vec2 uLightDir;
uniform vec3 uTintRgb;
uniform vec3 uSpecularRgb;
uniform float uBlurRadius;

uniform sampler2D uTexture;

out vec4 fragColor;

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float selectCornerRadius(vec2 p, vec4 radii) {
  vec2 pair = (p.y < 0.0) ? radii.xy : radii.wz;
  return (p.x < 0.0) ? pair.x : pair.y;
}

float sdSuperellipseRect(vec2 p, vec2 halfSize, vec4 radii) {
  // Per-corner superellipse SDF matching Flutter's RSuperellipse (n = 3.0).
  float maxAxis = min(halfSize.x, halfSize.y);
  float r = clamp(selectCornerRadius(p, radii), 0.0, maxAxis);
  float rs = min(r * 1.18, maxAxis);
  vec2 q = abs(p) - halfSize + vec2(rs);
  vec2 mq = max(q, 0.0);
  float cubeSum = mq.x * mq.x * mq.x + mq.y * mq.y * mq.y;
  float cornerDist = cubeSum > 0.0 ? pow(cubeSum, 1.0 / 3.0) : 0.0;
  return cornerDist + min(max(q.x, q.y), 0.0) - rs;
}

vec2 superellipseNormal(vec2 p, vec2 halfSize, vec4 radii) {
  vec2 e = vec2(1.0, 0.0);
  float dx = sdSuperellipseRect(p + e.xy, halfSize, radii) -
             sdSuperellipseRect(p - e.xy, halfSize, radii);
  float dy = sdSuperellipseRect(p + e.yx, halfSize, radii) -
             sdSuperellipseRect(p - e.yx, halfSize, radii);
  vec2 n = vec2(dx, dy);
  float len = length(n);
  return len > 0.0001 ? n / len : vec2(0.0, -1.0);
}

vec2 toSamplerUv(vec2 uv) {
  vec2 clamped = clamp(uv, vec2(0.001), vec2(0.999));
#ifdef IMPELLER_TARGET_OPENGLES
  clamped.y = 1.0 - clamped.y;
#endif
  return clamped;
}

vec3 sampleBackdrop(vec2 uv, vec2 invSize) {
  vec3 center = texture(uTexture, toSamplerUv(uv)).rgb;
  if (uBlurRadius <= 0.05) {
    return center;
  }
  vec2 d = vec2(uBlurRadius * 0.70710678) * invSize;
  vec3 sum = center * 0.36;
  sum += texture(uTexture, toSamplerUv(uv + vec2(d.x, d.y))).rgb * 0.16;
  sum += texture(uTexture, toSamplerUv(uv + vec2(-d.x, d.y))).rgb * 0.16;
  sum += texture(uTexture, toSamplerUv(uv + vec2(d.x, -d.y))).rgb * 0.16;
  sum += texture(uTexture, toSamplerUv(uv + vec2(-d.x, -d.y))).rgb * 0.16;
  return sum;
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
#ifdef IMPELLER_TARGET_OPENGLES
  vec2 localPx = vec2(frag.x, uSize.y - frag.y);
#else
  vec2 localPx = frag;
#endif

  vec2 invSize = 1.0 / max(uSize, vec2(1.0));
  vec2 screenUv = localPx * invSize;

  vec2 cardOrigin = uCardRect.xy;
  vec2 cardSize = max(uCardRect.zw, vec2(1.0));
  vec2 halfSize = cardSize * 0.5;
  vec2 cardCenter = cardOrigin + halfSize;
  vec2 p = localPx - cardCenter;
  float minDim = max(min(cardSize.x, cardSize.y), 1.0);

  float dist = sdSuperellipseRect(p, halfSize, uCornerRadii);
  float insideDist = max(-dist, 0.0);
  vec2 n = superellipseNormal(p, halfSize, uCornerRadii);

  // Clamp bevel & refraction relative to the shortest axis so narrow bars stay crisp.
  float dpr = max(uDpr, 1.0);
  float bevelW = clamp(uBevelWidth, 4.0 * dpr, minDim * 0.28);
  float refractW = min(max(uRefractStrength, 0.0), bevelW * 0.90);
  float t = clamp(1.0 - insideDist / bevelW, 0.0, 1.0);
  float edgeBand = t * t * (3.0 - 2.0 * t);

  // Optical liquid bevel bend: curved lip without center smear.
  float bendSlope = pow(t, 2.0) * 0.65 + pow(t, 3.4) * 1.15;
  vec2 rimOffsetPx = -n * (bendSlope * refractW);
  vec2 sampleUv = screenUv + rimOffsetPx * invSize;

  // DPI-normalized card-locked sandblasted grain (zero loops/sin/textures).
  float cellPx = max(uGrainCellSize * dpr, 1.0);
  vec2 grainCell = floor(p / cellPx);
  float ign = fract(52.9829189 * fract(dot(grainCell, vec2(0.06711056, 0.00583715))));
  float fineHash = hash21(grainCell + vec2(3.7, 9.1));
  float grainCentered = mix(ign, fineHash, 0.45) - 0.5;

  // Backdrop sample (single tap when uBlurRadius <= 0.05; 5-tap cross blur otherwise).
  vec3 base = sampleBackdrop(sampleUv, invSize);

  // Optical chromatic dispersion strictly on the curved bevel rim.
  if (edgeBand > 0.05 && uDispersion > 0.001) {
    vec2 dispUv = (-n * bendSlope * refractW * uDispersion) * invSize;
    float rCh = texture(uTexture, toSamplerUv(sampleUv + dispUv)).r;
    float bCh = texture(uTexture, toSamplerUv(sampleUv - dispUv)).b;
    base = mix(base, vec3(rCh, base.g, bCh), edgeBand);
  }

  // Light rim sample strictly for environment-reactive edge glint.
  float lip = smoothstep(0.86, 1.0, t);
  vec2 envUv = screenUv + n * (bevelW * 0.25) * invSize;
  vec3 lipEnv = texture(uTexture, toSamplerUv(envUv)).rgb;
  base = mix(base, lipEnv, lip * lip * 0.08);

  // Subtle vibrancy boost keeps refracted colors alive beneath glass tint.
  float baseLum = dot(base, vec3(0.299, 0.587, 0.114));
  base = clamp(mix(vec3(baseLum), base, uVibrancy), 0.0, 1.0);

  // Theme-driven glass tint modulated by optional sandblasted grain.
  float tintOpacity = clamp(uBaseOpacity + grainCentered * (uGrainStrength * 2.2), 0.04, 0.88);
  vec3 color = mix(base, uTintRgb, tintOpacity);

  // Directional Fresnel rim (key light + softer opposite bounce).
  float insideMask = 1.0 - smoothstep(0.0, 0.6 * dpr, dist);
  float lipLum = dot(lipEnv, vec3(0.299, 0.587, 0.114));
  float reflectedEnergy = smoothstep(0.03, 0.48, lipLum);
  float outerEdge = smoothstep(1.6 * dpr, 0.0, insideDist) * insideMask;
  float lightLen = length(uLightDir);
  vec2 lightDir = lightLen > 0.0001 ? uLightDir / lightLen : vec2(-0.55, -0.83);
  float keyLight = pow(max(dot(n, lightDir), 0.0), 1.8);
  float bounceLight = pow(max(dot(n, -lightDir), 0.0), 2.2) * 0.42;
  float dirFactor = 0.28 + keyLight + bounceLight;
  color *= 1.0 - outerEdge * 0.06;

  vec3 envHighlight = mix(lipEnv, uSpecularRgb, 0.36);
  vec3 specLayer = clamp(
    envHighlight * outerEdge * dirFactor * (0.12 + reflectedEnergy * 0.86) * uSpecularScale,
    0.0,
    1.0
  );
  color = 1.0 - (1.0 - color) * (1.0 - specLayer);

  // Tactile sandblasted grain calibrated to read cleanly on high-DPI displays.
  color += grainCentered * uGrainStrength;

  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
