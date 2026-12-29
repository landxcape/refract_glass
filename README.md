# refract_glass

[![pub package](https://img.shields.io/pub/v/refract_glass.svg)](https://pub.dev/packages/refract_glass)
[![CI](https://github.com/landxcape/refract_glass/actions/workflows/ci.yml/badge.svg)](https://github.com/landxcape/refract_glass/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/landxcape/refract_glass/blob/main/LICENSE)

Lightweight refractive glass surfaces for Flutter. Single-pass Impeller shader with bevel refraction, per-corner superellipse geometry, chromatic dispersion, optional gated blur and sandblasted grain, plus a zero-shader list-safe tier.

## Highlights

- **Drop-in like `Container`:** supports `child`, `width`, `height`, `padding`, `margin`, `alignment`, `constraints`, `transform`, `transformAlignment`, `borderRadius`, `color`, and `showShadow`.
- **Framework-agnostic & zero dependencies:** built strictly on `package:flutter/widgets.dart` — works identically with `material_ui`, legacy `flutter/material.dart`, `cupertino`, and custom widget apps.
- **Zero required setup:** no `ThemeExtension` registration, no mandatory `preload()`, and no shader asset paths to configure. Defaults derive automatically from `RefractGlassScope` or `MediaQuery.platformBrightnessOf(context)`.
- **Single options class:** all optical controls live cleanly on `RefractGlassStyle` (`bevelWidth`, `refractStrength`, `blurRadius`, `dispersion`, `grainStrength`, `grainCellSize`, `baseOpacity`, `specularScale`, `vibrancy`, `lightDirection`, `filterQuality`).
- **Safe automatic fallback:** renders a painted `RoundedSuperellipseBorder` surface whenever Impeller shader filters are unavailable (Skia, web/software renderers, or widget tests).

## Installation

```sh
flutter pub add refract_glass
```

Or add it manually to your `pubspec.yaml`:

```yaml
dependencies:
  refract_glass: ^0.1.0
```

## Quickstart

Swap a `Container` for `RefractGlass` with zero boilerplate:

```dart
import 'package:flutter/widgets.dart';
import 'package:refract_glass/refract_glass.dart';

RefractGlass(
  width: 280,
  padding: const EdgeInsets.all(20),
  borderRadius: BorderRadius.circular(24),
  child: const Text('Refractive Glass'),
)
```

### Role Constructors

Use built-in optical presets for common floating surfaces:

```dart
RefractGlass.hero(child: heroCard)
RefractGlass.chrome(child: bottomDock)
RefractGlass.sheet(child: modalContent)
```

### Optional Warmup (`preload`)

To avoid a one-frame painted fallback flash on the very first paint, optionally warm up the shader during startup:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RefractGlass.preload();
  runApp(const MyApp());
}
```

### Customizing Optical Style, Brightness & Scope

Pass a custom `RefractGlassStyle` or explicit `brightness` to a single widget, or wrap your app root in `RefractGlassScope` (`InheritedTheme`) so all descendant `RefractGlass` and `GrainSurface` widgets follow your in-app theme (works with both `material_ui` and legacy `flutter/material.dart`):

```dart
RefractGlassScope(
  brightness: Theme.of(context).brightness, // optional: when app theme differs from OS
  data: RefractGlassTheme.fromBrightness(Theme.of(context).brightness), // optional
  child: child,
)
```

```dart
final customStyle = RefractGlassStyle.fromBrightness(Brightness.dark).copyWith(
  bevelWidth: 20,
  refractStrength: 14,
  blurRadius: 1.5,
  dispersion: 0.20,
  grainStrength: 0.0, // disable grain for pure smooth glass
);

RefractGlass(
  style: customStyle,
  padding: const EdgeInsets.all(20),
  child: const Text('Custom Optics'),
)
```

## Tier 1 vs Tier 2 (Performance Guardrails)

| Tier | Widget | Rendering | Recommended Usage |
| :--- | :--- | :--- | :--- |
| **Tier 1** | `RefractGlass` | Impeller `BackdropFilterLayer` + single-pass GLSL shader | **1–3 floating surfaces per screen** (hero cards, floating docks, top bars, modal sheets). **Never** place inside scrolling list items or nest inside another `RefractGlass`. |
| **Tier 2** | `GrainSurface` | Pure `DecoratedBox` + `RoundedSuperellipseBorder` + optional cached `64×64` noise tile | **Unlimited** scrolling list cards, form groups, rows, and nested chips. Zero shader or backdrop-copy cost. |

```dart
GrainSurface(
  padding: const EdgeInsets.all(16),
  borderRadius: BorderRadius.circular(18),
  child: const Text('List-safe superellipse card'),
)
```

## Impeller & Platform Notes

- Full refractive optics require **Impeller** (`ui.ImageFilter.isShaderFilterSupported == true`, default on iOS, macOS, and modern Android).
- On Skia, web, software renderers, or widget tests, `RefractGlass` automatically renders a matching `RoundedSuperellipseBorder` painted fallback with no errors.
- Respects `MediaQuery.highContrastOf(context)` automatically via `RefractGlassStyle.withHighContrast`.
