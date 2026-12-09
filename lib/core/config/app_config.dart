/// Public client configuration for Appwrite.
///
/// The endpoint and project ID are NOT secrets and are safe to ship in the
/// client. API keys are never placed in this project; trusted operations run
/// in Appwrite Functions with server-side environment variables.
class AppConfig {
  AppConfig._();

  static const String endpoint = String.fromEnvironment(
    'APPWRITE_ENDPOINT',
    defaultValue: 'https://fra.cloud.appwrite.io/v1',
  );

  static const String projectId = String.fromEnvironment(
    'APPWRITE_PROJECT_ID',
    defaultValue: '6addb834003d335e514e',
  );

  static const String databaseId = 'aden_marketplace';

  /// Trusted function that performs cross-participant writes for proposals,
  /// conversations and deliveries.
  ///
  /// The free plan caps the number of functions, so these actions are hosted
  /// by the existing `ai-tools` function alongside its AI helpers.
  static const String marketplaceActionsFunctionId = 'ai-tools';

  /// Single consolidated storage bucket. Access is controlled per file via
  /// Appwrite file security so private delivery/AI files stay private.
  static const String filesBucket = 'marketplace-files';

  static const String defaultCity = 'Aden';
  static const String defaultCurrency = 'YER';

  static const int pageSize = 20;
  static const int maxPageSize = 50;

  /// Default page size used by every paginated list query.
  static const int maxUploadBytes = 20 * 1024 * 1024;
}
