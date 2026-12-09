import '../../../auth/domain/entities/app_user.dart';
import 'business_profile.dart';
import 'portfolio_item.dart';
import 'skill.dart';
import 'talent_profile.dart';

class ProfileBundle {
  const ProfileBundle({
    required this.user,
    this.talent,
    this.business,
    this.skills = const [],
    this.portfolio = const [],
    this.allSkills = const [],
  });

  final AppUser user;
  final TalentProfile? talent;
  final BusinessProfile? business;
  final List<Skill> skills;
  final List<PortfolioItem> portfolio;
  final List<Skill> allSkills;
}
