import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart';

import '../../config/app_config.dart';
import 'appwrite_service.dart';

/// Runs trusted business operations in the `marketplace-actions` Function.
///
/// Cross-participant writes (granting access to another user, assigning a
/// task, creating conversations, etc.) are not allowed from the client SDK,
/// so they are performed server-side with the caller's identity forwarded by
/// Appwrite in the `x-appwrite-user-id` header.
class MarketplaceActions {
  MarketplaceActions(this._appwrite);

  final AppwriteService _appwrite;

  Future<Map<String, dynamic>> call(
    String action, [
    Map<String, dynamic> payload = const {},
  ]) async {
    final execution = await _appwrite.functions.createExecution(
      functionId: AppConfig.marketplaceActionsFunctionId,
      body: jsonEncode({'action': action, ...payload}),
      method: ExecutionMethod.pOST,
      headers: const {'content-type': 'application/json'},
    );
    return _decode(execution);
  }

  Map<String, dynamic> _decode(Execution execution) {
    Map<String, dynamic>? body;
    if (execution.responseBody.isNotEmpty) {
      try {
        final decoded = jsonDecode(execution.responseBody);
        if (decoded is Map<String, dynamic>) body = decoded;
      } catch (_) {
        // Fall through to the status-based error below.
      }
    }

    final status = execution.responseStatusCode;
    if (execution.status == ExecutionStatus.failed && status == 0) {
      throw AppwriteException('Something went wrong. Please try again.', 500);
    }
    if (status >= 200 && status < 300) {
      return body ?? const {};
    }

    final message = (body?['error'] ?? body?['message'])?.toString();
    throw AppwriteException(
      message == null || message.isEmpty
          ? 'Something went wrong. Please try again.'
          : message,
      status == 0 ? 500 : status,
      status == 401 ? 'general_unauthorized_scope' : null,
    );
  }
}
