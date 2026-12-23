import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/entities/expense_entities.dart';
import '../../domain/entities/sms_entities.dart';
import '../../domain/repositories/sms_repository.dart';
import '../../domain/sms/sms_filter.dart';
import '../db/app_database.dart';
import '../sources/fake_sms_source.dart';
import '../sources/sms_data_source.dart';

/// Implements [SmsRepository] using [SmsDataSource] ([PlatformSmsSource] on
/// Android or [FakeSmsSource] on Web/demo) combined with [AppDatabase] on
/// Android/IO or strictly in-memory metadata maps on Web/demo.
class SmsRepositoryImpl implements SmsRepository {
  SmsRepositoryImpl({
    required SmsDataSource source,
    AppDatabase? database,
    SmsFilter filter = const SmsFilter(),
    DateTime Function()? clock,
    List<KnownSender>? knownSenders,
  })  : _source = source,
        _db = database,
        _filter = filter,
        _clock = clock ?? DateTime.now,
        _knownSendersOverride = knownSenders {
    _incomingSub = _source.watchIncomingSms().listen(_handleIncomingSms);
    _statusSub = _source.watchSendStatus().listen(_handleSendStatus);
    if (_db != null) {
      unawaited(_ensureScheduledRestored());
    }
  }

  final SmsDataSource _source;
  final AppDatabase? _db;
  final SmsFilter _filter;
  final DateTime Function() _clock;
  final List<KnownSender>? _knownSendersOverride;

  StreamSubscription<SmsMessage>? _incomingSub;
  StreamSubscription<SmsSendStatusUpdate>? _statusSub;
  Future<void>? _restoreFuture;
  bool _disposed = false;

  // In-memory metadata & session caches (also used as primary metadata store on Web).
  final Map<int, _ThreadMetaState> _memThreadMeta = <int, _ThreadMetaState>{};
  final Map<int, _MessageMetaState> _memMessageMeta = <int, _MessageMetaState>{};
  final Map<String, MessageLabel> _memLabels = <String, MessageLabel>{};
  final Map<String, BlockedSenderPattern> _memBlocked =
      <String, BlockedSenderPattern>{};
  final Map<int, SmsMessage> _messageCache = <int, SmsMessage>{};
  final Map<int, SmsMessage> _scheduledMessages = <int, SmsMessage>{};
  final Map<int, Timer> _scheduledTimers = <int, Timer>{};
  int _nextScheduledId = -1;

  final StreamController<void> _threadTicks =
      StreamController<void>.broadcast();
  final StreamController<int> _messageThreadTicks =
      StreamController<int>.broadcast();
  final StreamController<void> _labelTicks = StreamController<void>.broadcast();
  final StreamController<void> _blockedTicks =
      StreamController<void>.broadcast();
  final StreamController<SmsMessage> _incomingController =
      StreamController<SmsMessage>.broadcast();

  void _notifyThreads() {
    if (!_threadTicks.isClosed) _threadTicks.add(null);
  }

  void _notifyMessages(int threadId) {
    if (!_messageThreadTicks.isClosed) _messageThreadTicks.add(threadId);
    _notifyThreads();
  }

  void _notifyLabels() {
    if (!_labelTicks.isClosed) _labelTicks.add(null);
    _notifyThreads();
  }

  void _notifyBlocked() {
    if (!_blockedTicks.isClosed) _blockedTicks.add(null);
    _notifyThreads();
  }

  Future<List<KnownSender>> _loadKnownSenders() async {
    if (_knownSendersOverride != null) return _knownSendersOverride;
    final db = _db;
    if (db == null) return StarterKnownSenders.defaults;
    final rows = await db.select(db.knownSenders).get();
    if (rows.isEmpty) return StarterKnownSenders.defaults;
    return rows
        .map(
          (r) => KnownSender(
            id: r.id,
            senderPattern: r.senderPattern,
            bankOrBrandName: r.bankOrBrandName,
            defaultInstrument: r.defaultInstrument == null
                ? null
                : Instrument.values.firstWhere(
                    (e) => e.name == r.defaultInstrument,
                    orElse: () => Instrument.unknown,
                  ),
            isEnabled: r.isEnabled,
            isUserAdded: r.isUserAdded,
          ),
        )
        .toList(growable: false);
  }

  Future<void> _handleIncomingSms(SmsMessage msg) async {
    final knownSenders = await _loadKnownSenders();
    final classified = _classifyMessage(msg, knownSenders);
    _messageCache[classified.id] = classified;

    final db = _db;
    if (db != null) {
      await _persistMessageMeta(db, classified);
      await _persistThreadSummaryFromMessage(db, classified);
      await db.upsertSearchIndex(
        smsId: classified.id,
        body: classified.body,
        sender: _senderSearchText(classified.address, classified.contactName),
      );
    }

    if (!_incomingController.isClosed) {
      _incomingController.add(classified);
    }
    _notifyMessages(classified.threadId);
  }

  void _handleSendStatus(SmsSendStatusUpdate update) {
    final cached = _messageCache[update.messageId];
    if (cached != null) {
      _messageCache[update.messageId] = cached.copyWith(
        status: update.status,
        errorCode: update.errorCode,
      );
    }
    _notifyMessages(update.threadId);
  }

  SmsMessage _classifyMessage(
    SmsMessage msg,
    List<KnownSender> knownSenders,
  ) {
    final res = _filter.classifySms(msg, knownSenders: knownSenders);
    return msg.copyWith(
      tab: res.tab,
      otpCode: res.otpCode,
    );
  }

  @override
  Future<bool> isDefaultSmsApp() => _source.isDefaultSmsApp();

  @override
  Future<bool> requestDefaultSmsRole() => _source.requestDefaultSmsRole();

  @override
  Future<bool> hasSmsPermissions() => _source.hasSmsPermissions();

  @override
  Future<bool> requestSmsPermissions() => _source.requestSmsPermissions();

  @override
  Future<List<SimCard>> getSimCards() => _source.getSimCards();

  @override
  Stream<List<SmsThread>> watchThreads({
    SmsTab tab = SmsTab.all,
    bool includeArchived = false,
    String? labelId,
  }) async* {
    yield await getThreads(
      tab: tab,
      page: 0,
      pageSize: 500,
      includeArchived: includeArchived,
      labelId: labelId,
    );
    await for (final _ in _threadTicks.stream) {
      yield await getThreads(
        tab: tab,
        page: 0,
        pageSize: 500,
        includeArchived: includeArchived,
        labelId: labelId,
      );
    }
  }

  @override
  Future<List<SmsThread>> getThreads({
    SmsTab tab = SmsTab.all,
    int page = 0,
    int pageSize = 30,
    bool includeArchived = false,
    String? labelId,
  }) async {
    await _ensureScheduledRestored();
    final rawThreads = await _fetchAllRawThreads();
    final knownSenders = await _loadKnownSenders();
    final blockedPatterns = await getBlockedSenders();
    final threadMetaMap = await _loadAllThreadMeta();

    final scheduledByThread = <int, List<SmsMessage>>{};
    for (final sched in _scheduledMessages.values) {
      scheduledByThread.putIfAbsent(sched.threadId, () => <SmsMessage>[]).add(sched);
    }

    final rawThreadIds = <int>{};
    final enriched = <SmsThread>[];
    for (final raw in rawThreads) {
      rawThreadIds.add(raw.threadId);
      final meta = threadMetaMap[raw.threadId];
      final isBlocked = blockedPatterns.any((p) => p.matches(raw.address));
      if (isBlocked) continue;

      final isArchived = meta?.isArchived ?? raw.isArchived;
      if (!includeArchived && isArchived) continue;

      final labelIds = meta?.labelIds ?? raw.labelIds;
      if (labelId != null && !labelIds.contains(labelId)) continue;

      final resolvedTab = _resolveThreadTab(raw, meta, knownSenders);
      if (tab != SmsTab.all && resolvedTab != tab) continue;

      final resolvedOtp = meta?.lastOtpCode ??
          raw.lastOtpCode ??
          _filter.extractOtpCode(raw.snippet, sender: raw.address);

      final schedList = scheduledByThread[raw.threadId];
      var effectiveSnippet = raw.snippet;
      var effectiveLastAt = raw.lastMessageAt;
      var effectiveCount = raw.messageCount;
      if (schedList != null && schedList.isNotEmpty) {
        schedList.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        final latestSched = schedList.last;
        if (latestSched.timestamp.isAfter(effectiveLastAt)) {
          effectiveSnippet = latestSched.body;
          effectiveLastAt = latestSched.timestamp;
        }
        // FakeSmsSource already includes scheduled messages when _db == null.
        if (_db != null || _source is! FakeSmsSource) {
          effectiveCount += schedList.length;
        }
      }

      enriched.add(
        raw.copyWith(
          snippet: effectiveSnippet,
          lastMessageAt: effectiveLastAt,
          messageCount: effectiveCount,
          primaryTab: resolvedTab,
          isPinned: meta?.isPinned ?? raw.isPinned,
          isArchived: isArchived,
          isMuted: meta?.isMuted ?? raw.isMuted,
          isBlocked: isBlocked,
          labelIds: labelIds,
          lastOtpCode: resolvedOtp,
        ),
      );
    }

    // Merge scheduled-only new threads when they do not exist in rawThreads.
    for (final entry in scheduledByThread.entries) {
      final threadId = entry.key;
      if (rawThreadIds.contains(threadId)) continue;
      final schedList = entry.value
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      final latest = schedList.last;
      final meta = threadMetaMap[threadId];
      if (blockedPatterns.any((p) => p.matches(latest.address))) continue;
      final isArchived = meta?.isArchived ?? false;
      if (!includeArchived && isArchived) continue;
      final labelIds = meta?.labelIds ?? latest.labelIds;
      if (labelId != null && !labelIds.contains(labelId)) continue;
      if (tab != SmsTab.all && latest.tab != tab) continue;

      enriched.add(
        SmsThread(
          threadId: threadId,
          address: latest.address,
          contactName: latest.contactName,
          snippet: latest.body,
          lastMessageAt: latest.timestamp,
          unreadCount: 0,
          messageCount: schedList.length,
          subscriptionId: latest.subscriptionId,
          primaryTab: latest.tab,
          isPinned: meta?.isPinned ?? false,
          isArchived: isArchived,
          isMuted: meta?.isMuted ?? false,
          labelIds: labelIds,
        ),
      );
    }

    enriched.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.lastMessageAt.compareTo(a.lastMessageAt);
    });

    final start = page * pageSize;
    if (start >= enriched.length) return const <SmsThread>[];
    final end = (start + pageSize).clamp(0, enriched.length);
    return enriched.sublist(start, end);
  }

  @override
  Future<SmsThread?> getThreadById(int threadId) async {
    final all = await getThreads(
      tab: SmsTab.all,
      page: 0,
      pageSize: 1000,
      includeArchived: true,
    );
    for (final t in all) {
      if (t.threadId == threadId) return t;
    }
    return null;
  }

  @override
  Future<void> markThreadRead(int threadId) async {
    await _source.markThreadRead(threadId);
    for (final entry in _messageCache.entries) {
      if (entry.value.threadId == threadId && !entry.value.isRead) {
        _messageCache[entry.key] = entry.value.copyWith(isRead: true);
      }
    }
    final db = _db;
    if (db != null) {
      await (db.update(db.threadMetas)
            ..where((t) => t.threadId.equals(threadId)))
          .write(
        ThreadMetasCompanion(
          unreadCount: const Value(0),
          updatedAtMs: Value(_clock().millisecondsSinceEpoch),
        ),
      );
    }
    _notifyMessages(threadId);
  }

  @override
  Future<void> setThreadPinned(int threadId, bool pinned) async {
    await _updateThreadMeta(threadId, isPinned: pinned);
    _notifyThreads();
  }

  @override
  Future<void> setThreadArchived(int threadId, bool archived) async {
    await _updateThreadMeta(threadId, isArchived: archived);
    _notifyThreads();
  }

  @override
  Future<void> setThreadMuted(int threadId, bool muted) async {
    await _updateThreadMeta(threadId, isMuted: muted);
    _notifyThreads();
  }

  @override
  Future<void> deleteThread(int threadId) async {
    await _ensureScheduledRestored();
    if (threadId >= 0) {
      await _source.deleteThread(threadId);
    }
    _messageCache.removeWhere((_, m) => m.threadId == threadId);
    _cancelScheduledForThread(threadId);
    _memThreadMeta.remove(threadId);
    _memMessageMeta.removeWhere((_, m) => m.threadId == threadId);

    final db = _db;
    if (db != null) {
      await db.transaction(() async {
        await db.removeSearchIndexForThread(threadId);
        await (db.delete(db.scheduledMessages)
              ..where((s) => s.threadId.equals(threadId)))
            .go();
        await (db.delete(db.messageMetas)
              ..where((m) => m.threadId.equals(threadId)))
            .go();
        await (db.delete(db.threadMetas)
              ..where((t) => t.threadId.equals(threadId)))
            .go();
      });
    }
    _notifyThreads();
  }

  @override
  Stream<List<SmsMessage>> watchMessages(int threadId) async* {
    yield await getMessages(threadId, page: 0, pageSize: 500);
    await for (final changedThreadId in _messageThreadTicks.stream) {
      if (changedThreadId == threadId) {
        yield await getMessages(threadId, page: 0, pageSize: 500);
      }
    }
  }

  @override
  Future<List<SmsMessage>> getMessages(
    int threadId, {
    int page = 0,
    int pageSize = 50,
  }) async {
    await _ensureScheduledRestored();
    final raw = threadId < 0
        ? const <SmsMessage>[]
        : await _source.getMessages(
            threadId,
            page: page,
            pageSize: pageSize,
          );
    final knownSenders = await _loadKnownSenders();
    final metaMap = await _loadMessageMetaForThread(threadId);

    final merged = <SmsMessage>[];
    for (final m in raw) {
      final enriched = _applyMessageMeta(
        _classifyMessage(m, knownSenders),
        metaMap[m.id],
      );
      _messageCache[enriched.id] = enriched;
      merged.add(enriched);
    }

    if (page == 0) {
      for (final sched in _scheduledMessages.values) {
        if (sched.threadId == threadId &&
            !merged.any((m) => m.id == sched.id)) {
          merged.add(
            _applyMessageMeta(sched, metaMap[sched.id]),
          );
        }
      }
    }

    merged.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final db = _db;
    final nonScheduled = merged
        .where((m) => m.status != SmsStatus.scheduled)
        .toList(growable: false);
    if (db != null && nonScheduled.isNotEmpty) {
      await _syncMessagesToDb(db, threadId, nonScheduled);
    }

    return merged;
  }

  @override
  Future<SmsMessage?> getMessageById(int messageId) async {
    await _ensureScheduledRestored();
    final scheduled = _scheduledMessages[messageId];
    if (scheduled != null) return scheduled;

    final raw = _messageCache[messageId] ?? await _source.getMessageById(messageId);
    if (raw == null) return null;

    final knownSenders = await _loadKnownSenders();
    final classified = _classifyMessage(raw, knownSenders);
    final meta = await _loadSingleMessageMeta(messageId);
    final enriched = _applyMessageMeta(classified, meta);
    _messageCache[messageId] = enriched;
    return enriched;
  }

  @override
  Future<List<SmsMessage>> searchMessages(SmsSearchQuery query) async {
    final knownSenders = await _loadKnownSenders();
    final db = _db;
    final trimmed = query.query.trim();

    List<SmsMessage> candidates;
    if (db != null && trimmed.isNotEmpty) {
      await _ensureSearchIndexSeeded(db, knownSenders);
      final matchedIds = await db.searchSmsIds(
        trimmed,
        limit: 500,
      );
      candidates = <SmsMessage>[];
      for (final id in matchedIds) {
        final msg = await getMessageById(id);
        if (msg != null) candidates.add(msg);
      }
    } else {
      final all = await _loadAllAvailableMessages(knownSenders);
      if (trimmed.isEmpty) {
        candidates = all;
      } else {
        final tokens = trimmed
            .toLowerCase()
            .split(RegExp(r'\s+'))
            .where((t) => t.isNotEmpty)
            .toList(growable: false);
        candidates = all.where((m) {
          final haystack =
              '${m.body} ${m.address} ${m.contactName ?? ''}'.toLowerCase();
          return tokens.every(haystack.contains);
        }).toList(growable: false);
      }
    }

    final filtered = candidates.where((m) {
      if (query.tab != null &&
          query.tab != SmsTab.all &&
          m.tab != query.tab) {
        return false;
      }
      if (query.threadId != null && m.threadId != query.threadId) {
        return false;
      }
      if (query.subscriptionId != null &&
          m.subscriptionId != query.subscriptionId) {
        return false;
      }
      if (query.labelId != null && !m.labelIds.contains(query.labelId)) {
        return false;
      }
      if (query.sender != null && query.sender!.trim().isNotEmpty) {
        final senderNeedle = query.sender!.trim().toLowerCase();
        final senderHaystack =
            '${m.address} ${m.contactName ?? ''}'.toLowerCase();
        if (!senderHaystack.contains(senderNeedle)) {
          return false;
        }
      }
      if (query.unreadOnly == true && m.isRead) {
        return false;
      }
      if (query.hasOtpOnly == true && !m.hasOtp) {
        return false;
      }
      if (query.starredOnly == true && !m.isStarred) {
        return false;
      }
      if (query.from != null && m.timestamp.isBefore(query.from!)) {
        return false;
      }
      if (query.to != null && m.timestamp.isAfter(query.to!)) {
        return false;
      }
      return true;
    }).toList(growable: false);

    if (trimmed.isEmpty) {
      filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    }

    final start = query.offset;
    if (start >= filtered.length) return const <SmsMessage>[];
    final end = (start + query.limit).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  @override
  Future<List<SmsMessage>> queryMessagesForBackfill({
    DateTime? since,
    int page = 0,
    int pageSize = 100,
  }) async {
    final messages = await _source.queryForBackfill(
      since: since,
      page: page,
      pageSize: pageSize,
    );
    final knownSenders = await _loadKnownSenders();
    return messages
        .map((m) => _classifyMessage(m, knownSenders))
        .toList(growable: false);
  }

  @override
  Future<SmsMessage> sendSms({
    required String address,
    required String body,
    int? subscriptionId,
    DateTime? scheduledAt,
  }) async {
    await _ensureScheduledRestored();
    final now = _clock();
    final isFutureSchedule = scheduledAt != null && scheduledAt.isAfter(now);

    if (isFutureSchedule && (_db != null || _source is! FakeSmsSource)) {
      final tempId = _nextScheduledId--;
      final existingThreads = await _fetchAllRawThreads();
      var threadId = tempId;
      String? contactName;
      final needle = _normalizeAddress(address);
      for (final t in existingThreads) {
        if (_normalizeAddress(t.address) == needle) {
          threadId = t.threadId;
          contactName = t.contactName;
          break;
        }
      }
      final scheduledMsg = SmsMessage(
        id: tempId,
        threadId: threadId,
        address: address,
        contactName: contactName,
        body: body,
        timestamp: scheduledAt,
        isIncoming: false,
        status: SmsStatus.scheduled,
        isRead: true,
        subscriptionId: subscriptionId,
        tab: SmsTab.personal,
        scheduledAt: scheduledAt,
      );

      final db = _db;
      if (db != null) {
        await db.into(db.scheduledMessages).insertOnConflictUpdate(
              ScheduledMessagesCompanion.insert(
                id: Value(tempId),
                threadId: threadId,
                address: address,
                contactName: Value(contactName),
                body: body,
                subscriptionId: Value(subscriptionId),
                scheduledAtMs: scheduledAt.millisecondsSinceEpoch,
                createdAtMs: now.millisecondsSinceEpoch,
              ),
            );
      }

      _scheduledMessages[tempId] = scheduledMsg;
      _messageCache[tempId] = scheduledMsg;
      _armScheduledTimer(scheduledMsg);
      _notifyMessages(threadId);
      return scheduledMsg;
    }

    return _sendImmediateSms(
      address: address,
      body: body,
      subscriptionId: subscriptionId,
      scheduledAt: scheduledAt,
    );
  }

  Future<SmsMessage> _sendImmediateSms({
    required String address,
    required String body,
    int? subscriptionId,
    DateTime? scheduledAt,
  }) async {
    final sent = await _source.sendSms(
      address: address,
      body: body,
      subscriptionId: subscriptionId,
      scheduledAt: scheduledAt,
    );
    final knownSenders = await _loadKnownSenders();
    final classified = _classifyMessage(sent, knownSenders);
    _messageCache[classified.id] = classified;

    final db = _db;
    if (db != null && classified.status != SmsStatus.scheduled) {
      await _persistMessageMeta(db, classified);
      await db.upsertSearchIndex(
        smsId: classified.id,
        body: classified.body,
        sender: _senderSearchText(classified.address, classified.contactName),
      );
    }

    _notifyMessages(classified.threadId);
    return classified;
  }

  @override
  Future<SmsMessage> sendMms({
    required List<String> addresses,
    String? body,
    required List<String> attachmentUris,
    int? subscriptionId,
  }) async {
    final sent = await _source.sendMms(
      addresses: addresses,
      body: body,
      attachmentUris: attachmentUris,
      subscriptionId: subscriptionId,
    );
    _messageCache[sent.id] = sent;

    final db = _db;
    if (db != null) {
      await _persistMessageMeta(db, sent);
      if (sent.body.isNotEmpty) {
        await db.upsertSearchIndex(
          smsId: sent.id,
          body: sent.body,
          sender: _senderSearchText(sent.address, sent.contactName),
        );
      }
    }

    _notifyMessages(sent.threadId);
    return sent;
  }

  @override
  Future<void> deleteMessage(int messageId) async {
    await _ensureScheduledRestored();
    final cached = _messageCache.remove(messageId);
    final scheduled = _scheduledMessages.remove(messageId);
    _scheduledTimers.remove(messageId)?.cancel();
    _memMessageMeta.remove(messageId);

    if (scheduled == null && messageId >= 0) {
      await _source.deleteMessage(messageId);
    }

    final db = _db;
    if (db != null) {
      await db.transaction(() async {
        await (db.delete(db.scheduledMessages)
              ..where((s) => s.id.equals(messageId)))
            .go();
        await (db.delete(db.messageMetas)
              ..where((m) => m.smsId.equals(messageId)))
            .go();
        await db.removeSearchIndex(messageId);
      });
    }

    final threadId = cached?.threadId ?? scheduled?.threadId;
    if (threadId != null) {
      _notifyMessages(threadId);
    } else {
      _notifyThreads();
    }
  }

  @override
  Future<void> setMessageStarred(int messageId, bool starred) async {
    final existing = await getMessageById(messageId);
    final threadId = existing?.threadId ?? 0;
    final sender = existing?.address ?? '';
    await _updateMessageMeta(
      messageId,
      threadId: threadId,
      sender: sender,
      isStarred: starred,
    );
    if (existing != null) {
      _messageCache[messageId] = existing.copyWith(isStarred: starred);
    }
    _notifyMessages(threadId);
  }

  @override
  Stream<List<MessageLabel>> watchLabels() async* {
    yield await getLabels();
    await for (final _ in _labelTicks.stream) {
      yield await getLabels();
    }
  }

  @override
  Future<List<MessageLabel>> getLabels() async {
    final db = _db;
    if (db == null) {
      final list = _memLabels.values.toList(growable: false)
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return list;
    }

    final rows = await (db.select(db.labels)
          ..orderBy([(l) => OrderingTerm.asc(l.createdAtMs)]))
        .get();
    return rows
        .map(
          (r) => MessageLabel(
            id: r.id,
            name: r.name,
            colorValue: r.colorValue,
            iconName: r.iconName,
            createdAt: DateTime.fromMillisecondsSinceEpoch(r.createdAtMs),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<MessageLabel> saveLabel(MessageLabel label) async {
    final db = _db;
    if (db == null) {
      _memLabels[label.id] = label;
      _notifyLabels();
      return label;
    }

    await db.into(db.labels).insertOnConflictUpdate(
          LabelsCompanion.insert(
            id: label.id,
            name: label.name,
            colorValue: label.colorValue,
            iconName: Value(label.iconName),
            createdAtMs: label.createdAt.millisecondsSinceEpoch,
          ),
        );
    _notifyLabels();
    return label;
  }

  @override
  Future<void> deleteLabel(String labelId) async {
    final db = _db;
    if (db == null) {
      _memLabels.remove(labelId);
      for (final entry in _memThreadMeta.entries) {
        entry.value.labelIds.remove(labelId);
      }
      for (final entry in _memMessageMeta.entries) {
        entry.value.labelIds.remove(labelId);
      }
      _notifyLabels();
      return;
    }

    await db.transaction(() async {
      await (db.delete(db.labels)..where((l) => l.id.equals(labelId))).go();

      final threads = await db.select(db.threadMetas).get();
      for (final t in threads) {
        final ids = _decodeStringList(t.labelIdsJson);
        if (ids.contains(labelId)) {
          final updated = ids.where((id) => id != labelId).toList();
          await (db.update(db.threadMetas)
                ..where((row) => row.threadId.equals(t.threadId)))
              .write(
            ThreadMetasCompanion(labelIdsJson: Value(jsonEncode(updated))),
          );
        }
      }

      final msgs = await db.select(db.messageMetas).get();
      for (final m in msgs) {
        final ids = _decodeStringList(m.labelIdsJson);
        if (ids.contains(labelId)) {
          final updated = ids.where((id) => id != labelId).toList();
          await (db.update(db.messageMetas)
                ..where((row) => row.smsId.equals(m.smsId)))
              .write(
            MessageMetasCompanion(labelIdsJson: Value(jsonEncode(updated))),
          );
        }
      }
    });
    _notifyLabels();
  }

  @override
  Future<void> assignLabelToMessage(int messageId, String labelId) async {
    final existing = await getMessageById(messageId);
    final threadId = existing?.threadId ?? 0;
    final sender = existing?.address ?? '';
    await _updateMessageMeta(
      messageId,
      threadId: threadId,
      sender: sender,
      addLabelId: labelId,
    );
    if (existing != null && !existing.labelIds.contains(labelId)) {
      _messageCache[messageId] = existing.copyWith(
        labelIds: [...existing.labelIds, labelId],
      );
    }
    _notifyMessages(threadId);
  }

  @override
  Future<void> removeLabelFromMessage(int messageId, String labelId) async {
    final existing = await getMessageById(messageId);
    final threadId = existing?.threadId ?? 0;
    final sender = existing?.address ?? '';
    await _updateMessageMeta(
      messageId,
      threadId: threadId,
      sender: sender,
      removeLabelId: labelId,
    );
    if (existing != null) {
      _messageCache[messageId] = existing.copyWith(
        labelIds: existing.labelIds.where((id) => id != labelId).toList(),
      );
    }
    _notifyMessages(threadId);
  }

  @override
  Future<void> assignLabelToThread(int threadId, String labelId) async {
    await _updateThreadMeta(threadId, addLabelId: labelId);
    _notifyThreads();
  }

  @override
  Future<void> removeLabelFromThread(int threadId, String labelId) async {
    await _updateThreadMeta(threadId, removeLabelId: labelId);
    _notifyThreads();
  }

  @override
  Stream<List<BlockedSenderPattern>> watchBlockedSenders() async* {
    yield await getBlockedSenders();
    await for (final _ in _blockedTicks.stream) {
      yield await getBlockedSenders();
    }
  }

  @override
  Future<List<BlockedSenderPattern>> getBlockedSenders() async {
    final db = _db;
    if (db == null) {
      final list = _memBlocked.values.toList(growable: false)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    }

    final rows = await (db.select(db.blockedSenders)
          ..orderBy([(b) => OrderingTerm.desc(b.createdAtMs)]))
        .get();
    return rows
        .map(
          (r) => BlockedSenderPattern(
            id: r.id,
            pattern: r.pattern,
            matchType: BlockMatchType.values.firstWhere(
              (m) => m.name == r.matchType,
              orElse: () => BlockMatchType.exact,
            ),
            reason: r.reason,
            createdAt: DateTime.fromMillisecondsSinceEpoch(r.createdAtMs),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<BlockedSenderPattern> blockSender(BlockedSenderPattern pattern) async {
    final db = _db;
    if (db == null) {
      _memBlocked[pattern.id] = pattern;
      _notifyBlocked();
      return pattern;
    }

    await db.into(db.blockedSenders).insertOnConflictUpdate(
          BlockedSendersCompanion.insert(
            id: pattern.id,
            pattern: pattern.pattern,
            matchType: Value(pattern.matchType.name),
            reason: Value(pattern.reason),
            createdAtMs: pattern.createdAt.millisecondsSinceEpoch,
          ),
        );
    _notifyBlocked();
    return pattern;
  }

  @override
  Future<void> unblockSender(String patternId) async {
    final db = _db;
    if (db == null) {
      _memBlocked.remove(patternId);
      _notifyBlocked();
      return;
    }

    await (db.delete(db.blockedSenders)
          ..where((b) => b.id.equals(patternId)))
        .go();
    _notifyBlocked();
  }

  @override
  Stream<SmsMessage> watchIncomingSms() => _incomingController.stream;

  @override
  Stream<bool> watchRoleChanged() => _source.watchRoleChanged();

  @override
  Stream<ComposeTarget> watchComposeRequests() => _source.watchComposeRequests();

  @override
  Future<ComposeTarget?> consumePendingComposeTarget() =>
      _source.consumePendingComposeTarget();

  @override
  Future<void> refresh() async {
    _restoreFuture = null;
    await _ensureScheduledRestored();
    final knownSenders = await _loadKnownSenders();
    final threads = await _fetchAllRawThreads();
    final db = _db;

    final indexBatch = <({int smsId, String body, String sender})>[];
    for (final thread in threads) {
      final msgs = await _source.getMessages(
        thread.threadId,
        page: 0,
        pageSize: 100,
      );
      final classifiedMsgs =
          msgs.map((m) => _classifyMessage(m, knownSenders)).toList();
      for (final m in classifiedMsgs) {
        _messageCache[m.id] = m;
        indexBatch.add((
          smsId: m.id,
          body: m.body,
          sender: _senderSearchText(m.address, m.contactName),
        ));
      }
      if (db != null && classifiedMsgs.isNotEmpty) {
        await _syncMessagesToDb(
          db,
          thread.threadId,
          classifiedMsgs,
          rawThread: thread,
        );
      }
    }

    if (db != null && indexBatch.isNotEmpty) {
      await db.upsertSearchIndexBatch(indexBatch);
    }
    _notifyThreads();
  }

  Future<void> dispose() async {
    _disposed = true;
    await _incomingSub?.cancel();
    await _statusSub?.cancel();
    for (final timer in _scheduledTimers.values) {
      timer.cancel();
    }
    _scheduledTimers.clear();
    await _threadTicks.close();
    await _messageThreadTicks.close();
    await _labelTicks.close();
    await _blockedTicks.close();
    await _incomingController.close();
  }

  Future<void> _ensureScheduledRestored() {
    final db = _db;
    if (db == null || _disposed) return Future<void>.value();
    return _restoreFuture ??= _restoreScheduledMessages(db);
  }

  Future<void> _restoreScheduledMessages(AppDatabase db) async {
    final rows = await (db.select(db.scheduledMessages)
          ..orderBy([(s) => OrderingTerm.asc(s.scheduledAtMs)]))
        .get();
    if (_disposed) return;

    for (final row in rows) {
      if (row.id <= _nextScheduledId) {
        _nextScheduledId = row.id - 1;
      }
      if (_scheduledMessages.containsKey(row.id) ||
          _scheduledTimers.containsKey(row.id)) {
        continue;
      }

      final scheduledAt =
          DateTime.fromMillisecondsSinceEpoch(row.scheduledAtMs);
      final msg = SmsMessage(
        id: row.id,
        threadId: row.threadId,
        address: row.address,
        contactName: row.contactName,
        body: row.body,
        timestamp: scheduledAt,
        isIncoming: false,
        status: SmsStatus.scheduled,
        isRead: true,
        subscriptionId: row.subscriptionId,
        tab: SmsTab.personal,
        scheduledAt: scheduledAt,
      );

      _scheduledMessages[row.id] = msg;
      _messageCache[row.id] = msg;
      if (!scheduledAt.isAfter(_clock())) {
        await _dispatchScheduledMessage(msg);
      } else {
        _armScheduledTimer(msg);
      }
    }
  }

  void _armScheduledTimer(SmsMessage msg) {
    _scheduledTimers[msg.id]?.cancel();
    final scheduledAt = msg.scheduledAt ?? msg.timestamp;
    final delay = scheduledAt.difference(_clock());
    final effectiveDelay = delay.isNegative ? Duration.zero : delay;
    _scheduledTimers[msg.id] = Timer(
      effectiveDelay,
      () => unawaited(_dispatchScheduledMessage(msg)),
    );
  }

  Future<void> _dispatchScheduledMessage(SmsMessage msg) async {
    _scheduledMessages.remove(msg.id);
    _scheduledTimers.remove(msg.id)?.cancel();
    _messageCache.remove(msg.id);
    if (_disposed) return;

    final db = _db;
    try {
      await _sendImmediateSms(
        address: msg.address,
        body: msg.body,
        subscriptionId: msg.subscriptionId,
      );
      if (db != null) {
        await (db.delete(db.scheduledMessages)
              ..where((s) => s.id.equals(msg.id)))
            .go();
      }
    } catch (_) {
      if (db != null) {
        await (db.delete(db.scheduledMessages)
              ..where((s) => s.id.equals(msg.id)))
            .go();
      }
    }
    _notifyMessages(msg.threadId);
  }

  static String _normalizeAddress(String address) {
    final trimmed = address.trim().toLowerCase();
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10 && !RegExp(r'[a-z]').hasMatch(trimmed)) {
      return digits.substring(digits.length - 10);
    }
    return trimmed;
  }

  Future<List<SmsThread>> _fetchAllRawThreads() async {
    final all = <SmsThread>[];
    var page = 0;
    const pageSize = 100;
    while (true) {
      final batch = await _source.getThreads(page: page, pageSize: pageSize);
      all.addAll(batch);
      if (batch.length < pageSize) break;
      page++;
    }
    return all;
  }

  Future<List<SmsMessage>> _loadAllAvailableMessages(
    List<KnownSender> knownSenders,
  ) async {
    final source = _source;
    if (source is FakeSmsSource) {
      final allRaw = await source.getAllMessages();
      final metaMap = await _loadAllMessageMeta();
      return allRaw
          .map(
            (m) => _applyMessageMeta(
              _classifyMessage(m, knownSenders),
              metaMap[m.id],
            ),
          )
          .toList(growable: false);
    }

    final threads = await _fetchAllRawThreads();
    final result = <SmsMessage>[];
    for (final t in threads) {
      result.addAll(await getMessages(t.threadId, page: 0, pageSize: 100));
    }
    return result;
  }

  Future<void> _ensureSearchIndexSeeded(
    AppDatabase db,
    List<KnownSender> knownSenders,
  ) async {
    final countRow = await db
        .customSelect('SELECT COUNT(*) AS cnt FROM search_index')
        .getSingle();
    final count = countRow.read<int>('cnt');
    if (count > 0) return;

    final all = await _loadAllAvailableMessages(knownSenders);
    if (all.isEmpty) return;
    await db.upsertSearchIndexBatch([
      for (final m in all)
        (
          smsId: m.id,
          body: m.body,
          sender: _senderSearchText(m.address, m.contactName),
        ),
    ]);
  }

  Future<void> _syncMessagesToDb(
    AppDatabase db,
    int threadId,
    List<SmsMessage> messages, {
    SmsThread? rawThread,
  }) async {
    final nowMs = _clock().millisecondsSinceEpoch;
    final entries = <({int smsId, String body, String sender})>[];
    await db.batch((Batch b) {
      for (final m in messages) {
        entries.add((
          smsId: m.id,
          body: m.body,
          sender: _senderSearchText(m.address, m.contactName),
        ));
        b.insert(
          db.messageMetas,
          MessageMetasCompanion.insert(
            smsId: Value(m.id),
            threadId: m.threadId,
            sender: m.address,
            tab: Value(m.tab.name),
            otpCode: Value(m.otpCode),
            isStarred: Value(m.isStarred),
            labelIdsJson: Value(jsonEncode(m.labelIds)),
            scheduledAtMs: Value(m.scheduledAt?.millisecondsSinceEpoch),
            updatedAtMs: nowMs,
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }
    });
    await db.upsertSearchIndexBatch(entries);

    final latest = messages.last;
    final latestOtp = messages.reversed
        .map((m) => m.otpCode)
        .firstWhere((c) => c != null && c.isNotEmpty, orElse: () => null);
    final threadTab = _dominantTabForMessages(messages);

    final existing = await (db.select(db.threadMetas)
          ..where((t) => t.threadId.equals(threadId)))
        .getSingleOrNull();
    if (existing == null) {
      final raw = rawThread ?? await _source.getThreadById(threadId);
      await db.into(db.threadMetas).insertOnConflictUpdate(
            ThreadMetasCompanion.insert(
              threadId: Value(threadId),
              address: Value(raw?.address ?? latest.address),
              contactName: Value(raw?.contactName ?? latest.contactName),
              snippet: Value(latest.body),
              lastMessageAtMs: Value(latest.timestamp.millisecondsSinceEpoch),
              unreadCount: Value(
                messages.where((m) => m.isIncoming && !m.isRead).length,
              ),
              messageCount: Value(messages.length),
              subscriptionId: Value(latest.subscriptionId),
              primaryTab: Value(threadTab.name),
              isPinned: Value(raw?.isPinned ?? false),
              isArchived: Value(raw?.isArchived ?? false),
              isMuted: Value(raw?.isMuted ?? false),
              labelIdsJson: Value(jsonEncode(raw?.labelIds ?? const <String>[])),
              lastOtpCode: Value(latestOtp),
              updatedAtMs: nowMs,
            ),
          );
    } else {
      await (db.update(db.threadMetas)
            ..where((t) => t.threadId.equals(threadId)))
          .write(
        ThreadMetasCompanion(
          snippet: Value(latest.body),
          lastMessageAtMs: Value(latest.timestamp.millisecondsSinceEpoch),
          primaryTab: Value(threadTab.name),
          lastOtpCode: Value(latestOtp),
          updatedAtMs: Value(nowMs),
        ),
      );
    }
  }

  Future<void> _persistMessageMeta(AppDatabase db, SmsMessage m) async {
    await db.into(db.messageMetas).insertOnConflictUpdate(
          MessageMetasCompanion.insert(
            smsId: Value(m.id),
            threadId: m.threadId,
            sender: m.address,
            tab: Value(m.tab.name),
            otpCode: Value(m.otpCode),
            isStarred: Value(m.isStarred),
            labelIdsJson: Value(jsonEncode(m.labelIds)),
            scheduledAtMs: Value(m.scheduledAt?.millisecondsSinceEpoch),
            updatedAtMs: _clock().millisecondsSinceEpoch,
          ),
        );
  }

  Future<void> _persistThreadSummaryFromMessage(
    AppDatabase db,
    SmsMessage m,
  ) async {
    final nowMs = _clock().millisecondsSinceEpoch;
    final existing = await (db.select(db.threadMetas)
          ..where((t) => t.threadId.equals(m.threadId)))
        .getSingleOrNull();
    if (existing == null) {
      await db.into(db.threadMetas).insertOnConflictUpdate(
            ThreadMetasCompanion.insert(
              threadId: Value(m.threadId),
              address: Value(m.address),
              contactName: Value(m.contactName),
              snippet: Value(m.body),
              lastMessageAtMs: Value(m.timestamp.millisecondsSinceEpoch),
              unreadCount: Value(m.isIncoming && !m.isRead ? 1 : 0),
              messageCount: const Value(1),
              subscriptionId: Value(m.subscriptionId),
              primaryTab: Value(m.tab.name),
              lastOtpCode: Value(m.otpCode),
              updatedAtMs: nowMs,
            ),
          );
    } else {
      await (db.update(db.threadMetas)
            ..where((t) => t.threadId.equals(m.threadId)))
          .write(
        ThreadMetasCompanion(
          snippet: Value(m.body),
          lastMessageAtMs: Value(m.timestamp.millisecondsSinceEpoch),
          primaryTab: Value(m.tab.name),
          lastOtpCode: Value(m.otpCode ?? existing.lastOtpCode),
          updatedAtMs: Value(nowMs),
        ),
      );
    }
  }

  Future<Map<int, _ThreadMetaState>> _loadAllThreadMeta() async {
    final db = _db;
    if (db == null) return _memThreadMeta;
    final rows = await db.select(db.threadMetas).get();
    return <int, _ThreadMetaState>{
      for (final r in rows)
        r.threadId: _ThreadMetaState(
          threadId: r.threadId,
          primaryTab: _parseTab(r.primaryTab),
          isPinned: r.isPinned,
          isArchived: r.isArchived,
          isMuted: r.isMuted,
          labelIds: _decodeStringList(r.labelIdsJson),
          lastOtpCode: r.lastOtpCode,
        ),
    };
  }

  Future<Map<int, _MessageMetaState>> _loadAllMessageMeta() async {
    final db = _db;
    if (db == null) return _memMessageMeta;
    final rows = await db.select(db.messageMetas).get();
    return <int, _MessageMetaState>{
      for (final r in rows)
        r.smsId: _MessageMetaState(
          smsId: r.smsId,
          threadId: r.threadId,
          isStarred: r.isStarred,
          labelIds: _decodeStringList(r.labelIdsJson),
          tab: _parseTab(r.tab),
          otpCode: r.otpCode,
        ),
    };
  }

  Future<Map<int, _MessageMetaState>> _loadMessageMetaForThread(
    int threadId,
  ) async {
    final db = _db;
    if (db == null) {
      return <int, _MessageMetaState>{
        for (final entry in _memMessageMeta.entries)
          if (entry.value.threadId == threadId) entry.key: entry.value,
      };
    }
    final rows = await (db.select(db.messageMetas)
          ..where((m) => m.threadId.equals(threadId)))
        .get();
    return <int, _MessageMetaState>{
      for (final r in rows)
        r.smsId: _MessageMetaState(
          smsId: r.smsId,
          threadId: r.threadId,
          isStarred: r.isStarred,
          labelIds: _decodeStringList(r.labelIdsJson),
          tab: _parseTab(r.tab),
          otpCode: r.otpCode,
        ),
    };
  }

  Future<_MessageMetaState?> _loadSingleMessageMeta(int smsId) async {
    final db = _db;
    if (db == null) return _memMessageMeta[smsId];
    final row = await (db.select(db.messageMetas)
          ..where((m) => m.smsId.equals(smsId)))
        .getSingleOrNull();
    if (row == null) return null;
    return _MessageMetaState(
      smsId: row.smsId,
      threadId: row.threadId,
      isStarred: row.isStarred,
      labelIds: _decodeStringList(row.labelIdsJson),
      tab: _parseTab(row.tab),
      otpCode: row.otpCode,
    );
  }

  Future<void> _updateThreadMeta(
    int threadId, {
    bool? isPinned,
    bool? isArchived,
    bool? isMuted,
    String? addLabelId,
    String? removeLabelId,
  }) async {
    final db = _db;
    if (db == null) {
      final raw = await _source.getThreadById(threadId);
      final current = _memThreadMeta.putIfAbsent(
        threadId,
        () => _ThreadMetaState(
          threadId: threadId,
          isPinned: raw?.isPinned,
          isArchived: raw?.isArchived,
          isMuted: raw?.isMuted,
          labelIds: raw != null ? List<String>.from(raw.labelIds) : <String>[],
        ),
      );
      if (isPinned != null) current.isPinned = isPinned;
      if (isArchived != null) current.isArchived = isArchived;
      if (isMuted != null) current.isMuted = isMuted;
      if (addLabelId != null && !current.labelIds.contains(addLabelId)) {
        current.labelIds.add(addLabelId);
      }
      if (removeLabelId != null) {
        current.labelIds.remove(removeLabelId);
      }
      return;
    }

    final nowMs = _clock().millisecondsSinceEpoch;
    final existing = await (db.select(db.threadMetas)
          ..where((t) => t.threadId.equals(threadId)))
        .getSingleOrNull();
    final labels = existing != null
        ? _decodeStringList(existing.labelIdsJson).toList()
        : <String>[];
    if (addLabelId != null && !labels.contains(addLabelId)) {
      labels.add(addLabelId);
    }
    if (removeLabelId != null) {
      labels.remove(removeLabelId);
    }

    if (existing == null) {
      final raw = await _source.getThreadById(threadId);
      await db.into(db.threadMetas).insertOnConflictUpdate(
            ThreadMetasCompanion.insert(
              threadId: Value(threadId),
              address: Value(raw?.address ?? ''),
              contactName: Value(raw?.contactName),
              snippet: Value(raw?.snippet ?? ''),
              lastMessageAtMs: Value(
                raw?.lastMessageAt.millisecondsSinceEpoch ?? nowMs,
              ),
              unreadCount: Value(raw?.unreadCount ?? 0),
              messageCount: Value(raw?.messageCount ?? 0),
              subscriptionId: Value(raw?.subscriptionId),
              primaryTab: Value((raw?.primaryTab ?? SmsTab.personal).name),
              isPinned: Value(isPinned ?? raw?.isPinned ?? false),
              isArchived: Value(isArchived ?? raw?.isArchived ?? false),
              isMuted: Value(isMuted ?? raw?.isMuted ?? false),
              labelIdsJson: Value(jsonEncode(labels)),
              lastOtpCode: Value(raw?.lastOtpCode),
              updatedAtMs: nowMs,
            ),
          );
    } else {
      await (db.update(db.threadMetas)
            ..where((t) => t.threadId.equals(threadId)))
          .write(
        ThreadMetasCompanion(
          isPinned: isPinned != null ? Value(isPinned) : const Value.absent(),
          isArchived:
              isArchived != null ? Value(isArchived) : const Value.absent(),
          isMuted: isMuted != null ? Value(isMuted) : const Value.absent(),
          labelIdsJson: Value(jsonEncode(labels)),
          updatedAtMs: Value(nowMs),
        ),
      );
    }
  }

  Future<void> _updateMessageMeta(
    int smsId, {
    required int threadId,
    required String sender,
    bool? isStarred,
    String? addLabelId,
    String? removeLabelId,
  }) async {
    final db = _db;
    if (db == null) {
      final current = _memMessageMeta.putIfAbsent(
        smsId,
        () => _MessageMetaState(
          smsId: smsId,
          threadId: threadId,
        ),
      );
      if (isStarred != null) current.isStarred = isStarred;
      if (addLabelId != null && !current.labelIds.contains(addLabelId)) {
        current.labelIds.add(addLabelId);
      }
      if (removeLabelId != null) {
        current.labelIds.remove(removeLabelId);
      }
      return;
    }

    final nowMs = _clock().millisecondsSinceEpoch;
    final existing = await (db.select(db.messageMetas)
          ..where((m) => m.smsId.equals(smsId)))
        .getSingleOrNull();
    final labels = existing != null
        ? _decodeStringList(existing.labelIdsJson).toList()
        : <String>[];
    if (addLabelId != null && !labels.contains(addLabelId)) {
      labels.add(addLabelId);
    }
    if (removeLabelId != null) {
      labels.remove(removeLabelId);
    }

    if (existing == null) {
      await db.into(db.messageMetas).insertOnConflictUpdate(
            MessageMetasCompanion.insert(
              smsId: Value(smsId),
              threadId: threadId,
              sender: sender,
              isStarred: Value(isStarred ?? false),
              labelIdsJson: Value(jsonEncode(labels)),
              updatedAtMs: nowMs,
            ),
          );
    } else {
      await (db.update(db.messageMetas)..where((m) => m.smsId.equals(smsId)))
          .write(
        MessageMetasCompanion(
          isStarred:
              isStarred != null ? Value(isStarred) : const Value.absent(),
          labelIdsJson: Value(jsonEncode(labels)),
          updatedAtMs: Value(nowMs),
        ),
      );
    }
  }

  SmsTab _resolveThreadTab(
    SmsThread raw,
    _ThreadMetaState? meta,
    List<KnownSender> knownSenders,
  ) {
    if (meta?.primaryTab != null && meta!.primaryTab != SmsTab.all) {
      return meta.primaryTab!;
    }
    if (raw.primaryTab != SmsTab.personal && raw.primaryTab != SmsTab.all) {
      return raw.primaryTab;
    }
    final probe = SmsMessage(
      id: 0,
      threadId: raw.threadId,
      address: raw.address,
      contactName: raw.contactName,
      body: raw.snippet,
      timestamp: raw.lastMessageAt,
      isIncoming: true,
      status: SmsStatus.received,
    );
    return _filter.classifySms(probe, knownSenders: knownSenders).tab;
  }

  static SmsTab _dominantTabForMessages(List<SmsMessage> messages) {
    final latest = messages.last;
    if (latest.tab == SmsTab.otp) return SmsTab.otp;
    if (messages.any((m) => m.tab == SmsTab.transactions)) {
      return SmsTab.transactions;
    }
    return latest.tab;
  }

  static SmsMessage _applyMessageMeta(
    SmsMessage msg,
    _MessageMetaState? meta,
  ) {
    if (meta == null) return msg;
    return msg.copyWith(
      isStarred: meta.isStarred ?? msg.isStarred,
      labelIds: meta.labelIds.isNotEmpty ? List<String>.unmodifiable(meta.labelIds) : msg.labelIds,
      otpCode: meta.otpCode ?? msg.otpCode,
    );
  }

  void _cancelScheduledForThread(int threadId) {
    final toRemove = _scheduledMessages.values
        .where((m) => m.threadId == threadId)
        .map((m) => m.id)
        .toList(growable: false);
    for (final id in toRemove) {
      _scheduledMessages.remove(id);
      _scheduledTimers.remove(id)?.cancel();
    }
  }

  static String _senderSearchText(String address, String? contactName) {
    if (contactName == null || contactName.trim().isEmpty) return address;
    return '$contactName $address';
  }

  static List<String> _decodeStringList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList(growable: false);
      }
    } on FormatException {
      // Fall back to empty list on malformed JSON.
    }
    return const <String>[];
  }

  static SmsTab? _parseTab(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final tab in SmsTab.values) {
      if (tab.name == raw) return tab;
    }
    return null;
  }
}

class _ThreadMetaState {
  _ThreadMetaState({
    required this.threadId,
    this.primaryTab,
    this.isPinned,
    this.isArchived,
    this.isMuted,
    List<String>? labelIds,
    this.lastOtpCode,
  }) : labelIds = labelIds ?? <String>[];

  final int threadId;
  final SmsTab? primaryTab;
  bool? isPinned;
  bool? isArchived;
  bool? isMuted;
  final List<String> labelIds;
  final String? lastOtpCode;
}

class _MessageMetaState {
  _MessageMetaState({
    required this.smsId,
    required this.threadId,
    this.isStarred,
    List<String>? labelIds,
    this.tab,
    this.otpCode,
  }) : labelIds = labelIds ?? <String>[];

  final int smsId;
  final int threadId;
  bool? isStarred;
  final List<String> labelIds;
  final SmsTab? tab;
  final String? otpCode;
}
