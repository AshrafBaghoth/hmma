import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';

import '../../config/app_config.dart';
import 'app_permissions.dart';
import 'appwrite_service.dart';

/// Uploads files to the consolidated `marketplace-files` bucket with per-file
/// permissions. Files are private unless [publicRead] is true.
class StorageService {
  StorageService(this._appwrite);

  final AppwriteService _appwrite;

  Future<String> upload({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
    bool publicRead = true,
  }) async {
    final file = await _appwrite.storage.createFile(
      bucketId: AppConfig.filesBucket,
      fileId: ID.unique(),
      file: InputFile.fromBytes(
        bytes: bytes,
        filename: fileName,
        contentType: mimeType,
      ),
      permissions: publicRead
          ? AppPermissions.publicReadOwnerWrite(userId)
          : AppPermissions.ownerOnly(userId),
    );
    return file.$id;
  }

  Future<void> delete(String fileId) async {
    await _appwrite.storage.deleteFile(
      bucketId: AppConfig.filesBucket,
      fileId: fileId,
    );
  }

  String viewUrl(String fileId) => _appwrite.fileViewUrl(fileId);
  String previewUrl(String fileId, {int width = 600}) =>
      _appwrite.filePreviewUrl(fileId, width: width);

  Future<Uint8List> download(String fileId) async {
    final bytes = await _appwrite.storage.getFileDownload(
      bucketId: AppConfig.filesBucket,
      fileId: fileId,
    );
    return bytes;
  }
}
