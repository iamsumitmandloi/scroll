import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'scroll',
  ),
)

/// Normalized delivery/lifecycle status for SMS and MMS messages.
enum SmsStatusDto {
  received,
  sending,
  sent,
  delivered,
  failed,
}

/// Active SIM card subscription metadata from Android SubscriptionManager.
class SimCardDto {
  SimCardDto({
    required this.subscriptionId,
    required this.slotIndex,
    required this.displayName,
    this.carrierName,
    this.phoneNumber,
    required this.isDefault,
    this.colorTint,
  });

  int subscriptionId;
  int slotIndex;
  String displayName;
  String? carrierName;
  String? phoneNumber;
  bool isDefault;
  int? colorTint;
}

/// Conversation thread summary from Android Telephony.Threads / MMS-SMS.
class SmsThreadDto {
  SmsThreadDto({
    required this.threadId,
    required this.address,
    required this.addresses,
    this.contactName,
    required this.snippet,
    required this.lastMessageTimestampMs,
    required this.unreadCount,
    required this.messageCount,
    this.subscriptionId,
    required this.isMms,
  });

  int threadId;
  String address;
  List<String> addresses;
  String? contactName;
  String snippet;
  int lastMessageTimestampMs;
  int unreadCount;
  int messageCount;
  int? subscriptionId;
  bool isMms;
}

/// Single SMS or MMS message from Android Telephony provider or broadcast.
class SmsMessageDto {
  SmsMessageDto({
    required this.id,
    required this.threadId,
    required this.address,
    this.contactName,
    required this.body,
    required this.timestampMs,
    required this.isIncoming,
    required this.boxType,
    required this.status,
    required this.isRead,
    this.subscriptionId,
    required this.isMms,
    required this.attachmentUris,
    this.subject,
    this.errorCode,
  });

  int id;
  int threadId;
  String address;
  String? contactName;
  String body;
  int timestampMs;
  bool isIncoming;
  int boxType;
  SmsStatusDto status;
  bool isRead;
  int? subscriptionId;
  bool isMms;
  List<String> attachmentUris;
  String? subject;
  String? errorCode;
}

/// Immediate result returned when initiating an SMS or MMS send.
class SendResultDto {
  SendResultDto({
    required this.success,
    this.messageId,
    this.threadId,
    this.errorCode,
    this.errorMessage,
  });

  bool success;
  int? messageId;
  int? threadId;
  int? errorCode;
  String? errorMessage;
}

/// Asynchronous send/delivery status update broadcast from Android SmsManager.
class SendStatusEvent {
  SendStatusEvent({
    required this.messageId,
    required this.threadId,
    required this.status,
    required this.timestampMs,
    this.errorCode,
    this.errorMessage,
  });

  int messageId;
  int threadId;
  SmsStatusDto status;
  int timestampMs;
  int? errorCode;
  String? errorMessage;
}

/// Compose target extracted from external sms:/smsto:/mms:/mmsto: or SEND intents.
class ComposeTargetDto {
  ComposeTargetDto({
    required this.addresses,
    this.body,
    required this.attachmentUris,
    this.subscriptionId,
    required this.isMms,
  });

  List<String> addresses;
  String? body;
  List<String> attachmentUris;
  int? subscriptionId;
  bool isMms;
}

@HostApi()
abstract class SmsHostApi {
  /// Returns true if this app currently holds the Default SMS App role.
  bool isDefaultSmsApp();

  /// Returns true if required SMS, contacts, and phone permissions are granted.
  bool hasSmsPermissions();

  /// Prompts the user to set this app as the default SMS app (and requests
  /// runtime permissions when appropriate).
  @asyncCallback
  bool requestSmsRole();

  /// Requests runtime SMS, contacts, phone state, and notification permissions.
  @asyncCallback
  bool requestSmsPermissions();

  /// Returns active SIM subscriptions from SubscriptionManager.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  List<SimCardDto> getSimSubscriptions();

  /// Returns paged conversation threads ordered newest-first.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  List<SmsThreadDto> getThreads(int page, int pageSize);

  /// Returns paged messages for [threadId] ordered newest-first or chronological.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  List<SmsMessageDto> getMessages(int threadId, int page, int pageSize);

  /// Sends an SMS via SubscriptionManager/SmsManager and records it in Telephony.
  @asyncCallback
  SendResultDto sendSms(String address, String body, int? subscriptionId);

  /// Sends an MMS with optional text body and content URIs.
  @asyncCallback
  SendResultDto sendMms(
    List<String> addresses,
    String? body,
    List<String> attachmentUris,
    int? subscriptionId,
  );

  /// Marks all messages in [threadId] as read in Telephony and cancels notifications.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  void markThreadRead(int threadId);

  /// Deletes an entire conversation thread from Telephony.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  void deleteThread(int threadId);

  /// Deletes a single SMS/MMS message from Telephony.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  void deleteMessage(int messageId);

  /// Queries historical incoming SMS messages newer than [sinceMs] in pages for expense backfill.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  List<SmsMessageDto> queryForBackfill(int sinceMs, int page, int pageSize);

  /// Returns and clears any pending cold-start compose target, if present.
  ComposeTargetDto? consumePendingComposeTarget();
}

@FlutterApi()
abstract class SmsFlutterApi {
  void onSmsReceived(SmsMessageDto message);

  void onSendStatus(SendStatusEvent event);

  void onRoleChanged(bool isDefault);

  void onComposeRequested(ComposeTargetDto target);
}
