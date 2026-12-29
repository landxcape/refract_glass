import 'package:flutter/widgets.dart';
import 'package:refract_glass/refract_glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RefractGlass.preload();
  await GrainSurface.preload();
  runApp(const RefractGlassExampleApp());
}

/// Interactive showcase for [RefractGlass] (Tier 1) and [GrainSurface] (Tier 2).
class RefractGlassExampleApp extends StatefulWidget {
  const RefractGlassExampleApp({super.key});

  @override
  State<RefractGlassExampleApp> createState() => _RefractGlassExampleAppState();
}

class _RefractGlassExampleAppState extends State<RefractGlassExampleApp> {
  Brightness _brightness = Brightness.dark;

  @override
  Widget build(BuildContext context) {
    final isDark = _brightness == Brightness.dark;
    return WidgetsApp(
      title: 'refract_glass demo',
      debugShowCheckedModeBanner: false,
      color: isDark ? const Color(0xFF0E1324) : const Color(0xFFE9F2FF),
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) {
        return PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        );
      },
      home: RefractGlassScope(
        brightness: _brightness,
        child: _DemoScreen(
          brightness: _brightness,
          onToggleBrightness: () {
            setState(() {
              _brightness = isDark ? Brightness.light : Brightness.dark;
            });
          },
        ),
      ),
    );
  }
}

enum _SurfacePreset { hero, chrome, sheet }

class _DemoScreen extends StatefulWidget {
  const _DemoScreen({
    required this.brightness,
    required this.onToggleBrightness,
  });

  final Brightness brightness;
  final VoidCallback onToggleBrightness;

  @override
  State<_DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<_DemoScreen> {
  _SurfacePreset _preset = _SurfacePreset.hero;
  double _bevelWidth = 18.0;
  double _refractStrength = 12.0;
  double _blurRadius = 0.0;
  double _dispersion = 0.16;
  double _grainStrength = 0.06;
  double _baseOpacity = 0.28;
  double _specularScale = 0.78;
  double _vibrancy = 1.28;

  void _applyPreset(_SurfacePreset preset, Brightness brightness) {
    final style = switch (preset) {
      _SurfacePreset.hero => RefractGlassStyle.fromBrightness(brightness),
      _SurfacePreset.chrome => RefractGlassStyle.narrowBar(brightness),
      _SurfacePreset.sheet => RefractGlassStyle.sheet(brightness),
    };
    setState(() {
      _preset = preset;
      _bevelWidth = style.bevelWidth;
      _refractStrength = style.refractStrength;
      _blurRadius = style.blurRadius;
      _dispersion = style.dispersion;
      _grainStrength = style.grainStrength;
      _baseOpacity = style.baseOpacity;
      _specularScale = style.specularScale;
      _vibrancy = style.vibrancy;
    });
  }

  @override
  Widget build(BuildContext context) {
    final brightness = widget.brightness;
    final isDark = brightness == Brightness.dark;
    final textColor = isDark
        ? const Color(0xFFF5F7FA)
        : const Color(0xFF161922);
    final accentColor = isDark
        ? const Color(0xFF64D2FF)
        : const Color(0xFF007AFF);
    final surfaceColor = isDark
        ? const Color(0xFF1C1E22).withValues(alpha: 0.82)
        : const Color(0xFFFFFFFF).withValues(alpha: 0.82);

    final baseStyle = switch (_preset) {
      _SurfacePreset.hero => RefractGlassStyle.fromBrightness(brightness),
      _SurfacePreset.chrome => RefractGlassStyle.narrowBar(brightness),
      _SurfacePreset.sheet => RefractGlassStyle.sheet(brightness),
    };
    final activeStyle = baseStyle.copyWith(
      bevelWidth: _bevelWidth,
      refractStrength: _refractStrength,
      blurRadius: _blurRadius,
      dispersion: _dispersion,
      grainStrength: _grainStrength,
      baseOpacity: _baseOpacity,
      specularScale: _specularScale,
      vibrancy: _vibrancy,
    );

    return DefaultTextStyle(
      style: TextStyle(fontSize: 14, color: textColor),
      child: Stack(
        children: [
          _PatternBackdrop(isDark: isDark),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 88, 20, 120),
              children: [
                Text(
                  'Container vs RefractGlass',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 132,
                        padding: const EdgeInsets.all(16),
                        alignment: Alignment.bottomLeft,
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Text('Standard\nContainer'),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: RefractGlass(
                        height: 132,
                        padding: const EdgeInsets.all(16),
                        alignment: Alignment.bottomLeft,
                        style: activeStyle,
                        child: Text('RefractGlass\n(${_preset.name})'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _PresetSelector(
                  selected: _preset,
                  isDark: isDark,
                  accentColor: accentColor,
                  textColor: textColor,
                  onSelected: (preset) => _applyPreset(preset, brightness),
                ),
                const SizedBox(height: 16),
                GrainSurface(
                  padding: const EdgeInsets.all(16),
                  borderRadius: BorderRadius.circular(20),
                  color: surfaceColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Optical Controls (RefractGlassStyle)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _OpticalSlider(
                        label: 'Bevel',
                        value: _bevelWidth,
                        min: 4,
                        max: 32,
                        accentColor: accentColor,
                        textColor: textColor,
                        onChanged: (v) => setState(() => _bevelWidth = v),
                      ),
                      _OpticalSlider(
                        label: 'Refract',
                        value: _refractStrength,
                        min: 0,
                        max: 24,
                        accentColor: accentColor,
                        textColor: textColor,
                        onChanged: (v) => setState(() => _refractStrength = v),
                      ),
                      _OpticalSlider(
                        label: 'Blur',
                        value: _blurRadius,
                        min: 0,
                        max: 6,
                        accentColor: accentColor,
                        textColor: textColor,
                        onChanged: (v) => setState(() => _blurRadius = v),
                      ),
                      _OpticalSlider(
                        label: 'Dispersion',
                        value: _dispersion,
                        min: 0,
                        max: 0.30,
                        accentColor: accentColor,
                        textColor: textColor,
                        onChanged: (v) => setState(() => _dispersion = v),
                      ),
                      _OpticalSlider(
                        label: 'Grain',
                        value: _grainStrength,
                        min: 0,
                        max: 0.15,
                        accentColor: accentColor,
                        textColor: textColor,
                        onChanged: (v) => setState(() => _grainStrength = v),
                      ),
                      _OpticalSlider(
                        label: 'Opacity',
                        value: _baseOpacity,
                        min: 0.05,
                        max: 0.80,
                        accentColor: accentColor,
                        textColor: textColor,
                        onChanged: (v) => setState(() => _baseOpacity = v),
                      ),
                      _OpticalSlider(
                        label: 'Specular',
                        value: _specularScale,
                        min: 0,
                        max: 1.4,
                        accentColor: accentColor,
                        textColor: textColor,
                        onChanged: (v) => setState(() => _specularScale = v),
                      ),
                      _OpticalSlider(
                        label: 'Vibrancy',
                        value: _vibrancy,
                        min: 0.8,
                        max: 1.8,
                        accentColor: accentColor,
                        textColor: textColor,
                        onChanged: (v) => setState(() => _vibrancy = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Tier 2: List-Safe GrainSurface Cards',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 10),
                for (var i = 1; i <= 6; i++)
                  GrainSurface(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    color: surfaceColor,
                    child: Text(
                      'GrainSurface list item #$i — zero shader overhead',
                    ),
                  ),
              ],
            ),
          ),
          // Floating Tier 1 chrome header.
          Positioned(
            top: 0,
            left: 16,
            right: 16,
            child: SafeArea(
              bottom: false,
              child: RefractGlass.chrome(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                borderRadius: BorderRadius.circular(20),
                child: Row(
                  children: [
                    const Text(
                      'refract_glass',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: widget.onToggleBrightness,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isDark ? 'Light' : 'Dark',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Floating Tier 1 sheet footer bar.
          Positioned(
            left: 20,
            right: 20,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: RefractGlass.sheet(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                borderRadius: BorderRadius.circular(28),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('Hero'),
                    Text('Chrome'),
                    Text('Sheet'),
                    Text('Grain'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetSelector extends StatelessWidget {
  const _PresetSelector({
    required this.selected,
    required this.isDark,
    required this.accentColor,
    required this.textColor,
    required this.onSelected,
  });

  final _SurfacePreset selected;
  final bool isDark;
  final Color accentColor;
  final Color textColor;
  final ValueChanged<_SurfacePreset> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0x551C1E22) : const Color(0x55FFFFFF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final preset in _SurfacePreset.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(preset),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == preset
                        ? accentColor.withValues(alpha: 0.24)
                        : null,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    preset.name[0].toUpperCase() + preset.name.substring(1),
                    style: TextStyle(
                      fontWeight: selected == preset
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: selected == preset ? accentColor : textColor,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OpticalSlider extends StatelessWidget {
  const _OpticalSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.accentColor,
    required this.textColor,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final Color accentColor;
  final Color textColor;
  final ValueChanged<double> onChanged;

  void _update(double dx, double width) {
    if (width <= 0) return;
    final t = (dx / width).clamp(0.0, 1.0);
    onChanged(min + (max - min) * t);
  }

  @override
  Widget build(BuildContext context) {
    final t = ((value - min) / (max - min)).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: TextStyle(color: textColor, fontSize: 13),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _update(d.localPosition.dx, width),
                  onHorizontalDragUpdate: (d) =>
                      _update(d.localPosition.dx, width),
                  child: SizedBox(
                    height: 24,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: textColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Container(
                          height: 4,
                          width: width * t,
                          decoration: BoxDecoration(
                            color: accentColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Positioned(
                          left: (width * t - 8).clamp(0.0, width - 16),
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              value.toStringAsFixed(2),
              textAlign: TextAlign.end,
              style: TextStyle(color: textColor, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatternBackdrop extends StatelessWidget {
  const _PatternBackdrop({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF0E1324), Color(0xFF1F1638), Color(0xFF0C2430)]
              : const [Color(0xFFE9F2FF), Color(0xFFFFEDE6), Color(0xFFE6FFF4)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 90,
            left: -40,
            child: _GlowOrb(
              size: 220,
              color: isDark ? const Color(0xFF6C63FF) : const Color(0xFFFF7A59),
            ),
          ),
          Positioned(
            top: 220,
            right: -50,
            child: _GlowOrb(
              size: 240,
              color: isDark ? const Color(0xFF00D2FF) : const Color(0xFF38BDF8),
            ),
          ),
          Positioned(
            bottom: 120,
            left: 40,
            child: _GlowOrb(
              size: 200,
              color: isDark ? const Color(0xFFFF4D8D) : const Color(0xFFA855F7),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.72), color.withValues(alpha: 0.0)],
        ),
      ),
    );
  }
}
