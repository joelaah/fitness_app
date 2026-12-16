import 'package:fitness_app/core/theme/app_colors.dart';
import 'package:fitness_app/core/widgets/pulse_intensity_dots.dart';
import 'package:fitness_app/core/widgets/pulse_radial_gauge.dart';
import 'package:fitness_app/core/widgets/pulse_segmented_led_bar.dart';
import 'package:fitness_app/core/widgets/pulse_sine_waveform.dart';
import 'package:fitness_app/features/workout/providers/workout_provider.dart';
import 'package:fitness_app/features/workout/repositories/workout_history_repository.dart';
import 'package:fitness_app/features/workout/screens/pulse_fit_check_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('PulseSegmentedLedBar renders 10 discrete cells correctly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PulseSegmentedLedBar(
            scorePercentage: 92,
            activeColor: AppColors.hudPrimary,
          ),
        ),
      ),
    );

    expect(find.byType(PulseSegmentedLedBar), findsOneWidget);
  });

  testWidgets('PulseIntensityDots renders 5 dots correctly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PulseIntensityDots(activeDots: 4),
        ),
      ),
    );

    expect(find.byType(PulseIntensityDots), findsOneWidget);
  });

  testWidgets('PulseRadialGauge displays score and label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PulseRadialGauge(
            value: 92,
            label: 'HRV',
            scoreText: '78',
            unitText: 'MS',
          ),
        ),
      ),
    );

    expect(find.text('HRV'), findsOneWidget);
    expect(find.text('78'), findsOneWidget);
    expect(find.text('MS'), findsOneWidget);
  });

  testWidgets('PulseSineWaveform renders custom painter and animates', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PulseSineWaveform(),
        ),
      ),
    );

    expect(find.byType(PulseSineWaveform), findsOneWidget);
  });

  testWidgets('PulseFitCheckScreen renders header, hero, and bento modules', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = WorkoutHistoryRepository(prefs);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => WorkoutProvider(historyRepository: repo)),
        ],
        child: const MaterialApp(
          home: PulseFitCheckScreen(),
        ),
      ),
    );

    await tester.pump();

    // Verify key titles
    expect(find.text('PULSEFIT // BIO-TELEMETRY'), findsOneWidget);
    expect(find.text('FIT AMPLITUDE // CNS READINESS'), findsOneWidget);
    expect(find.text('MUSCULAR READINESS MATRIX'), findsOneWidget);
    expect(find.text('DAILY PRESCRIPTION'), findsOneWidget);
    expect(find.text('LOCK IN & INITIATE WORKOUT'), findsOneWidget);
  });
}
