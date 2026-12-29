import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:refract_glass/src/refract_glass_style.dart';
import 'package:refract_glass/src/refract_glass_theme.dart';

enum _RefractGlassRole { hero, chrome, sheet }

/// Drop-in Tier 1 refractive glass container powered by a single-pass Impeller
/// GLSL [ui.ImageFilter.shader].
///
/// Mirrors [Container]'s layout parameters (`child`, `width`, `height`,
/// `padding`, `margin`, `alignment`, `constraints`, `transform`,
/// `transformAlignment`) while grouping all optical controls into a single
/// [RefractGlassStyle] configuration object.
///
/// ### Zero-setup defaults
/// - Framework-agnostic (`package:flutter/widgets.dart`): works identically
///   with `material_ui`, legacy `flutter/material.dart`, `cupertino`, and
///   custom widget trees.
/// - Resolves presets from the nearest [RefractGlassScope], or derives
///   defaults automatically from [brightness] /
///   [MediaQuery.platformBrightnessOf].
/// - Loads its bundled shader lazily and renders a matching painted
///   [RoundedSuperellipseBorder] fallback until ready (and on Skia, web,
///   software renderers, or widget tests).
///
/// ### Performance guardrails
/// - Strictly for **1–3 floating surfaces per screen** (hero cards, floating
///   chrome, modal sheets).
/// - **Never** place inside scrolling list items (each backdrop filter copies
///   the composited layer behind it). Use `GrainSurface` for lists and cards.
/// - **Never** nest one [RefractGlass] inside another.
class RefractGlass extends StatefulWidget {
  /// Creates a [RefractGlass] surface using the `hero` role preset by default.
  const RefractGlass({
    super.key,
    this.child,
    this.style,
    this.brightness,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.alignment,
    this.constraints,
    this.transform,
    this.transformAlignment,
    this.borderRadius,
    this.color,
    this.showShadow = true,
  }) : _role = _RefractGlassRole.hero;

  /// Creates a [RefractGlass] surface styled with [RefractGlassTheme.hero].
  const RefractGlass.hero({
    super.key,
    this.child,
    this.style,
    this.brightness,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.alignment,
    this.constraints,
    this.transform,
    this.transformAlignment,
    this.borderRadius,
    this.color,
    this.showShadow = true,
  }) : _role = _RefractGlassRole.hero;

  /// Creates a [RefractGlass] surface styled with [RefractGlassTheme.chrome]
  /// (tuned for narrow floating bars, docks, and pills).
  const RefractGlass.chrome({
    super.key,
    this.child,
    this.style,
    this.brightness,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.alignment,
    this.constraints,
    this.transform,
    this.transformAlignment,
    this.borderRadius,
    this.color,
    this.showShadow = true,
  }) : _role = _RefractGlassRole.chrome;

  /// Creates a [RefractGlass] surface styled with [RefractGlassTheme.sheet]
  /// (higher-opacity preset tuned for modal sheets and drawers).
  const RefractGlass.sheet({
    super.key,
    this.child,
    this.style,
    this.brightness,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.alignment,
    this.constraints,
    this.transform,
    this.transformAlignment,
    this.borderRadius,
    this.color,
    this.showShadow = true,
  }) : _role = _RefractGlassRole.sheet;

  /// Bundled GLSL fragment shader asset path.
  static const String shaderAsset =
      'packages/refract_glass/shaders/refract_glass.frag';

  static ui.FragmentProgram? _cachedProgram;
  static Future<ui.FragmentProgram>? _programLoad;

  /// Optionally preloads and caches the fragment shader so the first painted
  /// frame renders refractive glass immediately without flashing the fallback.
  static Future<void> preload() async {
    if (!ui.ImageFilter.isShaderFilterSupported) return;
    if (_cachedProgram != null) return;
    try {
      final load = _programLoad ??= ui.FragmentProgram.fromAsset(shaderAsset);
      _cachedProgram = await load;
    } catch (_) {
      _programLoad = null;
    }
  }

  /// Optional widget rendered inside the glass surface.
  final Widget? child;

  /// Optical configuration overriding the role preset from [RefractGlassTheme].
  final RefractGlassStyle? style;

  /// Optional explicit [Brightness] override for this surface.
  ///
  /// Defaults to [RefractGlassScope.brightnessOf] (which falls back to
  /// [MediaQuery.platformBrightnessOf]).
  final Brightness? brightness;

  /// Fixed logical width of the glass surface (same semantics as [Container.width]).
  final double? width;

  /// Fixed logical height of the glass surface (same semantics as [Container.height]).
  final double? height;

  /// Empty space inscribed inside the clipped glass surface.
  final EdgeInsetsGeometry? padding;

  /// Empty space surrounding the glass surface and its outer shadow.
  final EdgeInsetsGeometry? margin;

  /// Aligns [child] within the glass surface (same semantics as [Container.alignment]).
  final AlignmentGeometry? alignment;

  /// Additional size constraints applied to the glass surface.
  final BoxConstraints? constraints;

  /// Transformation matrix applied around the entire widget.
  final Matrix4? transform;

  /// Alignment of the origin for [transform].
  final AlignmentGeometry? transformAlignment;

  /// Convenience override for [RefractGlassStyle.borderRadius].
  final BorderRadius? borderRadius;

  /// Convenience override for [RefractGlassStyle.tintColor], preserving
  /// [RefractGlassStyle.baseOpacity] translucency.
  final Color? color;

  /// Whether to paint [RefractGlassStyle.shadows] beneath the surface.
  final bool showShadow;

  final _RefractGlassRole _role;

  @override
  State<RefractGlass> createState() => _RefractGlassState();
}

class _RefractGlassState extends State<RefractGlass> {
  ui.FragmentShader? _shader;
  final GlobalKey _backdropKey = GlobalKey();
  final List<ScrollPosition> _scrollPositions = <ScrollPosition>[];

  @override
  void initState() {
    super.initState();
    _initShader();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attachScrollListeners();
  }

  @override
  void reassemble() {
    super.reassemble();
    // Refresh shader program cache on hot reload so shader edits take effect.
    RefractGlass._cachedProgram = null;
    RefractGlass._programLoad = null;
    _shader?.dispose();
    _shader = null;
    _initShader();
  }

  void _attachScrollListeners() {
    _detachScrollListeners();
    context.visitAncestorElements((element) {
      if (element is StatefulElement && element.state is ScrollableState) {
        final position = (element.state as ScrollableState).position;
        position.addListener(_onAncestorScroll);
        _scrollPositions.add(position);
      }
      return true;
    });
  }

  void _detachScrollListeners() {
    for (final position in _scrollPositions) {
      position.removeListener(_onAncestorScroll);
    }
    _scrollPositions.clear();
  }

  void _onAncestorScroll() {
    _backdropKey.currentContext?.findRenderObject()?.markNeedsPaint();
  }

  Future<void> _initShader() async {
    if (!ui.ImageFilter.isShaderFilterSupported) return;
    final cached = RefractGlass._cachedProgram;
    if (cached != null) {
      _shader = cached.fragmentShader();
      return;
    }
    try {
      await RefractGlass.preload();
      final program = RefractGlass._cachedProgram;
      if (program == null || !mounted) return;
      setState(() => _shader = program.fragmentShader());
    } catch (_) {
      // Fallback painted glass surface renders cleanly if shader load fails.
    }
  }

  @override
  void dispose() {
    _detachScrollListeners();
    _shader?.dispose();
    super.dispose();
  }

  RefractGlassStyle _resolveStyle(BuildContext context, Brightness brightness) {
    final theme = widget.brightness != null
        ? RefractGlassTheme.fromBrightness(brightness)
        : RefractGlassTheme.of(context);
    final roleStyle = switch (widget._role) {
      _RefractGlassRole.hero => theme.hero,
      _RefractGlassRole.chrome => theme.chrome,
      _RefractGlassRole.sheet => theme.sheet,
    };
    final base = (widget.style ?? roleStyle).copyWith(
      borderRadius: widget.borderRadius,
      tintColor: widget.color,
    );
    return MediaQuery.highContrastOf(context)
        ? base.withHighContrast(brightness)
        : base;
  }

  BoxConstraints? get _effectiveConstraints {
    if (widget.width == null && widget.height == null) {
      return widget.constraints;
    }
    return widget.constraints?.tighten(
          width: widget.width,
          height: widget.height,
        ) ??
        BoxConstraints.tightFor(width: widget.width, height: widget.height);
  }

  @override
  Widget build(BuildContext context) {
    final brightness =
        widget.brightness ?? RefractGlassScope.brightnessOf(context);
    final isDark = brightness == Brightness.dark;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final style = _resolveStyle(context, brightness);

    Widget? content = widget.child;
    if (widget.alignment != null) {
      content = Align(alignment: widget.alignment!, child: content);
    }
    if (widget.padding != null) {
      content = Padding(padding: widget.padding!, child: content);
    }

    final shader = _shader;
    Widget surface;
    if (shader == null || !ui.ImageFilter.isShaderFilterSupported) {
      surface = DecoratedBox(
        decoration: ShapeDecoration(
          color: style.tintColor.withValues(
            alpha: (style.baseOpacity + 0.16).clamp(0.18, 0.90),
          ),
          shape: RoundedSuperellipseBorder(
            borderRadius: style.borderRadius,
            side: BorderSide(
              color: style.specularColor.withValues(
                alpha: isDark ? 0.24 : 0.72,
              ),
              width: 0.75,
            ),
          ),
        ),
        child: content,
      );
    } else {
      surface = _RefractGlassBackdrop(
        key: _backdropKey,
        shader: shader,
        dpr: dpr,
        style: style,
        child: content,
      );
    }

    if (widget.showShadow && style.shadows.isNotEmpty) {
      surface = DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(borderRadius: style.borderRadius),
          shadows: style.shadows,
        ),
        child: surface,
      );
    }

    final constraints = _effectiveConstraints;
    if (constraints != null) {
      surface = ConstrainedBox(constraints: constraints, child: surface);
    }

    if (widget.margin != null) {
      surface = Padding(padding: widget.margin!, child: surface);
    }

    if (widget.transform != null) {
      surface = Transform(
        transform: widget.transform!,
        alignment: widget.transformAlignment,
        child: surface,
      );
    }

    return surface;
  }
}

class _RefractGlassBackdrop extends SingleChildRenderObjectWidget {
  const _RefractGlassBackdrop({
    super.key,
    required this.shader,
    required this.dpr,
    required this.style,
    super.child,
  });

  final ui.FragmentShader shader;
  final double dpr;
  final RefractGlassStyle style;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderRefractGlassBackdrop(shader: shader, dpr: dpr, style: style);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderRefractGlassBackdrop renderObject,
  ) {
    final changed =
        renderObject.shader != shader ||
        renderObject.dpr != dpr ||
        renderObject.style != style;
    renderObject
      ..shader = shader
      ..dpr = dpr
      ..style = style;
    if (changed) {
      renderObject.markNeedsPaint();
    }
  }
}

class _RenderRefractGlassBackdrop extends RenderProxyBox {
  _RenderRefractGlassBackdrop({
    required this.shader,
    required this.dpr,
    required this.style,
  });

  ui.FragmentShader shader;
  double dpr;
  RefractGlassStyle style;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final globalTopLeft = localToGlobal(Offset.zero);
    final rectPx = Rect.fromLTWH(
      globalTopLeft.dx * dpr,
      globalTopLeft.dy * dpr,
      size.width * dpr,
      size.height * dpr,
    );

    final radii = style.borderRadius;
    final tint = style.tintColor;
    final spec = style.specularColor;

    // Uniform float indices strictly synced with shaders/refract_glass.frag:
    //   0..1   uSize            (bound automatically by Impeller)
    //   2..5   uCardRect        (x, y, width, height in physical px)
    //   6..9   uCornerRadii     (topLeft, topRight, bottomRight, bottomLeft px)
    //   10     uBevelWidth      (physical px)
    //   11     uRefractStrength (physical px)
    //   12     uDpr             (device pixel ratio)
    //   13     uDispersion      (edge R/B dispersion)
    //   14     uGrainStrength   (sandblasted grain contrast)
    //   15     uGrainCellSize   (logical dp per grain cell)
    //   16     uBaseOpacity     (tint opacity before grain modulation)
    //   17     uSpecularScale   (directional rim glint intensity)
    //   18     uVibrancy        (backdrop saturation multiplier)
    //   19..20 uLightDir        (key light direction x, y)
    //   21..23 uTintRgb         (tint r, g, b)
    //   24..26 uSpecularRgb     (specular r, g, b)
    //   27     uBlurRadius      (physical px for gated 5-tap blur)
    shader
      ..setFloat(2, rectPx.left)
      ..setFloat(3, rectPx.top)
      ..setFloat(4, rectPx.width)
      ..setFloat(5, rectPx.height)
      ..setFloat(6, radii.topLeft.x * dpr)
      ..setFloat(7, radii.topRight.x * dpr)
      ..setFloat(8, radii.bottomRight.x * dpr)
      ..setFloat(9, radii.bottomLeft.x * dpr)
      ..setFloat(10, style.bevelWidth * dpr)
      ..setFloat(11, style.refractStrength * dpr)
      ..setFloat(12, dpr)
      ..setFloat(13, style.dispersion)
      ..setFloat(14, style.grainStrength)
      ..setFloat(15, style.grainCellSize)
      ..setFloat(16, style.baseOpacity)
      ..setFloat(17, style.specularScale)
      ..setFloat(18, style.vibrancy)
      ..setFloat(19, style.lightDirection.dx)
      ..setFloat(20, style.lightDirection.dy)
      ..setFloat(21, tint.r)
      ..setFloat(22, tint.g)
      ..setFloat(23, tint.b)
      ..setFloat(24, spec.r)
      ..setFloat(25, spec.g)
      ..setFloat(26, spec.b)
      ..setFloat(27, style.blurRadius * dpr);

    final rsuperellipse = radii.toRSuperellipse(Offset.zero & size);
    context.pushClipRSuperellipse(
      needsCompositing,
      offset,
      Offset.zero & size,
      rsuperellipse,
      (innerContext, innerOffset) {
        final filter = ui.ImageFilter.shader(
          shader,
          filterQuality: style.filterQuality,
        );
        final layer = BackdropFilterLayer(filter: filter);
        innerContext.pushLayer(
          layer,
          (childContext, childOffset) => super.paint(childContext, childOffset),
          innerOffset,
        );
      },
    );
  }
}
