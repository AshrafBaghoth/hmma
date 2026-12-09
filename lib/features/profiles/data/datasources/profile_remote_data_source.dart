import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/appwrite/app_permissions.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/business_profile.dart';
import '../../domain/entities/talent_profile.dart';

/// CRUD over the shared `profiles` table (display identity for every user).
class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._appwrite);

  final AppwriteService _appwrite;

  Future<AppUser?> getProfile(String userId) async {
    try {
      final row = await _appwrite.tables.getRow(
        databaseId: AppConfig.databaseId,
        tableId: 'profiles',
        rowId: userId,
      );
      return mapProfileRow(row);
    } on AppwriteException catch (e) {
      if (e.code != 404) rethrow;
    }
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'profiles',
      queries: [
        Query.equal('user_id', userId),
        Query.limit(1),
      ],
    );
    if (list.rows.isEmpty) return null;
    return mapProfileRow(list.rows.first);
  }

  Future<AppUser> createProfile({
    required String userId,
    required String fullName,
    required UserRole role,
    String? email,
    String? phone,
    String city = AppConfig.defaultCity,
    String? district,
    String? bio,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    try {
      final row = await _appwrite.tables.createRow(
        databaseId: AppConfig.databaseId,
        tableId: 'profiles',
        rowId: userId,
        data: {
          'user_id': userId,
          'full_name': fullName.trim(),
          'email': AppUtils.trimmedOrNull(email),
          'phone': AppUtils.trimmedOrNull(phone),
          'role': role.value,
          'city': city,
          'district': AppUtils.trimmedOrNull(district),
          'bio': AppUtils.trimmedOrNull(bio),
          'is_active': true,
          'is_verified': false,
          'created_at': now,
          'updated_at': now,
        },
        permissions: [
          AppPermissions.readAny(),
          AppPermissions.updateUser(userId),
          AppPermissions.deleteUser(userId),
        ],
      );
      return mapProfileRow(row);
    } on AppwriteException catch (e) {
      if (e.code == 409) {
        final existing = await getProfile(userId);
        if (existing != null) return existing;
      }
      rethrow;
    }
  }

  Future<AppUser> updateProfile({
    required String userId,
    required Map<String, dynamic> changes,
  }) async {
    final row = await _appwrite.tables.updateRow(
      databaseId: AppConfig.databaseId,
      tableId: 'profiles',
      rowId: userId,
      data: {
        ...changes,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
    return mapProfileRow(row);
  }

  Future<List<AppUser>> listProfilesByIds(List<String> userIds) async {
    if (userIds.isEmpty) return const [];
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'profiles',
      queries: [
        Query.equal('user_id', userIds),
        Query.limit(userIds.length),
      ],
    );
    return list.rows.map(mapProfileRow).toList();
  }

  AppUser mapProfileRow(Row row) {
    final data = row.data;
    return AppUser(
      id: row.$id,
      userId: (data['user_id'] ?? row.$id).toString(),
      fullName: (data['full_name'] ?? '').toString(),
      role: UserRole.fromValue(data['role']?.toString()),
      email: data['email']?.toString(),
      phone: data['phone']?.toString(),
      avatarFileId: data['avatar_file_id']?.toString(),
      city: (data['city'] ?? AppConfig.defaultCity).toString(),
      district: data['district']?.toString(),
      bio: data['bio']?.toString(),
      isActive: data['is_active'] as bool? ?? true,
      isVerified: data['is_verified'] as bool? ?? false,
      createdAt: AppUtils.parseDate(data['created_at']),
      updatedAt: AppUtils.parseDate(data['updated_at']),
    );
  }
}

/// Manages the role-specific rows created on registration.
class ProfileSetupDataSource {
  ProfileSetupDataSource(this._appwrite);

  final AppwriteService _appwrite;

  Future<void> ensureRoleProfile({
    required String userId,
    required UserRole role,
    String specialty = 'general',
    String? businessName,
    String? businessDescription,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    if (role == UserRole.talent) {
      try {
        await _appwrite.tables.getRow(
          databaseId: AppConfig.databaseId,
          tableId: 'talent_profiles',
          rowId: userId,
        );
        return;
      } on AppwriteException catch (e) {
        if (e.code != 404) rethrow;
      }
      try {
        await _appwrite.tables.createRow(
          databaseId: AppConfig.databaseId,
          tableId: 'talent_profiles',
          rowId: userId,
          data: {
            'user_id': userId,
            'specialty': specialty,
            'availability': true,
            'completed_tasks_count': 0,
            'average_rating': 0,
            'created_at': now,
            'updated_at': now,
          },
          permissions: AppPermissions.publicReadOwnerWrite(userId),
        );
      } on AppwriteException catch (e) {
        if (e.code != 409) rethrow;
      }
    } else {
      try {
        await _appwrite.tables.getRow(
          databaseId: AppConfig.databaseId,
          tableId: 'business_profiles',
          rowId: userId,
        );
        return;
      } on AppwriteException catch (e) {
        if (e.code != 404) rethrow;
      }
      try {
        await _appwrite.tables.createRow(
          databaseId: AppConfig.databaseId,
          tableId: 'business_profiles',
          rowId: userId,
          data: {
            'user_id': userId,
            'business_name':
                AppUtils.trimmedOrNull(businessName) ?? 'My Business',
            'business_description':
                AppUtils.trimmedOrNull(businessDescription),
            'city': AppConfig.defaultCity,
            'completed_tasks_count': 0,
            'created_at': now,
            'updated_at': now,
          },
          permissions: AppPermissions.publicReadOwnerWrite(userId),
        );
      } on AppwriteException catch (e) {
        if (e.code != 409) rethrow;
      }
    }
  }

  Future<TalentProfile?> getTalentProfile(String userId) async {
    try {
      final row = await _appwrite.tables.getRow(
        databaseId: AppConfig.databaseId,
        tableId: 'talent_profiles',
        rowId: userId,
      );
      final d = row.data;
      return TalentProfile(
        userId: (d['user_id'] ?? userId).toString(),
        specialty: (d['specialty'] ?? 'general').toString(),
        experienceLevel:
            ExperienceLevel.fromValue(d['experience_level']?.toString()),
        hourlyRate: (d['hourly_rate'] as num?)?.toDouble(),
        availability: d['availability'] as bool? ?? true,
        completedTasksCount:
            (d['completed_tasks_count'] as num?)?.toInt() ?? 0,
        averageRating: (d['average_rating'] as num?)?.toDouble() ?? 0,
        createdAt: AppUtils.parseDate(d['created_at']),
        updatedAt: AppUtils.parseDate(d['updated_at']),
      );
    } on AppwriteException catch (e) {
      if (e.code == 404) return null;
      rethrow;
    }
  }

  Future<void> updateTalentProfile({
    required String userId,
    required Map<String, dynamic> changes,
  }) async {
    await _appwrite.tables.updateRow(
      databaseId: AppConfig.databaseId,
      tableId: 'talent_profiles',
      rowId: userId,
      data: {
        ...changes,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<BusinessProfile?> getBusinessProfile(String userId) async {
    try {
      final row = await _appwrite.tables.getRow(
        databaseId: AppConfig.databaseId,
        tableId: 'business_profiles',
        rowId: userId,
      );
      final d = row.data;
      return BusinessProfile(
        userId: (d['user_id'] ?? userId).toString(),
        businessName: (d['business_name'] ?? '').toString(),
        businessDescription: d['business_description']?.toString(),
        businessCategory: d['business_category']?.toString(),
        businessLogoFileId: d['business_logo_file_id']?.toString(),
        city: (d['city'] ?? AppConfig.defaultCity).toString(),
        district: d['district']?.toString(),
        completedTasksCount:
            (d['completed_tasks_count'] as num?)?.toInt() ?? 0,
        createdAt: AppUtils.parseDate(d['created_at']),
        updatedAt: AppUtils.parseDate(d['updated_at']),
      );
    } on AppwriteException catch (e) {
      if (e.code == 404) return null;
      rethrow;
    }
  }

  Future<void> updateBusinessProfile({
    required String userId,
    required Map<String, dynamic> changes,
  }) async {
    await _appwrite.tables.updateRow(
      databaseId: AppConfig.databaseId,
      tableId: 'business_profiles',
      rowId: userId,
      data: {
        ...changes,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }
}
