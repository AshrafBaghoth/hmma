import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmma/core/error/failures.dart';
import 'package:hmma/features/ai_assistant/domain/entities/ai_entities.dart';
import 'package:hmma/features/ai_assistant/domain/usecases/ai_usecases.dart';
import 'package:hmma/features/ai_assistant/presentation/cubit/ai_home_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockGetAiConversations extends Mock
    implements GetAiConversationsUseCase {}

class MockDeleteAiConversation extends Mock
    implements DeleteAiConversationUseCase {}

class MockGetAiFiles extends Mock implements GetAiFilesUseCase {}

class MockDownloadAiFile extends Mock implements DownloadAiFileUseCase {}

class MockDeleteAiGeneratedFile extends Mock
    implements DeleteAiGeneratedFileUseCase {}

void main() {
  late MockGetAiConversations getConversations;
  late MockDeleteAiConversation deleteConversation;
  late MockGetAiFiles getFiles;
  late MockDownloadAiFile downloadFile;
  late MockDeleteAiGeneratedFile deleteFile;
  late AiHomeCubit cubit;

  final conversation = AiConversation(
    id: 'c1',
    userId: 'u1',
    assistantType: AssistantType.general,
    title: 'Hello',
  );

  final file = AiGeneratedFile(
    id: 'g1',
    userId: 'u1',
    conversationId: 'c1',
    fileId: 'f1',
    fileName: 'result.csv',
    fileType: 'csv',
    createdAt: DateTime(2026, 1, 1),
  );

  setUp(() {
    getConversations = MockGetAiConversations();
    deleteConversation = MockDeleteAiConversation();
    getFiles = MockGetAiFiles();
    downloadFile = MockDownloadAiFile();
    deleteFile = MockDeleteAiGeneratedFile();
    cubit = AiHomeCubit(
      getConversations: getConversations,
      deleteConversation: deleteConversation,
      getFiles: getFiles,
      downloadFile: downloadFile,
      deleteFile: deleteFile,
    );
  });

  tearDown(() => cubit.close());

  test('loads conversations and generated files together', () async {
    when(
      () => getConversations('u1'),
    ).thenAnswer((_) async => Right([conversation]));
    when(() => getFiles('u1')).thenAnswer((_) async => Right([file]));

    await cubit.load('u1');

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.conversations, [conversation]);
    expect(cubit.state.generatedFiles, [file]);
  });

  test('deleting a conversation also removes its generated files', () async {
    when(
      () => getConversations('u1'),
    ).thenAnswer((_) async => Right([conversation]));
    when(() => getFiles('u1')).thenAnswer((_) async => Right([file]));
    when(
      () => deleteConversation('c1'),
    ).thenAnswer((_) async => const Right(unit));

    await cubit.load('u1');
    await cubit.delete('c1');

    expect(cubit.state.conversations, isEmpty);
    expect(cubit.state.generatedFiles, isEmpty);
  });

  test('downloads generated file bytes', () async {
    when(
      () => downloadFile('f1'),
    ).thenAnswer((_) async => Right(Uint8List.fromList([1, 2, 3])));

    final bytes = await cubit.download(file);

    expect(bytes, Uint8List.fromList([1, 2, 3]));
  });

  test('surfaces download failures', () async {
    when(
      () => downloadFile('f1'),
    ).thenAnswer((_) async => const Left(StorageFailure('missing')));

    final bytes = await cubit.download(file);

    expect(bytes, isNull);
    expect(cubit.state.error, 'missing');
  });

  test('deletes a generated file row', () async {
    when(
      () => getConversations('u1'),
    ).thenAnswer((_) async => Right([conversation]));
    when(() => getFiles('u1')).thenAnswer((_) async => Right([file]));
    when(
      () => deleteFile((userId: 'u1', rowId: 'g1', fileId: 'f1')),
    ).thenAnswer((_) async => const Right(unit));

    await cubit.load('u1');
    await cubit.deleteFile(file);

    expect(cubit.state.generatedFiles, isEmpty);
  });
}
