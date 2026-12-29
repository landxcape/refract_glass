/// Lightweight refractive glass surfaces for Flutter.
///
/// Built on `package:flutter/widgets.dart` with zero external dependencies,
/// compatible with `material_ui`, legacy Material, Cupertino, and custom
/// widget apps.
///
/// Provides [RefractGlass] (Tier 1 single-pass Impeller shader surface),
/// [RefractGlassStyle] (immutable optical configuration),
/// [RefractGlassTheme] and [RefractGlassScope] (optional inherited theming),
/// and [GrainSurface] (Tier 2 zero-shader, list-safe superellipse container).
library;

export 'package:refract_glass/src/grain_surface.dart';
export 'package:refract_glass/src/refract_glass.dart';
export 'package:refract_glass/src/refract_glass_style.dart';
export 'package:refract_glass/src/refract_glass_theme.dart';
