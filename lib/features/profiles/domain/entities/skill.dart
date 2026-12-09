import 'package:equatable/equatable.dart';

class Skill extends Equatable {
  const Skill({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.category,
    this.isActive = true,
    this.sortOrder = 0,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final String category;
  final bool isActive;
  final int sortOrder;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;

  @override
  List<Object?> get props => [id, nameEn, nameAr, category, isActive, sortOrder];

  factory Skill.fromRow(Map<String, dynamic> row) => Skill(
        id: (row['\$id'] ?? row['id'] ?? '').toString(),
        nameEn: (row['name_en'] ?? '').toString(),
        nameAr: (row['name_ar'] ?? '').toString(),
        category: (row['category'] ?? '').toString(),
        isActive: row['is_active'] as bool? ?? true,
        sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
      );
}
