import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/business_profile.dart';
import '../../domain/entities/portfolio_item.dart';
import '../../domain/entities/skill.dart';
import '../../domain/entities/talent_profile.dart';
import '../../domain/usecases/profile_usecases.dart';

class ProfileState extends Equatable {
  const ProfileState({
    this.loading = false,
    this.saving = false,
    this.user,
    this.talent,
    this.business,
    this.skills = const [],
    this.allSkills = const [],
    this.portfolio = const [],
    this.error,
    this.success,
  });

  final bool loading;
  final bool saving;
  final AppUser? user;
  final TalentProfile? talent;
  final BusinessProfile? business;
  final List<Skill> skills;
  final List<Skill> allSkills;
  final List<PortfolioItem> portfolio;
  final String? error;
  final String? success;

  ProfileState copyWith({
    bool? loading,
    bool? saving,
    AppUser? user,
    TalentProfile? talent,
    BusinessProfile? business,
    List<Skill>? skills,
    List<Skill>? allSkills,
    List<PortfolioItem>? portfolio,
    String? error,
    String? success,
    bool clearMessages = false,
  }) {
    return ProfileState(
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      user: user ?? this.user,
      talent: talent ?? this.talent,
      business: business ?? this.business,
      skills: skills ?? this.skills,
      allSkills: allSkills ?? this.allSkills,
      portfolio: portfolio ?? this.portfolio,
      error: clearMessages ? null : (error ?? this.error),
      success: clearMessages ? null : (success ?? this.success),
    );
  }

  @override
  List<Object?> get props => [
        loading,
        saving,
        user,
        talent,
        business,
        skills,
        allSkills,
        portfolio,
        error,
        success,
      ];
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    required LoadProfileBundleUseCase loadBundle,
    required UpdateBaseProfileUseCase updateBase,
    required UpdateTalentProfileUseCase updateTalent,
    required UpdateBusinessProfileUseCase updateBusiness,
    required SaveSkillsUseCase saveSkills,
    required AddPortfolioUseCase addPortfolio,
    required DeletePortfolioUseCase deletePortfolio,
    required UploadAvatarUseCase uploadAvatar,
  })  : _loadBundle = loadBundle,
        _updateBase = updateBase,
        _updateTalent = updateTalent,
        _updateBusiness = updateBusiness,
        _saveSkills = saveSkills,
        _addPortfolio = addPortfolio,
        _deletePortfolio = deletePortfolio,
        _uploadAvatar = uploadAvatar,
        super(const ProfileState());

  final LoadProfileBundleUseCase _loadBundle;
  final UpdateBaseProfileUseCase _updateBase;
  final UpdateTalentProfileUseCase _updateTalent;
  final UpdateBusinessProfileUseCase _updateBusiness;
  final SaveSkillsUseCase _saveSkills;
  final AddPortfolioUseCase _addPortfolio;
  final DeletePortfolioUseCase _deletePortfolio;
  final UploadAvatarUseCase _uploadAvatar;

  String? _userId;

  Future<void> load(String userId) async {
    _userId = userId;
    emit(state.copyWith(loading: true, clearMessages: true));
    final result = await _loadBundle(userId);
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (bundle) => emit(
        state.copyWith(
          loading: false,
          user: bundle.user,
          talent: bundle.talent,
          business: bundle.business,
          skills: bundle.skills,
          allSkills: bundle.allSkills,
          portfolio: bundle.portfolio,
        ),
      ),
    );
  }

  Future<void> _reload() async {
    final id = _userId;
    if (id == null) return;
    final result = await _loadBundle(id);
    result.fold(
      (failure) => emit(state.copyWith(saving: false, error: failure.message)),
      (bundle) => emit(
        state.copyWith(
          loading: false,
          saving: false,
          user: bundle.user,
          talent: bundle.talent,
          business: bundle.business,
          skills: bundle.skills,
          allSkills: bundle.allSkills,
          portfolio: bundle.portfolio,
        ),
      ),
    );
  }

  Future<void> saveBase({
    required String fullName,
    String? phone,
    required String city,
    String? district,
    String? bio,
  }) async {
    final id = _userId;
    if (id == null) return;
    emit(state.copyWith(saving: true, clearMessages: true));
    final result = await _updateBase(
      UpdateBaseParams(
        userId: id,
        changes: {
          'full_name': fullName.trim(),
          'phone': phone,
          'city': city,
          'district': district,
          'bio': bio,
        },
      ),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(saving: false, error: failure.message)),
      (user) async {
        emit(state.copyWith(
          saving: false,
          user: user,
          success: 'profileSaved',
        ));
        await _reload();
      },
    );
  }

  Future<void> saveTalent({
    required String specialty,
    String? experienceLevel,
    double? hourlyRate,
    required bool availability,
  }) async {
    final id = _userId;
    if (id == null) return;
    emit(state.copyWith(saving: true, clearMessages: true));
    final result = await _updateTalent(
      UpdateRoleParams(
        userId: id,
        changes: {
          'specialty': specialty.trim(),
          'experience_level': experienceLevel,
          'hourly_rate': hourlyRate,
          'availability': availability,
        },
      ),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(saving: false, error: failure.message)),
      (_) async {
        emit(state.copyWith(saving: false, success: 'profileSaved'));
        await _reload();
      },
    );
  }

  Future<void> saveBusiness({
    required String businessName,
    String? businessDescription,
    String? businessCategory,
    required String city,
    String? district,
  }) async {
    final id = _userId;
    if (id == null) return;
    emit(state.copyWith(saving: true, clearMessages: true));
    final result = await _updateBusiness(
      UpdateRoleParams(
        userId: id,
        changes: {
          'business_name': businessName.trim(),
          'business_description': businessDescription,
          'business_category': businessCategory,
          'city': city,
          'district': district,
        },
      ),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(saving: false, error: failure.message)),
      (_) async {
        emit(state.copyWith(saving: false, success: 'profileSaved'));
        await _reload();
      },
    );
  }

  Future<void> toggleSkill(String skillId) async {
    final id = _userId;
    if (id == null) return;
    final current = state.skills.map((s) => s.id).toList();
    final updated = current.contains(skillId)
        ? current.where((s) => s != skillId).toList()
        : [...current, skillId];
    emit(state.copyWith(
      saving: true,
      clearMessages: true,
      skills: state.allSkills.where((s) => updated.contains(s.id)).toList(),
    ));
    final result = await _saveSkills(
      SaveSkillsParams(userId: id, skillIds: updated),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(saving: false, error: failure.message)),
      (_) async {
        emit(state.copyWith(saving: false));
        await _reload();
      },
    );
  }

  Future<void> addPortfolio({
    required String title,
    String? description,
    String? imageFileId,
    String? externalUrl,
    String? category,
  }) async {
    final id = _userId;
    if (id == null) return;
    emit(state.copyWith(saving: true, clearMessages: true));
    final result = await _addPortfolio(
      AddPortfolioParams(
        userId: id,
        title: title,
        description: description,
        imageFileId: imageFileId,
        externalUrl: externalUrl,
        category: category,
      ),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(saving: false, error: failure.message)),
      (_) async {
        emit(state.copyWith(saving: false, success: 'profileSaved'));
        await _reload();
      },
    );
  }

  Future<void> removePortfolio(String itemId) async {
    emit(state.copyWith(saving: true, clearMessages: true));
    final result = await _deletePortfolio(itemId);
    result.fold(
      (failure) =>
          emit(state.copyWith(saving: false, error: failure.message)),
      (_) async {
        emit(state.copyWith(saving: false));
        await _reload();
      },
    );
  }

  Future<void> uploadAvatar(Uint8List bytes, String fileName) async {
    final id = _userId;
    if (id == null) return;
    emit(state.copyWith(saving: true, clearMessages: true));
    final result = await _uploadAvatar(
      UploadAvatarParams(userId: id, bytes: bytes, fileName: fileName),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(saving: false, error: failure.message)),
      (_) async {
        emit(state.copyWith(saving: false, success: 'profileSaved'));
        await _reload();
      },
    );
  }

  void clearMessages() => emit(state.copyWith(clearMessages: true));
}
