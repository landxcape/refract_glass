import 'package:flutter/widgets.dart';
import 'package:refract_glass/src/refract_glass_style.dart';

/// Immutable preset bundle supplying [RefractGlassStyle] roles (`hero`,
/// `chrome`, `sheet`).
///
/// Provide a custom [RefractGlassTheme] to descendants via [RefractGlassScope].
/// When no [RefractGlassScope] is present, [RefractGlassTheme.of] derives
/// defaults automatically from [MediaQuery.platformBrightnessOf].
@immutable
class RefractGlassTheme {
  /// Creates a [RefractGlassTheme] with preset styles for each surface role.
  const RefractGlassTheme({
    required this.hero,
    required this.chrome,
    required this.sheet,
  });

  /// Large focal surfaces (hero cards, floating showcase panels).
  final RefractGlassStyle hero;

  /// Narrow floating chrome (bottom navigation dock, top bar, pills).
  final RefractGlassStyle chrome;

  /// High-legibility modal sheets and bottom drawers.
  final RefractGlassStyle sheet;

  /// Creates default light or dark presets without requiring app color tokens.
  factory RefractGlassTheme.fromBrightness(Brightness brightness) {
    return RefractGlassTheme(
      hero: RefractGlassStyle.fromBrightness(brightness),
      chrome: RefractGlassStyle.narrowBar(brightness),
      sheet: RefractGlassStyle.sheet(brightness),
    );
  }

  /// Resolves the active [RefractGlassTheme] from the nearest
  /// [RefractGlassScope], or derives defaults from
  /// [RefractGlassScope.brightnessOf].
  static RefractGlassTheme of(BuildContext context) {
    final scope = RefractGlassScope.maybeOf(context);
    if (scope?.data != null) return scope!.data!;
    final brightness =
        scope?.brightness ?? MediaQuery.platformBrightnessOf(context);
    return RefractGlassTheme.fromBrightness(brightness);
  }

  /// Returns a copy of this theme with any provided roles replaced.
  RefractGlassTheme copyWith({
    RefractGlassStyle? hero,
    RefractGlassStyle? chrome,
    RefractGlassStyle? sheet,
  }) {
    return RefractGlassTheme(
      hero: hero ?? this.hero,
      chrome: chrome ?? this.chrome,
      sheet: sheet ?? this.sheet,
    );
  }

  /// Linearly interpolates between this theme and [other].
  RefractGlassTheme lerp(RefractGlassTheme? other, double t) {
    if (other == null) return this;
    return RefractGlassTheme(
      hero: RefractGlassStyle.lerp(hero, other.hero, t),
      chrome: RefractGlassStyle.lerp(chrome, other.chrome, t),
      sheet: RefractGlassStyle.lerp(sheet, other.sheet, t),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RefractGlassTheme &&
        other.hero == hero &&
        other.chrome == chrome &&
        other.sheet == sheet;
  }

  @override
  int get hashCode => Object.hash(hero, chrome, sheet);
}

/// Optional [InheritedTheme] supplying [RefractGlassTheme] and/or explicit
/// [Brightness] to descendant `RefractGlass` and `GrainSurface` widgets.
///
/// Framework-agnostic: works identically with `material_ui`, legacy
/// `flutter/material.dart`, `cupertino`, or pure `widgets.dart`.
///
/// Apps whose in-app theme brightness can differ from the OS setting can wrap
/// their root with:
/// ```dart
/// RefractGlassScope(
///   brightness: Theme.of(context).brightness,
///   child: child,
/// )
/// ```
class RefractGlassScope extends InheritedTheme {
  /// Creates a [RefractGlassScope] providing [data] and/or [brightness].
  const RefractGlassScope({
    super.key,
    this.data,
    this.brightness,
    required super.child,
  });

  /// Optional custom [RefractGlassTheme] presets for descendant glass surfaces.
  final RefractGlassTheme? data;

  /// Optional explicit [Brightness] override for descendant glass and grain
  /// surfaces when app brightness differs from [MediaQuery.platformBrightnessOf].
  final Brightness? brightness;

  /// Returns the nearest ancestor [RefractGlassScope], if any.
  static RefractGlassScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<RefractGlassScope>();
  }

  /// Resolves the effective [Brightness] from the nearest [RefractGlassScope],
  /// falling back to [MediaQuery.platformBrightnessOf].
  static Brightness brightnessOf(BuildContext context) {
    return maybeOf(context)?.brightness ??
        MediaQuery.platformBrightnessOf(context);
  }

  @override
  Widget wrap(BuildContext context, Widget child) {
    return RefractGlassScope(data: data, brightness: brightness, child: child);
  }

  @override
  bool updateShouldNotify(RefractGlassScope oldWidget) {
    return data != oldWidget.data || brightness != oldWidget.brightness;
  }
}
