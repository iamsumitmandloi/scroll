import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/entities/sms_entities.dart';
import 'sms_pigeon.g.dart';

/// Platform bridge wrapping Pigeon [SmsHostApi] and [SmsFlutterApi] for Android.
///
/// Safe to instantiate on Web and non-Android platforms (all event streams stay
/// idle and queries return conservative defaults unless [isSupported] is true).
class AndroidSmsChannel implements SmsFlutterApi {
  AndroidSmsChannel({
    SmsHostApi? hostApi,
    bool? isAndroidOverride,
  })  : _hostApi = hostApi ?? SmsHostApi(),
        _isAndroidOverride = isAndroidOverride;

  final SmsHostApi _hostApi;
  final bool? _isAndroidOverride;
  bool _initialized = false;

  final StreamController<SmsMessageDto> _incomingSmsController =
      StreamController<SmsMessageDto>.broadcast();
  final StreamController<SendStatusEvent> _sendStatusController =
      StreamController<SendStatusEvent>.broadcast();
  final StreamController<bool> _roleChangedController =
      StreamController<bool>.broadcast();
  final StreamController<ComposeTargetDto> _composeRequestedController =
      StreamController<ComposeTargetDto>.broadcast();

  /// Whether the native Android SMS platform bridge is active in this runtime.
  bool get isSupported =>
      _isAndroidOverride ??
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  /// Stream of incoming SMS/MMS payloads pushed from Android receivers.
  Stream<SmsMessageDto> get onSmsReceivedStream => _incomingSmsController.stream;

  /// Stream of outgoing SMS/MMS delivery status transitions.
  Stream<SendStatusEvent> get onSendStatusStream => _sendStatusController.stream;

  /// Stream emitted when Default SMS role status changes.
  Stream<bool> get onRoleChangedStream => _roleChangedController.stream;

  /// Stream emitted when an external `sms:` / `smsto:` / `mms:` compose intent arrives.
  Stream<ComposeTargetDto> get onComposeRequestedStream =>
      _composeRequestedController.stream;

  /// Registers the Pigeon [SmsFlutterApi] callback handler on Android.
  void ensureInitialized() {
    if (_initialized || !isSupported) {
      return;
    }
    SmsFlutterApi.setUp(this);
    _initialized = true;
  }

  Future<bool> isDefaultSmsApp() async {
    if (!isSupported) return false;
    return _hostApi.isDefaultSmsApp();
  }

  Future<bool> hasSmsPermissions() async {
    if (!isSupported) return false;
    return _hostApi.hasSmsPermissions();
  }

  Future<bool> requestSmsRole() async {
    if (!isSupported) return false;
    return _hostApi.requestSmsRole();
  }

  Future<bool> requestSmsPermissions() async {
    if (!isSupported) return false;
    return _hostApi.requestSmsPermissions();
  }

  Future<List<SimCard>> getSimSubscriptions() async {
    if (!isSupported) return const <SimCard>[];
    final dtos = await _hostApi.getSimSubscriptions();
    return dtos.map(simCardFromDto).toList(growable: false);
  }

  Future<List<SmsThread>> getThreads({int page = 0, int pageSize = 30}) async {
    if (!isSupported) return const <SmsThread>[];
    final dtos = await _hostApi.getThreads(page, pageSize);
    return dtos.map(threadFromDto).toList(growable: false);
  }

  Future<List<SmsMessage>> getMessages(
    int threadId, {
    int page = 0,
    int pageSize = 50,
  }) async {
    if (!isSupported) return const <SmsMessage>[];
    final dtos = await _hostApi.getMessages(threadId, page, pageSize);
    return dtos.map(messageFromDto).toList(growable: false);
  }

  Future<SendResultDto> sendSms({
    required String address,
    required String body,
    int? subscriptionId,
  }) async {
    if (!isSupported) {
      return SendResultDto(
        success: false,
        errorMessage: 'Android SMS bridge is unavailable on this platform.',
      );
    }
    return _hostApi.sendSms(address, body, subscriptionId);
  }

  Future<SendResultDto> sendMms({
    required List<String> addresses,
    String? body,
    required List<String> attachmentUris,
    int? subscriptionId,
  }) async {
    if (!isSupported) {
      return SendResultDto(
        success: false,
        errorMessage: 'Android MMS bridge is unavailable on this platform.',
      );
    }
    return _hostApi.sendMms(addresses, body, attachmentUris, subscriptionId);
  }

  Future<void> markThreadRead(int threadId) async {
    if (!isSupported) return;
    await _hostApi.markThreadRead(threadId);
  }

  Future<void> deleteThread(int threadId) async {
    if (!isSupported) return;
    await _hostApi.deleteThread(threadId);
  }

  Future<void> deleteMessage(int messageId) async {
    if (!isSupported) return;
    await _hostApi.deleteMessage(messageId);
  }

  Future<List<SmsMessage>> queryForBackfill({
    required int sinceMs,
    int page = 0,
    int pageSize = 100,
  }) async {
    if (!isSupported) return const <SmsMessage>[];
    final dtos = await _hostApi.queryForBackfill(sinceMs, page, pageSize);
    return dtos.map(messageFromDto).toList(growable: false);
  }

  Future<ComposeTarget?> consumePendingComposeTarget() async {
    if (!isSupported) return null;
    final dto = await _hostApi.consumePendingComposeTarget();
    if (dto == null) return null;
    return composeTargetFromDto(dto);
  }

  @override
  void onSmsReceived(SmsMessageDto message) {
    if (!_incomingSmsController.isClosed) {
      _incomingSmsController.add(message);
    }
  }

  @override
  void onSendStatus(SendStatusEvent event) {
    if (!_sendStatusController.isClosed) {
      _sendStatusController.add(event);
    }
  }

  @override
  void onRoleChanged(bool isDefault) {
    if (!_roleChangedController.isClosed) {
      _roleChangedController.add(isDefault);
    }
  }

  @override
  void onComposeRequested(ComposeTargetDto target) {
    if (!_composeRequestedController.isClosed) {
      _composeRequestedController.add(target);
    }
  }

  void dispose() {
    if (_initialized && isSupported) {
      SmsFlutterApi.setUp(null);
      _initialized = false;
    }
    _incomingSmsController.close();
    _sendStatusController.close();
    _roleChangedController.close();
    _composeRequestedController.close();
  }

  static SimCard simCardFromDto(SimCardDto dto) {
    return SimCard(
      subscriptionId: dto.subscriptionId,
      slotIndex: dto.slotIndex,
      displayName: dto.displayName,
      carrierName: dto.carrierName,
      phoneNumber: dto.phoneNumber,
      isDefault: dto.isDefault,
    );
  }

  static SmsThread threadFromDto(SmsThreadDto dto) {
    return SmsThread(
      threadId: dto.threadId,
      address: dto.address,
      contactName: dto.contactName,
      snippet: dto.snippet,
      lastMessageAt:
          DateTime.fromMillisecondsSinceEpoch(dto.lastMessageTimestampMs),
      unreadCount: dto.unreadCount,
      messageCount: dto.messageCount,
      subscriptionId: dto.subscriptionId,
    );
  }

  static SmsMessage messageFromDto(SmsMessageDto dto) {
    return SmsMessage(
      id: dto.id,
      threadId: dto.threadId,
      address: dto.address,
      contactName: dto.contactName,
      body: dto.body,
      timestamp: DateTime.fromMillisecondsSinceEpoch(dto.timestampMs),
      isIncoming: dto.isIncoming,
      status: statusFromDto(dto.status),
      isRead: dto.isRead,
      subscriptionId: dto.subscriptionId,
      isMms: dto.isMms,
      attachmentUris: dto.attachmentUris,
      errorCode: dto.errorCode,
    );
  }

  static ComposeTarget composeTargetFromDto(ComposeTargetDto dto) {
    return ComposeTarget(
      recipients: dto.addresses,
      initialBody: dto.body,
      subscriptionId: dto.subscriptionId,
      attachmentUris: dto.attachmentUris,
    );
  }

  static SmsStatus statusFromDto(SmsStatusDto status) {
    switch (status) {
      case SmsStatusDto.received:
        return SmsStatus.received;
      case SmsStatusDto.sending:
        return SmsStatus.sending;
      case SmsStatusDto.sent:
        return SmsStatus.sent;
      case SmsStatusDto.delivered:
        return SmsStatus.delivered;
      case SmsStatusDto.failed:
        return SmsStatus.failed;
    }
  }
}
