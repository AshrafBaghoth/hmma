import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/services/appwrite/marketplace_actions.dart';
import '../../../../core/utils/app_utils.dart';
import '../../domain/entities/delivery.dart';

class DeliveryRemoteDataSource {
  DeliveryRemoteDataSource(this._appwrite)
      : _actions = MarketplaceActions(_appwrite);

  final AppwriteService _appwrite;
  final MarketplaceActions _actions;

  Future<List<Delivery>> listForTask(String taskId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'deliveries',
      queries: [
        Query.equal('task_id', taskId),
        Query.orderDesc('\$createdAt'),
        Query.limit(50),
      ],
    );
    return list.rows.map(_map).toList();
  }

  Future<Delivery> createDelivery({
    required String taskId,
    required String proposalId,
    required String talentUserId,
    required String businessUserId,
    required String description,
    String? externalUrl,
  }) async {
    final result = await _actions.call('delivery.submit', {
      'taskId': taskId,
      'proposalId': proposalId,
      'description': description,
      'externalUrl': externalUrl,
    });
    return _mapData(result);
  }

  Future<Delivery> review({
    required String deliveryId,
    required DeliveryStatus status,
    String? revisionNote,
  }) async {
    final result = await _actions.call('delivery.review', {
      'deliveryId': deliveryId,
      'status': status.value,
      'revisionNote': revisionNote,
    });
    return _mapData(result);
  }

  Delivery _map(Row row) {
    return _mapData({'\$id': row.$id, 'data': row.data});
  }

  Delivery _mapData(Map<String, dynamic> row) {
    final raw = row['data'];
    final d = raw is Map
        ? Map<String, dynamic>.from(raw)
        : Map<String, dynamic>.from(row);
    return Delivery(
      id: (row['\$id'] ?? row['id'] ?? d['\$id'] ?? '').toString(),
      taskId: (d['task_id'] ?? '').toString(),
      proposalId: (d['proposal_id'] ?? '').toString(),
      talentUserId: (d['talent_user_id'] ?? '').toString(),
      businessUserId: (d['business_user_id'] ?? '').toString(),
      description: (d['description'] ?? '').toString(),
      externalUrl: d['external_url']?.toString(),
      status: DeliveryStatus.fromValue(d['status']?.toString()),
      revisionNote: d['revision_note']?.toString(),
      reviewedAt: AppUtils.parseDate(d['reviewed_at']),
      createdAt: AppUtils.parseDate(d['created_at']),
      updatedAt: AppUtils.parseDate(d['updated_at']),
    );
  }
}
