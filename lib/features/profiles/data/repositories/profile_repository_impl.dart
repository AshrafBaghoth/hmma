import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/services/appwrite/storage_service.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/portfolio_item.dart';
import '../../domain/entities/profile_bundle.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/portfolio_remote_data_source.dart';
import '../datasources/profile_remote_data_source.dart';
import '../datasources/skill_remote_data_source.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({
    required ProfileRemoteDataSource profiles,
    required ProfileSetupDataSource setup,
    required SkillRemoteDataSource skills,
    required PortfolioRemoteDataSource portfolio,
    required StorageService storage,
  })  : _profiles = profiles,
        _setup = setup,
        _skills = skills,
        _portfolio = portfolio,
        _storage = storage;

  final ProfileRemoteDataSource _profiles;
  final ProfileSetupDataSource _setup;
  final SkillRemoteDataSource _skills;
  final PortfolioRemoteDataSource _portfolio;
  final StorageService _storage;

  @override
  Future<Either<Failure, ProfileBundle>> loadBundle(String userId) async {
    try {
      final user = await _profiles.getProfile(userId);
      if (user == null) return const Left(NotFoundFailure('Profile not found.'));
      final allSkills = await _skills.listAll();
      if (user.isTalent) {
        final talent = await _setup.getTalentProfile(userId);
        final skills = await _skills.listUserSkills(userId);
        final portfolio = await _portfolio.listForUser(userId);
        return Right(
          ProfileBundle(
            user: user,
            talent: talent,
            skills: skills,
            portfolio: portfolio,
            allSkills: allSkills,
          ),
        );
      }
      final business = await _setup.getBusinessProfile(userId);
      return Right(
        ProfileBundle(user: user, business: business, allSkills: allSkills),
      );
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, AppUser>> updateBase({
    required String userId,
    required Map<String, dynamic> changes,
  }) async {
    try {
      return Right(
        await _profiles.updateProfile(userId: userId, changes: changes),
      );
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateTalent({
    required String userId,
    required Map<String, dynamic> changes,
  }) async {
    try {
      await _setup.updateTalentProfile(userId: userId, changes: changes);
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateBusiness({
    required String userId,
    required Map<String, dynamic> changes,
  }) async {
    try {
      await _setup.updateBusinessProfile(userId: userId, changes: changes);
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> saveSkills({
    required String userId,
    required List<String> skillIds,
  }) async {
    try {
      await _skills.setUserSkills(userId, skillIds);
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, PortfolioItem>> addPortfolio({
    required String userId,
    required String title,
    String? description,
    String? imageFileId,
    String? externalUrl,
    String? category,
  }) async {
    try {
      return Right(await _portfolio.createItem(
        userId: userId,
        title: title,
        description: description,
        imageFileId: imageFileId,
        externalUrl: externalUrl,
        category: category,
      ));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> deletePortfolio(String itemId) async {
    try {
      await _portfolio.deleteItem(itemId);
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, String>> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    try {
      final fileId = await _storage.upload(
        userId: userId,
        bytes: bytes,
        fileName: fileName,
        publicRead: true,
      );
      await _profiles.updateProfile(
        userId: userId,
        changes: {'avatar_file_id': fileId},
      );
      return Right(fileId);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }
}
