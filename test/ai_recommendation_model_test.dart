import 'package:fitness_app/features/workout/models/ai_recommendation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AiRecommendation Model Deserialization & Schema Drift Resilience', () {
    test('safely parses standard JSON payload', () {
      final json = {
        'summary': {
          'sessions_analyzed': 5,
          'total_volume': 12500.5,
          'total_sets': 30,
          'total_reps': 300,
          'volume_by_muscle_group': {'Chest': 5000.0, 'Back': 7500.5},
          'most_trained_muscle_groups': ['Chest', 'Back'],
          'recently_untrained_muscle_groups': ['Legs'],
          'training_frequency_per_week': 3.5,
          'average_days_between_workouts': 2.0,
        },
        'recommendations': [
          {
            'title': 'Overload Squats',
            'category': 'progression',
            'description': 'Add 2.5kg to your bar',
            'priority': 'high',
          }
        ],
        'recovery': [
          {
            'title': 'Sleep',
            'description': 'Get 8 hours',
          }
        ],
        'next_workout': {
          'title': 'Leg Day',
          'reason': 'Legs were untrained',
          'exercises': [
            {'name': 'Barbell Squat', 'reason': 'Target quads'},
          ],
        },
        'generated_at': '2026-11-23T20:00:00.000Z',
        'sessions_analyzed': 5,
        'cached': false,
        'pipeline_source': 'rag',
      };

      final rec = AiRecommendation.fromJson(json);
      expect(rec.sessionsAnalyzed, 5);
      expect(rec.summary.totalVolume, 12500.5);
      expect(rec.recommendations.length, 1);
      expect(rec.recommendations.first.title, 'Overload Squats');
      expect(rec.recovery.first.title, 'Sleep');
      expect(rec.nextWorkout.title, 'Leg Day');
      expect(rec.nextWorkout.exercises.first.name, 'Barbell Squat');
      expect(rec.pipelineSource, 'rag');
    });

    test('safely handles untyped maps (_Map<dynamic, dynamic>) without throwing TypeError', () {
      // Simulates untyped Map from dynamic decoders or raw JSON
      final Map<dynamic, dynamic> untypedJson = <dynamic, dynamic>{
        'summary': <dynamic, dynamic>{
          'sessions_analyzed': 2,
          'total_volume': 4000,
          'total_sets': 10,
          'total_reps': 100,
          'volume_by_muscle_group': <dynamic, dynamic>{'Legs': 4000},
          'most_trained_muscle_groups': <dynamic>['Legs'],
          'recently_untrained_muscle_groups': <dynamic>['Chest'],
        },
        'recommendations': <dynamic>[
          <dynamic, dynamic>{
            'title': 'Train Chest',
            'category': 'volume',
            'description': 'Chest is lagging',
            'priority': 'normal',
          },
          'invalid string element that is not a map', // Should be skipped cleanly
          null, // Null element should be skipped cleanly
        ],
        'recovery': <dynamic>[
          <dynamic, dynamic>{
            'title': 'Hydrate',
            'description': 'Drink 3L water',
          },
          12345, // Invalid element should be skipped cleanly
        ],
        'next_workout': <dynamic, dynamic>{
          'title': 'Upper Body Push',
          'reason': 'Hit chest and triceps',
          'exercises': <dynamic>[
            <dynamic, dynamic>{
              'name': 'Bench Press',
              'reason': 'Compound chest builder',
            },
            null, // Invalid exercise should be skipped cleanly
          ],
        },
      };

      final rec = AiRecommendation.fromJson(Map<String, dynamic>.from(untypedJson));
      expect(rec.sessionsAnalyzed, 2);
      expect(rec.summary.totalVolume, 4000.0);
      expect(rec.summary.volumeByMuscleGroup['Legs'], 4000.0);
      // Ensure invalid non-map elements were safely filtered without TypeError
      expect(rec.recommendations.length, 1);
      expect(rec.recommendations.first.title, 'Train Chest');
      expect(rec.recovery.length, 1);
      expect(rec.recovery.first.title, 'Hydrate');
      expect(rec.nextWorkout.exercises.length, 1);
      expect(rec.nextWorkout.exercises.first.name, 'Bench Press');
    });

    test('safely handles schema drift key aliases and missing fields', () {
      final driftedJson = {
        'workout_summary': {
          'total_sessions': 4,
          'volume': 8000.0,
          'sets': 20,
          'reps': 200,
          'muscle_volume': {'Back': 8000},
          'most_trained': ['Back'],
          'untrained_muscle_groups': ['Chest', 'Legs'],
        },
        'suggestions': [
          {
            'headline': 'Overload Rows',
            'focus': 'progression',
            'details': 'Add weight',
            'urgency': 'high',
          }
        ],
        'recovery_items': [
          {
            'headline': 'Rest day',
            'details': 'Take 24 hours of rest',
          }
        ],
        'suggested_workout': {
          'workout_name': 'Chest & Core Focus',
          'rationale': 'Balance posterior chain',
          'movements': [
            {'exercise': 'Incline DB Press', 'purpose': 'Upper chest development'}
          ],
        },
        'source': 'fallback',
        'is_cached': true,
      };

      final rec = AiRecommendation.fromJson(driftedJson);
      expect(rec.sessionsAnalyzed, 4);
      expect(rec.cached, true);
      expect(rec.pipelineSource, 'fallback');
      expect(rec.summary.totalVolume, 8000.0);
      expect(rec.summary.volumeByMuscleGroup['Back'], 8000.0);
      expect(rec.recommendations.first.title, 'Overload Rows');
      expect(rec.recommendations.first.category, 'progression');
      expect(rec.recommendations.first.description, 'Add weight');
      expect(rec.recommendations.first.priority, 'high');
      expect(rec.recovery.first.title, 'Rest day');
      expect(rec.recovery.first.description, 'Take 24 hours of rest');
      expect(rec.nextWorkout.title, 'Chest & Core Focus');
      expect(rec.nextWorkout.reason, 'Balance posterior chain');
      expect(rec.nextWorkout.exercises.first.name, 'Incline DB Press');
      expect(rec.nextWorkout.exercises.first.reason, 'Upper chest development');
    });

    test('handles completely empty or null fields gracefully', () {
      final emptyJson = <String, dynamic>{};
      final rec = AiRecommendation.fromJson(emptyJson);

      expect(rec.sessionsAnalyzed, 0);
      expect(rec.summary.totalVolume, 0.0);
      expect(rec.summary.sessionsAnalyzed, 0);
      expect(rec.recommendations, isEmpty);
      expect(rec.recovery, isEmpty);
      expect(rec.nextWorkout.title, 'Balanced Workout');
      expect(rec.nextWorkout.exercises, isEmpty);
      expect(rec.cached, false);
      expect(rec.pipelineSource, 'rag');
    });

    test('safely parses string-encoded numbers, booleans, and envelope-wrapped responses', () {
      final wrappedJson = {
        'data': {
          'summary': {
            'sessions_analyzed': '8',
            'total_volume': '22500.75',
            'total_sets': '45',
            'total_reps': '450',
            'volume_by_muscle_group': {'Chest': '10000.5', 'Back': 12500.25},
            'most_trained_muscle_groups': 'Chest, Back',
            'recently_untrained_muscle_groups': 'Legs, Shoulders',
            'training_frequency_per_week': '4.2',
            'average_days_between_workouts': '1.6',
          },
          'recommendations': [
            {
              'title': 'Compound barbell lifts for progressive overload',
              'description': 'Increase volume on squats',
            },
          ],
          'recovery': [
            {
              'title': 'Hydration',
              'description': 'Sleep 8 hours and drink electrolytes',
            },
          ],
          'next_workout': {
            'title': 'Lower Body Heavy',
            'reason': 'Leg volume balance',
            'exercises': [
              {'name': 'Barbell Squat', 'reason': 'Target quads'},
              {'name': 'Romanian Deadlift', 'reason': 'Target hamstrings'},
            ],
          },
          'sessions_analyzed': '8',
          'cached': 'true',
          'pipeline_source': 'rag',
        }
      };

      final rec = AiRecommendation.fromJson(wrappedJson);
      expect(rec.sessionsAnalyzed, 8);
      expect(rec.cached, true);
      expect(rec.summary.totalVolume, 22500.75);
      expect(rec.summary.totalSets, 45);
      expect(rec.summary.totalReps, 450);
      expect(rec.summary.volumeByMuscleGroup['Chest'], 10000.5);
      expect(rec.summary.mostTrainedMuscleGroups, ['Chest', 'Back']);
      expect(rec.summary.recentlyUntrainedMuscleGroups, ['Legs', 'Shoulders']);
      expect(rec.summary.trainingFrequencyPerWeek, 4.2);
      expect(rec.summary.averageDaysBetweenWorkouts, 1.6);
      expect(rec.recommendations.length, 1);
      expect(rec.recommendations.first.title, 'Compound barbell lifts for progressive overload');
      expect(rec.recovery.length, 1);
      expect(rec.recovery.first.description, 'Sleep 8 hours and drink electrolytes');
      expect(rec.nextWorkout.title, 'Lower Body Heavy');
      expect(rec.nextWorkout.exercises.length, 2);
      expect(rec.nextWorkout.exercises[0].name, 'Barbell Squat');
      expect(rec.nextWorkout.exercises[1].name, 'Romanian Deadlift');
    });
  });
}
