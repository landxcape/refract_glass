import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refract_glass/refract_glass.dart';

Widget _testHarness({
  required Widget child,
  Brightness platformBrightness = Brightness.light,
  bool highContrast = false,
}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(
        platformBrightness: platformBrightness,
        highContrast: highContrast,
      ),
      child: child,
    ),
  );
}

void main() {
  group('RefractGlass widget', () {
    testWidgets('renders fallback RoundedSuperellipseBorder with zero setup', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testHarness(
          child: const Center(child: RefractGlass(child: Text('Zero Setup'))),
        ),
      );

      expect(find.text('Zero Setup'), findsOneWidget);
      final decoratedBoxes = tester.widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(RefractGlass),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect(
        decoratedBoxes.any(
          (box) =>
              box.decoration is ShapeDecoration &&
              (box.decoration as ShapeDecoration).shape
                  is RoundedSuperellipseBorder,
        ),
        isTrue,
      );
    });

    testWidgets('supports Container-like layout props and nullable child', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testHarness(
          child: Align(
            alignment: Alignment.topLeft,
            child: RefractGlass(
              width: 200,
              height: 100,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              alignment: Alignment.bottomRight,
              borderRadius: BorderRadius.circular(20),
              color: const Color(0xFF009688),
              showShadow: false,
              child: const Text('Aligned'),
            ),
          ),
        ),
      );

      // Total widget size includes 16px margin on all sides (232 x 132).
      final outerSize = tester.getSize(find.byType(RefractGlass));
      expect(outerSize, const Size(232, 132));

      // Surface box itself is constrained to 200 x 100.
      final surfaceSize = tester.getSize(
        find.descendant(
          of: find.byType(RefractGlass),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect(surfaceSize, const Size(200, 100));

      // Child is aligned bottom-right inside 12px padding.
      final surfaceRect = tester.getRect(
        find.descendant(
          of: find.byType(RefractGlass),
          matching: find.byType(DecoratedBox),
        ),
      );
      final textRect = tester.getRect(find.text('Aligned'));
      expect(textRect.right, closeTo(surfaceRect.right - 12, 0.5));
      expect(textRect.bottom, closeTo(surfaceRect.bottom - 12, 0.5));

      // Nullable child renders cleanly.
      await tester.pumpWidget(
        _testHarness(child: const RefractGlass.chrome(width: 80, height: 32)),
      );
      expect(find.byType(RefractGlass), findsOneWidget);
    });

    testWidgets('supports explicit brightness override and high contrast', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testHarness(
          platformBrightness: Brightness.light,
          child: const RefractGlass(
            brightness: Brightness.dark,
            showShadow: false,
            child: Text('Forced Dark'),
          ),
        ),
      );

      final darkDecoration =
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: find.byType(RefractGlass),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as ShapeDecoration;
      // Dark tintColor is 0xFF383B42.
      expect(darkDecoration.color!.r, closeTo(0x38 / 255.0, 0.01));

      await tester.pumpWidget(
        _testHarness(
          highContrast: true,
          child: const Column(
            children: [
              RefractGlass.hero(child: Text('Hero')),
              RefractGlass.chrome(child: Text('Chrome')),
              RefractGlass.sheet(child: Text('Sheet')),
            ],
          ),
        ),
      );

      expect(find.text('Hero'), findsOneWidget);
      expect(find.text('Chrome'), findsOneWidget);
      expect(find.text('Sheet'), findsOneWidget);

      final heroDecorations = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.widgetWithText(RefractGlass, 'Hero'),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((d) => d.decoration)
          .whereType<ShapeDecoration>()
          .where((d) => d.color != null)
          .toList();
      expect(heroDecorations, isNotEmpty);
      expect(heroDecorations.first.color!.r, closeTo(1.0, 0.01));
      expect(heroDecorations.first.color!.g, closeTo(1.0, 0.01));
      expect(heroDecorations.first.color!.b, closeTo(1.0, 0.01));
    });

    testWidgets('handles ancestor Scrollable without lifecycle errors', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testHarness(
          child: ListView(
            children: const [
              RefractGlass(height: 120, child: Text('Scrolled')),
              SizedBox(height: 1200),
            ],
          ),
        ),
      );

      await tester.drag(find.byType(ListView), const Offset(0, -40));
      await tester.pump();
      expect(find.byType(RefractGlass), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(find.byType(RefractGlass), findsNothing);
    });
  });

  group('GrainSurface widget', () {
    testWidgets(
      'renders with Container-like props and optional grain disabled',
      (tester) async {
        await tester.pumpWidget(
          _testHarness(
            child: Align(
              alignment: Alignment.topLeft,
              child: GrainSurface(
                width: 180,
                height: 72,
                margin: const EdgeInsets.all(10),
                padding: const EdgeInsets.all(8),
                alignment: Alignment.center,
                grainStrength: 0.0,
                color: const Color(0xFF3F51B5),
                borderRadius: BorderRadius.circular(16),
                child: const Text('Tier 2 Card'),
              ),
            ),
          ),
        );

        expect(find.text('Tier 2 Card'), findsOneWidget);
        expect(tester.getSize(find.byType(GrainSurface)), const Size(200, 92));
        expect(
          find.descendant(
            of: find.byType(GrainSurface),
            matching: find.byType(ValueListenableBuilder<int>),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'derives default surface color from RefractGlassScope brightness',
      (tester) async {
        await tester.pumpWidget(
          _testHarness(
            platformBrightness: Brightness.light,
            child: const RefractGlassScope(
              brightness: Brightness.dark,
              child: GrainSurface(
                grainStrength: 0.0,
                child: Text('Dark Surface'),
              ),
            ),
          ),
        );

        final box = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(GrainSurface),
            matching: find.byType(DecoratedBox),
          ),
        );
        expect(
          (box.decoration as ShapeDecoration).color,
          const Color(0xFF1C1E22),
        );
      },
    );

    testWidgets('renders with default grain enabled', (tester) async {
      await tester.pumpWidget(
        _testHarness(
          child: const GrainSurface(
            padding: EdgeInsets.all(12),
            child: Text('Grainy'),
          ),
        ),
      );

      expect(find.text('Grainy'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(GrainSurface),
          matching: find.byType(ValueListenableBuilder<int>),
        ),
        findsOneWidget,
      );
    });
  });
}
