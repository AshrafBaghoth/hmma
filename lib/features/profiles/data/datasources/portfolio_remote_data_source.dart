import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/appwrite/app_permissions.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../domain/entities/portfolio_item.dart';

class PortfolioRemoteDataSource {
  PortfolioRemoteDataSource(this._appwrite);

  final AppwriteService _appwrite;

  Future<List<PortfolioItem>> listForUser(String userId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'portfolio_items',
      queries: [
        Query.equal('user_id', userId),
        Query.orderAsc('display_order'),
        Query.orderDesc('\$createdAt'),
        Query.limit(50),
      ],
    );
    return list.rows.map(_map).toList();
  }

  Future<PortfolioItem> createItem({
    required String userId,
    required String title,
    String? description,
    String? imageFileId,
    String? externalUrl,
    String? category,
    bool isPublic = true,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final row = await _appwrite.tables.createRow(
      databaseId: AppConfig.databaseId,
      tableId: 'portfolio_items',
      rowId: ID.unique(),
      data: {
        'user_id': userId,
        'title': title.trim(),
        'description': AppUtils.trimmedOrNull(description),
        'image_file_id': imageFileId,
        'external_url': AppUtils.trimmedOrNull(externalUrl),
        'category': AppUtils.trimmedOrNull(category),
        'display_order': 0,
        'is_public': isPublic,
        'created_at': now,
        'updated_at': now,
      },
      permissions: isPublic
          ? AppPermissions.publicReadOwnerWrite(userId)
          : AppPermissions.ownerOnly(userId),
    );
    return _map(row);
  }

  Future<void> deleteItem(String itemId) async {
    await _appwrite.tables.deleteRow(
      databaseId: AppConfig.databaseId,
      tableId: 'portfolio_items',
      rowId: itemId,
    );
  }

  PortfolioItem _map(Row row) {
    final d = row.data;
    return PortfolioItem(
      id: row.$id,
      userId: (d['user_id'] ?? '').toString(),
      title: (d['title'] ?? '').toString(),
      description: d['description']?.toString(),
      imageFileId: d['image_file_id']?.toString(),
      externalUrl: d['external_url']?.toString(),
      category: d['category']?.toString(),
      displayOrder: (d['display_order'] as num?)?.toInt() ?? 0,
      isPublic: d['is_public'] as bool? ?? true,
      createdAt: AppUtils.parseDate(d['created_at']),
    );
  }
}
