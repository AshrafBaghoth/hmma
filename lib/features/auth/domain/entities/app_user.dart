import 'package:equatable/equatable.dart';

enum UserRole {
  talent,
  businessOwner;

  String get value =>
      this == UserRole.talent ? 'talent' : 'business_owner';

  static UserRole fromValue(String? value) {
    return value == 'business_owner'
        ? UserRole.businessOwner
        : UserRole.talent;
  }
}

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.role,
    this.email,
    this.phone,
    this.avatarFileId,
    this.city = 'Aden',
    this.district,
    this.bio,
    this.isActive = true,
    this.isVerified = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String fullName;
  final UserRole role;
  final String? email;
  final String? phone;
  final String? avatarFileId;
  final String city;
  final String? district;
  final String? bio;
  final bool isActive;
  final bool isVerified;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isTalent => role == UserRole.talent;
  bool get isBusinessOwner => role == UserRole.businessOwner;

  AppUser copyWith({
    String? fullName,
    String? phone,
    String? avatarFileId,
    String? city,
    String? district,
    String? bio,
  }) {
    return AppUser(
      id: id,
      userId: userId,
      fullName: fullName ?? this.fullName,
      role: role,
      email: email,
      phone: phone ?? this.phone,
      avatarFileId: avatarFileId ?? this.avatarFileId,
      city: city ?? this.city,
      district: district ?? this.district,
      bio: bio ?? this.bio,
      isActive: isActive,
      isVerified: isVerified,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        fullName,
        role,
        email,
        phone,
        avatarFileId,
        city,
        district,
        bio,
        isActive,
        isVerified,
      ];
}
