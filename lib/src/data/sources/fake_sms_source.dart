import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/entities/sms_entities.dart';
import '../../domain/sms/sms_filter.dart';
import 'sms_data_source.dart';

/// In-memory SMS/MMS data source backed by `assets/demo_sms.json`.
///
/// Used on Web, iOS, and Android Demo mode. Stores ZERO data in browser
/// storage or local disk — all mutations exist strictly in RAM for the current
/// session.
class FakeSmsSource implements SmsDataSource {
  FakeSmsSource({
    AssetBundle? bundle,
    this.assetPath = 'assets/demo_sms.json',
    DateTime Function()? clock,
    SmsFilter filter = const SmsFilter(),
    String? preloadedJson,
  })  : _bundle = bundle ?? rootBundle,
        _clock = clock ?? DateTime.now,
        _filter = filter,
        _preloadedJson = preloadedJson;

  /// Convenience constructor for tests using raw JSON without an [AssetBundle].
  factory FakeSmsSource.fromJsonString(
    String jsonString, {
    DateTime Function()? clock,
    SmsFilter filter = const SmsFilter(),
  }) {
    return FakeSmsSource(
      preloadedJson: jsonString,
      clock: clock,
      filter: filter,
    );
  }

  final AssetBundle _bundle;
  final String assetPath;
  final DateTime Function() _clock;
  final SmsFilter _filter;
  final String? _preloadedJson;

  bool _initialized = false;
  Future<void>? _initFuture;
  int _nextMessageId = 10000;
  int _nextThreadId = 1000;

  final List<SimCard> _sims = <SimCard>[];
  final Map<int, _ThreadHeader> _threadHeaders = <int, _ThreadHeader>{};
  final List<SmsMessage> _messages = <SmsMessage>[];
  ComposeTarget? _pendingComposeTarget;

  final StreamController<SmsMessage> _incomingController =
      StreamController<SmsMessage>.broadcast();
  final StreamController<SmsSendStatusUpdate> _sendStatusController =
      StreamController<SmsSendStatusUpdate>.broadcast();
  final StreamController<bool> _roleController =
      StreamController<bool>.broadcast();
  final StreamController<ComposeTarget> _composeController =
      StreamController<ComposeTarget>.broadcast();

  Future<void> ensureInitialized() {
    if (_initialized) return Future<void>.value();
    return _initFuture ??= _load();
  }

  Future<void> _load() async {
    final raw = _preloadedJson ?? await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final anchor = _clock();

    _sims.clear();
    final rawSims = decoded['sims'] as List<dynamic>? ?? const <dynamic>[];
    for (var i = 0; i < rawSims.length; i++) {
      final item = rawSims[i] as Map<String, dynamic>;
      _sims.add(
        SimCard(
          subscriptionId: item['subscriptionId'] as int,
          slotIndex: item['slotIndex'] as int? ?? i,
          displayName: item['displayName'] as String? ?? 'SIM ${i + 1}',
          carrierName: item['carrierName'] as String?,
          phoneNumber: item['phoneNumber'] as String?,
          isDefault: item['isDefault'] as bool? ?? (i == 0),
        ),
      );
    }

    _threadHeaders.clear();
    final rawThreads = decoded['threads'] as List<dynamic>? ?? const <dynamic>[];
    for (final item in rawThreads) {
      final map = item as Map<String, dynamic>;
      final threadId = map['threadId'] as int;
      _threadHeaders[threadId] = _ThreadHeader(
        threadId: threadId,
        address: map['address'] as String? ?? '',
        contactName: map['contactName'] as String?,
        subscriptionId: map['subscriptionId'] as int?,
        isPinned: map['pinned'] as bool? ?? false,
        isArchived: map['archived'] as bool? ?? false,
      );
      if (threadId >= _nextThreadId) {
        _nextThreadId = threadId + 1;
      }
    }

    _messages.clear();
    final rawMessages =
        decoded['messages'] as List<dynamic>? ?? const <dynamic>[];
    for (final item in rawMessages) {
      final map = item as Map<String, dynamic>;
      final id = map['id'] as int;
      final threadId = map['threadId'] as int;
      final address = map['address'] as String? ?? '';
      final contactName = map['contactName'] as String?;
      final body = map['body'] as String? ?? '';
      final offsetMinutes = map['offsetMinutes'] as int? ?? 0;
      final timestampMs = map['timestampMs'] as int?;
      final timestamp = timestampMs != null
          ? DateTime.fromMillisecondsSinceEpoch(timestampMs)
          : anchor.add(Duration(minutes: offsetMinutes));
      final isIncoming = map['isIncoming'] as bool? ?? true;
      final status = _parseStatus(
        map['status'] as String?,
        isIncoming: isIncoming,
      );
      final isRead = map['isRead'] as bool? ?? true;
      final subscriptionId = map['subscriptionId'] as int?;
      final isMms = map['isMms'] as bool? ?? false;

      var msg = SmsMessage(
        id: id,
        threadId: threadId,
        address: address,
        contactName: contactName,
        body: body,
        timestamp: timestamp,
        isIncoming: isIncoming,
        status: status,
        isRead: isRead,
        subscriptionId: subscriptionId,
        isMms: isMms,
      );

      final classification = _filter.classifySms(msg);
      msg = msg.copyWith(
        tab: classification.tab,
        otpCode: classification.otpCode,
      );
      _messages.add(msg);

      if (id >= _nextMessageId) {
        _nextMessageId = id + 1;
      }
      _threadHeaders.putIfAbsent(
        threadId,
        () => _ThreadHeader(
          threadId: threadId,
          address: address,
          contactName: contactName,
          subscriptionId: subscriptionId,
        ),
      );
    }

    _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    _initialized = true;
  }

  /// Exposes all currently loaded messages in memory (for demo search/sync).
  Future<List<SmsMessage>> getAllMessages() async {
    await ensureInitialized();
    return List<SmsMessage>.unmodifiable(_messages);
  }

  /// Injects a live incoming SMS in memory for interactive demo testing.
  Future<SmsMessage> simulateIncomingSms({
    required String address,
    required String body,
    String? contactName,
    int? subscriptionId,
    DateTime? timestamp,
  }) async {
    await ensureInitialized();
    final threadId = _findOrCreateThreadId(
      address: address,
      contactName: contactName,
      subscriptionId: subscriptionId,
    );
    final raw = SmsMessage(
      id: _nextMessageId++,
      threadId: threadId,
      address: address,
      contactName: contactName ?? _threadHeaders[threadId]?.contactName,
      body: body,
      timestamp: timestamp ?? _clock(),
      isIncoming: true,
      status: SmsStatus.received,
      isRead: false,
      subscriptionId:
          subscriptionId ?? (_sims.isNotEmpty ? _sims.first.subscriptionId : 1),
    );
    final classification = _filter.classifySms(raw);
    final classified = raw.copyWith(
      tab: classification.tab,
      otpCode: classification.otpCode,
    );
    _messages.add(classified);
    _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    _incomingController.add(classified);
    return classified;
  }

  /// Seeds an external compose request in memory (useful for demo testing).
  void simulateComposeRequest(ComposeTarget target, {bool asPending = false}) {
    if (asPending) {
      _pendingComposeTarget = target;
    } else {
      _composeController.add(target);
    }
  }

  @override
  Future<bool> isDefaultSmsApp() async => true;

  @override
  Future<bool> requestDefaultSmsRole() async {
    _roleController.add(true);
    return true;
  }

  @override
  Future<bool> hasSmsPermissions() async => true;

  @override
  Future<bool> requestSmsPermissions() async => true;

  @override
  Future<List<SimCard>> getSimCards() async {
    await ensureInitialized();
    return List<SimCard>.unmodifiable(_sims);
  }

  @override
  Future<List<SmsThread>> getThreads({
    int page = 0,
    int pageSize = 30,
  }) async {
    await ensureInitialized();
    final byThread = <int, List<SmsMessage>>{};
    for (final msg in _messages) {
      byThread.putIfAbsent(msg.threadId, () => <SmsMessage>[]).add(msg);
    }

    final threads = <SmsThread>[];
    for (final entry in byThread.entries) {
      final list = entry.value..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      if (list.isEmpty) continue;
      final header = _threadHeaders[entry.key];
      final latest = list.last;
      final unreadCount = list.where((m) => m.isIncoming && !m.isRead).length;
      final latestOtp = list.reversed
          .map((m) => m.otpCode)
          .firstWhere((code) => code != null && code.isNotEmpty, orElse: () => null);
      final primaryTab = _resolveThreadTab(list);

      threads.add(
        SmsThread(
          threadId: entry.key,
          address: header?.address.isNotEmpty == true ? header!.address : latest.address,
          contactName: header?.contactName ?? latest.contactName,
          snippet: latest.body,
          lastMessageAt: latest.timestamp,
          unreadCount: unreadCount,
          messageCount: list.length,
          subscriptionId: latest.subscriptionId ?? header?.subscriptionId,
          primaryTab: primaryTab,
          isPinned: header?.isPinned ?? false,
          isArchived: header?.isArchived ?? false,
          lastOtpCode: latestOtp,
        ),
      );
    }

    threads.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.lastMessageAt.compareTo(a.lastMessageAt);
    });

    final start = page * pageSize;
    if (start >= threads.length) return const <SmsThread>[];
    final end = (start + pageSize).clamp(0, threads.length);
    return threads.sublist(start, end);
  }

  @override
  Future<SmsThread?> getThreadById(int threadId) async {
    final all = await getThreads(page: 0, pageSize: 10000);
    for (final t in all) {
      if (t.threadId == threadId) return t;
    }
    return null;
  }

  @override
  Future<List<SmsMessage>> getMessages(
    int threadId, {
    int page = 0,
    int pageSize = 50,
  }) async {
    await ensureInitialized();
    final filtered = _messages
        .where((m) => m.threadId == threadId)
        .toList(growable: false)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final start = page * pageSize;
    if (start >= filtered.length) return const <SmsMessage>[];
    final end = (start + pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  @override
  Future<SmsMessage?> getMessageById(int messageId) async {
    await ensureInitialized();
    for (final msg in _messages) {
      if (msg.id == messageId) return msg;
    }
    return null;
  }

  @override
  Future<List<SmsMessage>> queryForBackfill({
    DateTime? since,
    int page = 0,
    int pageSize = 100,
  }) async {
    await ensureInitialized();
    final candidates = _messages.where((m) {
      if (!m.isIncoming) return false;
      if (since != null && m.timestamp.isBefore(since)) return false;
      return true;
    }).toList(growable: false)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final start = page * pageSize;
    if (start >= candidates.length) return const <SmsMessage>[];
    final end = (start + pageSize).clamp(0, candidates.length);
    return candidates.sublist(start, end);
  }

  @override
  Future<SmsMessage> sendSms({
    required String address,
    required String body,
    int? subscriptionId,
    DateTime? scheduledAt,
  }) async {
    await ensureInitialized();
    final now = _clock();
    final threadId = _findOrCreateThreadId(
      address: address,
      subscriptionId: subscriptionId,
    );
    final isScheduled = scheduledAt != null && scheduledAt.isAfter(now);
    final msg = SmsMessage(
      id: _nextMessageId++,
      threadId: threadId,
      address: address,
      contactName: _threadHeaders[threadId]?.contactName,
      body: body,
      timestamp: scheduledAt ?? now,
      isIncoming: false,
      status: isScheduled ? SmsStatus.scheduled : SmsStatus.sent,
      isRead: true,
      subscriptionId:
          subscriptionId ?? (_sims.isNotEmpty ? _sims.first.subscriptionId : 1),
      tab: _filter.classifySms(
        SmsMessage(
          id: 0,
          threadId: threadId,
          address: address,
          body: body,
          timestamp: now,
          isIncoming: false,
          status: SmsStatus.sent,
        ),
      ).tab,
      scheduledAt: scheduledAt,
    );
    _messages.add(msg);
    _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    if (!isScheduled) {
      _sendStatusController.add(
        SmsSendStatusUpdate(
          messageId: msg.id,
          threadId: threadId,
          status: SmsStatus.sent,
          timestamp: now,
        ),
      );
    }
    return msg;
  }

  @override
  Future<SmsMessage> sendMms({
    required List<String> addresses,
    String? body,
    required List<String> attachmentUris,
    int? subscriptionId,
  }) async {
    await ensureInitialized();
    final primaryAddress = addresses.isNotEmpty ? addresses.first : '';
    final now = _clock();
    final threadId = _findOrCreateThreadId(
      address: primaryAddress,
      subscriptionId: subscriptionId,
    );
    final msg = SmsMessage(
      id: _nextMessageId++,
      threadId: threadId,
      address: addresses.join(', '),
      contactName: _threadHeaders[threadId]?.contactName,
      body: body ?? '',
      timestamp: now,
      isIncoming: false,
      status: SmsStatus.sent,
      isRead: true,
      subscriptionId:
          subscriptionId ?? (_sims.isNotEmpty ? _sims.first.subscriptionId : 1),
      tab: SmsTab.personal,
      isMms: true,
      attachmentUris: List<String>.unmodifiable(attachmentUris),
    );
    _messages.add(msg);
    _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    _sendStatusController.add(
      SmsSendStatusUpdate(
        messageId: msg.id,
        threadId: threadId,
        status: SmsStatus.sent,
        timestamp: now,
      ),
    );
    return msg;
  }

  @override
  Future<void> markThreadRead(int threadId) async {
    await ensureInitialized();
    for (var i = 0; i < _messages.length; i++) {
      if (_messages[i].threadId == threadId && !_messages[i].isRead) {
        _messages[i] = _messages[i].copyWith(isRead: true);
      }
    }
  }

  @override
  Future<void> deleteThread(int threadId) async {
    await ensureInitialized();
    _messages.removeWhere((m) => m.threadId == threadId);
    _threadHeaders.remove(threadId);
  }

  @override
  Future<void> deleteMessage(int messageId) async {
    await ensureInitialized();
    _messages.removeWhere((m) => m.id == messageId);
  }

  @override
  Future<ComposeTarget?> consumePendingComposeTarget() async {
    final pending = _pendingComposeTarget;
    _pendingComposeTarget = null;
    return pending;
  }

  @override
  Stream<SmsMessage> watchIncomingSms() => _incomingController.stream;

  @override
  Stream<SmsSendStatusUpdate> watchSendStatus() => _sendStatusController.stream;

  @override
  Stream<bool> watchRoleChanged() => _roleController.stream;

  @override
  Stream<ComposeTarget> watchComposeRequests() => _composeController.stream;

  @override
  Future<void> dispose() async {
    await _incomingController.close();
    await _sendStatusController.close();
    await _roleController.close();
    await _composeController.close();
  }

  int _findOrCreateThreadId({
    required String address,
    String? contactName,
    int? subscriptionId,
  }) {
    final normalized = _normalizeAddressKey(address);
    for (final entry in _threadHeaders.entries) {
      if (_normalizeAddressKey(entry.value.address) == normalized) {
        return entry.key;
      }
    }
    final newId = _nextThreadId++;
    _threadHeaders[newId] = _ThreadHeader(
      threadId: newId,
      address: address,
      contactName: contactName,
      subscriptionId: subscriptionId,
    );
    return newId;
  }

  static String _normalizeAddressKey(String address) {
    final trimmed = address.trim().toLowerCase();
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10 && !RegExp(r'[a-z]').hasMatch(trimmed)) {
      return digits.substring(digits.length - 10);
    }
    return trimmed;
  }

  static SmsTab _resolveThreadTab(List<SmsMessage> messages) {
    final latest = messages.last;
    if (latest.tab == SmsTab.otp) return SmsTab.otp;
    if (messages.any((m) => m.tab == SmsTab.transactions)) {
      return SmsTab.transactions;
    }
    return latest.tab;
  }

  static SmsStatus _parseStatus(String? raw, {required bool isIncoming}) {
    switch (raw) {
      case 'sending':
        return SmsStatus.sending;
      case 'sent':
        return SmsStatus.sent;
      case 'delivered':
        return SmsStatus.delivered;
      case 'failed':
        return SmsStatus.failed;
      case 'scheduled':
        return SmsStatus.scheduled;
      case 'received':
        return SmsStatus.received;
      default:
        return isIncoming ? SmsStatus.received : SmsStatus.sent;
    }
  }
}

class _ThreadHeader {
  _ThreadHeader({
    required this.threadId,
    required this.address,
    this.contactName,
    this.subscriptionId,
    this.isPinned = false,
    this.isArchived = false,
  });

  final int threadId;
  final String address;
  final String? contactName;
  final int? subscriptionId;
  final bool isPinned;
  final bool isArchived;
}
