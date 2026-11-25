int _parseInt(dynamic value, [int defaultValue = 0]) {
  if (value is num) return value.toInt();
  if (value is String) {
    return int.tryParse(value) ??
        (double.tryParse(value)?.toInt() ?? defaultValue);
  }
  return defaultValue;
}

double _parseDouble(dynamic value, [double defaultValue = 0.0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? defaultValue;
  return defaultValue;
}

double? _parseNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

bool _parseBool(dynamic value, [bool defaultValue = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.toLowerCase().trim();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return defaultValue;
}

class RecommendationSummary {
  const RecommendationSummary({
    required this.sessionsAnalyzed,
    required this.totalVolume,
    required this.totalSets,
    required this.totalReps,
    required this.volumeByMuscleGroup,
    required this.mostTrainedMuscleGroups,
    required this.recentlyUntrainedMuscleGroups,
    this.trainingFrequencyPerWeek,
    this.averageDaysBetweenWorkouts,
  });

  final int sessionsAnalyzed;
  final double totalVolume;
  final int totalSets;
  final int totalReps;
  final Map<String, double> volumeByMuscleGroup;
  final List<String> mostTrainedMuscleGroups;
  final List<String> recentlyUntrainedMuscleGroups;
  final double? trainingFrequencyPerWeek;
  final double? averageDaysBetweenWorkouts;

  factory RecommendationSummary.fromJson(Map<String, dynamic> json) {
    final rawVolume = json['volume_by_muscle_group'] ??
        json['muscle_volume'] ??
        json['volumeByMuscleGroup'];
    final volumeMap = <String, double>{};
    if (rawVolume is Map) {
      rawVolume.forEach((k, v) {
        if (v is num) {
          volumeMap[k.toString()] = v.toDouble();
        } else if (v is String) {
          final parsed = double.tryParse(v);
          if (parsed != null) volumeMap[k.toString()] = parsed;
        }
      });
    }

    final rawMostTrained = json['most_trained_muscle_groups'] ??
        json['most_trained'] ??
        json['mostTrainedMuscleGroups'];
    final List<String> mostTrained;
    if (rawMostTrained is List) {
      mostTrained = rawMostTrained
          .where((e) => e != null)
          .map((e) => e.toString())
          .toList();
    } else if (rawMostTrained is String && rawMostTrained.isNotEmpty) {
      mostTrained = rawMostTrained
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else {
      mostTrained = const <String>[];
    }

    final rawUntrained = json['recently_untrained_muscle_groups'] ??
        json['recently_untrained'] ??
        json['untrained_muscle_groups'] ??
        json['recentlyUntrainedMuscleGroups'];
    final List<String> untrained;
    if (rawUntrained is List) {
      untrained = rawUntrained
          .where((e) => e != null)
          .map((e) => e.toString())
          .toList();
    } else if (rawUntrained is String && rawUntrained.isNotEmpty) {
      untrained = rawUntrained
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else {
      untrained = const <String>[];
    }

    final rawSessions = json['sessions_analyzed'] ??
        json['total_sessions'] ??
        json['sessionsAnalyzed'] ??
        json['sessions_count'];
    final rawVolumeTotal = json['total_volume'] ??
        json['volume'] ??
        json['totalVolume'] ??
        json['total_volume_kg'];
    final rawSets = json['total_sets'] ?? json['sets'] ?? json['totalSets'];
    final rawReps = json['total_reps'] ?? json['reps'] ?? json['totalReps'];
    final rawFreq = json['training_frequency_per_week'] ??
        json['frequency_per_week'] ??
        json['trainingFrequencyPerWeek'];
    final rawAvgDays = json['average_days_between_workouts'] ??
        json['avg_days_between_workouts'] ??
        json['averageDaysBetweenWorkouts'];

    return RecommendationSummary(
      sessionsAnalyzed: _parseInt(rawSessions, 0),
      totalVolume: _parseDouble(rawVolumeTotal, 0.0),
      totalSets: _parseInt(rawSets, 0),
      totalReps: _parseInt(rawReps, 0),
      volumeByMuscleGroup: volumeMap,
      mostTrainedMuscleGroups: mostTrained,
      recentlyUntrainedMuscleGroups: untrained,
      trainingFrequencyPerWeek: _parseNullableDouble(rawFreq),
      averageDaysBetweenWorkouts: _parseNullableDouble(rawAvgDays),
    );
  }

  Map<String, dynamic> toJson() => {
        'sessions_analyzed': sessionsAnalyzed,
        'total_volume': totalVolume,
        'total_sets': totalSets,
        'total_reps': totalReps,
        'volume_by_muscle_group': volumeByMuscleGroup,
        'most_trained_muscle_groups': mostTrainedMuscleGroups,
        'recently_untrained_muscle_groups': recentlyUntrainedMuscleGroups,
        'training_frequency_per_week': trainingFrequencyPerWeek,
        'average_days_between_workouts': averageDaysBetweenWorkouts,
      };
}

class SingleRecommendation {
  const SingleRecommendation({
    required this.title,
    required this.category,
    required this.description,
    this.priority = 'normal',
  });

  final String title;
  final String category;
  final String description;
  final String priority;

  factory SingleRecommendation.fromJson(Map<String, dynamic> json) {
    return SingleRecommendation(
      title: (json['title'] ??
              json['headline'] ??
              json['name'] ??
              json['recommendation'] ??
              json['rec_title'])
          ?.toString() ??
          'Training Recommendation',
      category: (json['category'] ??
              json['type'] ??
              json['focus'] ??
              json['muscle_group'] ??
              json['tag'])
          ?.toString() ??
          'general',
      description: (json['description'] ??
              json['details'] ??
              json['explanation'] ??
              json['text'] ??
              json['guidance'] ??
              json['action'])
          ?.toString() ??
          '',
      priority: (json['priority'] ??
              json['urgency'] ??
              json['importance'] ??
              json['level'])
          ?.toString() ??
          'normal',
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'category': category,
        'description': description,
        'priority': priority,
      };
}

class RecoveryItem {
  const RecoveryItem({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  factory RecoveryItem.fromJson(Map<String, dynamic> json) {
    return RecoveryItem(
      title: (json['title'] ??
              json['headline'] ??
              json['name'] ??
              json['protocol'] ??
              json['recovery_title'])
          ?.toString() ??
          'Recovery Guidance',
      description: (json['description'] ??
              json['details'] ??
              json['explanation'] ??
              json['guidance'] ??
              json['text'])
          ?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
      };
}

class NextExerciseItem {
  const NextExerciseItem({
    required this.name,
    required this.reason,
  });

  final String name;
  final String reason;

  factory NextExerciseItem.fromJson(Map<String, dynamic> json) {
    return NextExerciseItem(
      name: (json['name'] ??
              json['exercise'] ??
              json['exercise_name'] ??
              json['movement'] ??
              json['title'])
          ?.toString() ??
          '',
      reason: (json['reason'] ??
              json['why'] ??
              json['description'] ??
              json['purpose'] ??
              json['rationale'] ??
              json['notes'])
          ?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'reason': reason,
      };
}

class NextWorkout {
  const NextWorkout({
    required this.title,
    required this.reason,
    required this.exercises,
  });

  final String title;
  final String reason;
  final List<NextExerciseItem> exercises;

  factory NextWorkout.fromJson(Map<String, dynamic> json) {
    final rawExercises = json['exercises'] ??
        json['movements'] ??
        json['workout_exercises'] ??
        json['items'] ??
        json['exercise_list'];
    final exercises = <NextExerciseItem>[];
    if (rawExercises is List) {
      for (final e in rawExercises) {
        if (e is Map) {
          exercises.add(NextExerciseItem.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    } else if (rawExercises is Map) {
      exercises.add(NextExerciseItem.fromJson(Map<String, dynamic>.from(rawExercises)));
    }

    return NextWorkout(
      title: (json['title'] ??
              json['name'] ??
              json['workout_name'] ??
              json['routine'] ??
              json['routine_name'])
          ?.toString() ??
          'Next Suggested Routine',
      reason: (json['reason'] ??
              json['why'] ??
              json['description'] ??
              json['rationale'] ??
              json['purpose'] ??
              json['focus'])
          ?.toString() ??
          '',
      exercises: exercises,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'reason': reason,
        'exercises': exercises.map((e) => e.toJson()).toList(),
      };
}

class AiRecommendation {
  const AiRecommendation({
    required this.summary,
    required this.recommendations,
    required this.recovery,
    required this.nextWorkout,
    required this.generatedAt,
    required this.sessionsAnalyzed,
    this.cached = false,
    this.pipelineSource = 'rag',
  });

  final RecommendationSummary summary;
  final List<SingleRecommendation> recommendations;
  final List<RecoveryItem> recovery;
  final NextWorkout nextWorkout;
  final DateTime generatedAt;
  final int sessionsAnalyzed;
  final bool cached;
  final String pipelineSource;

  factory AiRecommendation.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> sourceJson;
    if (json.containsKey('data') && json['data'] is Map) {
      sourceJson = Map<String, dynamic>.from(json['data'] as Map);
    } else if (json.containsKey('response') && json['response'] is Map) {
      sourceJson = Map<String, dynamic>.from(json['response'] as Map);
    } else {
      sourceJson = json;
    }

    final rawSummary = sourceJson['summary'] ??
        sourceJson['workout_summary'] ??
        sourceJson['stats_summary'];
    final RecommendationSummary summary;
    if (rawSummary is Map) {
      summary = RecommendationSummary.fromJson(
        Map<String, dynamic>.from(rawSummary),
      );
    } else {
      summary = const RecommendationSummary(
        sessionsAnalyzed: 0,
        totalVolume: 0,
        totalSets: 0,
        totalReps: 0,
        volumeByMuscleGroup: {},
        mostTrainedMuscleGroups: [],
        recentlyUntrainedMuscleGroups: [],
      );
    }

    final rawRecs = sourceJson['recommendations'] ??
        sourceJson['suggestions'] ??
        sourceJson['recs'] ??
        sourceJson['recommendation_list'];
    final recommendations = <SingleRecommendation>[];
    if (rawRecs is List) {
      for (final e in rawRecs) {
        if (e is Map) {
          recommendations.add(
            SingleRecommendation.fromJson(Map<String, dynamic>.from(e)),
          );
        }
      }
    } else if (rawRecs is Map) {
      recommendations.add(
        SingleRecommendation.fromJson(Map<String, dynamic>.from(rawRecs)),
      );
    }

    final rawRecovery = sourceJson['recovery'] ??
        sourceJson['recovery_items'] ??
        sourceJson['recovery_guidance'] ??
        sourceJson['recovery_protocol'];
    final recovery = <RecoveryItem>[];
    if (rawRecovery is List) {
      for (final e in rawRecovery) {
        if (e is Map) {
          recovery.add(
            RecoveryItem.fromJson(Map<String, dynamic>.from(e)),
          );
        }
      }
    } else if (rawRecovery is Map) {
      recovery.add(
        RecoveryItem.fromJson(Map<String, dynamic>.from(rawRecovery)),
      );
    }

    final rawNextWorkout = sourceJson['next_workout'] ??
        sourceJson['nextWorkout'] ??
        sourceJson['suggested_workout'] ??
        sourceJson['next_routine'] ??
        sourceJson['upcoming_workout'];
    final NextWorkout nextWorkout;
    if (rawNextWorkout is Map) {
      nextWorkout = NextWorkout.fromJson(
        Map<String, dynamic>.from(rawNextWorkout),
      );
    } else {
      nextWorkout = const NextWorkout(
        title: 'Balanced Workout',
        reason: 'Keep training consistently',
        exercises: [],
      );
    }

    final rawGeneratedAt = sourceJson['generated_at'] ??
        sourceJson['timestamp'] ??
        sourceJson['created_at'] ??
        sourceJson['generatedAt'];
    final rawSessions = sourceJson['sessions_analyzed'] ??
        sourceJson['total_sessions'] ??
        sourceJson['sessionsAnalyzed'] ??
        sourceJson['sessions_count'] ??
        summary.sessionsAnalyzed;
    final rawCached = sourceJson['cached'] ?? sourceJson['is_cached'];
    final rawSource = sourceJson['pipeline_source'] ??
        sourceJson['source'] ??
        sourceJson['pipelineSource'];

    return AiRecommendation(
      summary: summary,
      recommendations: recommendations,
      recovery: recovery,
      nextWorkout: nextWorkout,
      generatedAt: rawGeneratedAt != null
          ? DateTime.tryParse(rawGeneratedAt.toString()) ?? DateTime.now()
          : DateTime.now(),
      sessionsAnalyzed: _parseInt(rawSessions, summary.sessionsAnalyzed),
      cached: _parseBool(rawCached, false),
      pipelineSource: rawSource?.toString() ?? 'rag',
    );
  }

  Map<String, dynamic> toJson() => {
        'summary': summary.toJson(),
        'recommendations': recommendations.map((e) => e.toJson()).toList(),
        'recovery': recovery.map((e) => e.toJson()).toList(),
        'next_workout': nextWorkout.toJson(),
        'generated_at': generatedAt.toIso8601String(),
        'sessions_analyzed': sessionsAnalyzed,
        'cached': cached,
        'pipeline_source': pipelineSource,
      };
}
