import 'package:appwrite/appwrite.dart';

import '../../../../core/services/appwrite/appwrite_service.dart';

/// Handles Appwrite Account operations only (credentials and sessions).
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._appwrite);

  final AppwriteService _appwrite;

  Future<String> createAccount({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final user = await _appwrite.account.create(
      userId: ID.unique(),
      email: email.trim(),
      password: password,
      name: fullName.trim(),
    );
    return user.$id;
  }

  Future<void> createSession({
    required String email,
    required String password,
  }) async {
    await _appwrite.account.createEmailPasswordSession(
      email: email.trim(),
      password: password,
    );
  }

  Future<AccountInfo?> currentAccount() async {
    try {
      final user = await _appwrite.account.get();
      return AccountInfo(
        id: user.$id,
        email: user.email,
        name: user.name,
      );
    } on AppwriteException catch (e) {
      if (e.code == 401) return null;
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _appwrite.account.deleteSession(sessionId: 'current');
    } on AppwriteException catch (e) {
      if (e.code != 401) rethrow;
    }
  }
}

class AccountInfo {
  const AccountInfo({required this.id, required this.email, required this.name});
  final String id;
  final String email;
  final String name;
}
