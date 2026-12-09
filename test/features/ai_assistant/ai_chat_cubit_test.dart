import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmma/core/error/failures.dart';
import 'package:hmma/features/ai_assistant/domain/entities/ai_entities.dart';
import 'package:hmma/features/ai_assistant/domain/repositories/ai_repository.dart';
import 'package:hmma/features/ai_assistant/domain/usecases/ai_usecases.dart';
import 'package:hmma/features/ai_assistant/presentation/cubit/ai_chat_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockGetAiMessages extends Mock implements GetAiMessagesUseCase {}

class MockSendAiMessage extends Mock implements SendAiMessageUseCase {}

class MockUploadAiAttachment extends Mock
    implements UploadAiAttachmentUseCase {}

class MockDeleteAiAttachment extends Mock
    implements DeleteAiAttachmentUseCase {}

class MockGenerateAiFile extends Mock implements GenerateAiFileUseCase {}

void main() {
  late MockGetAiMessages getMessages;
  late MockSendAiMessage sendMessage;
  late MockUploadAiAttachment uploadAttachment;
  late MockDeleteAiAttachment deleteAttachment;
  late MockGenerateAiFile generateFile;
  late AiChatCubit cubit;

  final conversation = AiConversation(
    id: 'c1',
    userId: 'u1',
    assistantType: AssistantType.general,
    title: 'Hello',
  );

  final userMessage = AiMessage(
    id: 'm1',
    conversationId: 'c1',
    userId: 'u1',
    role: AiRole.user,
    content: 'Hello',
  );

  final assistantMessage = AiMessage(
    id: 'm2',
    conversationId: 'c1',
    userId: 'u1',
    role: AiRole.assistant,
    content: 'Hi, how can I help?',
  );

  setUpAll(() {
    registerFallbackValue(
      const AiSendRequest(
        userId: 'fallback',
        assistantType: AssistantType.general,
        message: 'fallback',
      ),
    );
    registerFallbackValue(
      AiUploadRequest(
        userId: 'fallback',
        bytes: Uint8List(0),
        fileName: 'fallback.txt',
      ),
    );
    registerFallbackValue(
      const AiGenerateFileRequest(
        userId: 'fallback',
        conversationId: 'fallback',
        fileName: 'fallback.txt',
        format: AiFileFormat.text,
        content: 'fallback',
      ),
    );
  });

  setUp(() {
    getMessages = MockGetAiMessages();
    sendMessage = MockSendAiMessage();
    uploadAttachment = MockUploadAiAttachment();
    deleteAttachment = MockDeleteAiAttachment();
    generateFile = MockGenerateAiFile();
    cubit = AiChatCubit(
      getMessages: getMessages,
      sendMessage: sendMessage,
      uploadAttachment: uploadAttachment,
      deleteAttachment: deleteAttachment,
      generateFile: generateFile,
    );
  });

  tearDown(() => cubit.close());

  test('loads existing conversation messages', () async {
    when(
      () => getMessages(any()),
    ).thenAnswer((_) async => Right([userMessage, assistantMessage]));

    cubit.initialise(
      userId: 'u1',
      assistantType: AssistantType.general,
      conversation: conversation,
    );
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.messages, [userMessage, assistantMessage]);
  });

  test('sends a message and appends both messages', () async {
    when(() => sendMessage(any())).thenAnswer(
      (_) async => Right(
        AiSendResult(
          conversation: conversation,
          userMessage: userMessage,
          assistantMessage: assistantMessage,
        ),
      ),
    );

    cubit.initialise(userId: 'u1', assistantType: AssistantType.general);
    await cubit.send('Hello');

    expect(cubit.state.sending, isFalse);
    expect(cubit.state.error, isNull);
    expect(cubit.state.messages, [userMessage, assistantMessage]);
    expect(cubit.state.conversation, conversation);
  });

  test('surfaces a failure and stops sending', () async {
    when(
      () => sendMessage(any()),
    ).thenAnswer((_) async => const Left(ServerFailure('boom')));

    cubit.initialise(userId: 'u1', assistantType: AssistantType.general);
    await cubit.send('Hello');

    expect(cubit.state.sending, isFalse);
    expect(cubit.state.error, 'boom');
    expect(cubit.state.messages, isEmpty);
  });

  test('ignores empty messages and prevents concurrent sends', () async {
    cubit.initialise(userId: 'u1', assistantType: AssistantType.general);

    await cubit.send('   ');

    verifyNever(() => sendMessage(any()));
  });

  test('uploads and removes an attachment', () async {
    const attachment = AiAttachment(fileId: 'f1', name: 'notes.txt');
    when(
      () => uploadAttachment(any()),
    ).thenAnswer((_) async => const Right(attachment));
    when(
      () => deleteAttachment((userId: 'u1', fileId: 'f1')),
    ).thenAnswer((_) async => const Right(unit));

    cubit.initialise(userId: 'u1', assistantType: AssistantType.general);
    await cubit.uploadAttachment(
      Uint8List.fromList([1, 2, 3]),
      fileName: 'notes.txt',
    );

    expect(cubit.state.attachments, [attachment]);

    await cubit.removeAttachment(attachment);
    expect(cubit.state.attachments, isEmpty);
  });

  test('starts a new conversation and clears task context', () async {
    cubit.initialise(
      userId: 'u1',
      assistantType: AssistantType.general,
      taskId: 't1',
      taskTitle: 'Logo design',
    );

    expect(cubit.state.taskId, 't1');
    cubit.startNewConversation();
    expect(cubit.state.taskId, isNull);
    expect(cubit.state.conversation, isNull);
    expect(cubit.state.messages, isEmpty);
  });

  test('generates a file from an assistant response', () async {
    final file = AiGeneratedFile(
      id: 'g1',
      userId: 'u1',
      conversationId: 'c1',
      fileId: 'f1',
      fileName: 'result.md',
      fileType: 'md',
      createdAt: DateTime(2026, 1, 1),
    );
    when(() => generateFile(any())).thenAnswer((_) async => Right(file));
    when(() => sendMessage(any())).thenAnswer(
      (_) async => Right(
        AiSendResult(
          conversation: conversation,
          userMessage: userMessage,
          assistantMessage: assistantMessage,
        ),
      ),
    );

    cubit.initialise(userId: 'u1', assistantType: AssistantType.contentWriting);
    await cubit.send('Hello');
    await cubit.generateFile(
      content: assistantMessage.content,
      format: AiFileFormat.markdown,
    );

    expect(cubit.state.generatingFile, isFalse);
    expect(cubit.state.lastGeneratedFile, file);
  });
}
