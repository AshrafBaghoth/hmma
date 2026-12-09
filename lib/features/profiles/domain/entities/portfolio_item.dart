import 'package:equatable/equatable.dart';

class PortfolioItem extends Equatable {
  const PortfolioItem({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.imageFileId,
    this.externalUrl,
    this.category,
    this.displayOrder = 0,
    this.isPublic = true,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String? description;
  final String? imageFileId;
  final String? externalUrl;
  final String? category;
  final int displayOrder;
  final bool isPublic;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
        id,
        userId,
        title,
        description,
        imageFileId,
        externalUrl,
        category,
        displayOrder,
        isPublic,
      ];
}
