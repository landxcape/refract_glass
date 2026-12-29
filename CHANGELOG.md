# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.2] - 2026-12-29

### Added
- Native Android Impeller preview screenshots in `doc/` (`refract_dock.png`, `refract_hero.png`), embedded in `README.md`.

### Changed
- Replaced `Tier 1` / `Tier 2` wording with `RefractGlass` / `GrainSurface` across `pubspec.yaml`, `README.md`, `example/`, docstrings, and tests.
- Removed the hardcoded version pin from `README.md` (`flutter pub add refract_glass` only) and synced `example/pubspec.yaml` to `0.1.1+1`.

### Removed
- Removed the GitHub Actions CI workflow and its `README.md` badge.

## [0.1.1] - 2026-12-29

### Changed
- Tightened `README.md`, `example/README.md`, public docstrings, and shader comments; added package badges and installation instructions.
- Restricted GitHub Actions CI workflow to run only on `v*` release tags.

## [0.1.0] - 2026-12-29

### Added
- `RefractGlass` (Tier 1) drop-in refractive glass container built strictly on `package:flutter/widgets.dart` (compatible with `material_ui`, legacy `flutter/material.dart`, `cupertino`, and custom widget trees), powered by a single-pass Impeller GLSL `ImageFilter.shader` with automatic `RoundedSuperellipseBorder` fallback.
- Role constructors `RefractGlass.hero`, `RefractGlass.chrome`, and `RefractGlass.sheet`, optional explicit `brightness` override, and optional `RefractGlass.preload()`.
- `RefractGlassStyle` immutable optical configuration with `fromBrightness`, `narrowBar`, `sheet`, `withHighContrast`, `copyWith`, and `lerp`.
- `RefractGlassTheme` immutable preset bundle and `RefractGlassScope` (`InheritedTheme`) with automatic `MediaQuery.platformBrightnessOf` fallback.
- `GrainSurface` (Tier 2) zero-shader, list-safe superellipse container with optional cached `64x64` sandblasted grain texture and brightness-derived default surface color.
- Per-corner superellipse SDF (`vec4 uCornerRadii`), gated single-pass 5-tap blur (`blurRadius`), chromatic dispersion, directional Fresnel rim, vibrancy, light direction, grain cell size, and filter quality controls.
