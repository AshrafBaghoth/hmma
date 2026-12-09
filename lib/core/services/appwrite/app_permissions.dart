import 'package:appwrite/appwrite.dart';

/// Helpers for building Appwrite permission strings.
///
/// Permissions are enforced by Appwrite. Never rely on hiding a button as a
/// security control.
class AppPermissions {
  AppPermissions._();

  static String readUser(String userId) => Permission.read(Role.user(userId));
  static String updateUser(String userId) =>
      Permission.update(Role.user(userId));
  static String deleteUser(String userId) =>
      Permission.delete(Role.user(userId));

  static String readAny() => Permission.read(Role.any());
  static String readUsers() => Permission.read(Role.users());
  static String createUsers() => Permission.create(Role.users());

  /// Permissions for a row that only its owner may read or mutate.
  static List<String> ownerOnly(String userId) => [
        readUser(userId),
        updateUser(userId),
        deleteUser(userId),
      ];

  /// Permissions for a row readable by everyone but mutable by its owner.
  static List<String> publicReadOwnerWrite(String userId) => [
        readAny(),
        updateUser(userId),
        deleteUser(userId),
      ];

  /// Permissions for rows any signed-in user may read but only the owner may
  /// mutate.
  ///
  /// Client SDKs are only allowed to grant permissions that the signed-in
  /// user already holds (`any`, `users`, or `user:<self>`). Granting a role
  /// scoped to *another* user (`user:<other>`) from the client returns a 401
  /// `user_unauthorized` error, so cross-participant sharing must be done by
  /// a trusted Appwrite Function using a server API key.
  static List<String> usersReadOwnerWrite(String userId) => [
        readUsers(),
        updateUser(userId),
        deleteUser(userId),
      ];

  /// Permissions for rows readable by two specific participants.
  ///
  /// NOTE: This cannot be used from a client SDK, because a client may only
  /// grant permissions it holds itself. Use this only inside a trusted
  /// Function (server SDK) or the create request will fail with a 401.
  static List<String> participants(
    List<String> userIds, {
    bool publicRead = false,
    String? mutableBy,
    bool deletableByOwner = true,
  }) {
    final perms = <String>{};
    if (publicRead) perms.add(readAny());
    for (final id in userIds) {
      perms.add(readUser(id));
    }
    if (mutableBy != null) perms.add(updateUser(mutableBy));
    if (deletableByOwner && userIds.isNotEmpty) {
      perms.add(deleteUser(userIds.first));
    }
    return perms.toList();
  }
}
