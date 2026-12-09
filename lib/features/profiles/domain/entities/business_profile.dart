import 'package:equatable/equatable.dart';

class BusinessProfile extends Equatable {
  const BusinessProfile({
    required this.userId,
    required this.businessName,
    this.businessDescription,
    this.businessCategory,
    this.businessLogoFileId,
    this.city = 'Aden',
    this.district,
    this.completedTasksCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String userId;
  final String businessName;
  final String? businessDescription;
  final String? businessCategory;
  final String? businessLogoFileId;
  final String city;
  final String? district;
  final int completedTasksCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [
        userId,
        businessName,
        businessDescription,
        businessCategory,
        businessLogoFileId,
        city,
        district,
        completedTasksCount,
      ];
}
