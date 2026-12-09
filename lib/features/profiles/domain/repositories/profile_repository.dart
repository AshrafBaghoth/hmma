import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../entities/portfolio_item.dart';
import '../entities/profile_bundle.dart';

abstract class ProfileRepository {
  Future<Either<Failure, ProfileBundle>> loadBundle(String userId);

  Future<Either<Failure, AppUser>> updateBase({
    required String userId,
    required Map<String, dynamic> changes,
  });

  Future<Either<Failure, Unit>> updateTalent({
    required String userId,
    required Map<String, dynamic> changes,
  });

  Future<Either<Failure, Unit>> updateBusiness({
    required String userId,
    required Map<String, dynamic> changes,
  });

  Future<Either<Failure, Unit>> saveSkills({
    required String userId,
    required List<String> skillIds,
  });

  Future<Either<Failure, PortfolioItem>> addPortfolio({
    required String userId,
    required String title,
    String? description,
    String? imageFileId,
    String? externalUrl,
    String? category,
  });

  Future<Either<Failure, Unit>> deletePortfolio(String itemId);

  Future<Either<Failure, String>> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileName,
  });
}
