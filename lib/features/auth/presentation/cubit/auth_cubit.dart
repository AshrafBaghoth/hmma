import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required GetCurrentUserUseCase getCurrentUser,
    required LoginUseCase login,
    required RegisterUseCase register,
    required SignOutUseCase signOut,
    required UpdateProfileUseCase updateProfile,
  })  : _getCurrentUser = getCurrentUser,
        _login = login,
        _register = register,
        _signOut = signOut,
        _updateProfile = updateProfile,
        super(const AuthUnknown());

  final GetCurrentUserUseCase _getCurrentUser;
  final LoginUseCase _login;
  final RegisterUseCase _register;
  final SignOutUseCase _signOut;
  final UpdateProfileUseCase _updateProfile;

  AppUser? get user {
    final s = state;
    return s is AuthAuthenticated ? s.user : null;
  }

  Future<void> checkAuth() async {
    emit(const AuthChecking());
    final result = await _getCurrentUser(const NoParams());
    result.fold(
      (failure) => emit(const AuthUnauthenticated()),
      (user) => emit(
        user == null ? const AuthUnauthenticated() : AuthAuthenticated(user),
      ),
    );
  }

  Future<void> login({required String email, required String password}) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    final result = await _login(
      LoginParams(email: email, password: password),
    );
    result.fold(
      (failure) => emit(AuthFailure(failure.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phone,
  }) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    final result = await _register(
      RegisterParams(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
        phone: phone,
      ),
    );
    result.fold(
      (failure) => emit(AuthFailure(failure.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> updateProfile(Map<String, dynamic> changes) async {
    final current = user;
    if (current == null) return;
    final result = await _updateProfile(
      UpdateProfileParams(userId: current.userId, changes: changes),
    );
    result.fold(
      (failure) => emit(AuthFailure(failure.message)),
      (updated) => emit(AuthProfileUpdated(updated)),
    );
  }

  Future<void> logout() async {
    await _signOut(const NoParams());
    emit(const AuthUnauthenticated());
  }

  void clearFailure() {
    if (state is AuthFailure) {
      emit(const AuthUnauthenticated());
    }
  }
}
