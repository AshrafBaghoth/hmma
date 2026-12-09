import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/services/appwrite/marketplace_actions.dart';
import '../../../../core/utils/app_utils.dart';
import '../../domain/entities/proposal.dart';

class ProposalRemoteDataSource {
  ProposalRemoteDataSource(this._appwrite)
      : _actions = MarketplaceActions(_appwrite);

  final AppwriteService _appwrite;
  final MarketplaceActions _actions;

  Future<List<Proposal>> listForTask(String taskId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'proposals',
      queries: [
        Query.equal('task_id', taskId),
        Query.orderDesc('\$createdAt'),
        Query.limit(50),
      ],
    );
    return list.rows.map(_map).toList();
  }

  Future<List<Proposal>> listForTalent(String talentUserId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'proposals',
      queries: [
        Query.equal('talent_user_id', talentUserId),
        Query.orderDesc('\$createdAt'),
        Query.limit(50),
      ],
    );
    return list.rows.map(_map).toList();
  }

  Future<Proposal?> findForTaskAndTalent({
    required String taskId,
    required String talentUserId,
  }) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'proposals',
      queries: [
        Query.equal('task_id', taskId),
        Query.equal('talent_user_id', talentUserId),
        Query.limit(1),
      ],
    );
    if (list.rows.isEmpty) return null;
    return _map(list.rows.first);
  }

  Future<Proposal> createProposal({
    required String taskId,
    required String talentUserId,
    required String businessUserId,
    required double proposedPrice,
    required String estimatedDuration,
    required String message,
    String currency = 'YER',
  }) async {
    final result = await _actions.call('proposal.submit', {
      'taskId': taskId,
      'proposedPrice': proposedPrice,
      'estimatedDuration': estimatedDuration,
      'message': message,
      'currency': currency,
    });
    return _mapData(result);
  }

  Future<Proposal> withdrawProposal(String proposalId) async {
    final result = await _actions.call('proposal.withdraw', {
      'proposalId': proposalId,
    });
    return _mapData(result);
  }

  Future<void> acceptProposal(String proposalId) async {
    await _actions.call('proposal.accept', {'proposalId': proposalId});
  }

  Future<Proposal> rejectProposal(String proposalId) async {
    final result = await _actions.call('proposal.reject', {
      'proposalId': proposalId,
    });
    return _mapData(result);
  }

  Proposal _map(Row row) {
    return _mapData({'\$id': row.$id, 'data': row.data});
  }

  Proposal _mapData(Map<String, dynamic> row) {
    final raw = row['data'];
    final d = raw is Map
        ? Map<String, dynamic>.from(raw)
        : Map<String, dynamic>.from(row);
    return Proposal(
      id: (row['\$id'] ?? row['id'] ?? d['\$id'] ?? '').toString(),
      taskId: (d['task_id'] ?? '').toString(),
      talentUserId: (d['talent_user_id'] ?? '').toString(),
      businessUserId: (d['business_user_id'] ?? '').toString(),
      proposedPrice: (d['proposed_price'] as num?)?.toDouble() ?? 0,
      currency: (d['currency'] ?? 'YER').toString(),
      estimatedDuration: (d['estimated_duration'] ?? '').toString(),
      message: (d['message'] ?? '').toString(),
      status: ProposalStatus.fromValue(d['status']?.toString()),
      createdAt: AppUtils.parseDate(d['created_at']),
      updatedAt: AppUtils.parseDate(d['updated_at']),
    );
  }
}
