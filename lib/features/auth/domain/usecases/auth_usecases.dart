import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class LoginParams {
  const LoginParams({required this.email, required this.password});
  final String email;
  final String password;
}

class RegisterParams {
  const RegisterParams({
    required this.email,
    required this.password,
    required this.fullName,
    required this.role,
    this.phone,
  });
  final String email;
  final String password;
  final String fullName;
  final UserRole role;
  final String? phone;
}

class UpdateProfileParams {
  const UpdateProfileParams({required this.userId, required this.changes});
  final String userId;
  final Map<String, dynamic> changes;
}

class LoginUseCase implements UseCase<AppUser, LoginParams> {
  LoginUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, AppUser>> call(LoginParams params) =>
      _repository.login(email: params.email, password: params.password);
}

class RegisterUseCase implements UseCase<AppUser, RegisterParams> {
  RegisterUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, AppUser>> call(RegisterParams params) =>
      _repository.register(
        email: params.email,
        password: params.password,
        fullName: params.fullName,
        role: params.role,
        phone: params.phone,
      );
}

class GetCurrentUserUseCase implements UseCase<AppUser?, NoParams> {
  GetCurrentUserUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, AppUser?>> call(NoParams params) =>
      _repository.getCurrentUser();
}

class UpdateProfileUseCase implements UseCase<AppUser, UpdateProfileParams> {
  UpdateProfileUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, AppUser>> call(UpdateProfileParams params) =>
      _repository.updateProfile(
        userId: params.userId,
        changes: params.changes,
      );
}

class SignOutUseCase implements UseCase<Unit, NoParams> {
  SignOutUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) => _repository.signOut();
}
