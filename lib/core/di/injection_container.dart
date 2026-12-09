import 'package:get_it/get_it.dart';

import '../../features/ai_assistant/data/datasources/ai_remote_data_source.dart';
import '../../features/ai_assistant/data/repositories/ai_repository_impl.dart';
import '../../features/ai_assistant/domain/repositories/ai_repository.dart';
import '../../features/ai_assistant/domain/usecases/ai_usecases.dart';
import '../../features/ai_assistant/presentation/cubit/ai_chat_cubit.dart';
import '../../features/ai_assistant/presentation/cubit/ai_home_cubit.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/deliveries/data/datasources/delivery_remote_data_source.dart';
import '../../features/deliveries/data/repositories/delivery_repository_impl.dart';
import '../../features/deliveries/domain/repositories/delivery_repository.dart';
import '../../features/deliveries/domain/usecases/delivery_usecases.dart';
import '../../features/deliveries/presentation/cubit/delivery_cubit.dart';
import '../../features/messaging/data/datasources/messaging_remote_data_source.dart';
import '../../features/messaging/data/repositories/messaging_repository_impl.dart';
import '../../features/messaging/domain/repositories/messaging_repository.dart';
import '../../features/messaging/domain/usecases/messaging_usecases.dart';
import '../../features/messaging/presentation/cubit/chat_cubit.dart';
import '../../features/messaging/presentation/cubit/conversations_cubit.dart';
import '../../features/profiles/data/datasources/portfolio_remote_data_source.dart';
import '../../features/profiles/data/datasources/profile_remote_data_source.dart';
import '../../features/profiles/data/datasources/skill_remote_data_source.dart';
import '../../features/profiles/data/repositories/profile_repository_impl.dart';
import '../../features/profiles/domain/repositories/profile_repository.dart';
import '../../features/profiles/domain/usecases/profile_usecases.dart';
import '../../features/profiles/presentation/cubit/profile_cubit.dart';
import '../../features/proposals/data/datasources/proposal_remote_data_source.dart';
import '../../features/proposals/data/repositories/proposal_repository_impl.dart';
import '../../features/proposals/domain/repositories/proposal_repository.dart';
import '../../features/proposals/domain/usecases/proposal_usecases.dart';
import '../../features/proposals/presentation/cubit/task_proposals_cubit.dart';
import '../../features/reviews/data/datasources/review_remote_data_source.dart';
import '../../features/reviews/data/repositories/review_repository_impl.dart';
import '../../features/reviews/domain/repositories/review_repository.dart';
import '../../features/reviews/domain/usecases/review_usecases.dart';
import '../../features/reviews/presentation/cubit/review_form_cubit.dart';
import '../../features/reviews/presentation/cubit/reviews_cubit.dart';
import '../../features/tasks/data/datasources/task_remote_data_source.dart';
import '../../features/tasks/data/repositories/task_repository_impl.dart';
import '../../features/tasks/domain/repositories/task_repository.dart';
import '../../features/tasks/domain/usecases/task_usecases.dart';
import '../../features/tasks/presentation/cubit/create_task_cubit.dart';
import '../../features/tasks/presentation/cubit/task_details_cubit.dart';
import '../../features/tasks/presentation/cubit/tasks_cubit.dart';
import '../localization/locale_cubit.dart';
import '../services/appwrite/appwrite_service.dart';
import '../services/appwrite/storage_service.dart';

final GetIt sl = GetIt.instance;

Future<void> initDependencies() async {
  final appwrite = AppwriteService()..initialise();
  sl.registerSingleton<AppwriteService>(appwrite);
  sl.registerLazySingleton(() => StorageService(appwrite));

  _registerDataSources(appwrite);
  _registerRepositories();
  _registerUseCases();
  _registerCubits();
}

void _registerDataSources(AppwriteService appwrite) {
  sl.registerLazySingleton(() => AuthRemoteDataSource(appwrite));
  sl.registerLazySingleton(() => ProfileRemoteDataSource(appwrite));
  sl.registerLazySingleton(() => ProfileSetupDataSource(appwrite));
  sl.registerLazySingleton(() => SkillRemoteDataSource(appwrite));
  sl.registerLazySingleton(() => PortfolioRemoteDataSource(appwrite));
  sl.registerLazySingleton(() => TaskRemoteDataSource(appwrite));
  sl.registerLazySingleton(() => ProposalRemoteDataSource(appwrite));
  sl.registerLazySingleton(() => MessagingRemoteDataSource(appwrite));
  sl.registerLazySingleton(() => DeliveryRemoteDataSource(appwrite));
  sl.registerLazySingleton(() => ReviewRemoteDataSource(appwrite));
  sl.registerLazySingleton(() => AiRemoteDataSource(appwrite, sl()));
}

void _registerRepositories() {
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      authDataSource: sl(),
      profileDataSource: sl(),
      profileSetupDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(
      profiles: sl(),
      setup: sl(),
      skills: sl(),
      portfolio: sl(),
      storage: sl(),
    ),
  );
  sl.registerLazySingleton<TaskRepository>(
    () => TaskRepositoryImpl(dataSource: sl(), profiles: sl()),
  );
  sl.registerLazySingleton<ProposalRepository>(
    () => ProposalRepositoryImpl(dataSource: sl(), profiles: sl(), tasks: sl()),
  );
  sl.registerLazySingleton<MessagingRepository>(
    () => MessagingRepositoryImpl(dataSource: sl(), profiles: sl()),
  );
  sl.registerLazySingleton<DeliveryRepository>(
    () => DeliveryRepositoryImpl(dataSource: sl()),
  );
  sl.registerLazySingleton<ReviewRepository>(
    () => ReviewRepositoryImpl(dataSource: sl(), profiles: sl()),
  );
  sl.registerLazySingleton<AiRepository>(() => AiRepositoryImpl(sl()));
}

void _registerUseCases() {
  sl.registerLazySingleton(() => GetCurrentUserUseCase(sl()));
  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => RegisterUseCase(sl()));
  sl.registerLazySingleton(() => UpdateProfileUseCase(sl()));
  sl.registerLazySingleton(() => SignOutUseCase(sl()));

  sl.registerLazySingleton(() => LoadProfileBundleUseCase(sl()));
  sl.registerLazySingleton(() => UpdateBaseProfileUseCase(sl()));
  sl.registerLazySingleton(() => UpdateTalentProfileUseCase(sl()));
  sl.registerLazySingleton(() => UpdateBusinessProfileUseCase(sl()));
  sl.registerLazySingleton(() => SaveSkillsUseCase(sl()));
  sl.registerLazySingleton(() => AddPortfolioUseCase(sl()));
  sl.registerLazySingleton(() => DeletePortfolioUseCase(sl()));
  sl.registerLazySingleton(() => UploadAvatarUseCase(sl()));

  sl.registerLazySingleton(() => GetTasksUseCase(sl()));
  sl.registerLazySingleton(() => GetTaskUseCase(sl()));
  sl.registerLazySingleton(() => CreateTaskUseCase(sl()));
  sl.registerLazySingleton(() => CompleteTaskUseCase(sl()));

  sl.registerLazySingleton(() => GetTaskProposalsUseCase(sl()));
  sl.registerLazySingleton(() => GetMyProposalsUseCase(sl()));
  sl.registerLazySingleton(() => FindProposalUseCase(sl()));
  sl.registerLazySingleton(() => SubmitProposalUseCase(sl()));
  sl.registerLazySingleton(() => WithdrawProposalUseCase(sl()));
  sl.registerLazySingleton(() => AcceptProposalUseCase(sl()));
  sl.registerLazySingleton(() => RejectProposalUseCase(sl()));

  sl.registerLazySingleton(() => GetConversationsUseCase(sl()));
  sl.registerLazySingleton(() => OpenConversationUseCase(sl()));
  sl.registerLazySingleton(() => GetMessagesUseCase(sl()));
  sl.registerLazySingleton(() => SendMessageUseCase(sl()));
  sl.registerLazySingleton(() => MarkReadUseCase(sl()));
  sl.registerLazySingleton(() => WatchMessagesUseCase(sl()));

  sl.registerLazySingleton(() => GetDeliveriesUseCase(sl()));
  sl.registerLazySingleton(() => SubmitDeliveryUseCase(sl()));
  sl.registerLazySingleton(() => ApproveDeliveryUseCase(sl()));
  sl.registerLazySingleton(() => RequestRevisionUseCase(sl()));

  sl.registerLazySingleton(() => GetUserReviewsUseCase(sl()));
  sl.registerLazySingleton(() => GetTaskReviewsUseCase(sl()));
  sl.registerLazySingleton(() => SubmitReviewUseCase(sl()));

  sl.registerLazySingleton(() => GetAiConversationsUseCase(sl()));
  sl.registerLazySingleton(() => GetAiMessagesUseCase(sl()));
  sl.registerLazySingleton(() => SendAiMessageUseCase(sl()));
  sl.registerLazySingleton(() => DeleteAiConversationUseCase(sl()));
  sl.registerLazySingleton(() => GetAiFilesUseCase(sl()));
  sl.registerLazySingleton(() => UploadAiAttachmentUseCase(sl()));
  sl.registerLazySingleton(() => DeleteAiAttachmentUseCase(sl()));
  sl.registerLazySingleton(() => GenerateAiFileUseCase(sl()));
  sl.registerLazySingleton(() => DownloadAiFileUseCase(sl()));
  sl.registerLazySingleton(() => DeleteAiGeneratedFileUseCase(sl()));
}

void _registerCubits() {
  sl.registerLazySingleton(
    () => AuthCubit(
      getCurrentUser: sl(),
      login: sl(),
      register: sl(),
      signOut: sl(),
      updateProfile: sl(),
    ),
  );
  sl.registerLazySingleton(() => LocaleCubit());

  sl.registerFactory(() => TasksCubit(getTasks: sl()));
  sl.registerFactory(() => TaskDetailsCubit(getTask: sl(), completeTask: sl()));
  sl.registerFactory(() => CreateTaskCubit(createTask: sl()));
  sl.registerFactory(
    () => TaskProposalsCubit(
      getTaskProposals: sl(),
      findProposal: sl(),
      submitProposal: sl(),
      acceptProposal: sl(),
      rejectProposal: sl(),
      withdrawProposal: sl(),
    ),
  );
  sl.registerFactory(() => ConversationsCubit(getConversations: sl()));
  sl.registerFactory(
    () => ChatCubit(
      getMessages: sl(),
      sendMessage: sl(),
      markRead: sl(),
      watchMessages: sl(),
    ),
  );
  sl.registerFactory(
    () => DeliveryCubit(
      getDeliveries: sl(),
      submitDelivery: sl(),
      approveDelivery: sl(),
      requestRevision: sl(),
    ),
  );
  sl.registerFactory(
    () => ReviewsCubit(getUserReviews: sl(), getTaskReviews: sl()),
  );
  sl.registerFactory(() => ReviewFormCubit(submitReview: sl()));
  sl.registerFactory(
    () => ProfileCubit(
      loadBundle: sl(),
      updateBase: sl(),
      updateTalent: sl(),
      updateBusiness: sl(),
      saveSkills: sl(),
      addPortfolio: sl(),
      deletePortfolio: sl(),
      uploadAvatar: sl(),
    ),
  );
  sl.registerFactory(
    () => AiHomeCubit(
      getConversations: sl(),
      deleteConversation: sl(),
      getFiles: sl(),
      downloadFile: sl(),
      deleteFile: sl(),
    ),
  );
  sl.registerFactory(
    () => AiChatCubit(
      getMessages: sl(),
      sendMessage: sl(),
      uploadAttachment: sl(),
      deleteAttachment: sl(),
      generateFile: sl(),
    ),
  );
}
