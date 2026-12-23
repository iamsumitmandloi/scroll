import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;

import '../../domain/entities/sms_entities.dart';
import '../../domain/sms/sms_filter.dart';
import '../../platform/android_sms_channel.dart';
import '../../platform/sms_pigeon.g.dart';
import 'sms_data_source.dart';

/// Exception thrown when the native Android SMS/MMS bridge fails an operation.
class PlatformSmsException implements Exception {
  const PlatformSmsException(this.message, {this.code});

  final String message;
  final int? code;

  @override
  String toString() =>
      'PlatformSmsException(code: $code, message: $message)';
}

/// Android [SmsDataSource] wrapping [AndroidSmsChannel] (Pigeon [SmsHostApi]
/// and [SmsFlutterApi]).
///
/// Guarded against Web (`kIsWeb`) and non-Android platforms so calling it on
/// unsupported runtimes never crashes or hits platform channels.
class PlatformSmsSource implements SmsDataSource {
  PlatformSmsSource({
    AndroidSmsChannel? channel,
    SmsFilter filter = const SmsFilter(),
    DateTime Function()? clock,
  })  : _channel = channel ?? AndroidSmsChannel(),
        _filter = filter,
        _clock = clock ?? DateTime.now {
    if (!kIsWeb && _channel.isSupported) {
      _channel.ensureInitialized();
    }
  }

  final AndroidSmsChannel _channel;
  final SmsFilter _filter;
  final DateTime Function() _clock;

  bool get isSupported => !kIsWeb && _channel.isSupported;

  SmsMessage _classifyMessage(SmsMessage message) {
    final classification = _filter.classifySms(message);
    return message.copyWith(
      tab: classification.tab,
      otpCode: classification.otpCode,
    );
  }

  @override
  Future<bool> isDefaultSmsApp() async {
    if (!isSupported) return false;
    return _channel.isDefaultSmsApp();
  }

  @override
  Future<bool> requestDefaultSmsRole() async {
    if (!isSupported) return false;
    return _channel.requestSmsRole();
  }

  @override
  Future<bool> hasSmsPermissions() async {
    if (!isSupported) return false;
    return _channel.hasSmsPermissions();
  }

  @override
  Future<bool> requestSmsPermissions() async {
    if (!isSupported) return false;
    return _channel.requestSmsPermissions();
  }

  @override
  Future<List<SimCard>> getSimCards() async {
    if (!isSupported) return const <SimCard>[];
    return _channel.getSimSubscriptions();
  }

  @override
  Future<List<SmsThread>> getThreads({
    int page = 0,
    int pageSize = 30,
  }) async {
    if (!isSupported) return const <SmsThread>[];
    return _channel.getThreads(page: page, pageSize: pageSize);
  }

  @override
  Future<SmsThread?> getThreadById(int threadId) async {
    if (!isSupported) return null;
    var page = 0;
    const pageSize = 50;
    while (true) {
      final batch = await _channel.getThreads(page: page, pageSize: pageSize);
      for (final thread in batch) {
        if (thread.threadId == threadId) return thread;
      }
      if (batch.length < pageSize) return null;
      page++;
    }
  }

  @override
  Future<List<SmsMessage>> getMessages(
    int threadId, {
    int page = 0,
    int pageSize = 50,
  }) async {
    if (!isSupported) return const <SmsMessage>[];
    final messages = await _channel.getMessages(
      threadId,
      page: page,
      pageSize: pageSize,
    );
    return messages.map(_classifyMessage).toList(growable: false);
  }

  @override
  Future<SmsMessage?> getMessageById(int messageId) async {
    if (!isSupported) return null;
    final threads = await _channel.getThreads(page: 0, pageSize: 100);
    for (final thread in threads) {
      final messages = await getMessages(thread.threadId, page: 0, pageSize: 100);
      for (final msg in messages) {
        if (msg.id == messageId) return msg;
      }
    }
    return null;
  }

  @override
  Future<List<SmsMessage>> queryForBackfill({
    DateTime? since,
    int page = 0,
    int pageSize = 100,
  }) async {
    if (!isSupported) return const <SmsMessage>[];
    final sinceMs = since?.millisecondsSinceEpoch ?? 0;
    final messages = await _channel.queryForBackfill(
      sinceMs: sinceMs,
      page: page,
      pageSize: pageSize,
    );
    return messages.map(_classifyMessage).toList(growable: false);
  }

  @override
  Future<SmsMessage> sendSms({
    required String address,
    required String body,
    int? subscriptionId,
    DateTime? scheduledAt,
  }) async {
    if (!isSupported) {
      throw const PlatformSmsException(
        'Native SMS sending is only supported on Android.',
      );
    }
    final result = await _channel.sendSms(
      address: address,
      body: body,
      subscriptionId: subscriptionId,
    );
    if (!result.success) {
      throw PlatformSmsException(
        result.errorMessage ?? 'Failed to send SMS',
        code: result.errorCode,
      );
    }
    final now = _clock();
    final msg = SmsMessage(
      id: result.messageId ?? -now.microsecondsSinceEpoch,
      threadId: result.threadId ?? 0,
      address: address,
      body: body,
      timestamp: now,
      isIncoming: false,
      status: SmsStatus.sending,
      isRead: true,
      subscriptionId: subscriptionId,
      scheduledAt: scheduledAt,
    );
    return _classifyMessage(msg);
  }

  @override
  Future<SmsMessage> sendMms({
    required List<String> addresses,
    String? body,
    required List<String> attachmentUris,
    int? subscriptionId,
  }) async {
    if (!isSupported) {
      throw const PlatformSmsException(
        'Native MMS sending is only supported on Android.',
      );
    }
    final result = await _channel.sendMms(
      addresses: addresses,
      body: body,
      attachmentUris: attachmentUris,
      subscriptionId: subscriptionId,
    );
    if (!result.success) {
      throw PlatformSmsException(
        result.errorMessage ?? 'Failed to send MMS',
        code: result.errorCode,
      );
    }
    final now = _clock();
    return SmsMessage(
      id: result.messageId ?? -now.microsecondsSinceEpoch,
      threadId: result.threadId ?? 0,
      address: addresses.join(', '),
      body: body ?? '',
      timestamp: now,
      isIncoming: false,
      status: SmsStatus.sending,
      isRead: true,
      subscriptionId: subscriptionId,
      tab: SmsTab.personal,
      isMms: true,
      attachmentUris: List<String>.unmodifiable(attachmentUris),
    );
  }

  @override
  Future<void> markThreadRead(int threadId) async {
    if (!isSupported) return;
    await _channel.markThreadRead(threadId);
  }

  @override
  Future<void> deleteThread(int threadId) async {
    if (!isSupported) return;
    await _channel.deleteThread(threadId);
  }

  @override
  Future<void> deleteMessage(int messageId) async {
    if (!isSupported) return;
    await _channel.deleteMessage(messageId);
  }

  @override
  Future<ComposeTarget?> consumePendingComposeTarget() async {
    if (!isSupported) return null;
    return _channel.consumePendingComposeTarget();
  }

  @override
  Stream<SmsMessage> watchIncomingSms() {
    if (!isSupported) return const Stream<SmsMessage>.empty();
    return _channel.onSmsReceivedStream.map(
      (SmsMessageDto dto) =>
          _classifyMessage(AndroidSmsChannel.messageFromDto(dto)),
    );
  }

  @override
  Stream<SmsSendStatusUpdate> watchSendStatus() {
    if (!isSupported) return const Stream<SmsSendStatusUpdate>.empty();
    return _channel.onSendStatusStream.map(
      (SendStatusEvent event) => SmsSendStatusUpdate(
        messageId: event.messageId,
        threadId: event.threadId,
        status: AndroidSmsChannel.statusFromDto(event.status),
        timestamp: DateTime.fromMillisecondsSinceEpoch(event.timestampMs),
        errorCode: event.errorCode?.toString(),
        errorMessage: event.errorMessage,
      ),
    );
  }

  @override
  Stream<bool> watchRoleChanged() {
    if (!isSupported) return const Stream<bool>.empty();
    return _channel.onRoleChangedStream;
  }

  @override
  Stream<ComposeTarget> watchComposeRequests() {
    if (!isSupported) return const Stream<ComposeTarget>.empty();
    return _channel.onComposeRequestedStream
        .map(AndroidSmsChannel.composeTargetFromDto);
  }

  @override
  Future<void> dispose() async {
    _channel.dispose();
  }
}
