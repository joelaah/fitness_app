import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/pulse_intensity_dots.dart';
import '../../../core/widgets/pulse_radial_gauge.dart';
import '../../../core/widgets/pulse_segmented_led_bar.dart';
import '../../../core/widgets/pulse_sine_waveform.dart';
import '../../routines/data/routine_templates.dart';
import '../../routines/models/routine.dart';
import '../../routines/providers/routine_provider.dart';
import '../providers/workout_provider.dart';
import 'workout_active_screen.dart';

/// PulseFit Biometric Recovery Cockpit ("Pulse Fit Check")
/// Faithfully translates the Stitch Cyber-Athletic Bio-HUD design into Flutter.
class PulseFitCheckScreen extends StatefulWidget {
  const PulseFitCheckScreen({super.key});

  @override
  State<PulseFitCheckScreen> createState() => _PulseFitCheckScreenState();
}

class _PulseFitCheckScreenState extends State<PulseFitCheckScreen> {
  bool _isInitiating = false;

  void _onInitiateWorkout() async {
    HapticFeedback.heavyImpact();
    setState(() => _isInitiating = true);

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    final workoutProvider = context.read<WorkoutProvider>();
    if (!workoutProvider.hasActiveWorkout) {
      WorkoutRoutine routine = RoutineTemplates.upperLower;
      try {
        final routineProvider = context.read<RoutineProvider>();
        if (routineProvider.routines.isNotEmpty) {
          routine = routineProvider.routines.firstWhere(
            (r) => r.name.toLowerCase().contains('push'),
            orElse: () => routineProvider.routines.first,
          );
        }
      } catch (_) {}

      if (routine.days.isNotEmpty) {
        workoutProvider.startWorkout(routine, routine.days.first);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.hudSurfaceLow,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.hudPrimary, width: 1),
        ),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.hudPrimary, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'WORKOUT LOCKED: PUSH HYPERTROPHY INITIATED [200 OK]',
                style: GoogleFonts.jetBrainsMono(
                  color: AppColors.hudOnSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (workoutProvider.hasActiveWorkout) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const WorkoutActiveScreen()),
      );
    }

    setState(() => _isInitiating = false);
  }

  void _onAdjustLoad() {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.hudSurfaceLow,
        content: Text(
          'CALIBRATION: Target RPE adjusted to 8.0 buffer',
          style: GoogleFonts.jetBrainsMono(
            color: AppColors.hudSecondary,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  void _onLogRestDay() {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.hudSurfaceLow,
        content: Text(
          'REST LOGGED: Active CNS deload cycle registered',
          style: GoogleFonts.jetBrainsMono(
            color: AppColors.hudOnSurfaceVariant,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hudSurfaceLowest,
      appBar: _buildHeader(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHudStatusStrip(),
              const SizedBox(height: 12),
              _buildFitAmplitudeHero(),
              const SizedBox(height: 16),
              _buildMuscularReadinessMatrix(),
              const SizedBox(height: 16),
              _buildDailyPrescriptionCard(),
              const SizedBox(height: 16),
              _buildTacticalMindsetBanner(),
              const SizedBox(height: 16),
              _buildActionTriggerDeck(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildHeader(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.hudSurfaceLowest.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.hudOnSurface),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.hudPrimary,
              boxShadow: [
                BoxShadow(
                  color: AppColors.hudPrimary.withValues(alpha: 0.8),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'PULSEFIT // BIO-TELEMETRY',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppColors.hudOnSurface,
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.sensors, size: 10, color: AppColors.hudPrimary),
                  const SizedBox(width: 4),
                  Text(
                    'SYNC: 100% ONLINE',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                      color: AppColors.hudOnSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.hudPrimary,
          ),
          child: const Center(
            child: Icon(Icons.person, size: 18, color: AppColors.hudOnPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildHudStatusStrip() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.hudSurfaceLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hudSurfaceHigh, width: 1),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.hudPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'SYS_STATUS: OPTIMAL',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: AppColors.hudPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.hudSurfaceHigh,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '[TODAY] // CYCLE 04',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hudTertiary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.hudSurfaceLowest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(4),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Icon(Icons.sync, size: 12, color: AppColors.hudTertiary),
                  const SizedBox(width: 4),
                  Text(
                    'HRV: 78MS',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.hudTertiary,
                    ),
                  ),
                  _buildTickerBullet(),
                  Text(
                    'REST HR: 54 BPM',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      color: AppColors.hudOnSurface,
                    ),
                  ),
                  _buildTickerBullet(),
                  Text(
                    'TEMP: 36.6°C',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      color: AppColors.hudOnSurface,
                    ),
                  ),
                  _buildTickerBullet(),
                  Text(
                    'SPO2: 99%',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.hudPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTickerBullet() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text('•', style: TextStyle(color: AppColors.hudOnSurfaceVariant)),
    );
  }

  Widget _buildFitAmplitudeHero() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.hudSurfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.hudPrimary.withValues(alpha: 0.25),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.hudPrimary.withValues(alpha: 0.08),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.monitor_heart, size: 18, color: AppColors.hudPrimary),
                  const SizedBox(width: 6),
                  Text(
                    'FIT AMPLITUDE // CNS READINESS',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: AppColors.hudOnSurface,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.hudSurfaceHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.hudPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'PR CANDIDATE',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AppColors.hudPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '92',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -2.0,
                          color: AppColors.hudPrimary,
                        ),
                      ),
                      Text(
                        '%',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hudPrimary.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'SYSTEM READINESS SCORE',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: AppColors.hudOnSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.check_circle, size: 14, color: AppColors.hudPrimary),
                      const SizedBox(width: 4),
                      Text(
                        'High neural velocity threshold detected',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.hudOnSurface,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const PulseRadialGauge(
                value: 92,
                scoreText: '78',
                label: 'HRV',
                unitText: 'MS',
                size: 88,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.hudSurfaceLowest.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.hudSurfaceHigh, width: 0.8),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ECG VECTOR FEED [CH-1 LIVE]',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                        color: AppColors.hudOnSurfaceVariant,
                      ),
                    ),
                    Text(
                      'AMP: 1.42 mV',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: AppColors.hudTertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const PulseSineWaveform(height: 46),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildTelemetryChip(
                  label: 'HRV BASELINE',
                  value: '+12%',
                  sub: 'vs 30d avg',
                  valueColor: AppColors.hudTertiary,
                  icon: Icons.north,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildTelemetryChip(
                  label: 'SLEEP STRUCT',
                  value: '8.4h',
                  sub: '89% Deep/REM',
                  valueColor: AppColors.hudSecondary,
                  icon: Icons.bedtime,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildTelemetryChip(
                  label: 'CNS STRAIN',
                  value: '18%',
                  sub: 'Low Systemic',
                  valueColor: AppColors.hudPrimary,
                  icon: Icons.bolt,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryChip({
    required String label,
    required String value,
    required String sub,
    required Color valueColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.hudSurfaceContainer,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.hudSurfaceHigh, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              color: AppColors.hudOnSurfaceVariant,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Icon(icon, size: 13, color: valueColor),
              const SizedBox(width: 2),
              FittedBox(
                child: Text(
                  value,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: valueColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 8,
              color: AppColors.hudOnSurfaceVariant,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMuscularReadinessMatrix() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.hudSurfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.hudSurfaceHigh, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.view_timeline, size: 18, color: AppColors.hudSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'MUSCULAR READINESS MATRIX',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: AppColors.hudOnSurface,
                    ),
                  ),
                ],
              ),
              Text(
                '72-HR SCAN',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.hudSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildMuscleGroupRow(
            title: 'Chest & Anterior Delts',
            percentage: 98,
            color: AppColors.hudPrimary,
            statusLeft: 'STATUS: FULLY RECOVERED',
            statusRight: 'PRIMED FOR OVERLOAD',
          ),
          const SizedBox(height: 14),
          _buildMuscleGroupRow(
            title: 'Back & Lat Latissimus',
            percentage: 91,
            color: AppColors.hudTertiary,
            statusLeft: 'STATUS: OPTIMAL',
            statusRight: 'HIGH CAPACITY READY',
          ),
          const SizedBox(height: 14),
          _buildMuscleGroupRow(
            title: 'Quadriceps & Hamstrings',
            percentage: 42,
            color: AppColors.hudError,
            statusLeft: 'HIGH FATIGUE (POST-SQUAT)',
            statusRight: 'ACTIVE RECOVERY',
            isWarning: true,
          ),
          const SizedBox(height: 14),
          _buildMuscleGroupRow(
            title: 'Core, Spinal Erectors & Grip',
            percentage: 85,
            color: AppColors.hudSecondary,
            statusLeft: 'STATUS: ELEVATED STABILITY',
            statusRight: 'PRIMED FOR BRACING',
          ),
        ],
      ),
    );
  }

  Widget _buildMuscleGroupRow({
    required String title,
    required int percentage,
    required Color color,
    required String statusLeft,
    required String statusRight,
    bool isWarning = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                ),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.hudOnSurface,
                  ),
                ),
              ],
            ),
            Text(
              '$percentage%',
              style: GoogleFonts.jetBrainsMono(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        PulseSegmentedLedBar(scorePercentage: percentage, activeColor: color),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                if (isWarning) ...[
                  Icon(Icons.warning, size: 10, color: color),
                  const SizedBox(width: 4),
                ],
                Text(
                  statusLeft,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
            Text(
              statusRight,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDailyPrescriptionCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.hudSurfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.hudPrimary.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.sports_score, size: 18, color: AppColors.hudPrimary),
                  const SizedBox(width: 6),
                  Text(
                    'DAILY PRESCRIPTION',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: AppColors.hudOnSurface,
                    ),
                  ),
                ],
              ),
              Text(
                'ALIGNED TO BIOMETRICS',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hudPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.hudSurfaceHigh,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TARGET: PUSH HYPERTROPHY',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.hudPrimary,
                  ),
                ),
                Text(
                  'TIER 4 COMPOUND',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hudOnSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'RECOMMENDED PRIMARY LIFT',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: AppColors.hudOnSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Barbell Bench Press',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.hudOnSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '4 Sets @ 85% 1RM (125 KG)',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.hudPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.hudSurfaceHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.fitness_center,
                  size: 24,
                  color: AppColors.hudPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.hudSurfaceLowest.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.hudSurfaceHigh, width: 0.8),
            ),
            child: Row(
              children: [
                const Icon(Icons.speed, size: 16, color: AppColors.hudTertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SYSTEMIC VOLUME CEILING',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.hudOnSurfaceVariant,
                        ),
                      ),
                      Text(
                        'Max 14 hard working sets before CNS threshold decay',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.hudTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.hudSurfaceContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'INTENSITY RATING',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hudOnSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const PulseIntensityDots(
                        activeDots: 4,
                        activeColor: AppColors.hudPrimary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'TIER 4 (HEAVY LOAD)',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hudPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.hudSurfaceContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'METABOLIC PROFILE',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hudOnSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'RPE 8.5 - 9.0',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hudOnSurface,
                        ),
                      ),
                      Text(
                        'EST: ~520 KCAL',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.hudSecondary,
                        ),
                      ),
                      Text(
                        'Lactate Clearance: High',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 8,
                          color: AppColors.hudOnSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTacticalMindsetBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.hudSurfaceHigh,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.hudPrimary.withValues(alpha: 0.2),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.psychology, size: 14, color: AppColors.hudPrimary),
              const SizedBox(width: 6),
              Text(
                'TACTICAL MINDSET',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppColors.hudPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'CNS velocity primed: Focus on explosive concentric bar speed.',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.hudOnSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTriggerDeck() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _isInitiating ? null : _onInitiateWorkout,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.hudPrimaryContainer,
              foregroundColor: AppColors.hudOnPrimary,
              elevation: 8,
              shadowColor: AppColors.hudPrimaryContainer.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      _isInitiating ? Icons.check_circle : Icons.power_settings_new,
                      size: 22,
                      color: AppColors.hudOnPrimary,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'COMMAND DIRECTIVE',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: AppColors.hudOnPrimaryFixedVariant,
                          ),
                        ),
                        Text(
                          'LOCK IN & INITIATE WORKOUT',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.hudOnPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.hudOnPrimary.withValues(alpha: 0.12),
                  ),
                  child: const Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: AppColors.hudOnPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: _onAdjustLoad,
                  icon: const Icon(Icons.tune, size: 14, color: AppColors.hudSecondary),
                  label: Text(
                    'ADJUST LOAD',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: AppColors.hudOnSurface,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.hudSurfaceLow,
                    side: const BorderSide(color: AppColors.hudSurfaceHigh),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: _onLogRestDay,
                  icon: const Icon(Icons.pause_circle, size: 14, color: AppColors.hudOnSurfaceVariant),
                  label: Text(
                    'LOG REST DAY',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: AppColors.hudOnSurfaceVariant,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.hudSurfaceLow,
                    side: const BorderSide(color: AppColors.hudSurfaceHigh),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
