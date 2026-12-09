import 'package:appwrite/appwrite.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/appwrite/app_permissions.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../domain/entities/skill.dart';

class SkillRemoteDataSource {
  SkillRemoteDataSource(this._appwrite);

  final AppwriteService _appwrite;

  Future<List<Skill>> listAll() async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'skills',
      queries: [
        Query.equal('is_active', true),
        Query.orderAsc('sort_order'),
        Query.limit(100),
      ],
    );
    return list.rows.map((row) {
      final d = row.data;
      return Skill(
        id: row.$id,
        nameEn: (d['name_en'] ?? '').toString(),
        nameAr: (d['name_ar'] ?? '').toString(),
        category: (d['category'] ?? '').toString(),
        isActive: d['is_active'] as bool? ?? true,
        sortOrder: (d['sort_order'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  Future<List<String>> listUserSkillIds(String userId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'talent_skills',
      queries: [
        Query.equal('user_id', userId),
        Query.limit(100),
      ],
    );
    return list.rows
        .map((row) => (row.data['skill_id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toList();
  }

  Future<List<Skill>> listUserSkills(String userId) async {
    final all = await listAll();
    final ids = await listUserSkillIds(userId);
    final idSet = ids.toSet();
    return all.where((s) => idSet.contains(s.id)).toList();
  }

  Future<void> setUserSkills(String userId, List<String> skillIds) async {
    final existing = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'talent_skills',
      queries: [
        Query.equal('user_id', userId),
        Query.limit(100),
      ],
    );
    final existingBySkill = {
      for (final row in existing.rows)
        (row.data['skill_id'] ?? '').toString(): row.$id
    };
    final target = skillIds.toSet();
    for (final entry in existingBySkill.entries) {
      if (!target.contains(entry.key)) {
        try {
          await _appwrite.tables.deleteRow(
            databaseId: AppConfig.databaseId,
            tableId: 'talent_skills',
            rowId: entry.value,
          );
        } catch (_) {}
      }
    }
    for (final skillId in target) {
      if (existingBySkill.containsKey(skillId)) continue;
      try {
        await _appwrite.tables.createRow(
          databaseId: AppConfig.databaseId,
          tableId: 'talent_skills',
          rowId: ID.unique(),
          data: {
            'user_id': userId,
            'skill_id': skillId,
            'created_at': DateTime.now().toUtc().toIso8601String(),
          },
          permissions: AppPermissions.ownerOnly(userId),
        );
      } catch (_) {}
    }
  }
}
