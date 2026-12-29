import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refract_glass/refract_glass.dart';

void main() {
  group('RefractGlassStyle', () {
    test('fromBrightness exposes expected light and dark defaults', () {
      final light = RefractGlassStyle.fromBrightness(Brightness.light);
      final dark = RefractGlassStyle.fromBrightness(Brightness.dark);

      expect(light.tintColor, const Color(0xFFF5F7FA));
      expect(dark.tintColor, const Color(0xFF383B42));
      expect(light.baseOpacity, 0.30);
      expect(dark.baseOpacity, 0.24);
      expect(light.bevelWidth, 18.0);
      expect(light.refractStrength, 12.0);
      expect(light.blurRadius, 0.0);
      expect(light.dispersion, 0.16);
      expect(light.grainStrength, 0.048);
      expect(dark.grainStrength, 0.072);
      expect(light.grainCellSize, 0.65);
      expect(light.vibrancy, 1.28);
      expect(light.lightDirection, const Offset(-0.55, -0.83));
      expect(light.filterQuality, FilterQuality.medium);
      expect(light.borderRadius, const BorderRadius.all(Radius.circular(24)));
    });

    test('narrowBar and sheet presets adjust bevel and opacity', () {
      final bar = RefractGlassStyle.narrowBar(Brightness.dark);
      final sheet = RefractGlassStyle.sheet(Brightness.light);

      expect(bar.bevelWidth, 13.0);
      expect(bar.refractStrength, 7.5);
      expect(bar.baseOpacity, 0.40);

      expect(sheet.bevelWidth, 16.0);
      expect(sheet.refractStrength, 10.5);
      expect(sheet.baseOpacity, 0.54);
      expect(sheet.dispersion, 0.14);
    });

    test('copyWith overrides individual optical parameters', () {
      final base = RefractGlassStyle.fromBrightness(Brightness.light);
      final updated = base.copyWith(
        tintColor: const Color(0xFFFFC107),
        blurRadius: 2.5,
        vibrancy: 1.5,
        grainCellSize: 1.0,
        lightDirection: const Offset(0.2, -0.9),
        filterQuality: FilterQuality.high,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32),
          bottomRight: Radius.circular(8),
        ),
      );

      expect(updated.tintColor, const Color(0xFFFFC107));
      expect(updated.blurRadius, 2.5);
      expect(updated.vibrancy, 1.5);
      expect(updated.grainCellSize, 1.0);
      expect(updated.lightDirection, const Offset(0.2, -0.9));
      expect(updated.filterQuality, FilterQuality.high);
      expect(updated.borderRadius.topLeft, const Radius.circular(32));
      expect(updated.borderRadius.bottomRight, const Radius.circular(8));
      expect(updated.bevelWidth, base.bevelWidth);
      expect(updated, isNot(equals(base)));
    });

    test('withHighContrast increases opacity, specular, and adjusts tint', () {
      final light = RefractGlassStyle.fromBrightness(Brightness.light);
      final dark = RefractGlassStyle.fromBrightness(Brightness.dark);

      final lightHc = light.withHighContrast(Brightness.light);
      final darkHc = dark.withHighContrast(Brightness.dark);

      expect(lightHc.tintColor, const Color(0xFFFFFFFF));
      expect(lightHc.baseOpacity, closeTo(0.58, 1e-6));
      expect(lightHc.specularScale, closeTo(1.13, 1e-6));

      expect(darkHc.tintColor, const Color(0xFF1F2227));
      expect(darkHc.baseOpacity, closeTo(0.52, 1e-6));
      expect(darkHc.specularScale, closeTo(0.87, 1e-6));
    });

    test('lerp interpolates numeric, color, offset, and enum fields', () {
      final a = RefractGlassStyle.fromBrightness(Brightness.light);
      final b = RefractGlassStyle.fromBrightness(Brightness.dark).copyWith(
        blurRadius: 4.0,
        vibrancy: 1.6,
        grainCellSize: 1.05,
        lightDirection: const Offset(0.45, 0.17),
        filterQuality: FilterQuality.high,
      );

      final mid = RefractGlassStyle.lerp(a, b, 0.5);
      expect(mid.blurRadius, closeTo(2.0, 1e-6));
      expect(mid.vibrancy, closeTo(1.44, 1e-6));
      expect(mid.grainCellSize, closeTo(0.85, 1e-6));
      expect(mid.lightDirection.dx, closeTo(-0.05, 1e-6));
      expect(mid.lightDirection.dy, closeTo(-0.33, 1e-6));
      expect(mid.filterQuality, FilterQuality.high);

      expect(RefractGlassStyle.lerp(a, b, 0.0), equals(a));
      expect(RefractGlassStyle.lerp(a, b, 1.0), equals(b));
    });
  });

  group('RefractGlassTheme & RefractGlassScope', () {
    test('copyWith and lerp work across all roles', () {
      final light = RefractGlassTheme.fromBrightness(Brightness.light);
      final dark = RefractGlassTheme.fromBrightness(Brightness.dark);

      final customHero = light.hero.copyWith(bevelWidth: 24.0);
      final copied = light.copyWith(hero: customHero);
      expect(copied.hero.bevelWidth, 24.0);
      expect(copied.chrome, equals(light.chrome));

      final lerped = light.lerp(dark, 1.0);
      expect(lerped, equals(dark));
      expect(light.lerp(null, 0.5), equals(light));
    });

    testWidgets(
      'of(context) falls back to platformBrightnessOf when scope is absent',
      (tester) async {
        late RefractGlassTheme resolved;
        late Brightness resolvedBrightness;
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(platformBrightness: Brightness.dark),
            child: Builder(
              builder: (context) {
                resolved = RefractGlassTheme.of(context);
                resolvedBrightness = RefractGlassScope.brightnessOf(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        expect(resolvedBrightness, Brightness.dark);
        expect(
          resolved,
          equals(RefractGlassTheme.fromBrightness(Brightness.dark)),
        );
      },
    );

    testWidgets(
      'RefractGlassScope overrides brightness and custom theme data',
      (tester) async {
        final customTheme = RefractGlassTheme.fromBrightness(Brightness.light)
            .copyWith(
              hero: RefractGlassStyle.fromBrightness(
                Brightness.light,
              ).copyWith(bevelWidth: 26.0),
            );

        late RefractGlassTheme resolved;
        late Brightness resolvedBrightness;
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(platformBrightness: Brightness.light),
            child: RefractGlassScope(
              brightness: Brightness.dark,
              data: customTheme,
              child: Builder(
                builder: (context) {
                  resolved = RefractGlassTheme.of(context);
                  resolvedBrightness = RefractGlassScope.brightnessOf(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );

        expect(resolvedBrightness, Brightness.dark);
        expect(resolved, equals(customTheme));
        expect(resolved.hero.bevelWidth, 26.0);
      },
    );
  });
}
