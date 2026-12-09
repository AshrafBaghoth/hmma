import 'package:appwrite/appwrite.dart';

import '../../config/app_config.dart';

/// Single, centralised Appwrite client and service registry.
///
/// The client is created exactly once during bootstrap (see
/// `core/di/injection_container.dart`). Presentation and domain layers never
/// import Appwrite — only data sources receive this service.
class AppwriteService {
  AppwriteService();

  late final Client client;
  late final Account account;
  late final TablesDB tables;
  late final Storage storage;
  late final Realtime realtime;
  late final Functions functions;

  bool _initialised = false;

  void initialise() {
    if (_initialised) return;
    client = Client()
      ..setEndpoint(AppConfig.endpoint)
      ..setProject(AppConfig.projectId);
    account = Account(client);
    tables = TablesDB(client);
    storage = Storage(client);
    realtime = Realtime(client);
    functions = Functions(client);
    _initialised = true;
  }

  String get databaseId => AppConfig.databaseId;
  String get filesBucket => AppConfig.filesBucket;

  /// Storage URL helpers for the consolidated bucket.
  String fileViewUrl(String fileId) =>
      '${AppConfig.endpoint}/storage/buckets/${AppConfig.filesBucket}/files/$fileId/view?project=${AppConfig.projectId}';

  String filePreviewUrl(String fileId, {int width = 600}) =>
      '${AppConfig.endpoint}/storage/buckets/${AppConfig.filesBucket}/files/$fileId/preview?project=${AppConfig.projectId}&width=$width';
}
