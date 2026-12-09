import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../entities/portfolio_item.dart';
import '../entities/profile_bundle.dart';
import '../repositories/profile_repository.dart';

class UpdateBaseParams {
  const UpdateBaseParams({required this.userId, required this.changes});
  final String userId;
  final Map<String, dynamic> changes;
}

class UpdateRoleParams {
  const UpdateRoleParams({required this.userId, required this.changes});
  final String userId;
  final Map<String, dynamic> changes;
}

class SaveSkillsParams {
  const SaveSkillsParams({required this.userId, required this.skillIds});
  final String userId;
  final List<String> skillIds;
}

class AddPortfolioParams {
  const AddPortfolioParams({
    required this.userId,
    required this.title,
    this.description,
    this.imageFileId,
    this.externalUrl,
    this.category,
  });
  final String userId;
  final String title;
  final String? description;
  final String? imageFileId;
  final String? externalUrl;
  final String? category;
}

class UploadAvatarParams {
  const UploadAvatarParams({
    required this.userId,
    required this.bytes,
    required this.fileName,
  });
  final String userId;
  final Uint8List bytes;
  final String fileName;
}

class LoadProfileBundleUseCase
    implements UseCase<ProfileBundle, String> {
  LoadProfileBundleUseCase(this._repository);
  final ProfileRepository _repository;

  @override
  Future<Either<Failure, ProfileBundle>> call(String params) =>
      _repository.loadBundle(params);
}

class UpdateBaseProfileUseCase
    implements UseCase<AppUser, UpdateBaseParams> {
  UpdateBaseProfileUseCase(this._repository);
  final ProfileRepository _repository;

  @override
  Future<Either<Failure, AppUser>> call(UpdateBaseParams params) =>
      _repository.updateBase(userId: params.userId, changes: params.changes);
}

class UpdateTalentProfileUseCase
    implements UseCase<Unit, UpdateRoleParams> {
  UpdateTalentProfileUseCase(this._repository);
  final ProfileRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(UpdateRoleParams params) =>
      _repository.updateTalent(userId: params.userId, changes: params.changes);
}

class UpdateBusinessProfileUseCase
    implements UseCase<Unit, UpdateRoleParams> {
  UpdateBusinessProfileUseCase(this._repository);
  final ProfileRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(UpdateRoleParams params) =>
      _repository.updateBusiness(userId: params.userId, changes: params.changes);
}

class SaveSkillsUseCase implements UseCase<Unit, SaveSkillsParams> {
  SaveSkillsUseCase(this._repository);
  final ProfileRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(SaveSkillsParams params) =>
      _repository.saveSkills(userId: params.userId, skillIds: params.skillIds);
}

class AddPortfolioUseCase
    implements UseCase<PortfolioItem, AddPortfolioParams> {
  AddPortfolioUseCase(this._repository);
  final ProfileRepository _repository;

  @override
  Future<Either<Failure, PortfolioItem>> call(AddPortfolioParams params) =>
      _repository.addPortfolio(
        userId: params.userId,
        title: params.title,
        description: params.description,
        imageFileId: params.imageFileId,
        externalUrl: params.externalUrl,
        category: params.category,
      );
}

class DeletePortfolioUseCase implements UseCase<Unit, String> {
  DeletePortfolioUseCase(this._repository);
  final ProfileRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(String params) =>
      _repository.deletePortfolio(params);
}

class UploadAvatarUseCase implements UseCase<String, UploadAvatarParams> {
  UploadAvatarUseCase(this._repository);
  final ProfileRepository _repository;

  @override
  Future<Either<Failure, String>> call(UploadAvatarParams params) =>
      _repository.uploadAvatar(
        userId: params.userId,
        bytes: params.bytes,
        fileName: params.fileName,
      );
}
