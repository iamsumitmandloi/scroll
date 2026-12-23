import '../entities/sms_entities.dart';

/// Domain contract for SMS/MMS messaging, thread metadata, labels, and blocking.
abstract interface class SmsRepository {
  /// Returns `true` when this app holds the OS default SMS role (or in demo/web mode).
  Future<bool> isDefaultSmsApp();

  /// Prompts the user/OS to make this app the default SMS handler.
  Future<bool> requestDefaultSmsRole();

  /// Checks whether required SMS/Contacts/Phone permissions are granted.
  Future<bool> hasSmsPermissions();

  /// Requests required SMS/Contacts/Phone runtime permissions.
  Future<bool> requestSmsPermissions();

  /// Lists active SIM subscriptions for dual-SIM sending and filtering.
  Future<List<SimCard>> getSimCards();

  /// Watches conversation threads filtered by [tab], [includeArchived], and optional [labelId].
  Stream<List<SmsThread>> watchThreads({
    SmsTab tab = SmsTab.all,
    bool includeArchived = false,
    String? labelId,
  });

  /// Fetches a paged slice of conversation threads.
  Future<List<SmsThread>> getThreads({
    SmsTab tab = SmsTab.all,
    int page = 0,
    int pageSize = 30,
    bool includeArchived = false,
    String? labelId,
  });

  /// Fetches a single thread by [threadId], or `null` if missing.
  Future<SmsThread?> getThreadById(int threadId);

  /// Marks all messages in [threadId] as read.
  Future<void> markThreadRead(int threadId);

  /// Pins or unpins [threadId] at the top of the inbox.
  Future<void> setThreadPinned(int threadId, bool pinned);

  /// Archives or unarchives [threadId].
  Future<void> setThreadArchived(int threadId, bool archived);

  /// Mutes or unmutes notifications for [threadId].
  Future<void> setThreadMuted(int threadId, bool muted);

  /// Deletes an entire thread and its messages.
  Future<void> deleteThread(int threadId);

  /// Watches all messages in [threadId] ordered chronologically.
  Stream<List<SmsMessage>> watchMessages(int threadId);

  /// Fetches a paged slice of messages in [threadId].
  Future<List<SmsMessage>> getMessages(
    int threadId, {
    int page = 0,
    int pageSize = 50,
  });

  /// Fetches a single message by [messageId], or `null` if missing.
  Future<SmsMessage?> getMessageById(int messageId);

  /// Performs full-text + metadata search across indexed SMS messages.
  Future<List<SmsMessage>> searchMessages(SmsSearchQuery query);

  /// Reads historical inbox SMS pages for expense backfill.
  Future<List<SmsMessage>> queryMessagesForBackfill({
    DateTime? since,
    int page = 0,
    int pageSize = 100,
  });

  /// Sends (or schedules when [scheduledAt] is provided) an SMS message.
  Future<SmsMessage> sendSms({
    required String address,
    required String body,
    int? subscriptionId,
    DateTime? scheduledAt,
  });

  /// Sends an MMS message to one or more [addresses] with optional attachments.
  Future<SmsMessage> sendMms({
    required List<String> addresses,
    String? body,
    required List<String> attachmentUris,
    int? subscriptionId,
  });

  /// Deletes a single SMS/MMS message.
  Future<void> deleteMessage(int messageId);

  /// Stars or unstars a message.
  Future<void> setMessageStarred(int messageId, bool starred);

  /// Watches all user-created labels.
  Stream<List<MessageLabel>> watchLabels();

  /// Lists all user-created labels.
  Future<List<MessageLabel>> getLabels();

  /// Creates or updates a [MessageLabel].
  Future<MessageLabel> saveLabel(MessageLabel label);

  /// Deletes a label by [labelId].
  Future<void> deleteLabel(String labelId);

  /// Assigns [labelId] to a message.
  Future<void> assignLabelToMessage(int messageId, String labelId);

  /// Removes [labelId] from a message.
  Future<void> removeLabelFromMessage(int messageId, String labelId);

  /// Assigns [labelId] to a thread.
  Future<void> assignLabelToThread(int threadId, String labelId);

  /// Removes [labelId] from a thread.
  Future<void> removeLabelFromThread(int threadId, String labelId);

  /// Watches blocked sender patterns.
  Stream<List<BlockedSenderPattern>> watchBlockedSenders();

  /// Lists blocked sender patterns.
  Future<List<BlockedSenderPattern>> getBlockedSenders();

  /// Adds or updates a blocked sender pattern.
  Future<BlockedSenderPattern> blockSender(BlockedSenderPattern pattern);

  /// Removes a blocked sender pattern by [patternId].
  Future<void> unblockSender(String patternId);

  /// Stream of newly received incoming SMS messages.
  Stream<SmsMessage> watchIncomingSms();

  /// Stream of OS default-SMS role changes (`true` when this app holds ROLE_SMS).
  Stream<bool> watchRoleChanged();

  /// Stream of external compose requests (`sms:` / `smsto:` / `mms:` intents).
  Stream<ComposeTarget> watchComposeRequests();

  /// Consumes any cold-start pending compose target from the platform layer.
  Future<ComposeTarget?> consumePendingComposeTarget();

  /// Refreshes local caches / FTS index from the underlying SMS source.
  Future<void> refresh();
}
