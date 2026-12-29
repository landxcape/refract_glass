import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:refract_glass/src/refract_glass_theme.dart';

/// Lightweight Tier 2 superellipse container with optional sandblasted grain
/// and zero `BackdropFilter` or `FragmentShader` overhead.
///
/// Safe for scrolling list cards, form groups, rows, and nested chips. When
/// [grainStrength] is greater than `0`, tiles a single process-cached `64×64`
/// alpha-encoded noise PNG generated once from the same IGN + hash distribution
/// used by `RefractGlass`.
class GrainSurface extends StatelessWidget {
  /// Creates a list-safe [GrainSurface] with [Container]-like layout props.
  const GrainSurface({
    super.key,
    this.child,
    this.brightness,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.alignment,
    this.constraints,
    this.transform,
    this.transformAlignment,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.color,
    this.gradient,
    this.borderSide = BorderSide.none,
    this.grainStrength = 0.045,
    this.grainCellSize = 0.65,
    this.shadows,
  });

  /// Optional widget rendered inside the superellipse container.
  final Widget? child;

  /// Optional explicit [Brightness] used to derive the default surface [color]
  /// when both [color] and [gradient] are omitted.
  ///
  /// Defaults to [RefractGlassScope.brightnessOf].
  final Brightness? brightness;

  /// Fixed logical width (same semantics as [Container.width]).
  final double? width;

  /// Fixed logical height (same semantics as [Container.height]).
  final double? height;

  /// Empty space inscribed inside the decorated surface.
  final EdgeInsetsGeometry? padding;

  /// Empty space surrounding the decorated surface.
  final EdgeInsetsGeometry? margin;

  /// Aligns [child] within the surface (same semantics as [Container.alignment]).
  final AlignmentGeometry? alignment;

  /// Additional size constraints applied to the surface.
  final BoxConstraints? constraints;

  /// Transformation matrix applied around the entire widget.
  final Matrix4? transform;

  /// Alignment of the origin for [transform].
  final AlignmentGeometry? transformAlignment;

  /// Continuous squircle corner radius (`RoundedSuperellipseBorder`).
  final BorderRadius borderRadius;

  /// Solid surface color (ignored when [gradient] is provided).
  ///
  /// Defaults to a neutral light or dark surface derived from [brightness] /
  /// [RefractGlassScope.brightnessOf].
  final Color? color;

  /// Optional surface gradient (e.g. subtle top-lit sheen).
  final Gradient? gradient;

  /// Optional hairline border along the superellipse shape.
  final BorderSide borderSide;

  /// Optional sandblasted grain intensity (`0.0` disables noise overlay;
  /// clamped to `0.25`).
  final double grainStrength;

  /// Logical dp size of each noise cell (default `0.65`).
  final double grainCellSize;

  /// Optional outer box shadows.
  final List<BoxShadow>? shadows;

  static const int _tileSize = 64;
  static const Color _defaultLightSurface = Color(0xFFF5F7FA);
  static const Color _defaultDarkSurface = Color(0xFF1C1E22);

  static MemoryImage? _noiseProvider;
  static Future<void>? _loadFuture;
  static final ValueNotifier<int> _ready = ValueNotifier<int>(0);

  /// Optionally pre-generates and caches the tileable noise texture once at
  /// app startup.
  static Future<void> preload() {
    if (_noiseProvider != null) return Future<void>.value();
    return _loadFuture ??= _generateNoiseTexture();
  }

  static double _fract(double v) => v - v.floorToDouble();

  static double _hash21(double x, double y) {
    final px = _fract(x * 123.34);
    final py = _fract(y * 456.21);
    final d = px * (px + 45.32) + py * (py + 45.32);
    return _fract((px + d) * (py + d));
  }

  static Future<void> _generateNoiseTexture() async {
    final pixels = Uint8List(_tileSize * _tileSize * 4);
    for (var y = 0; y < _tileSize; y++) {
      for (var x = 0; x < _tileSize; x++) {
        final dot = x * 0.06711056 + y * 0.00583715;
        final ign = _fract(52.9829189 * _fract(dot));
        final fine = _hash21(x + 3.7, y + 9.1);
        final v = ign * 0.55 + fine * 0.45;
        final idx = (y * _tileSize + x) * 4;
        if (v >= 0.5) {
          pixels[idx] = 255;
          pixels[idx + 1] = 255;
          pixels[idx + 2] = 255;
          pixels[idx + 3] = ((v - 0.5) * 2.0 * 255.0).round().clamp(0, 255);
        } else {
          pixels[idx] = 0;
          pixels[idx + 1] = 0;
          pixels[idx + 2] = 0;
          pixels[idx + 3] = ((0.5 - v) * 2.0 * 255.0).round().clamp(0, 255);
        }
      }
    }

    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      _tileSize,
      _tileSize,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final image = await completer.future;
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) {
      _loadFuture = null;
      return;
    }
    _noiseProvider = MemoryImage(byteData.buffer.asUint8List());
    _ready.value++;
  }

  BoxConstraints? get _effectiveConstraints {
    if (width == null && height == null) return constraints;
    return constraints?.tighten(width: width, height: height) ??
        BoxConstraints.tightFor(width: width, height: height);
  }

  Widget _wrapLayout(Widget surface) {
    Widget current = surface;
    final boxConstraints = _effectiveConstraints;
    if (boxConstraints != null) {
      current = ConstrainedBox(constraints: boxConstraints, child: current);
    }
    if (margin != null) {
      current = Padding(padding: margin!, child: current);
    }
    if (transform != null) {
      current = Transform(
        transform: transform!,
        alignment: transformAlignment,
        child: current,
      );
    }
    return current;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveBrightness =
        brightness ?? RefractGlassScope.brightnessOf(context);
    final defaultColor = effectiveBrightness == Brightness.dark
        ? _defaultDarkSurface
        : _defaultLightSurface;
    final effectiveColor = gradient == null ? (color ?? defaultColor) : null;
    final showGrain = grainStrength > 0.001;
    if (showGrain && _noiseProvider == null) {
      preload();
    }

    Widget? content = child;
    if (alignment != null) {
      content = Align(alignment: alignment!, child: content);
    }
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    if (!showGrain) {
      return _wrapLayout(
        DecoratedBox(
          decoration: ShapeDecoration(
            color: effectiveColor,
            gradient: gradient,
            shape: RoundedSuperellipseBorder(
              borderRadius: borderRadius,
              side: borderSide,
            ),
            shadows: shadows,
          ),
          child: content,
        ),
      );
    }

    final cellDp = grainCellSize.clamp(0.25, 4.0);
    return _wrapLayout(
      ValueListenableBuilder<int>(
        valueListenable: _ready,
        builder: (context, _, innerChild) {
          final provider = _noiseProvider;
          return DecoratedBox(
            decoration: ShapeDecoration(
              color: effectiveColor,
              gradient: gradient,
              shape: RoundedSuperellipseBorder(
                borderRadius: borderRadius,
                side: borderSide,
              ),
              image: provider != null
                  ? DecorationImage(
                      image: provider,
                      repeat: ImageRepeat.repeat,
                      opacity: grainStrength.clamp(0.0, 0.25),
                      scale: 1.0 / cellDp,
                      filterQuality: FilterQuality.low,
                    )
                  : null,
              shadows: shadows,
            ),
            child: innerChild,
          );
        },
        child: content,
      ),
    );
  }
}
