import 'package:equatable/equatable.dart';

enum ExperienceLevel {
  beginner,
  intermediate,
  expert;

  static ExperienceLevel? fromValue(String? value) {
    return switch (value) {
      'beginner' => ExperienceLevel.beginner,
      'intermediate' => ExperienceLevel.intermediate,
      'expert' => ExperienceLevel.expert,
      _ => null,
    };
  }
}

class TalentProfile extends Equatable {
  const TalentProfile({
    required this.userId,
    required this.specialty,
    this.experienceLevel,
    this.hourlyRate,
    this.availability = true,
    this.completedTasksCount = 0,
    this.averageRating = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String userId;
  final String specialty;
  final ExperienceLevel? experienceLevel;
  final double? hourlyRate;
  final bool availability;
  final int completedTasksCount;
  final double averageRating;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [
        userId,
        specialty,
        experienceLevel,
        hourlyRate,
        availability,
        completedTasksCount,
        averageRating,
      ];
}
