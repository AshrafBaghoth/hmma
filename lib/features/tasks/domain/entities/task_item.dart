import 'package:equatable/equatable.dart';

enum TaskStatus {
  draft('draft'),
  open('open'),
  inProgress('in_progress'),
  submitted('submitted'),
  completed('completed'),
  cancelled('cancelled');

  const TaskStatus(this.value);
  final String value;

  static TaskStatus fromValue(String? value) {
    return TaskStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => TaskStatus.open,
    );
  }

  bool get isOpen => this == TaskStatus.open;
  bool get isActive => this == TaskStatus.inProgress || this == TaskStatus.submitted;
}

enum BudgetType {
  fixed('fixed'),
  negotiable('negotiable');

  const BudgetType(this.value);
  final String value;

  static BudgetType fromValue(String? value) =>
      value == 'negotiable' ? BudgetType.negotiable : BudgetType.fixed;
}

class TaskItem extends Equatable {
  const TaskItem({
    required this.id,
    required this.businessUserId,
    required this.title,
    required this.description,
    required this.category,
    required this.budgetType,
    required this.estimatedDuration,
    this.city = 'Aden',
    this.district,
    this.budgetMin,
    this.budgetMax,
    this.currency = 'YER',
    this.status = TaskStatus.open,
    this.assignedTalentId,
    this.proposalsCount = 0,
    this.deadline,
    this.publishedAt,
    this.createdAt,
    this.updatedAt,
    this.businessName,
  });

  final String id;
  final String businessUserId;
  final String title;
  final String description;
  final String category;
  final BudgetType budgetType;
  final double? budgetMin;
  final double? budgetMax;
  final String currency;
  final String estimatedDuration;
  final String city;
  final String? district;
  final TaskStatus status;
  final String? assignedTalentId;
  final int proposalsCount;
  final DateTime? deadline;
  final DateTime? publishedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? businessName;

  TaskItem copyWith({String? businessName}) => TaskItem(
        id: id,
        businessUserId: businessUserId,
        title: title,
        description: description,
        category: category,
        budgetType: budgetType,
        estimatedDuration: estimatedDuration,
        city: city,
        district: district,
        budgetMin: budgetMin,
        budgetMax: budgetMax,
        currency: currency,
        status: status,
        assignedTalentId: assignedTalentId,
        proposalsCount: proposalsCount,
        deadline: deadline,
        publishedAt: publishedAt,
        createdAt: createdAt,
        updatedAt: updatedAt,
        businessName: businessName ?? this.businessName,
      );

  String get budgetLabel {
    if (budgetType == BudgetType.negotiable) return currency;
    if (budgetMin != null && budgetMax != null) {
      return '${budgetMin!.toStringAsFixed(0)} - ${budgetMax!.toStringAsFixed(0)} $currency';
    }
    if (budgetMax != null) return '${budgetMax!.toStringAsFixed(0)} $currency';
    if (budgetMin != null) return '${budgetMin!.toStringAsFixed(0)} $currency';
    return currency;
  }

  @override
  List<Object?> get props => [
        id,
        businessUserId,
        title,
        description,
        category,
        budgetType,
        budgetMin,
        budgetMax,
        currency,
        estimatedDuration,
        city,
        district,
        status,
        assignedTalentId,
        proposalsCount,
        deadline,
        publishedAt,
        createdAt,
        updatedAt,
        businessName,
      ];
}
