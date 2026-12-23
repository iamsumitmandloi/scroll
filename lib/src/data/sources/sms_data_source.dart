import '../../domain/entities/sms_entities.dart';

/// Event emitted when the underlying platform updates the status of an outbound SMS/MMS.
class SmsSendStatusUpdate {
  const SmsSendStatusUpdate({
    required this.messageId,
    required this.threadId,
    required this.status,
    required this.timestamp,
    this.errorCode,
    this.errorMessage,
  });

  final int messageId;
  final int threadId;
  final SmsStatus status;
  final DateTime timestamp;
  final String? errorCode;
  final String? errorMessage;
}

/// Abstract raw SMS/MMS source implemented by [PlatformSmsSource] (Android)
/// and [FakeSmsSource] (Web / iOS / demo mode).
abstract interface class SmsDataSource {
  Future<bool> isDefaultSmsApp();

  Future<bool> requestDefaultSmsRole();

  Future<bool> hasSmsPermissions();

  Future<bool> requestSmsPermissions();

  Future<List<SimCard>> getSimCards();

  Future<List<SmsThread>> getThreads({
    int page = 0,
    int pageSize = 30,
  });

  Future<SmsThread?> getThreadById(int threadId);

  Future<List<SmsMessage>> getMessages(
    int threadId, {
    int page = 0,
    int pageSize = 50,
  });

  Future<SmsMessage?> getMessageById(int messageId);

  Future<List<SmsMessage>> queryForBackfill({
    DateTime? since,
    int page = 0,
    int pageSize = 100,
  });

  Future<SmsMessage> sendSms({
    required String address,
    required String body,
    int? subscriptionId,
    DateTime? scheduledAt,
  });

  Future<SmsMessage> sendMms({
    required List<String> addresses,
    String? body,
    required List<String> attachmentUris,
    int? subscriptionId,
  });

  Future<void> markThreadRead(int threadId);

  Future<void> deleteThread(int threadId);

  Future<void> deleteMessage(int messageId);

  Future<ComposeTarget?> consumePendingComposeTarget();

  Stream<SmsMessage> watchIncomingSms();

  Stream<SmsSendStatusUpdate> watchSendStatus();

  Stream<bool> watchRoleChanged();

  Stream<ComposeTarget> watchComposeRequests();

  Future<void> dispose();
}
