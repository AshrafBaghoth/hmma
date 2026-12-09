import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../profiles/data/datasources/profile_remote_data_source.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource authDataSource,
    required ProfileRemoteDataSource profileDataSource,
    required ProfileSetupDataSource profileSetupDataSource,
  })  : _auth = authDataSource,
        _profiles = profileDataSource,
        _profileSetup = profileSetupDataSource;

  final AuthRemoteDataSource _auth;
  final ProfileRemoteDataSource _profiles;
  final ProfileSetupDataSource _profileSetup;

  @override
  Future<Either<Failure, AppUser?>> getCurrentUser() async {
    try {
      final account = await _auth.currentAccount();
      if (account == null) return const Right(null);
      var profile = await _profiles.getProfile(account.id);
      profile ??= await _profiles.createProfile(
        userId: account.id,
        fullName: account.name.isEmpty ? account.email : account.name,
        role: UserRole.talent,
        email: account.email,
      );
      return Right(profile);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, AppUser>> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.createSession(email: email, password: password);
      final account = await _auth.currentAccount();
      if (account == null) {
        return const Left(AuthenticationFailure('Unable to open a session.'));
      }
      final profile = await _profiles.getProfile(account.id);
      if (profile == null) {
        return const Left(
          AuthenticationFailure('No profile is linked to this account.'),
        );
      }
      return Right(profile);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, AppUser>> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phone,
  }) async {
    try {
      final userId = await _auth.createAccount(
        email: email,
        password: password,
        fullName: fullName,
      );
      await _auth.createSession(email: email, password: password);
      final profile = await _profiles.createProfile(
        userId: userId,
        fullName: fullName,
        role: role,
        email: email,
        phone: phone,
      );
      // Create the role-specific profile row. These are best-effort: the user
      // can complete them later from the profile screen.
      await _profileSetup.ensureRoleProfile(userId: userId, role: role);
      return Right(profile);
    } catch (e) {
      // Best-effort cleanup of a session if profile creation failed.
      try {
        await _auth.signOut();
      } catch (_) {}
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, AppUser>> updateProfile({
    required String userId,
    required Map<String, dynamic> changes,
  }) async {
    try {
      final profile = await _profiles.updateProfile(
        userId: userId,
        changes: changes,
      );
      return Right(profile);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    try {
      await _auth.signOut();
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }
}
