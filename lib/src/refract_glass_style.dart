import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

/// Immutable optical configuration for `RefractGlass`.
///
/// Use the built-in preset factories ([RefractGlassStyle.fromBrightness],
/// [RefractGlassStyle.narrowBar], [RefractGlassStyle.sheet]) or customize
/// individual optical parameters via [copyWith].
@immutable
class RefractGlassStyle {
  /// Creates a custom [RefractGlassStyle].
  const RefractGlassStyle({
    required this.tintColor,
    required this.specularColor,
    required this.baseOpacity,
    required this.bevelWidth,
    required this.refractStrength,
    required this.blurRadius,
    required this.dispersion,
    required this.grainStrength,
    required this.specularScale,
    required this.shadows,
    required this.borderRadius,
    this.grainCellSize = defaultGrainCellSize,
    this.vibrancy = defaultVibrancy,
    this.lightDirection = defaultLightDirection,
    this.filterQuality = FilterQuality.medium,
  });

  /// Default logical dp size of each sandblasted grain cell.
  static const double defaultGrainCellSize = 0.65;

  /// Default backdrop saturation multiplier beneath the glass tint.
  static const double defaultVibrancy = 1.28;

  /// Default directional key-light vector for the Fresnel rim highlight.
  static const Offset defaultLightDirection = Offset(-0.55, -0.83);

  /// Surface tint color blended over the refracted backdrop.
  final Color tintColor;

  /// Highlight color mixed into the environment-reactive bevel glint.
  final Color specularColor;

  /// Base opacity (`0.0`–`1.0`) of [tintColor] before grain modulation.
  final double baseOpacity;

  /// Inward distance (logical dp) over which the edge curves and refracts.
  ///
  /// Automatically clamped inside the shader to `[4.0, min(width, height) * 0.28]`
  /// so narrow bars and pills keep a crisp, tight rim.
  final double bevelWidth;

  /// Inward refraction pull magnitude (logical dp) inside [bevelWidth].
  ///
  /// Automatically clamped inside the shader to `bevelWidth * 0.90` to prevent
  /// corner folding.
  final double refractStrength;

  /// Single-pass 5-tap backdrop blur radius (logical dp).
  ///
  /// Values `<= 0.05` disable blur completely with zero extra texture taps.
  /// Keep subtle (`1.0`–`3.0`) on narrow chrome to soften background edges.
  final double blurRadius;

  /// Chromatic aberration factor (`0.0` disables R/B dispersion on the bevel).
  final double dispersion;

  /// Optional card-locked sandblasted grain contrast (`0.0` disables grain).
  ///
  /// Uses a DPI-normalized cell blending Interleaved Gradient Noise with a
  /// fast hash (zero loops, zero `sin()`, zero textures).
  final double grainStrength;

  /// Logical dp size of each sandblasted grain cell (default `0.65`).
  final double grainCellSize;

  /// Intensity multiplier for the environment-reactive directional edge glint.
  final double specularScale;

  /// Saturation multiplier applied to the refracted backdrop (default `1.28`).
  final double vibrancy;

  /// Key light direction vector for the directional Fresnel rim highlight.
  final Offset lightDirection;

  /// Sampling quality passed to `ImageFilter.shader`.
  final FilterQuality filterQuality;

  /// Outer elevation shadows drawn beneath the superellipse shape.
  final List<BoxShadow> shadows;

  /// Per-corner radius rendered with continuous superellipse (`RSuperellipse`)
  /// geometry matched by the shader's per-corner SDF.
  final BorderRadius borderRadius;

  /// Balanced preset for large focal surfaces (hero cards, floating panels).
  factory RefractGlassStyle.fromBrightness(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return RefractGlassStyle(
      tintColor: isDark ? const Color(0xFF383B42) : const Color(0xFFF5F7FA),
      specularColor: const Color(0xFFFFFFFF),
      baseOpacity: isDark ? 0.24 : 0.30,
      bevelWidth: 18.0,
      refractStrength: 12.0,
      blurRadius: 0.0,
      dispersion: 0.16,
      grainStrength: isDark ? 0.072 : 0.048,
      grainCellSize: defaultGrainCellSize,
      specularScale: isDark ? 0.62 : 0.88,
      vibrancy: defaultVibrancy,
      lightDirection: defaultLightDirection,
      filterQuality: FilterQuality.medium,
      borderRadius: const BorderRadius.all(Radius.circular(24)),
      shadows: [
        BoxShadow(
          color: isDark ? const Color(0x99000000) : const Color(0x241B2A38),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }

  /// Tight-bevel preset tuned for narrow floating bars (dock, top bar, pills).
  factory RefractGlassStyle.narrowBar(Brightness brightness) {
    final base = RefractGlassStyle.fromBrightness(brightness);
    final isDark = brightness == Brightness.dark;
    return base.copyWith(
      baseOpacity: isDark ? 0.40 : 0.48,
      bevelWidth: 13.0,
      refractStrength: 7.5,
      blurRadius: 0.0,
      dispersion: 0.16,
      grainStrength: isDark ? 0.068 : 0.044,
      specularScale: isDark ? 0.62 : 0.88,
    );
  }

  /// Higher-opacity preset tuned for modal sheets and detail drawers.
  factory RefractGlassStyle.sheet(Brightness brightness) {
    final base = RefractGlassStyle.fromBrightness(brightness);
    final isDark = brightness == Brightness.dark;
    return base.copyWith(
      baseOpacity: isDark ? 0.44 : 0.54,
      bevelWidth: 16.0,
      refractStrength: 10.5,
      blurRadius: 0.0,
      dispersion: 0.14,
      grainStrength: isDark ? 0.060 : 0.040,
    );
  }

  /// Returns a higher-opacity, higher-contrast variant for accessibility.
  RefractGlassStyle withHighContrast(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return copyWith(
      baseOpacity: (baseOpacity + 0.28).clamp(0.0, 0.88),
      specularScale: (specularScale + 0.25).clamp(0.0, 1.25),
      tintColor: isDark ? const Color(0xFF1F2227) : const Color(0xFFFFFFFF),
    );
  }

  /// Returns a copy of this style with any provided fields replaced.
  RefractGlassStyle copyWith({
    Color? tintColor,
    Color? specularColor,
    double? baseOpacity,
    double? bevelWidth,
    double? refractStrength,
    double? blurRadius,
    double? dispersion,
    double? grainStrength,
    double? grainCellSize,
    double? specularScale,
    double? vibrancy,
    Offset? lightDirection,
    FilterQuality? filterQuality,
    List<BoxShadow>? shadows,
    BorderRadius? borderRadius,
  }) {
    return RefractGlassStyle(
      tintColor: tintColor ?? this.tintColor,
      specularColor: specularColor ?? this.specularColor,
      baseOpacity: baseOpacity ?? this.baseOpacity,
      bevelWidth: bevelWidth ?? this.bevelWidth,
      refractStrength: refractStrength ?? this.refractStrength,
      blurRadius: blurRadius ?? this.blurRadius,
      dispersion: dispersion ?? this.dispersion,
      grainStrength: grainStrength ?? this.grainStrength,
      grainCellSize: grainCellSize ?? this.grainCellSize,
      specularScale: specularScale ?? this.specularScale,
      vibrancy: vibrancy ?? this.vibrancy,
      lightDirection: lightDirection ?? this.lightDirection,
      filterQuality: filterQuality ?? this.filterQuality,
      shadows: shadows ?? this.shadows,
      borderRadius: borderRadius ?? this.borderRadius,
    );
  }

  /// Linearly interpolates between two [RefractGlassStyle] instances.
  static RefractGlassStyle lerp(
    RefractGlassStyle a,
    RefractGlassStyle b,
    double t,
  ) {
    return RefractGlassStyle(
      tintColor: Color.lerp(a.tintColor, b.tintColor, t) ?? a.tintColor,
      specularColor:
          Color.lerp(a.specularColor, b.specularColor, t) ?? a.specularColor,
      baseOpacity: lerpDouble(a.baseOpacity, b.baseOpacity, t) ?? a.baseOpacity,
      bevelWidth: lerpDouble(a.bevelWidth, b.bevelWidth, t) ?? a.bevelWidth,
      refractStrength:
          lerpDouble(a.refractStrength, b.refractStrength, t) ??
          a.refractStrength,
      blurRadius: lerpDouble(a.blurRadius, b.blurRadius, t) ?? a.blurRadius,
      dispersion: lerpDouble(a.dispersion, b.dispersion, t) ?? a.dispersion,
      grainStrength:
          lerpDouble(a.grainStrength, b.grainStrength, t) ?? a.grainStrength,
      grainCellSize:
          lerpDouble(a.grainCellSize, b.grainCellSize, t) ?? a.grainCellSize,
      specularScale:
          lerpDouble(a.specularScale, b.specularScale, t) ?? a.specularScale,
      vibrancy: lerpDouble(a.vibrancy, b.vibrancy, t) ?? a.vibrancy,
      lightDirection:
          Offset.lerp(a.lightDirection, b.lightDirection, t) ??
          a.lightDirection,
      filterQuality: t < 0.5 ? a.filterQuality : b.filterQuality,
      shadows: BoxShadow.lerpList(a.shadows, b.shadows, t) ?? a.shadows,
      borderRadius:
          BorderRadius.lerp(a.borderRadius, b.borderRadius, t) ??
          a.borderRadius,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RefractGlassStyle &&
        other.tintColor == tintColor &&
        other.specularColor == specularColor &&
        other.baseOpacity == baseOpacity &&
        other.bevelWidth == bevelWidth &&
        other.refractStrength == refractStrength &&
        other.blurRadius == blurRadius &&
        other.dispersion == dispersion &&
        other.grainStrength == grainStrength &&
        other.grainCellSize == grainCellSize &&
        other.specularScale == specularScale &&
        other.vibrancy == vibrancy &&
        other.lightDirection == lightDirection &&
        other.filterQuality == filterQuality &&
        listEquals(other.shadows, shadows) &&
        other.borderRadius == borderRadius;
  }

  @override
  int get hashCode => Object.hash(
    tintColor,
    specularColor,
    baseOpacity,
    bevelWidth,
    refractStrength,
    blurRadius,
    dispersion,
    grainStrength,
    grainCellSize,
    specularScale,
    vibrancy,
    lightDirection,
    filterQuality,
    Object.hashAll(shadows),
    borderRadius,
  );
}
