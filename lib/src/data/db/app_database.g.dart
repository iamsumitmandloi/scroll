// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ThreadMetasTable extends ThreadMetas
    with TableInfo<$ThreadMetasTable, ThreadMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ThreadMetasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _threadIdMeta =
      const VerificationMeta('threadId');
  @override
  late final GeneratedColumn<int> threadId = GeneratedColumn<int>(
      'thread_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _addressMeta =
      const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
      'address', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _contactNameMeta =
      const VerificationMeta('contactName');
  @override
  late final GeneratedColumn<String> contactName = GeneratedColumn<String>(
      'contact_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _snippetMeta =
      const VerificationMeta('snippet');
  @override
  late final GeneratedColumn<String> snippet = GeneratedColumn<String>(
      'snippet', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _lastMessageAtMsMeta =
      const VerificationMeta('lastMessageAtMs');
  @override
  late final GeneratedColumn<int> lastMessageAtMs = GeneratedColumn<int>(
      'last_message_at_ms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _unreadCountMeta =
      const VerificationMeta('unreadCount');
  @override
  late final GeneratedColumn<int> unreadCount = GeneratedColumn<int>(
      'unread_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _messageCountMeta =
      const VerificationMeta('messageCount');
  @override
  late final GeneratedColumn<int> messageCount = GeneratedColumn<int>(
      'message_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _subscriptionIdMeta =
      const VerificationMeta('subscriptionId');
  @override
  late final GeneratedColumn<int> subscriptionId = GeneratedColumn<int>(
      'subscription_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _primaryTabMeta =
      const VerificationMeta('primaryTab');
  @override
  late final GeneratedColumn<String> primaryTab = GeneratedColumn<String>(
      'primary_tab', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('personal'));
  static const VerificationMeta _isPinnedMeta =
      const VerificationMeta('isPinned');
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
      'is_pinned', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_pinned" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isMutedMeta =
      const VerificationMeta('isMuted');
  @override
  late final GeneratedColumn<bool> isMuted = GeneratedColumn<bool>(
      'is_muted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_muted" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _labelIdsJsonMeta =
      const VerificationMeta('labelIdsJson');
  @override
  late final GeneratedColumn<String> labelIdsJson = GeneratedColumn<String>(
      'label_ids_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _lastOtpCodeMeta =
      const VerificationMeta('lastOtpCode');
  @override
  late final GeneratedColumn<String> lastOtpCode = GeneratedColumn<String>(
      'last_otp_code', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMsMeta =
      const VerificationMeta('updatedAtMs');
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
      'updated_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        threadId,
        address,
        contactName,
        snippet,
        lastMessageAtMs,
        unreadCount,
        messageCount,
        subscriptionId,
        primaryTab,
        isPinned,
        isArchived,
        isMuted,
        labelIdsJson,
        lastOtpCode,
        updatedAtMs
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'thread_meta';
  @override
  VerificationContext validateIntegrity(Insertable<ThreadMetaRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('thread_id')) {
      context.handle(_threadIdMeta,
          threadId.isAcceptableOrUnknown(data['thread_id']!, _threadIdMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta,
          address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('contact_name')) {
      context.handle(
          _contactNameMeta,
          contactName.isAcceptableOrUnknown(
              data['contact_name']!, _contactNameMeta));
    }
    if (data.containsKey('snippet')) {
      context.handle(_snippetMeta,
          snippet.isAcceptableOrUnknown(data['snippet']!, _snippetMeta));
    }
    if (data.containsKey('last_message_at_ms')) {
      context.handle(
          _lastMessageAtMsMeta,
          lastMessageAtMs.isAcceptableOrUnknown(
              data['last_message_at_ms']!, _lastMessageAtMsMeta));
    }
    if (data.containsKey('unread_count')) {
      context.handle(
          _unreadCountMeta,
          unreadCount.isAcceptableOrUnknown(
              data['unread_count']!, _unreadCountMeta));
    }
    if (data.containsKey('message_count')) {
      context.handle(
          _messageCountMeta,
          messageCount.isAcceptableOrUnknown(
              data['message_count']!, _messageCountMeta));
    }
    if (data.containsKey('subscription_id')) {
      context.handle(
          _subscriptionIdMeta,
          subscriptionId.isAcceptableOrUnknown(
              data['subscription_id']!, _subscriptionIdMeta));
    }
    if (data.containsKey('primary_tab')) {
      context.handle(
          _primaryTabMeta,
          primaryTab.isAcceptableOrUnknown(
              data['primary_tab']!, _primaryTabMeta));
    }
    if (data.containsKey('is_pinned')) {
      context.handle(_isPinnedMeta,
          isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('is_muted')) {
      context.handle(_isMutedMeta,
          isMuted.isAcceptableOrUnknown(data['is_muted']!, _isMutedMeta));
    }
    if (data.containsKey('label_ids_json')) {
      context.handle(
          _labelIdsJsonMeta,
          labelIdsJson.isAcceptableOrUnknown(
              data['label_ids_json']!, _labelIdsJsonMeta));
    }
    if (data.containsKey('last_otp_code')) {
      context.handle(
          _lastOtpCodeMeta,
          lastOtpCode.isAcceptableOrUnknown(
              data['last_otp_code']!, _lastOtpCodeMeta));
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
          _updatedAtMsMeta,
          updatedAtMs.isAcceptableOrUnknown(
              data['updated_at_ms']!, _updatedAtMsMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {threadId};
  @override
  ThreadMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ThreadMetaRow(
      threadId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}thread_id'])!,
      address: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}address'])!,
      contactName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}contact_name']),
      snippet: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}snippet'])!,
      lastMessageAtMs: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}last_message_at_ms'])!,
      unreadCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}unread_count'])!,
      messageCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}message_count'])!,
      subscriptionId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}subscription_id']),
      primaryTab: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}primary_tab'])!,
      isPinned: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_pinned'])!,
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      isMuted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_muted'])!,
      labelIdsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}label_ids_json'])!,
      lastOtpCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_otp_code']),
      updatedAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at_ms'])!,
    );
  }

  @override
  $ThreadMetasTable createAlias(String alias) {
    return $ThreadMetasTable(attachedDatabase, alias);
  }
}

class ThreadMetaRow extends DataClass implements Insertable<ThreadMetaRow> {
  final int threadId;
  final String address;
  final String? contactName;
  final String snippet;
  final int lastMessageAtMs;
  final int unreadCount;
  final int messageCount;
  final int? subscriptionId;
  final String primaryTab;
  final bool isPinned;
  final bool isArchived;
  final bool isMuted;
  final String labelIdsJson;
  final String? lastOtpCode;
  final int updatedAtMs;
  const ThreadMetaRow(
      {required this.threadId,
      required this.address,
      this.contactName,
      required this.snippet,
      required this.lastMessageAtMs,
      required this.unreadCount,
      required this.messageCount,
      this.subscriptionId,
      required this.primaryTab,
      required this.isPinned,
      required this.isArchived,
      required this.isMuted,
      required this.labelIdsJson,
      this.lastOtpCode,
      required this.updatedAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['thread_id'] = Variable<int>(threadId);
    map['address'] = Variable<String>(address);
    if (!nullToAbsent || contactName != null) {
      map['contact_name'] = Variable<String>(contactName);
    }
    map['snippet'] = Variable<String>(snippet);
    map['last_message_at_ms'] = Variable<int>(lastMessageAtMs);
    map['unread_count'] = Variable<int>(unreadCount);
    map['message_count'] = Variable<int>(messageCount);
    if (!nullToAbsent || subscriptionId != null) {
      map['subscription_id'] = Variable<int>(subscriptionId);
    }
    map['primary_tab'] = Variable<String>(primaryTab);
    map['is_pinned'] = Variable<bool>(isPinned);
    map['is_archived'] = Variable<bool>(isArchived);
    map['is_muted'] = Variable<bool>(isMuted);
    map['label_ids_json'] = Variable<String>(labelIdsJson);
    if (!nullToAbsent || lastOtpCode != null) {
      map['last_otp_code'] = Variable<String>(lastOtpCode);
    }
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  ThreadMetasCompanion toCompanion(bool nullToAbsent) {
    return ThreadMetasCompanion(
      threadId: Value(threadId),
      address: Value(address),
      contactName: contactName == null && nullToAbsent
          ? const Value.absent()
          : Value(contactName),
      snippet: Value(snippet),
      lastMessageAtMs: Value(lastMessageAtMs),
      unreadCount: Value(unreadCount),
      messageCount: Value(messageCount),
      subscriptionId: subscriptionId == null && nullToAbsent
          ? const Value.absent()
          : Value(subscriptionId),
      primaryTab: Value(primaryTab),
      isPinned: Value(isPinned),
      isArchived: Value(isArchived),
      isMuted: Value(isMuted),
      labelIdsJson: Value(labelIdsJson),
      lastOtpCode: lastOtpCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOtpCode),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory ThreadMetaRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ThreadMetaRow(
      threadId: serializer.fromJson<int>(json['threadId']),
      address: serializer.fromJson<String>(json['address']),
      contactName: serializer.fromJson<String?>(json['contactName']),
      snippet: serializer.fromJson<String>(json['snippet']),
      lastMessageAtMs: serializer.fromJson<int>(json['lastMessageAtMs']),
      unreadCount: serializer.fromJson<int>(json['unreadCount']),
      messageCount: serializer.fromJson<int>(json['messageCount']),
      subscriptionId: serializer.fromJson<int?>(json['subscriptionId']),
      primaryTab: serializer.fromJson<String>(json['primaryTab']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      isMuted: serializer.fromJson<bool>(json['isMuted']),
      labelIdsJson: serializer.fromJson<String>(json['labelIdsJson']),
      lastOtpCode: serializer.fromJson<String?>(json['lastOtpCode']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'threadId': serializer.toJson<int>(threadId),
      'address': serializer.toJson<String>(address),
      'contactName': serializer.toJson<String?>(contactName),
      'snippet': serializer.toJson<String>(snippet),
      'lastMessageAtMs': serializer.toJson<int>(lastMessageAtMs),
      'unreadCount': serializer.toJson<int>(unreadCount),
      'messageCount': serializer.toJson<int>(messageCount),
      'subscriptionId': serializer.toJson<int?>(subscriptionId),
      'primaryTab': serializer.toJson<String>(primaryTab),
      'isPinned': serializer.toJson<bool>(isPinned),
      'isArchived': serializer.toJson<bool>(isArchived),
      'isMuted': serializer.toJson<bool>(isMuted),
      'labelIdsJson': serializer.toJson<String>(labelIdsJson),
      'lastOtpCode': serializer.toJson<String?>(lastOtpCode),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  ThreadMetaRow copyWith(
          {int? threadId,
          String? address,
          Value<String?> contactName = const Value.absent(),
          String? snippet,
          int? lastMessageAtMs,
          int? unreadCount,
          int? messageCount,
          Value<int?> subscriptionId = const Value.absent(),
          String? primaryTab,
          bool? isPinned,
          bool? isArchived,
          bool? isMuted,
          String? labelIdsJson,
          Value<String?> lastOtpCode = const Value.absent(),
          int? updatedAtMs}) =>
      ThreadMetaRow(
        threadId: threadId ?? this.threadId,
        address: address ?? this.address,
        contactName: contactName.present ? contactName.value : this.contactName,
        snippet: snippet ?? this.snippet,
        lastMessageAtMs: lastMessageAtMs ?? this.lastMessageAtMs,
        unreadCount: unreadCount ?? this.unreadCount,
        messageCount: messageCount ?? this.messageCount,
        subscriptionId:
            subscriptionId.present ? subscriptionId.value : this.subscriptionId,
        primaryTab: primaryTab ?? this.primaryTab,
        isPinned: isPinned ?? this.isPinned,
        isArchived: isArchived ?? this.isArchived,
        isMuted: isMuted ?? this.isMuted,
        labelIdsJson: labelIdsJson ?? this.labelIdsJson,
        lastOtpCode: lastOtpCode.present ? lastOtpCode.value : this.lastOtpCode,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      );
  ThreadMetaRow copyWithCompanion(ThreadMetasCompanion data) {
    return ThreadMetaRow(
      threadId: data.threadId.present ? data.threadId.value : this.threadId,
      address: data.address.present ? data.address.value : this.address,
      contactName:
          data.contactName.present ? data.contactName.value : this.contactName,
      snippet: data.snippet.present ? data.snippet.value : this.snippet,
      lastMessageAtMs: data.lastMessageAtMs.present
          ? data.lastMessageAtMs.value
          : this.lastMessageAtMs,
      unreadCount:
          data.unreadCount.present ? data.unreadCount.value : this.unreadCount,
      messageCount: data.messageCount.present
          ? data.messageCount.value
          : this.messageCount,
      subscriptionId: data.subscriptionId.present
          ? data.subscriptionId.value
          : this.subscriptionId,
      primaryTab:
          data.primaryTab.present ? data.primaryTab.value : this.primaryTab,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      isMuted: data.isMuted.present ? data.isMuted.value : this.isMuted,
      labelIdsJson: data.labelIdsJson.present
          ? data.labelIdsJson.value
          : this.labelIdsJson,
      lastOtpCode:
          data.lastOtpCode.present ? data.lastOtpCode.value : this.lastOtpCode,
      updatedAtMs:
          data.updatedAtMs.present ? data.updatedAtMs.value : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ThreadMetaRow(')
          ..write('threadId: $threadId, ')
          ..write('address: $address, ')
          ..write('contactName: $contactName, ')
          ..write('snippet: $snippet, ')
          ..write('lastMessageAtMs: $lastMessageAtMs, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('messageCount: $messageCount, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('primaryTab: $primaryTab, ')
          ..write('isPinned: $isPinned, ')
          ..write('isArchived: $isArchived, ')
          ..write('isMuted: $isMuted, ')
          ..write('labelIdsJson: $labelIdsJson, ')
          ..write('lastOtpCode: $lastOtpCode, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      threadId,
      address,
      contactName,
      snippet,
      lastMessageAtMs,
      unreadCount,
      messageCount,
      subscriptionId,
      primaryTab,
      isPinned,
      isArchived,
      isMuted,
      labelIdsJson,
      lastOtpCode,
      updatedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ThreadMetaRow &&
          other.threadId == this.threadId &&
          other.address == this.address &&
          other.contactName == this.contactName &&
          other.snippet == this.snippet &&
          other.lastMessageAtMs == this.lastMessageAtMs &&
          other.unreadCount == this.unreadCount &&
          other.messageCount == this.messageCount &&
          other.subscriptionId == this.subscriptionId &&
          other.primaryTab == this.primaryTab &&
          other.isPinned == this.isPinned &&
          other.isArchived == this.isArchived &&
          other.isMuted == this.isMuted &&
          other.labelIdsJson == this.labelIdsJson &&
          other.lastOtpCode == this.lastOtpCode &&
          other.updatedAtMs == this.updatedAtMs);
}

class ThreadMetasCompanion extends UpdateCompanion<ThreadMetaRow> {
  final Value<int> threadId;
  final Value<String> address;
  final Value<String?> contactName;
  final Value<String> snippet;
  final Value<int> lastMessageAtMs;
  final Value<int> unreadCount;
  final Value<int> messageCount;
  final Value<int?> subscriptionId;
  final Value<String> primaryTab;
  final Value<bool> isPinned;
  final Value<bool> isArchived;
  final Value<bool> isMuted;
  final Value<String> labelIdsJson;
  final Value<String?> lastOtpCode;
  final Value<int> updatedAtMs;
  const ThreadMetasCompanion({
    this.threadId = const Value.absent(),
    this.address = const Value.absent(),
    this.contactName = const Value.absent(),
    this.snippet = const Value.absent(),
    this.lastMessageAtMs = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.messageCount = const Value.absent(),
    this.subscriptionId = const Value.absent(),
    this.primaryTab = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isMuted = const Value.absent(),
    this.labelIdsJson = const Value.absent(),
    this.lastOtpCode = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
  });
  ThreadMetasCompanion.insert({
    this.threadId = const Value.absent(),
    this.address = const Value.absent(),
    this.contactName = const Value.absent(),
    this.snippet = const Value.absent(),
    this.lastMessageAtMs = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.messageCount = const Value.absent(),
    this.subscriptionId = const Value.absent(),
    this.primaryTab = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isMuted = const Value.absent(),
    this.labelIdsJson = const Value.absent(),
    this.lastOtpCode = const Value.absent(),
    required int updatedAtMs,
  }) : updatedAtMs = Value(updatedAtMs);
  static Insertable<ThreadMetaRow> custom({
    Expression<int>? threadId,
    Expression<String>? address,
    Expression<String>? contactName,
    Expression<String>? snippet,
    Expression<int>? lastMessageAtMs,
    Expression<int>? unreadCount,
    Expression<int>? messageCount,
    Expression<int>? subscriptionId,
    Expression<String>? primaryTab,
    Expression<bool>? isPinned,
    Expression<bool>? isArchived,
    Expression<bool>? isMuted,
    Expression<String>? labelIdsJson,
    Expression<String>? lastOtpCode,
    Expression<int>? updatedAtMs,
  }) {
    return RawValuesInsertable({
      if (threadId != null) 'thread_id': threadId,
      if (address != null) 'address': address,
      if (contactName != null) 'contact_name': contactName,
      if (snippet != null) 'snippet': snippet,
      if (lastMessageAtMs != null) 'last_message_at_ms': lastMessageAtMs,
      if (unreadCount != null) 'unread_count': unreadCount,
      if (messageCount != null) 'message_count': messageCount,
      if (subscriptionId != null) 'subscription_id': subscriptionId,
      if (primaryTab != null) 'primary_tab': primaryTab,
      if (isPinned != null) 'is_pinned': isPinned,
      if (isArchived != null) 'is_archived': isArchived,
      if (isMuted != null) 'is_muted': isMuted,
      if (labelIdsJson != null) 'label_ids_json': labelIdsJson,
      if (lastOtpCode != null) 'last_otp_code': lastOtpCode,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
    });
  }

  ThreadMetasCompanion copyWith(
      {Value<int>? threadId,
      Value<String>? address,
      Value<String?>? contactName,
      Value<String>? snippet,
      Value<int>? lastMessageAtMs,
      Value<int>? unreadCount,
      Value<int>? messageCount,
      Value<int?>? subscriptionId,
      Value<String>? primaryTab,
      Value<bool>? isPinned,
      Value<bool>? isArchived,
      Value<bool>? isMuted,
      Value<String>? labelIdsJson,
      Value<String?>? lastOtpCode,
      Value<int>? updatedAtMs}) {
    return ThreadMetasCompanion(
      threadId: threadId ?? this.threadId,
      address: address ?? this.address,
      contactName: contactName ?? this.contactName,
      snippet: snippet ?? this.snippet,
      lastMessageAtMs: lastMessageAtMs ?? this.lastMessageAtMs,
      unreadCount: unreadCount ?? this.unreadCount,
      messageCount: messageCount ?? this.messageCount,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      primaryTab: primaryTab ?? this.primaryTab,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isMuted: isMuted ?? this.isMuted,
      labelIdsJson: labelIdsJson ?? this.labelIdsJson,
      lastOtpCode: lastOtpCode ?? this.lastOtpCode,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (threadId.present) {
      map['thread_id'] = Variable<int>(threadId.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (contactName.present) {
      map['contact_name'] = Variable<String>(contactName.value);
    }
    if (snippet.present) {
      map['snippet'] = Variable<String>(snippet.value);
    }
    if (lastMessageAtMs.present) {
      map['last_message_at_ms'] = Variable<int>(lastMessageAtMs.value);
    }
    if (unreadCount.present) {
      map['unread_count'] = Variable<int>(unreadCount.value);
    }
    if (messageCount.present) {
      map['message_count'] = Variable<int>(messageCount.value);
    }
    if (subscriptionId.present) {
      map['subscription_id'] = Variable<int>(subscriptionId.value);
    }
    if (primaryTab.present) {
      map['primary_tab'] = Variable<String>(primaryTab.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (isMuted.present) {
      map['is_muted'] = Variable<bool>(isMuted.value);
    }
    if (labelIdsJson.present) {
      map['label_ids_json'] = Variable<String>(labelIdsJson.value);
    }
    if (lastOtpCode.present) {
      map['last_otp_code'] = Variable<String>(lastOtpCode.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ThreadMetasCompanion(')
          ..write('threadId: $threadId, ')
          ..write('address: $address, ')
          ..write('contactName: $contactName, ')
          ..write('snippet: $snippet, ')
          ..write('lastMessageAtMs: $lastMessageAtMs, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('messageCount: $messageCount, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('primaryTab: $primaryTab, ')
          ..write('isPinned: $isPinned, ')
          ..write('isArchived: $isArchived, ')
          ..write('isMuted: $isMuted, ')
          ..write('labelIdsJson: $labelIdsJson, ')
          ..write('lastOtpCode: $lastOtpCode, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }
}

class $MessageMetasTable extends MessageMetas
    with TableInfo<$MessageMetasTable, MessageMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessageMetasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _smsIdMeta = const VerificationMeta('smsId');
  @override
  late final GeneratedColumn<int> smsId = GeneratedColumn<int>(
      'sms_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _threadIdMeta =
      const VerificationMeta('threadId');
  @override
  late final GeneratedColumn<int> threadId = GeneratedColumn<int>(
      'thread_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _senderMeta = const VerificationMeta('sender');
  @override
  late final GeneratedColumn<String> sender = GeneratedColumn<String>(
      'sender', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _tabMeta = const VerificationMeta('tab');
  @override
  late final GeneratedColumn<String> tab = GeneratedColumn<String>(
      'tab', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('personal'));
  static const VerificationMeta _otpCodeMeta =
      const VerificationMeta('otpCode');
  @override
  late final GeneratedColumn<String> otpCode = GeneratedColumn<String>(
      'otp_code', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isStarredMeta =
      const VerificationMeta('isStarred');
  @override
  late final GeneratedColumn<bool> isStarred = GeneratedColumn<bool>(
      'is_starred', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_starred" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _labelIdsJsonMeta =
      const VerificationMeta('labelIdsJson');
  @override
  late final GeneratedColumn<String> labelIdsJson = GeneratedColumn<String>(
      'label_ids_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _scheduledAtMsMeta =
      const VerificationMeta('scheduledAtMs');
  @override
  late final GeneratedColumn<int> scheduledAtMs = GeneratedColumn<int>(
      'scheduled_at_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMsMeta =
      const VerificationMeta('updatedAtMs');
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
      'updated_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        smsId,
        threadId,
        sender,
        tab,
        otpCode,
        isStarred,
        labelIdsJson,
        scheduledAtMs,
        updatedAtMs
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'message_meta';
  @override
  VerificationContext validateIntegrity(Insertable<MessageMetaRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sms_id')) {
      context.handle(
          _smsIdMeta, smsId.isAcceptableOrUnknown(data['sms_id']!, _smsIdMeta));
    }
    if (data.containsKey('thread_id')) {
      context.handle(_threadIdMeta,
          threadId.isAcceptableOrUnknown(data['thread_id']!, _threadIdMeta));
    } else if (isInserting) {
      context.missing(_threadIdMeta);
    }
    if (data.containsKey('sender')) {
      context.handle(_senderMeta,
          sender.isAcceptableOrUnknown(data['sender']!, _senderMeta));
    } else if (isInserting) {
      context.missing(_senderMeta);
    }
    if (data.containsKey('tab')) {
      context.handle(
          _tabMeta, tab.isAcceptableOrUnknown(data['tab']!, _tabMeta));
    }
    if (data.containsKey('otp_code')) {
      context.handle(_otpCodeMeta,
          otpCode.isAcceptableOrUnknown(data['otp_code']!, _otpCodeMeta));
    }
    if (data.containsKey('is_starred')) {
      context.handle(_isStarredMeta,
          isStarred.isAcceptableOrUnknown(data['is_starred']!, _isStarredMeta));
    }
    if (data.containsKey('label_ids_json')) {
      context.handle(
          _labelIdsJsonMeta,
          labelIdsJson.isAcceptableOrUnknown(
              data['label_ids_json']!, _labelIdsJsonMeta));
    }
    if (data.containsKey('scheduled_at_ms')) {
      context.handle(
          _scheduledAtMsMeta,
          scheduledAtMs.isAcceptableOrUnknown(
              data['scheduled_at_ms']!, _scheduledAtMsMeta));
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
          _updatedAtMsMeta,
          updatedAtMs.isAcceptableOrUnknown(
              data['updated_at_ms']!, _updatedAtMsMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {smsId};
  @override
  MessageMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageMetaRow(
      smsId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sms_id'])!,
      threadId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}thread_id'])!,
      sender: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender'])!,
      tab: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tab'])!,
      otpCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}otp_code']),
      isStarred: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_starred'])!,
      labelIdsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}label_ids_json'])!,
      scheduledAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}scheduled_at_ms']),
      updatedAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at_ms'])!,
    );
  }

  @override
  $MessageMetasTable createAlias(String alias) {
    return $MessageMetasTable(attachedDatabase, alias);
  }
}

class MessageMetaRow extends DataClass implements Insertable<MessageMetaRow> {
  final int smsId;
  final int threadId;
  final String sender;
  final String tab;
  final String? otpCode;
  final bool isStarred;
  final String labelIdsJson;
  final int? scheduledAtMs;
  final int updatedAtMs;
  const MessageMetaRow(
      {required this.smsId,
      required this.threadId,
      required this.sender,
      required this.tab,
      this.otpCode,
      required this.isStarred,
      required this.labelIdsJson,
      this.scheduledAtMs,
      required this.updatedAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sms_id'] = Variable<int>(smsId);
    map['thread_id'] = Variable<int>(threadId);
    map['sender'] = Variable<String>(sender);
    map['tab'] = Variable<String>(tab);
    if (!nullToAbsent || otpCode != null) {
      map['otp_code'] = Variable<String>(otpCode);
    }
    map['is_starred'] = Variable<bool>(isStarred);
    map['label_ids_json'] = Variable<String>(labelIdsJson);
    if (!nullToAbsent || scheduledAtMs != null) {
      map['scheduled_at_ms'] = Variable<int>(scheduledAtMs);
    }
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  MessageMetasCompanion toCompanion(bool nullToAbsent) {
    return MessageMetasCompanion(
      smsId: Value(smsId),
      threadId: Value(threadId),
      sender: Value(sender),
      tab: Value(tab),
      otpCode: otpCode == null && nullToAbsent
          ? const Value.absent()
          : Value(otpCode),
      isStarred: Value(isStarred),
      labelIdsJson: Value(labelIdsJson),
      scheduledAtMs: scheduledAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory MessageMetaRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageMetaRow(
      smsId: serializer.fromJson<int>(json['smsId']),
      threadId: serializer.fromJson<int>(json['threadId']),
      sender: serializer.fromJson<String>(json['sender']),
      tab: serializer.fromJson<String>(json['tab']),
      otpCode: serializer.fromJson<String?>(json['otpCode']),
      isStarred: serializer.fromJson<bool>(json['isStarred']),
      labelIdsJson: serializer.fromJson<String>(json['labelIdsJson']),
      scheduledAtMs: serializer.fromJson<int?>(json['scheduledAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'smsId': serializer.toJson<int>(smsId),
      'threadId': serializer.toJson<int>(threadId),
      'sender': serializer.toJson<String>(sender),
      'tab': serializer.toJson<String>(tab),
      'otpCode': serializer.toJson<String?>(otpCode),
      'isStarred': serializer.toJson<bool>(isStarred),
      'labelIdsJson': serializer.toJson<String>(labelIdsJson),
      'scheduledAtMs': serializer.toJson<int?>(scheduledAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  MessageMetaRow copyWith(
          {int? smsId,
          int? threadId,
          String? sender,
          String? tab,
          Value<String?> otpCode = const Value.absent(),
          bool? isStarred,
          String? labelIdsJson,
          Value<int?> scheduledAtMs = const Value.absent(),
          int? updatedAtMs}) =>
      MessageMetaRow(
        smsId: smsId ?? this.smsId,
        threadId: threadId ?? this.threadId,
        sender: sender ?? this.sender,
        tab: tab ?? this.tab,
        otpCode: otpCode.present ? otpCode.value : this.otpCode,
        isStarred: isStarred ?? this.isStarred,
        labelIdsJson: labelIdsJson ?? this.labelIdsJson,
        scheduledAtMs:
            scheduledAtMs.present ? scheduledAtMs.value : this.scheduledAtMs,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      );
  MessageMetaRow copyWithCompanion(MessageMetasCompanion data) {
    return MessageMetaRow(
      smsId: data.smsId.present ? data.smsId.value : this.smsId,
      threadId: data.threadId.present ? data.threadId.value : this.threadId,
      sender: data.sender.present ? data.sender.value : this.sender,
      tab: data.tab.present ? data.tab.value : this.tab,
      otpCode: data.otpCode.present ? data.otpCode.value : this.otpCode,
      isStarred: data.isStarred.present ? data.isStarred.value : this.isStarred,
      labelIdsJson: data.labelIdsJson.present
          ? data.labelIdsJson.value
          : this.labelIdsJson,
      scheduledAtMs: data.scheduledAtMs.present
          ? data.scheduledAtMs.value
          : this.scheduledAtMs,
      updatedAtMs:
          data.updatedAtMs.present ? data.updatedAtMs.value : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageMetaRow(')
          ..write('smsId: $smsId, ')
          ..write('threadId: $threadId, ')
          ..write('sender: $sender, ')
          ..write('tab: $tab, ')
          ..write('otpCode: $otpCode, ')
          ..write('isStarred: $isStarred, ')
          ..write('labelIdsJson: $labelIdsJson, ')
          ..write('scheduledAtMs: $scheduledAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(smsId, threadId, sender, tab, otpCode,
      isStarred, labelIdsJson, scheduledAtMs, updatedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageMetaRow &&
          other.smsId == this.smsId &&
          other.threadId == this.threadId &&
          other.sender == this.sender &&
          other.tab == this.tab &&
          other.otpCode == this.otpCode &&
          other.isStarred == this.isStarred &&
          other.labelIdsJson == this.labelIdsJson &&
          other.scheduledAtMs == this.scheduledAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class MessageMetasCompanion extends UpdateCompanion<MessageMetaRow> {
  final Value<int> smsId;
  final Value<int> threadId;
  final Value<String> sender;
  final Value<String> tab;
  final Value<String?> otpCode;
  final Value<bool> isStarred;
  final Value<String> labelIdsJson;
  final Value<int?> scheduledAtMs;
  final Value<int> updatedAtMs;
  const MessageMetasCompanion({
    this.smsId = const Value.absent(),
    this.threadId = const Value.absent(),
    this.sender = const Value.absent(),
    this.tab = const Value.absent(),
    this.otpCode = const Value.absent(),
    this.isStarred = const Value.absent(),
    this.labelIdsJson = const Value.absent(),
    this.scheduledAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
  });
  MessageMetasCompanion.insert({
    this.smsId = const Value.absent(),
    required int threadId,
    required String sender,
    this.tab = const Value.absent(),
    this.otpCode = const Value.absent(),
    this.isStarred = const Value.absent(),
    this.labelIdsJson = const Value.absent(),
    this.scheduledAtMs = const Value.absent(),
    required int updatedAtMs,
  })  : threadId = Value(threadId),
        sender = Value(sender),
        updatedAtMs = Value(updatedAtMs);
  static Insertable<MessageMetaRow> custom({
    Expression<int>? smsId,
    Expression<int>? threadId,
    Expression<String>? sender,
    Expression<String>? tab,
    Expression<String>? otpCode,
    Expression<bool>? isStarred,
    Expression<String>? labelIdsJson,
    Expression<int>? scheduledAtMs,
    Expression<int>? updatedAtMs,
  }) {
    return RawValuesInsertable({
      if (smsId != null) 'sms_id': smsId,
      if (threadId != null) 'thread_id': threadId,
      if (sender != null) 'sender': sender,
      if (tab != null) 'tab': tab,
      if (otpCode != null) 'otp_code': otpCode,
      if (isStarred != null) 'is_starred': isStarred,
      if (labelIdsJson != null) 'label_ids_json': labelIdsJson,
      if (scheduledAtMs != null) 'scheduled_at_ms': scheduledAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
    });
  }

  MessageMetasCompanion copyWith(
      {Value<int>? smsId,
      Value<int>? threadId,
      Value<String>? sender,
      Value<String>? tab,
      Value<String?>? otpCode,
      Value<bool>? isStarred,
      Value<String>? labelIdsJson,
      Value<int?>? scheduledAtMs,
      Value<int>? updatedAtMs}) {
    return MessageMetasCompanion(
      smsId: smsId ?? this.smsId,
      threadId: threadId ?? this.threadId,
      sender: sender ?? this.sender,
      tab: tab ?? this.tab,
      otpCode: otpCode ?? this.otpCode,
      isStarred: isStarred ?? this.isStarred,
      labelIdsJson: labelIdsJson ?? this.labelIdsJson,
      scheduledAtMs: scheduledAtMs ?? this.scheduledAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (smsId.present) {
      map['sms_id'] = Variable<int>(smsId.value);
    }
    if (threadId.present) {
      map['thread_id'] = Variable<int>(threadId.value);
    }
    if (sender.present) {
      map['sender'] = Variable<String>(sender.value);
    }
    if (tab.present) {
      map['tab'] = Variable<String>(tab.value);
    }
    if (otpCode.present) {
      map['otp_code'] = Variable<String>(otpCode.value);
    }
    if (isStarred.present) {
      map['is_starred'] = Variable<bool>(isStarred.value);
    }
    if (labelIdsJson.present) {
      map['label_ids_json'] = Variable<String>(labelIdsJson.value);
    }
    if (scheduledAtMs.present) {
      map['scheduled_at_ms'] = Variable<int>(scheduledAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessageMetasCompanion(')
          ..write('smsId: $smsId, ')
          ..write('threadId: $threadId, ')
          ..write('sender: $sender, ')
          ..write('tab: $tab, ')
          ..write('otpCode: $otpCode, ')
          ..write('isStarred: $isStarred, ')
          ..write('labelIdsJson: $labelIdsJson, ')
          ..write('scheduledAtMs: $scheduledAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }
}

class $LabelsTable extends Labels with TableInfo<$LabelsTable, LabelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LabelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _colorValueMeta =
      const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
      'color_value', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _iconNameMeta =
      const VerificationMeta('iconName');
  @override
  late final GeneratedColumn<String> iconName = GeneratedColumn<String>(
      'icon_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMsMeta =
      const VerificationMeta('createdAtMs');
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
      'created_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, colorValue, iconName, createdAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'labels';
  @override
  VerificationContext validateIntegrity(Insertable<LabelRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color_value')) {
      context.handle(
          _colorValueMeta,
          colorValue.isAcceptableOrUnknown(
              data['color_value']!, _colorValueMeta));
    } else if (isInserting) {
      context.missing(_colorValueMeta);
    }
    if (data.containsKey('icon_name')) {
      context.handle(_iconNameMeta,
          iconName.isAcceptableOrUnknown(data['icon_name']!, _iconNameMeta));
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
          _createdAtMsMeta,
          createdAtMs.isAcceptableOrUnknown(
              data['created_at_ms']!, _createdAtMsMeta));
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LabelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LabelRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      colorValue: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      iconName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon_name']),
      createdAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at_ms'])!,
    );
  }

  @override
  $LabelsTable createAlias(String alias) {
    return $LabelsTable(attachedDatabase, alias);
  }
}

class LabelRow extends DataClass implements Insertable<LabelRow> {
  final String id;
  final String name;
  final int colorValue;
  final String? iconName;
  final int createdAtMs;
  const LabelRow(
      {required this.id,
      required this.name,
      required this.colorValue,
      this.iconName,
      required this.createdAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['color_value'] = Variable<int>(colorValue);
    if (!nullToAbsent || iconName != null) {
      map['icon_name'] = Variable<String>(iconName);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  LabelsCompanion toCompanion(bool nullToAbsent) {
    return LabelsCompanion(
      id: Value(id),
      name: Value(name),
      colorValue: Value(colorValue),
      iconName: iconName == null && nullToAbsent
          ? const Value.absent()
          : Value(iconName),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory LabelRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LabelRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      iconName: serializer.fromJson<String?>(json['iconName']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'colorValue': serializer.toJson<int>(colorValue),
      'iconName': serializer.toJson<String?>(iconName),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  LabelRow copyWith(
          {String? id,
          String? name,
          int? colorValue,
          Value<String?> iconName = const Value.absent(),
          int? createdAtMs}) =>
      LabelRow(
        id: id ?? this.id,
        name: name ?? this.name,
        colorValue: colorValue ?? this.colorValue,
        iconName: iconName.present ? iconName.value : this.iconName,
        createdAtMs: createdAtMs ?? this.createdAtMs,
      );
  LabelRow copyWithCompanion(LabelsCompanion data) {
    return LabelRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      colorValue:
          data.colorValue.present ? data.colorValue.value : this.colorValue,
      iconName: data.iconName.present ? data.iconName.value : this.iconName,
      createdAtMs:
          data.createdAtMs.present ? data.createdAtMs.value : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LabelRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colorValue: $colorValue, ')
          ..write('iconName: $iconName, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, colorValue, iconName, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LabelRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.colorValue == this.colorValue &&
          other.iconName == this.iconName &&
          other.createdAtMs == this.createdAtMs);
}

class LabelsCompanion extends UpdateCompanion<LabelRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> colorValue;
  final Value<String?> iconName;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const LabelsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.iconName = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LabelsCompanion.insert({
    required String id,
    required String name,
    required int colorValue,
    this.iconName = const Value.absent(),
    required int createdAtMs,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        colorValue = Value(colorValue),
        createdAtMs = Value(createdAtMs);
  static Insertable<LabelRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? colorValue,
    Expression<String>? iconName,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (colorValue != null) 'color_value': colorValue,
      if (iconName != null) 'icon_name': iconName,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LabelsCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<int>? colorValue,
      Value<String?>? iconName,
      Value<int>? createdAtMs,
      Value<int>? rowid}) {
    return LabelsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      iconName: iconName ?? this.iconName,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (iconName.present) {
      map['icon_name'] = Variable<String>(iconName.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LabelsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colorValue: $colorValue, ')
          ..write('iconName: $iconName, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BlockedSendersTable extends BlockedSenders
    with TableInfo<$BlockedSendersTable, BlockedSenderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BlockedSendersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _patternMeta =
      const VerificationMeta('pattern');
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
      'pattern', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _matchTypeMeta =
      const VerificationMeta('matchType');
  @override
  late final GeneratedColumn<String> matchType = GeneratedColumn<String>(
      'match_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('exact'));
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
      'reason', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMsMeta =
      const VerificationMeta('createdAtMs');
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
      'created_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, pattern, matchType, reason, createdAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'blocked_senders';
  @override
  VerificationContext validateIntegrity(Insertable<BlockedSenderRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('pattern')) {
      context.handle(_patternMeta,
          pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta));
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('match_type')) {
      context.handle(_matchTypeMeta,
          matchType.isAcceptableOrUnknown(data['match_type']!, _matchTypeMeta));
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta,
          reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
          _createdAtMsMeta,
          createdAtMs.isAcceptableOrUnknown(
              data['created_at_ms']!, _createdAtMsMeta));
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BlockedSenderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BlockedSenderRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      pattern: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}pattern'])!,
      matchType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}match_type'])!,
      reason: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reason']),
      createdAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at_ms'])!,
    );
  }

  @override
  $BlockedSendersTable createAlias(String alias) {
    return $BlockedSendersTable(attachedDatabase, alias);
  }
}

class BlockedSenderRow extends DataClass
    implements Insertable<BlockedSenderRow> {
  final String id;
  final String pattern;
  final String matchType;
  final String? reason;
  final int createdAtMs;
  const BlockedSenderRow(
      {required this.id,
      required this.pattern,
      required this.matchType,
      this.reason,
      required this.createdAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['pattern'] = Variable<String>(pattern);
    map['match_type'] = Variable<String>(matchType);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  BlockedSendersCompanion toCompanion(bool nullToAbsent) {
    return BlockedSendersCompanion(
      id: Value(id),
      pattern: Value(pattern),
      matchType: Value(matchType),
      reason:
          reason == null && nullToAbsent ? const Value.absent() : Value(reason),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory BlockedSenderRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BlockedSenderRow(
      id: serializer.fromJson<String>(json['id']),
      pattern: serializer.fromJson<String>(json['pattern']),
      matchType: serializer.fromJson<String>(json['matchType']),
      reason: serializer.fromJson<String?>(json['reason']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pattern': serializer.toJson<String>(pattern),
      'matchType': serializer.toJson<String>(matchType),
      'reason': serializer.toJson<String?>(reason),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  BlockedSenderRow copyWith(
          {String? id,
          String? pattern,
          String? matchType,
          Value<String?> reason = const Value.absent(),
          int? createdAtMs}) =>
      BlockedSenderRow(
        id: id ?? this.id,
        pattern: pattern ?? this.pattern,
        matchType: matchType ?? this.matchType,
        reason: reason.present ? reason.value : this.reason,
        createdAtMs: createdAtMs ?? this.createdAtMs,
      );
  BlockedSenderRow copyWithCompanion(BlockedSendersCompanion data) {
    return BlockedSenderRow(
      id: data.id.present ? data.id.value : this.id,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      matchType: data.matchType.present ? data.matchType.value : this.matchType,
      reason: data.reason.present ? data.reason.value : this.reason,
      createdAtMs:
          data.createdAtMs.present ? data.createdAtMs.value : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BlockedSenderRow(')
          ..write('id: $id, ')
          ..write('pattern: $pattern, ')
          ..write('matchType: $matchType, ')
          ..write('reason: $reason, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, pattern, matchType, reason, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BlockedSenderRow &&
          other.id == this.id &&
          other.pattern == this.pattern &&
          other.matchType == this.matchType &&
          other.reason == this.reason &&
          other.createdAtMs == this.createdAtMs);
}

class BlockedSendersCompanion extends UpdateCompanion<BlockedSenderRow> {
  final Value<String> id;
  final Value<String> pattern;
  final Value<String> matchType;
  final Value<String?> reason;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const BlockedSendersCompanion({
    this.id = const Value.absent(),
    this.pattern = const Value.absent(),
    this.matchType = const Value.absent(),
    this.reason = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BlockedSendersCompanion.insert({
    required String id,
    required String pattern,
    this.matchType = const Value.absent(),
    this.reason = const Value.absent(),
    required int createdAtMs,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        pattern = Value(pattern),
        createdAtMs = Value(createdAtMs);
  static Insertable<BlockedSenderRow> custom({
    Expression<String>? id,
    Expression<String>? pattern,
    Expression<String>? matchType,
    Expression<String>? reason,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pattern != null) 'pattern': pattern,
      if (matchType != null) 'match_type': matchType,
      if (reason != null) 'reason': reason,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BlockedSendersCompanion copyWith(
      {Value<String>? id,
      Value<String>? pattern,
      Value<String>? matchType,
      Value<String?>? reason,
      Value<int>? createdAtMs,
      Value<int>? rowid}) {
    return BlockedSendersCompanion(
      id: id ?? this.id,
      pattern: pattern ?? this.pattern,
      matchType: matchType ?? this.matchType,
      reason: reason ?? this.reason,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (matchType.present) {
      map['match_type'] = Variable<String>(matchType.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BlockedSendersCompanion(')
          ..write('id: $id, ')
          ..write('pattern: $pattern, ')
          ..write('matchType: $matchType, ')
          ..write('reason: $reason, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MoneySmsRecordsTable extends MoneySmsRecords
    with TableInfo<$MoneySmsRecordsTable, MoneySmsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MoneySmsRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _smsIdMeta = const VerificationMeta('smsId');
  @override
  late final GeneratedColumn<int> smsId = GeneratedColumn<int>(
      'sms_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _threadIdMeta =
      const VerificationMeta('threadId');
  @override
  late final GeneratedColumn<int> threadId = GeneratedColumn<int>(
      'thread_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _senderMeta = const VerificationMeta('sender');
  @override
  late final GeneratedColumn<String> sender = GeneratedColumn<String>(
      'sender', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'body', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _smsTimeMsMeta =
      const VerificationMeta('smsTimeMs');
  @override
  late final GeneratedColumn<int> smsTimeMs = GeneratedColumn<int>(
      'sms_time_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dropReasonMeta =
      const VerificationMeta('dropReason');
  @override
  late final GeneratedColumn<String> dropReason = GeneratedColumn<String>(
      'drop_reason', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _manuallyIncludedMeta =
      const VerificationMeta('manuallyIncluded');
  @override
  late final GeneratedColumn<bool> manuallyIncluded = GeneratedColumn<bool>(
      'manually_included', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("manually_included" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _errorMessageMeta =
      const VerificationMeta('errorMessage');
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
      'error_message', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _extractedTransactionIdMeta =
      const VerificationMeta('extractedTransactionId');
  @override
  late final GeneratedColumn<String> extractedTransactionId =
      GeneratedColumn<String>('extracted_transaction_id', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _attemptCountMeta =
      const VerificationMeta('attemptCount');
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
      'attempt_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _cloudSyncedAtMsMeta =
      const VerificationMeta('cloudSyncedAtMs');
  @override
  late final GeneratedColumn<int> cloudSyncedAtMs = GeneratedColumn<int>(
      'cloud_synced_at_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMsMeta =
      const VerificationMeta('createdAtMs');
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
      'created_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMsMeta =
      const VerificationMeta('updatedAtMs');
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
      'updated_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        smsId,
        threadId,
        sender,
        body,
        smsTimeMs,
        status,
        dropReason,
        manuallyIncluded,
        errorMessage,
        extractedTransactionId,
        attemptCount,
        cloudSyncedAtMs,
        createdAtMs,
        updatedAtMs
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'money_sms';
  @override
  VerificationContext validateIntegrity(Insertable<MoneySmsRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sms_id')) {
      context.handle(
          _smsIdMeta, smsId.isAcceptableOrUnknown(data['sms_id']!, _smsIdMeta));
    }
    if (data.containsKey('thread_id')) {
      context.handle(_threadIdMeta,
          threadId.isAcceptableOrUnknown(data['thread_id']!, _threadIdMeta));
    } else if (isInserting) {
      context.missing(_threadIdMeta);
    }
    if (data.containsKey('sender')) {
      context.handle(_senderMeta,
          sender.isAcceptableOrUnknown(data['sender']!, _senderMeta));
    } else if (isInserting) {
      context.missing(_senderMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('sms_time_ms')) {
      context.handle(
          _smsTimeMsMeta,
          smsTimeMs.isAcceptableOrUnknown(
              data['sms_time_ms']!, _smsTimeMsMeta));
    } else if (isInserting) {
      context.missing(_smsTimeMsMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('drop_reason')) {
      context.handle(
          _dropReasonMeta,
          dropReason.isAcceptableOrUnknown(
              data['drop_reason']!, _dropReasonMeta));
    }
    if (data.containsKey('manually_included')) {
      context.handle(
          _manuallyIncludedMeta,
          manuallyIncluded.isAcceptableOrUnknown(
              data['manually_included']!, _manuallyIncludedMeta));
    }
    if (data.containsKey('error_message')) {
      context.handle(
          _errorMessageMeta,
          errorMessage.isAcceptableOrUnknown(
              data['error_message']!, _errorMessageMeta));
    }
    if (data.containsKey('extracted_transaction_id')) {
      context.handle(
          _extractedTransactionIdMeta,
          extractedTransactionId.isAcceptableOrUnknown(
              data['extracted_transaction_id']!, _extractedTransactionIdMeta));
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
          _attemptCountMeta,
          attemptCount.isAcceptableOrUnknown(
              data['attempt_count']!, _attemptCountMeta));
    }
    if (data.containsKey('cloud_synced_at_ms')) {
      context.handle(
          _cloudSyncedAtMsMeta,
          cloudSyncedAtMs.isAcceptableOrUnknown(
              data['cloud_synced_at_ms']!, _cloudSyncedAtMsMeta));
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
          _createdAtMsMeta,
          createdAtMs.isAcceptableOrUnknown(
              data['created_at_ms']!, _createdAtMsMeta));
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
          _updatedAtMsMeta,
          updatedAtMs.isAcceptableOrUnknown(
              data['updated_at_ms']!, _updatedAtMsMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {smsId};
  @override
  MoneySmsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MoneySmsRow(
      smsId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sms_id'])!,
      threadId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}thread_id'])!,
      sender: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender'])!,
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body'])!,
      smsTimeMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sms_time_ms'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      dropReason: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}drop_reason']),
      manuallyIncluded: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}manually_included'])!,
      errorMessage: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}error_message']),
      extractedTransactionId: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}extracted_transaction_id']),
      attemptCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}attempt_count'])!,
      cloudSyncedAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}cloud_synced_at_ms']),
      createdAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at_ms'])!,
      updatedAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at_ms'])!,
    );
  }

  @override
  $MoneySmsRecordsTable createAlias(String alias) {
    return $MoneySmsRecordsTable(attachedDatabase, alias);
  }
}

class MoneySmsRow extends DataClass implements Insertable<MoneySmsRow> {
  final int smsId;
  final int threadId;
  final String sender;
  final String body;
  final int smsTimeMs;
  final String status;
  final String? dropReason;
  final bool manuallyIncluded;
  final String? errorMessage;
  final String? extractedTransactionId;
  final int attemptCount;
  final int? cloudSyncedAtMs;
  final int createdAtMs;
  final int updatedAtMs;
  const MoneySmsRow(
      {required this.smsId,
      required this.threadId,
      required this.sender,
      required this.body,
      required this.smsTimeMs,
      required this.status,
      this.dropReason,
      required this.manuallyIncluded,
      this.errorMessage,
      this.extractedTransactionId,
      required this.attemptCount,
      this.cloudSyncedAtMs,
      required this.createdAtMs,
      required this.updatedAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sms_id'] = Variable<int>(smsId);
    map['thread_id'] = Variable<int>(threadId);
    map['sender'] = Variable<String>(sender);
    map['body'] = Variable<String>(body);
    map['sms_time_ms'] = Variable<int>(smsTimeMs);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || dropReason != null) {
      map['drop_reason'] = Variable<String>(dropReason);
    }
    map['manually_included'] = Variable<bool>(manuallyIncluded);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    if (!nullToAbsent || extractedTransactionId != null) {
      map['extracted_transaction_id'] =
          Variable<String>(extractedTransactionId);
    }
    map['attempt_count'] = Variable<int>(attemptCount);
    if (!nullToAbsent || cloudSyncedAtMs != null) {
      map['cloud_synced_at_ms'] = Variable<int>(cloudSyncedAtMs);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  MoneySmsRecordsCompanion toCompanion(bool nullToAbsent) {
    return MoneySmsRecordsCompanion(
      smsId: Value(smsId),
      threadId: Value(threadId),
      sender: Value(sender),
      body: Value(body),
      smsTimeMs: Value(smsTimeMs),
      status: Value(status),
      dropReason: dropReason == null && nullToAbsent
          ? const Value.absent()
          : Value(dropReason),
      manuallyIncluded: Value(manuallyIncluded),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      extractedTransactionId: extractedTransactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(extractedTransactionId),
      attemptCount: Value(attemptCount),
      cloudSyncedAtMs: cloudSyncedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(cloudSyncedAtMs),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory MoneySmsRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MoneySmsRow(
      smsId: serializer.fromJson<int>(json['smsId']),
      threadId: serializer.fromJson<int>(json['threadId']),
      sender: serializer.fromJson<String>(json['sender']),
      body: serializer.fromJson<String>(json['body']),
      smsTimeMs: serializer.fromJson<int>(json['smsTimeMs']),
      status: serializer.fromJson<String>(json['status']),
      dropReason: serializer.fromJson<String?>(json['dropReason']),
      manuallyIncluded: serializer.fromJson<bool>(json['manuallyIncluded']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      extractedTransactionId:
          serializer.fromJson<String?>(json['extractedTransactionId']),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      cloudSyncedAtMs: serializer.fromJson<int?>(json['cloudSyncedAtMs']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'smsId': serializer.toJson<int>(smsId),
      'threadId': serializer.toJson<int>(threadId),
      'sender': serializer.toJson<String>(sender),
      'body': serializer.toJson<String>(body),
      'smsTimeMs': serializer.toJson<int>(smsTimeMs),
      'status': serializer.toJson<String>(status),
      'dropReason': serializer.toJson<String?>(dropReason),
      'manuallyIncluded': serializer.toJson<bool>(manuallyIncluded),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'extractedTransactionId':
          serializer.toJson<String?>(extractedTransactionId),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'cloudSyncedAtMs': serializer.toJson<int?>(cloudSyncedAtMs),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  MoneySmsRow copyWith(
          {int? smsId,
          int? threadId,
          String? sender,
          String? body,
          int? smsTimeMs,
          String? status,
          Value<String?> dropReason = const Value.absent(),
          bool? manuallyIncluded,
          Value<String?> errorMessage = const Value.absent(),
          Value<String?> extractedTransactionId = const Value.absent(),
          int? attemptCount,
          Value<int?> cloudSyncedAtMs = const Value.absent(),
          int? createdAtMs,
          int? updatedAtMs}) =>
      MoneySmsRow(
        smsId: smsId ?? this.smsId,
        threadId: threadId ?? this.threadId,
        sender: sender ?? this.sender,
        body: body ?? this.body,
        smsTimeMs: smsTimeMs ?? this.smsTimeMs,
        status: status ?? this.status,
        dropReason: dropReason.present ? dropReason.value : this.dropReason,
        manuallyIncluded: manuallyIncluded ?? this.manuallyIncluded,
        errorMessage:
            errorMessage.present ? errorMessage.value : this.errorMessage,
        extractedTransactionId: extractedTransactionId.present
            ? extractedTransactionId.value
            : this.extractedTransactionId,
        attemptCount: attemptCount ?? this.attemptCount,
        cloudSyncedAtMs: cloudSyncedAtMs.present
            ? cloudSyncedAtMs.value
            : this.cloudSyncedAtMs,
        createdAtMs: createdAtMs ?? this.createdAtMs,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      );
  MoneySmsRow copyWithCompanion(MoneySmsRecordsCompanion data) {
    return MoneySmsRow(
      smsId: data.smsId.present ? data.smsId.value : this.smsId,
      threadId: data.threadId.present ? data.threadId.value : this.threadId,
      sender: data.sender.present ? data.sender.value : this.sender,
      body: data.body.present ? data.body.value : this.body,
      smsTimeMs: data.smsTimeMs.present ? data.smsTimeMs.value : this.smsTimeMs,
      status: data.status.present ? data.status.value : this.status,
      dropReason:
          data.dropReason.present ? data.dropReason.value : this.dropReason,
      manuallyIncluded: data.manuallyIncluded.present
          ? data.manuallyIncluded.value
          : this.manuallyIncluded,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      extractedTransactionId: data.extractedTransactionId.present
          ? data.extractedTransactionId.value
          : this.extractedTransactionId,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      cloudSyncedAtMs: data.cloudSyncedAtMs.present
          ? data.cloudSyncedAtMs.value
          : this.cloudSyncedAtMs,
      createdAtMs:
          data.createdAtMs.present ? data.createdAtMs.value : this.createdAtMs,
      updatedAtMs:
          data.updatedAtMs.present ? data.updatedAtMs.value : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MoneySmsRow(')
          ..write('smsId: $smsId, ')
          ..write('threadId: $threadId, ')
          ..write('sender: $sender, ')
          ..write('body: $body, ')
          ..write('smsTimeMs: $smsTimeMs, ')
          ..write('status: $status, ')
          ..write('dropReason: $dropReason, ')
          ..write('manuallyIncluded: $manuallyIncluded, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('extractedTransactionId: $extractedTransactionId, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('cloudSyncedAtMs: $cloudSyncedAtMs, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      smsId,
      threadId,
      sender,
      body,
      smsTimeMs,
      status,
      dropReason,
      manuallyIncluded,
      errorMessage,
      extractedTransactionId,
      attemptCount,
      cloudSyncedAtMs,
      createdAtMs,
      updatedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MoneySmsRow &&
          other.smsId == this.smsId &&
          other.threadId == this.threadId &&
          other.sender == this.sender &&
          other.body == this.body &&
          other.smsTimeMs == this.smsTimeMs &&
          other.status == this.status &&
          other.dropReason == this.dropReason &&
          other.manuallyIncluded == this.manuallyIncluded &&
          other.errorMessage == this.errorMessage &&
          other.extractedTransactionId == this.extractedTransactionId &&
          other.attemptCount == this.attemptCount &&
          other.cloudSyncedAtMs == this.cloudSyncedAtMs &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class MoneySmsRecordsCompanion extends UpdateCompanion<MoneySmsRow> {
  final Value<int> smsId;
  final Value<int> threadId;
  final Value<String> sender;
  final Value<String> body;
  final Value<int> smsTimeMs;
  final Value<String> status;
  final Value<String?> dropReason;
  final Value<bool> manuallyIncluded;
  final Value<String?> errorMessage;
  final Value<String?> extractedTransactionId;
  final Value<int> attemptCount;
  final Value<int?> cloudSyncedAtMs;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  const MoneySmsRecordsCompanion({
    this.smsId = const Value.absent(),
    this.threadId = const Value.absent(),
    this.sender = const Value.absent(),
    this.body = const Value.absent(),
    this.smsTimeMs = const Value.absent(),
    this.status = const Value.absent(),
    this.dropReason = const Value.absent(),
    this.manuallyIncluded = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.extractedTransactionId = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.cloudSyncedAtMs = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
  });
  MoneySmsRecordsCompanion.insert({
    this.smsId = const Value.absent(),
    required int threadId,
    required String sender,
    required String body,
    required int smsTimeMs,
    required String status,
    this.dropReason = const Value.absent(),
    this.manuallyIncluded = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.extractedTransactionId = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.cloudSyncedAtMs = const Value.absent(),
    required int createdAtMs,
    required int updatedAtMs,
  })  : threadId = Value(threadId),
        sender = Value(sender),
        body = Value(body),
        smsTimeMs = Value(smsTimeMs),
        status = Value(status),
        createdAtMs = Value(createdAtMs),
        updatedAtMs = Value(updatedAtMs);
  static Insertable<MoneySmsRow> custom({
    Expression<int>? smsId,
    Expression<int>? threadId,
    Expression<String>? sender,
    Expression<String>? body,
    Expression<int>? smsTimeMs,
    Expression<String>? status,
    Expression<String>? dropReason,
    Expression<bool>? manuallyIncluded,
    Expression<String>? errorMessage,
    Expression<String>? extractedTransactionId,
    Expression<int>? attemptCount,
    Expression<int>? cloudSyncedAtMs,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
  }) {
    return RawValuesInsertable({
      if (smsId != null) 'sms_id': smsId,
      if (threadId != null) 'thread_id': threadId,
      if (sender != null) 'sender': sender,
      if (body != null) 'body': body,
      if (smsTimeMs != null) 'sms_time_ms': smsTimeMs,
      if (status != null) 'status': status,
      if (dropReason != null) 'drop_reason': dropReason,
      if (manuallyIncluded != null) 'manually_included': manuallyIncluded,
      if (errorMessage != null) 'error_message': errorMessage,
      if (extractedTransactionId != null)
        'extracted_transaction_id': extractedTransactionId,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (cloudSyncedAtMs != null) 'cloud_synced_at_ms': cloudSyncedAtMs,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
    });
  }

  MoneySmsRecordsCompanion copyWith(
      {Value<int>? smsId,
      Value<int>? threadId,
      Value<String>? sender,
      Value<String>? body,
      Value<int>? smsTimeMs,
      Value<String>? status,
      Value<String?>? dropReason,
      Value<bool>? manuallyIncluded,
      Value<String?>? errorMessage,
      Value<String?>? extractedTransactionId,
      Value<int>? attemptCount,
      Value<int?>? cloudSyncedAtMs,
      Value<int>? createdAtMs,
      Value<int>? updatedAtMs}) {
    return MoneySmsRecordsCompanion(
      smsId: smsId ?? this.smsId,
      threadId: threadId ?? this.threadId,
      sender: sender ?? this.sender,
      body: body ?? this.body,
      smsTimeMs: smsTimeMs ?? this.smsTimeMs,
      status: status ?? this.status,
      dropReason: dropReason ?? this.dropReason,
      manuallyIncluded: manuallyIncluded ?? this.manuallyIncluded,
      errorMessage: errorMessage ?? this.errorMessage,
      extractedTransactionId:
          extractedTransactionId ?? this.extractedTransactionId,
      attemptCount: attemptCount ?? this.attemptCount,
      cloudSyncedAtMs: cloudSyncedAtMs ?? this.cloudSyncedAtMs,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (smsId.present) {
      map['sms_id'] = Variable<int>(smsId.value);
    }
    if (threadId.present) {
      map['thread_id'] = Variable<int>(threadId.value);
    }
    if (sender.present) {
      map['sender'] = Variable<String>(sender.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (smsTimeMs.present) {
      map['sms_time_ms'] = Variable<int>(smsTimeMs.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (dropReason.present) {
      map['drop_reason'] = Variable<String>(dropReason.value);
    }
    if (manuallyIncluded.present) {
      map['manually_included'] = Variable<bool>(manuallyIncluded.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (extractedTransactionId.present) {
      map['extracted_transaction_id'] =
          Variable<String>(extractedTransactionId.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (cloudSyncedAtMs.present) {
      map['cloud_synced_at_ms'] = Variable<int>(cloudSyncedAtMs.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MoneySmsRecordsCompanion(')
          ..write('smsId: $smsId, ')
          ..write('threadId: $threadId, ')
          ..write('sender: $sender, ')
          ..write('body: $body, ')
          ..write('smsTimeMs: $smsTimeMs, ')
          ..write('status: $status, ')
          ..write('dropReason: $dropReason, ')
          ..write('manuallyIncluded: $manuallyIncluded, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('extractedTransactionId: $extractedTransactionId, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('cloudSyncedAtMs: $cloudSyncedAtMs, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, TransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _directionMeta =
      const VerificationMeta('direction');
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
      'direction', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountPaiseMeta =
      const VerificationMeta('amountPaise');
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
      'amount_paise', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('INR'));
  static const VerificationMeta _instrumentMeta =
      const VerificationMeta('instrument');
  @override
  late final GeneratedColumn<String> instrument = GeneratedColumn<String>(
      'instrument', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('unknown'));
  static const VerificationMeta _accountLast4Meta =
      const VerificationMeta('accountLast4');
  @override
  late final GeneratedColumn<String> accountLast4 = GeneratedColumn<String>(
      'account_last4', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bankNameMeta =
      const VerificationMeta('bankName');
  @override
  late final GeneratedColumn<String> bankName = GeneratedColumn<String>(
      'bank_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _merchantIdMeta =
      const VerificationMeta('merchantId');
  @override
  late final GeneratedColumn<String> merchantId = GeneratedColumn<String>(
      'merchant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _merchantRawMeta =
      const VerificationMeta('merchantRaw');
  @override
  late final GeneratedColumn<String> merchantRaw = GeneratedColumn<String>(
      'merchant_raw', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _merchantDisplayMeta =
      const VerificationMeta('merchantDisplay');
  @override
  late final GeneratedColumn<String> merchantDisplay = GeneratedColumn<String>(
      'merchant_display', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _counterpartyMeta =
      const VerificationMeta('counterparty');
  @override
  late final GeneratedColumn<String> counterparty = GeneratedColumn<String>(
      'counterparty', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('other'));
  static const VerificationMeta _refIdMeta = const VerificationMeta('refId');
  @override
  late final GeneratedColumn<String> refId = GeneratedColumn<String>(
      'ref_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _txnTimeMeta =
      const VerificationMeta('txnTime');
  @override
  late final GeneratedColumn<int> txnTime = GeneratedColumn<int>(
      'txn_time', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _balanceAfterPaiseMeta =
      const VerificationMeta('balanceAfterPaise');
  @override
  late final GeneratedColumn<int> balanceAfterPaise = GeneratedColumn<int>(
      'balance_after_paise', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _confidenceMilliMeta =
      const VerificationMeta('confidenceMilli');
  @override
  late final GeneratedColumn<int> confidenceMilli = GeneratedColumn<int>(
      'confidence_milli', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1000));
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isUserEditedMeta =
      const VerificationMeta('isUserEdited');
  @override
  late final GeneratedColumn<bool> isUserEdited = GeneratedColumn<bool>(
      'is_user_edited', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_user_edited" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isVerifiedMeta =
      const VerificationMeta('isVerified');
  @override
  late final GeneratedColumn<bool> isVerified = GeneratedColumn<bool>(
      'is_verified', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_verified" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMsMeta =
      const VerificationMeta('createdAtMs');
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
      'created_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMsMeta =
      const VerificationMeta('updatedAtMs');
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
      'updated_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        kind,
        direction,
        amountPaise,
        currency,
        instrument,
        accountLast4,
        bankName,
        merchantId,
        merchantRaw,
        merchantDisplay,
        counterparty,
        categoryId,
        refId,
        txnTime,
        balanceAfterPaise,
        confidenceMilli,
        notes,
        isUserEdited,
        isVerified,
        createdAtMs,
        updatedAtMs
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(Insertable<TransactionRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(_directionMeta,
          direction.isAcceptableOrUnknown(data['direction']!, _directionMeta));
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
          _amountPaiseMeta,
          amountPaise.isAcceptableOrUnknown(
              data['amount_paise']!, _amountPaiseMeta));
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    }
    if (data.containsKey('instrument')) {
      context.handle(
          _instrumentMeta,
          instrument.isAcceptableOrUnknown(
              data['instrument']!, _instrumentMeta));
    }
    if (data.containsKey('account_last4')) {
      context.handle(
          _accountLast4Meta,
          accountLast4.isAcceptableOrUnknown(
              data['account_last4']!, _accountLast4Meta));
    }
    if (data.containsKey('bank_name')) {
      context.handle(_bankNameMeta,
          bankName.isAcceptableOrUnknown(data['bank_name']!, _bankNameMeta));
    }
    if (data.containsKey('merchant_id')) {
      context.handle(
          _merchantIdMeta,
          merchantId.isAcceptableOrUnknown(
              data['merchant_id']!, _merchantIdMeta));
    }
    if (data.containsKey('merchant_raw')) {
      context.handle(
          _merchantRawMeta,
          merchantRaw.isAcceptableOrUnknown(
              data['merchant_raw']!, _merchantRawMeta));
    }
    if (data.containsKey('merchant_display')) {
      context.handle(
          _merchantDisplayMeta,
          merchantDisplay.isAcceptableOrUnknown(
              data['merchant_display']!, _merchantDisplayMeta));
    }
    if (data.containsKey('counterparty')) {
      context.handle(
          _counterpartyMeta,
          counterparty.isAcceptableOrUnknown(
              data['counterparty']!, _counterpartyMeta));
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('ref_id')) {
      context.handle(
          _refIdMeta, refId.isAcceptableOrUnknown(data['ref_id']!, _refIdMeta));
    }
    if (data.containsKey('txn_time')) {
      context.handle(_txnTimeMeta,
          txnTime.isAcceptableOrUnknown(data['txn_time']!, _txnTimeMeta));
    } else if (isInserting) {
      context.missing(_txnTimeMeta);
    }
    if (data.containsKey('balance_after_paise')) {
      context.handle(
          _balanceAfterPaiseMeta,
          balanceAfterPaise.isAcceptableOrUnknown(
              data['balance_after_paise']!, _balanceAfterPaiseMeta));
    }
    if (data.containsKey('confidence_milli')) {
      context.handle(
          _confidenceMilliMeta,
          confidenceMilli.isAcceptableOrUnknown(
              data['confidence_milli']!, _confidenceMilliMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('is_user_edited')) {
      context.handle(
          _isUserEditedMeta,
          isUserEdited.isAcceptableOrUnknown(
              data['is_user_edited']!, _isUserEditedMeta));
    }
    if (data.containsKey('is_verified')) {
      context.handle(
          _isVerifiedMeta,
          isVerified.isAcceptableOrUnknown(
              data['is_verified']!, _isVerifiedMeta));
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
          _createdAtMsMeta,
          createdAtMs.isAcceptableOrUnknown(
              data['created_at_ms']!, _createdAtMsMeta));
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
          _updatedAtMsMeta,
          updatedAtMs.isAcceptableOrUnknown(
              data['updated_at_ms']!, _updatedAtMsMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      direction: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}direction'])!,
      amountPaise: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount_paise'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      instrument: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}instrument'])!,
      accountLast4: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_last4']),
      bankName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}bank_name']),
      merchantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}merchant_id']),
      merchantRaw: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}merchant_raw']),
      merchantDisplay: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}merchant_display']),
      counterparty: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}counterparty']),
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
      refId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ref_id']),
      txnTime: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}txn_time'])!,
      balanceAfterPaise: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}balance_after_paise']),
      confidenceMilli: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}confidence_milli'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      isUserEdited: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_user_edited'])!,
      isVerified: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_verified'])!,
      createdAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at_ms'])!,
      updatedAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at_ms'])!,
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class TransactionRow extends DataClass implements Insertable<TransactionRow> {
  final String id;
  final String kind;
  final String direction;
  final int amountPaise;
  final String currency;
  final String instrument;
  final String? accountLast4;
  final String? bankName;
  final String? merchantId;
  final String? merchantRaw;
  final String? merchantDisplay;
  final String? counterparty;
  final String categoryId;
  final String? refId;
  final int txnTime;
  final int? balanceAfterPaise;
  final int confidenceMilli;
  final String? notes;
  final bool isUserEdited;
  final bool isVerified;
  final int createdAtMs;
  final int updatedAtMs;
  const TransactionRow(
      {required this.id,
      required this.kind,
      required this.direction,
      required this.amountPaise,
      required this.currency,
      required this.instrument,
      this.accountLast4,
      this.bankName,
      this.merchantId,
      this.merchantRaw,
      this.merchantDisplay,
      this.counterparty,
      required this.categoryId,
      this.refId,
      required this.txnTime,
      this.balanceAfterPaise,
      required this.confidenceMilli,
      this.notes,
      required this.isUserEdited,
      required this.isVerified,
      required this.createdAtMs,
      required this.updatedAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['direction'] = Variable<String>(direction);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['currency'] = Variable<String>(currency);
    map['instrument'] = Variable<String>(instrument);
    if (!nullToAbsent || accountLast4 != null) {
      map['account_last4'] = Variable<String>(accountLast4);
    }
    if (!nullToAbsent || bankName != null) {
      map['bank_name'] = Variable<String>(bankName);
    }
    if (!nullToAbsent || merchantId != null) {
      map['merchant_id'] = Variable<String>(merchantId);
    }
    if (!nullToAbsent || merchantRaw != null) {
      map['merchant_raw'] = Variable<String>(merchantRaw);
    }
    if (!nullToAbsent || merchantDisplay != null) {
      map['merchant_display'] = Variable<String>(merchantDisplay);
    }
    if (!nullToAbsent || counterparty != null) {
      map['counterparty'] = Variable<String>(counterparty);
    }
    map['category_id'] = Variable<String>(categoryId);
    if (!nullToAbsent || refId != null) {
      map['ref_id'] = Variable<String>(refId);
    }
    map['txn_time'] = Variable<int>(txnTime);
    if (!nullToAbsent || balanceAfterPaise != null) {
      map['balance_after_paise'] = Variable<int>(balanceAfterPaise);
    }
    map['confidence_milli'] = Variable<int>(confidenceMilli);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['is_user_edited'] = Variable<bool>(isUserEdited);
    map['is_verified'] = Variable<bool>(isVerified);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      kind: Value(kind),
      direction: Value(direction),
      amountPaise: Value(amountPaise),
      currency: Value(currency),
      instrument: Value(instrument),
      accountLast4: accountLast4 == null && nullToAbsent
          ? const Value.absent()
          : Value(accountLast4),
      bankName: bankName == null && nullToAbsent
          ? const Value.absent()
          : Value(bankName),
      merchantId: merchantId == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantId),
      merchantRaw: merchantRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantRaw),
      merchantDisplay: merchantDisplay == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantDisplay),
      counterparty: counterparty == null && nullToAbsent
          ? const Value.absent()
          : Value(counterparty),
      categoryId: Value(categoryId),
      refId:
          refId == null && nullToAbsent ? const Value.absent() : Value(refId),
      txnTime: Value(txnTime),
      balanceAfterPaise: balanceAfterPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(balanceAfterPaise),
      confidenceMilli: Value(confidenceMilli),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      isUserEdited: Value(isUserEdited),
      isVerified: Value(isVerified),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory TransactionRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRow(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      direction: serializer.fromJson<String>(json['direction']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      currency: serializer.fromJson<String>(json['currency']),
      instrument: serializer.fromJson<String>(json['instrument']),
      accountLast4: serializer.fromJson<String?>(json['accountLast4']),
      bankName: serializer.fromJson<String?>(json['bankName']),
      merchantId: serializer.fromJson<String?>(json['merchantId']),
      merchantRaw: serializer.fromJson<String?>(json['merchantRaw']),
      merchantDisplay: serializer.fromJson<String?>(json['merchantDisplay']),
      counterparty: serializer.fromJson<String?>(json['counterparty']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      refId: serializer.fromJson<String?>(json['refId']),
      txnTime: serializer.fromJson<int>(json['txnTime']),
      balanceAfterPaise: serializer.fromJson<int?>(json['balanceAfterPaise']),
      confidenceMilli: serializer.fromJson<int>(json['confidenceMilli']),
      notes: serializer.fromJson<String?>(json['notes']),
      isUserEdited: serializer.fromJson<bool>(json['isUserEdited']),
      isVerified: serializer.fromJson<bool>(json['isVerified']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'direction': serializer.toJson<String>(direction),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'currency': serializer.toJson<String>(currency),
      'instrument': serializer.toJson<String>(instrument),
      'accountLast4': serializer.toJson<String?>(accountLast4),
      'bankName': serializer.toJson<String?>(bankName),
      'merchantId': serializer.toJson<String?>(merchantId),
      'merchantRaw': serializer.toJson<String?>(merchantRaw),
      'merchantDisplay': serializer.toJson<String?>(merchantDisplay),
      'counterparty': serializer.toJson<String?>(counterparty),
      'categoryId': serializer.toJson<String>(categoryId),
      'refId': serializer.toJson<String?>(refId),
      'txnTime': serializer.toJson<int>(txnTime),
      'balanceAfterPaise': serializer.toJson<int?>(balanceAfterPaise),
      'confidenceMilli': serializer.toJson<int>(confidenceMilli),
      'notes': serializer.toJson<String?>(notes),
      'isUserEdited': serializer.toJson<bool>(isUserEdited),
      'isVerified': serializer.toJson<bool>(isVerified),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  TransactionRow copyWith(
          {String? id,
          String? kind,
          String? direction,
          int? amountPaise,
          String? currency,
          String? instrument,
          Value<String?> accountLast4 = const Value.absent(),
          Value<String?> bankName = const Value.absent(),
          Value<String?> merchantId = const Value.absent(),
          Value<String?> merchantRaw = const Value.absent(),
          Value<String?> merchantDisplay = const Value.absent(),
          Value<String?> counterparty = const Value.absent(),
          String? categoryId,
          Value<String?> refId = const Value.absent(),
          int? txnTime,
          Value<int?> balanceAfterPaise = const Value.absent(),
          int? confidenceMilli,
          Value<String?> notes = const Value.absent(),
          bool? isUserEdited,
          bool? isVerified,
          int? createdAtMs,
          int? updatedAtMs}) =>
      TransactionRow(
        id: id ?? this.id,
        kind: kind ?? this.kind,
        direction: direction ?? this.direction,
        amountPaise: amountPaise ?? this.amountPaise,
        currency: currency ?? this.currency,
        instrument: instrument ?? this.instrument,
        accountLast4:
            accountLast4.present ? accountLast4.value : this.accountLast4,
        bankName: bankName.present ? bankName.value : this.bankName,
        merchantId: merchantId.present ? merchantId.value : this.merchantId,
        merchantRaw: merchantRaw.present ? merchantRaw.value : this.merchantRaw,
        merchantDisplay: merchantDisplay.present
            ? merchantDisplay.value
            : this.merchantDisplay,
        counterparty:
            counterparty.present ? counterparty.value : this.counterparty,
        categoryId: categoryId ?? this.categoryId,
        refId: refId.present ? refId.value : this.refId,
        txnTime: txnTime ?? this.txnTime,
        balanceAfterPaise: balanceAfterPaise.present
            ? balanceAfterPaise.value
            : this.balanceAfterPaise,
        confidenceMilli: confidenceMilli ?? this.confidenceMilli,
        notes: notes.present ? notes.value : this.notes,
        isUserEdited: isUserEdited ?? this.isUserEdited,
        isVerified: isVerified ?? this.isVerified,
        createdAtMs: createdAtMs ?? this.createdAtMs,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      );
  TransactionRow copyWithCompanion(TransactionsCompanion data) {
    return TransactionRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      direction: data.direction.present ? data.direction.value : this.direction,
      amountPaise:
          data.amountPaise.present ? data.amountPaise.value : this.amountPaise,
      currency: data.currency.present ? data.currency.value : this.currency,
      instrument:
          data.instrument.present ? data.instrument.value : this.instrument,
      accountLast4: data.accountLast4.present
          ? data.accountLast4.value
          : this.accountLast4,
      bankName: data.bankName.present ? data.bankName.value : this.bankName,
      merchantId:
          data.merchantId.present ? data.merchantId.value : this.merchantId,
      merchantRaw:
          data.merchantRaw.present ? data.merchantRaw.value : this.merchantRaw,
      merchantDisplay: data.merchantDisplay.present
          ? data.merchantDisplay.value
          : this.merchantDisplay,
      counterparty: data.counterparty.present
          ? data.counterparty.value
          : this.counterparty,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      refId: data.refId.present ? data.refId.value : this.refId,
      txnTime: data.txnTime.present ? data.txnTime.value : this.txnTime,
      balanceAfterPaise: data.balanceAfterPaise.present
          ? data.balanceAfterPaise.value
          : this.balanceAfterPaise,
      confidenceMilli: data.confidenceMilli.present
          ? data.confidenceMilli.value
          : this.confidenceMilli,
      notes: data.notes.present ? data.notes.value : this.notes,
      isUserEdited: data.isUserEdited.present
          ? data.isUserEdited.value
          : this.isUserEdited,
      isVerified:
          data.isVerified.present ? data.isVerified.value : this.isVerified,
      createdAtMs:
          data.createdAtMs.present ? data.createdAtMs.value : this.createdAtMs,
      updatedAtMs:
          data.updatedAtMs.present ? data.updatedAtMs.value : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('direction: $direction, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('currency: $currency, ')
          ..write('instrument: $instrument, ')
          ..write('accountLast4: $accountLast4, ')
          ..write('bankName: $bankName, ')
          ..write('merchantId: $merchantId, ')
          ..write('merchantRaw: $merchantRaw, ')
          ..write('merchantDisplay: $merchantDisplay, ')
          ..write('counterparty: $counterparty, ')
          ..write('categoryId: $categoryId, ')
          ..write('refId: $refId, ')
          ..write('txnTime: $txnTime, ')
          ..write('balanceAfterPaise: $balanceAfterPaise, ')
          ..write('confidenceMilli: $confidenceMilli, ')
          ..write('notes: $notes, ')
          ..write('isUserEdited: $isUserEdited, ')
          ..write('isVerified: $isVerified, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        kind,
        direction,
        amountPaise,
        currency,
        instrument,
        accountLast4,
        bankName,
        merchantId,
        merchantRaw,
        merchantDisplay,
        counterparty,
        categoryId,
        refId,
        txnTime,
        balanceAfterPaise,
        confidenceMilli,
        notes,
        isUserEdited,
        isVerified,
        createdAtMs,
        updatedAtMs
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.direction == this.direction &&
          other.amountPaise == this.amountPaise &&
          other.currency == this.currency &&
          other.instrument == this.instrument &&
          other.accountLast4 == this.accountLast4 &&
          other.bankName == this.bankName &&
          other.merchantId == this.merchantId &&
          other.merchantRaw == this.merchantRaw &&
          other.merchantDisplay == this.merchantDisplay &&
          other.counterparty == this.counterparty &&
          other.categoryId == this.categoryId &&
          other.refId == this.refId &&
          other.txnTime == this.txnTime &&
          other.balanceAfterPaise == this.balanceAfterPaise &&
          other.confidenceMilli == this.confidenceMilli &&
          other.notes == this.notes &&
          other.isUserEdited == this.isUserEdited &&
          other.isVerified == this.isVerified &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class TransactionsCompanion extends UpdateCompanion<TransactionRow> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> direction;
  final Value<int> amountPaise;
  final Value<String> currency;
  final Value<String> instrument;
  final Value<String?> accountLast4;
  final Value<String?> bankName;
  final Value<String?> merchantId;
  final Value<String?> merchantRaw;
  final Value<String?> merchantDisplay;
  final Value<String?> counterparty;
  final Value<String> categoryId;
  final Value<String?> refId;
  final Value<int> txnTime;
  final Value<int?> balanceAfterPaise;
  final Value<int> confidenceMilli;
  final Value<String?> notes;
  final Value<bool> isUserEdited;
  final Value<bool> isVerified;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.direction = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.currency = const Value.absent(),
    this.instrument = const Value.absent(),
    this.accountLast4 = const Value.absent(),
    this.bankName = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.merchantRaw = const Value.absent(),
    this.merchantDisplay = const Value.absent(),
    this.counterparty = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.refId = const Value.absent(),
    this.txnTime = const Value.absent(),
    this.balanceAfterPaise = const Value.absent(),
    this.confidenceMilli = const Value.absent(),
    this.notes = const Value.absent(),
    this.isUserEdited = const Value.absent(),
    this.isVerified = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    required String kind,
    required String direction,
    required int amountPaise,
    this.currency = const Value.absent(),
    this.instrument = const Value.absent(),
    this.accountLast4 = const Value.absent(),
    this.bankName = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.merchantRaw = const Value.absent(),
    this.merchantDisplay = const Value.absent(),
    this.counterparty = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.refId = const Value.absent(),
    required int txnTime,
    this.balanceAfterPaise = const Value.absent(),
    this.confidenceMilli = const Value.absent(),
    this.notes = const Value.absent(),
    this.isUserEdited = const Value.absent(),
    this.isVerified = const Value.absent(),
    required int createdAtMs,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        kind = Value(kind),
        direction = Value(direction),
        amountPaise = Value(amountPaise),
        txnTime = Value(txnTime),
        createdAtMs = Value(createdAtMs),
        updatedAtMs = Value(updatedAtMs);
  static Insertable<TransactionRow> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? direction,
    Expression<int>? amountPaise,
    Expression<String>? currency,
    Expression<String>? instrument,
    Expression<String>? accountLast4,
    Expression<String>? bankName,
    Expression<String>? merchantId,
    Expression<String>? merchantRaw,
    Expression<String>? merchantDisplay,
    Expression<String>? counterparty,
    Expression<String>? categoryId,
    Expression<String>? refId,
    Expression<int>? txnTime,
    Expression<int>? balanceAfterPaise,
    Expression<int>? confidenceMilli,
    Expression<String>? notes,
    Expression<bool>? isUserEdited,
    Expression<bool>? isVerified,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (direction != null) 'direction': direction,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (currency != null) 'currency': currency,
      if (instrument != null) 'instrument': instrument,
      if (accountLast4 != null) 'account_last4': accountLast4,
      if (bankName != null) 'bank_name': bankName,
      if (merchantId != null) 'merchant_id': merchantId,
      if (merchantRaw != null) 'merchant_raw': merchantRaw,
      if (merchantDisplay != null) 'merchant_display': merchantDisplay,
      if (counterparty != null) 'counterparty': counterparty,
      if (categoryId != null) 'category_id': categoryId,
      if (refId != null) 'ref_id': refId,
      if (txnTime != null) 'txn_time': txnTime,
      if (balanceAfterPaise != null) 'balance_after_paise': balanceAfterPaise,
      if (confidenceMilli != null) 'confidence_milli': confidenceMilli,
      if (notes != null) 'notes': notes,
      if (isUserEdited != null) 'is_user_edited': isUserEdited,
      if (isVerified != null) 'is_verified': isVerified,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? kind,
      Value<String>? direction,
      Value<int>? amountPaise,
      Value<String>? currency,
      Value<String>? instrument,
      Value<String?>? accountLast4,
      Value<String?>? bankName,
      Value<String?>? merchantId,
      Value<String?>? merchantRaw,
      Value<String?>? merchantDisplay,
      Value<String?>? counterparty,
      Value<String>? categoryId,
      Value<String?>? refId,
      Value<int>? txnTime,
      Value<int?>? balanceAfterPaise,
      Value<int>? confidenceMilli,
      Value<String?>? notes,
      Value<bool>? isUserEdited,
      Value<bool>? isVerified,
      Value<int>? createdAtMs,
      Value<int>? updatedAtMs,
      Value<int>? rowid}) {
    return TransactionsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      direction: direction ?? this.direction,
      amountPaise: amountPaise ?? this.amountPaise,
      currency: currency ?? this.currency,
      instrument: instrument ?? this.instrument,
      accountLast4: accountLast4 ?? this.accountLast4,
      bankName: bankName ?? this.bankName,
      merchantId: merchantId ?? this.merchantId,
      merchantRaw: merchantRaw ?? this.merchantRaw,
      merchantDisplay: merchantDisplay ?? this.merchantDisplay,
      counterparty: counterparty ?? this.counterparty,
      categoryId: categoryId ?? this.categoryId,
      refId: refId ?? this.refId,
      txnTime: txnTime ?? this.txnTime,
      balanceAfterPaise: balanceAfterPaise ?? this.balanceAfterPaise,
      confidenceMilli: confidenceMilli ?? this.confidenceMilli,
      notes: notes ?? this.notes,
      isUserEdited: isUserEdited ?? this.isUserEdited,
      isVerified: isVerified ?? this.isVerified,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (instrument.present) {
      map['instrument'] = Variable<String>(instrument.value);
    }
    if (accountLast4.present) {
      map['account_last4'] = Variable<String>(accountLast4.value);
    }
    if (bankName.present) {
      map['bank_name'] = Variable<String>(bankName.value);
    }
    if (merchantId.present) {
      map['merchant_id'] = Variable<String>(merchantId.value);
    }
    if (merchantRaw.present) {
      map['merchant_raw'] = Variable<String>(merchantRaw.value);
    }
    if (merchantDisplay.present) {
      map['merchant_display'] = Variable<String>(merchantDisplay.value);
    }
    if (counterparty.present) {
      map['counterparty'] = Variable<String>(counterparty.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (refId.present) {
      map['ref_id'] = Variable<String>(refId.value);
    }
    if (txnTime.present) {
      map['txn_time'] = Variable<int>(txnTime.value);
    }
    if (balanceAfterPaise.present) {
      map['balance_after_paise'] = Variable<int>(balanceAfterPaise.value);
    }
    if (confidenceMilli.present) {
      map['confidence_milli'] = Variable<int>(confidenceMilli.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (isUserEdited.present) {
      map['is_user_edited'] = Variable<bool>(isUserEdited.value);
    }
    if (isVerified.present) {
      map['is_verified'] = Variable<bool>(isVerified.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('direction: $direction, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('currency: $currency, ')
          ..write('instrument: $instrument, ')
          ..write('accountLast4: $accountLast4, ')
          ..write('bankName: $bankName, ')
          ..write('merchantId: $merchantId, ')
          ..write('merchantRaw: $merchantRaw, ')
          ..write('merchantDisplay: $merchantDisplay, ')
          ..write('counterparty: $counterparty, ')
          ..write('categoryId: $categoryId, ')
          ..write('refId: $refId, ')
          ..write('txnTime: $txnTime, ')
          ..write('balanceAfterPaise: $balanceAfterPaise, ')
          ..write('confidenceMilli: $confidenceMilli, ')
          ..write('notes: $notes, ')
          ..write('isUserEdited: $isUserEdited, ')
          ..write('isVerified: $isVerified, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionSourcesTable extends TransactionSources
    with TableInfo<$TransactionSourcesTable, TransactionSourceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionSourcesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _transactionIdMeta =
      const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
      'transaction_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES transactions (id) ON DELETE CASCADE'));
  static const VerificationMeta _smsIdMeta = const VerificationMeta('smsId');
  @override
  late final GeneratedColumn<int> smsId = GeneratedColumn<int>(
      'sms_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _linkedAtMsMeta =
      const VerificationMeta('linkedAtMs');
  @override
  late final GeneratedColumn<int> linkedAtMs = GeneratedColumn<int>(
      'linked_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [transactionId, smsId, linkedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_sources';
  @override
  VerificationContext validateIntegrity(
      Insertable<TransactionSourceRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('transaction_id')) {
      context.handle(
          _transactionIdMeta,
          transactionId.isAcceptableOrUnknown(
              data['transaction_id']!, _transactionIdMeta));
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('sms_id')) {
      context.handle(
          _smsIdMeta, smsId.isAcceptableOrUnknown(data['sms_id']!, _smsIdMeta));
    } else if (isInserting) {
      context.missing(_smsIdMeta);
    }
    if (data.containsKey('linked_at_ms')) {
      context.handle(
          _linkedAtMsMeta,
          linkedAtMs.isAcceptableOrUnknown(
              data['linked_at_ms']!, _linkedAtMsMeta));
    } else if (isInserting) {
      context.missing(_linkedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {transactionId, smsId};
  @override
  TransactionSourceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionSourceRow(
      transactionId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}transaction_id'])!,
      smsId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sms_id'])!,
      linkedAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}linked_at_ms'])!,
    );
  }

  @override
  $TransactionSourcesTable createAlias(String alias) {
    return $TransactionSourcesTable(attachedDatabase, alias);
  }
}

class TransactionSourceRow extends DataClass
    implements Insertable<TransactionSourceRow> {
  final String transactionId;
  final int smsId;
  final int linkedAtMs;
  const TransactionSourceRow(
      {required this.transactionId,
      required this.smsId,
      required this.linkedAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['transaction_id'] = Variable<String>(transactionId);
    map['sms_id'] = Variable<int>(smsId);
    map['linked_at_ms'] = Variable<int>(linkedAtMs);
    return map;
  }

  TransactionSourcesCompanion toCompanion(bool nullToAbsent) {
    return TransactionSourcesCompanion(
      transactionId: Value(transactionId),
      smsId: Value(smsId),
      linkedAtMs: Value(linkedAtMs),
    );
  }

  factory TransactionSourceRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionSourceRow(
      transactionId: serializer.fromJson<String>(json['transactionId']),
      smsId: serializer.fromJson<int>(json['smsId']),
      linkedAtMs: serializer.fromJson<int>(json['linkedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'transactionId': serializer.toJson<String>(transactionId),
      'smsId': serializer.toJson<int>(smsId),
      'linkedAtMs': serializer.toJson<int>(linkedAtMs),
    };
  }

  TransactionSourceRow copyWith(
          {String? transactionId, int? smsId, int? linkedAtMs}) =>
      TransactionSourceRow(
        transactionId: transactionId ?? this.transactionId,
        smsId: smsId ?? this.smsId,
        linkedAtMs: linkedAtMs ?? this.linkedAtMs,
      );
  TransactionSourceRow copyWithCompanion(TransactionSourcesCompanion data) {
    return TransactionSourceRow(
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      smsId: data.smsId.present ? data.smsId.value : this.smsId,
      linkedAtMs:
          data.linkedAtMs.present ? data.linkedAtMs.value : this.linkedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSourceRow(')
          ..write('transactionId: $transactionId, ')
          ..write('smsId: $smsId, ')
          ..write('linkedAtMs: $linkedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(transactionId, smsId, linkedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionSourceRow &&
          other.transactionId == this.transactionId &&
          other.smsId == this.smsId &&
          other.linkedAtMs == this.linkedAtMs);
}

class TransactionSourcesCompanion
    extends UpdateCompanion<TransactionSourceRow> {
  final Value<String> transactionId;
  final Value<int> smsId;
  final Value<int> linkedAtMs;
  final Value<int> rowid;
  const TransactionSourcesCompanion({
    this.transactionId = const Value.absent(),
    this.smsId = const Value.absent(),
    this.linkedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionSourcesCompanion.insert({
    required String transactionId,
    required int smsId,
    required int linkedAtMs,
    this.rowid = const Value.absent(),
  })  : transactionId = Value(transactionId),
        smsId = Value(smsId),
        linkedAtMs = Value(linkedAtMs);
  static Insertable<TransactionSourceRow> custom({
    Expression<String>? transactionId,
    Expression<int>? smsId,
    Expression<int>? linkedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (transactionId != null) 'transaction_id': transactionId,
      if (smsId != null) 'sms_id': smsId,
      if (linkedAtMs != null) 'linked_at_ms': linkedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionSourcesCompanion copyWith(
      {Value<String>? transactionId,
      Value<int>? smsId,
      Value<int>? linkedAtMs,
      Value<int>? rowid}) {
    return TransactionSourcesCompanion(
      transactionId: transactionId ?? this.transactionId,
      smsId: smsId ?? this.smsId,
      linkedAtMs: linkedAtMs ?? this.linkedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (smsId.present) {
      map['sms_id'] = Variable<int>(smsId.value);
    }
    if (linkedAtMs.present) {
      map['linked_at_ms'] = Variable<int>(linkedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSourcesCompanion(')
          ..write('transactionId: $transactionId, ')
          ..write('smsId: $smsId, ')
          ..write('linkedAtMs: $linkedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MerchantsTable extends Merchants
    with TableInfo<$MerchantsTable, MerchantRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _displayNameMeta =
      const VerificationMeta('displayName');
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
      'display_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _defaultCategoryIdMeta =
      const VerificationMeta('defaultCategoryId');
  @override
  late final GeneratedColumn<String> defaultCategoryId =
      GeneratedColumn<String>('default_category_id', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant('other'));
  static const VerificationMeta _aliasesJsonMeta =
      const VerificationMeta('aliasesJson');
  @override
  late final GeneratedColumn<String> aliasesJson = GeneratedColumn<String>(
      'aliases_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _isUserCustomizedMeta =
      const VerificationMeta('isUserCustomized');
  @override
  late final GeneratedColumn<bool> isUserCustomized = GeneratedColumn<bool>(
      'is_user_customized', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_user_customized" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns =>
      [id, displayName, defaultCategoryId, aliasesJson, isUserCustomized];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchants';
  @override
  VerificationContext validateIntegrity(Insertable<MerchantRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
          _displayNameMeta,
          displayName.isAcceptableOrUnknown(
              data['display_name']!, _displayNameMeta));
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('default_category_id')) {
      context.handle(
          _defaultCategoryIdMeta,
          defaultCategoryId.isAcceptableOrUnknown(
              data['default_category_id']!, _defaultCategoryIdMeta));
    }
    if (data.containsKey('aliases_json')) {
      context.handle(
          _aliasesJsonMeta,
          aliasesJson.isAcceptableOrUnknown(
              data['aliases_json']!, _aliasesJsonMeta));
    }
    if (data.containsKey('is_user_customized')) {
      context.handle(
          _isUserCustomizedMeta,
          isUserCustomized.isAcceptableOrUnknown(
              data['is_user_customized']!, _isUserCustomizedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MerchantRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      displayName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}display_name'])!,
      defaultCategoryId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}default_category_id'])!,
      aliasesJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}aliases_json'])!,
      isUserCustomized: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}is_user_customized'])!,
    );
  }

  @override
  $MerchantsTable createAlias(String alias) {
    return $MerchantsTable(attachedDatabase, alias);
  }
}

class MerchantRow extends DataClass implements Insertable<MerchantRow> {
  final String id;
  final String displayName;
  final String defaultCategoryId;
  final String aliasesJson;
  final bool isUserCustomized;
  const MerchantRow(
      {required this.id,
      required this.displayName,
      required this.defaultCategoryId,
      required this.aliasesJson,
      required this.isUserCustomized});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    map['default_category_id'] = Variable<String>(defaultCategoryId);
    map['aliases_json'] = Variable<String>(aliasesJson);
    map['is_user_customized'] = Variable<bool>(isUserCustomized);
    return map;
  }

  MerchantsCompanion toCompanion(bool nullToAbsent) {
    return MerchantsCompanion(
      id: Value(id),
      displayName: Value(displayName),
      defaultCategoryId: Value(defaultCategoryId),
      aliasesJson: Value(aliasesJson),
      isUserCustomized: Value(isUserCustomized),
    );
  }

  factory MerchantRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantRow(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      defaultCategoryId: serializer.fromJson<String>(json['defaultCategoryId']),
      aliasesJson: serializer.fromJson<String>(json['aliasesJson']),
      isUserCustomized: serializer.fromJson<bool>(json['isUserCustomized']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String>(displayName),
      'defaultCategoryId': serializer.toJson<String>(defaultCategoryId),
      'aliasesJson': serializer.toJson<String>(aliasesJson),
      'isUserCustomized': serializer.toJson<bool>(isUserCustomized),
    };
  }

  MerchantRow copyWith(
          {String? id,
          String? displayName,
          String? defaultCategoryId,
          String? aliasesJson,
          bool? isUserCustomized}) =>
      MerchantRow(
        id: id ?? this.id,
        displayName: displayName ?? this.displayName,
        defaultCategoryId: defaultCategoryId ?? this.defaultCategoryId,
        aliasesJson: aliasesJson ?? this.aliasesJson,
        isUserCustomized: isUserCustomized ?? this.isUserCustomized,
      );
  MerchantRow copyWithCompanion(MerchantsCompanion data) {
    return MerchantRow(
      id: data.id.present ? data.id.value : this.id,
      displayName:
          data.displayName.present ? data.displayName.value : this.displayName,
      defaultCategoryId: data.defaultCategoryId.present
          ? data.defaultCategoryId.value
          : this.defaultCategoryId,
      aliasesJson:
          data.aliasesJson.present ? data.aliasesJson.value : this.aliasesJson,
      isUserCustomized: data.isUserCustomized.present
          ? data.isUserCustomized.value
          : this.isUserCustomized,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantRow(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('defaultCategoryId: $defaultCategoryId, ')
          ..write('aliasesJson: $aliasesJson, ')
          ..write('isUserCustomized: $isUserCustomized')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, displayName, defaultCategoryId, aliasesJson, isUserCustomized);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantRow &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.defaultCategoryId == this.defaultCategoryId &&
          other.aliasesJson == this.aliasesJson &&
          other.isUserCustomized == this.isUserCustomized);
}

class MerchantsCompanion extends UpdateCompanion<MerchantRow> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String> defaultCategoryId;
  final Value<String> aliasesJson;
  final Value<bool> isUserCustomized;
  final Value<int> rowid;
  const MerchantsCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.defaultCategoryId = const Value.absent(),
    this.aliasesJson = const Value.absent(),
    this.isUserCustomized = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MerchantsCompanion.insert({
    required String id,
    required String displayName,
    this.defaultCategoryId = const Value.absent(),
    this.aliasesJson = const Value.absent(),
    this.isUserCustomized = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        displayName = Value(displayName);
  static Insertable<MerchantRow> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? defaultCategoryId,
    Expression<String>? aliasesJson,
    Expression<bool>? isUserCustomized,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (defaultCategoryId != null) 'default_category_id': defaultCategoryId,
      if (aliasesJson != null) 'aliases_json': aliasesJson,
      if (isUserCustomized != null) 'is_user_customized': isUserCustomized,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MerchantsCompanion copyWith(
      {Value<String>? id,
      Value<String>? displayName,
      Value<String>? defaultCategoryId,
      Value<String>? aliasesJson,
      Value<bool>? isUserCustomized,
      Value<int>? rowid}) {
    return MerchantsCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      defaultCategoryId: defaultCategoryId ?? this.defaultCategoryId,
      aliasesJson: aliasesJson ?? this.aliasesJson,
      isUserCustomized: isUserCustomized ?? this.isUserCustomized,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (defaultCategoryId.present) {
      map['default_category_id'] = Variable<String>(defaultCategoryId.value);
    }
    if (aliasesJson.present) {
      map['aliases_json'] = Variable<String>(aliasesJson.value);
    }
    if (isUserCustomized.present) {
      map['is_user_customized'] = Variable<bool>(isUserCustomized.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantsCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('defaultCategoryId: $defaultCategoryId, ')
          ..write('aliasesJson: $aliasesJson, ')
          ..write('isUserCustomized: $isUserCustomized, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _iconNameMeta =
      const VerificationMeta('iconName');
  @override
  late final GeneratedColumn<String> iconName = GeneratedColumn<String>(
      'icon_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('category'));
  static const VerificationMeta _colorValueMeta =
      const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
      'color_value', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _budgetPaiseMeta =
      const VerificationMeta('budgetPaise');
  @override
  late final GeneratedColumn<int> budgetPaise = GeneratedColumn<int>(
      'budget_paise', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isDefaultMeta =
      const VerificationMeta('isDefault');
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
      'is_default', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_default" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, iconName, colorValue, budgetPaise, sortOrder, isDefault];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(Insertable<CategoryRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon_name')) {
      context.handle(_iconNameMeta,
          iconName.isAcceptableOrUnknown(data['icon_name']!, _iconNameMeta));
    }
    if (data.containsKey('color_value')) {
      context.handle(
          _colorValueMeta,
          colorValue.isAcceptableOrUnknown(
              data['color_value']!, _colorValueMeta));
    } else if (isInserting) {
      context.missing(_colorValueMeta);
    }
    if (data.containsKey('budget_paise')) {
      context.handle(
          _budgetPaiseMeta,
          budgetPaise.isAcceptableOrUnknown(
              data['budget_paise']!, _budgetPaiseMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('is_default')) {
      context.handle(_isDefaultMeta,
          isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      iconName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon_name'])!,
      colorValue: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      budgetPaise: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}budget_paise']),
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      isDefault: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_default'])!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final String name;
  final String iconName;
  final int colorValue;
  final int? budgetPaise;
  final int sortOrder;
  final bool isDefault;
  const CategoryRow(
      {required this.id,
      required this.name,
      required this.iconName,
      required this.colorValue,
      this.budgetPaise,
      required this.sortOrder,
      required this.isDefault});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['icon_name'] = Variable<String>(iconName);
    map['color_value'] = Variable<int>(colorValue);
    if (!nullToAbsent || budgetPaise != null) {
      map['budget_paise'] = Variable<int>(budgetPaise);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_default'] = Variable<bool>(isDefault);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      iconName: Value(iconName),
      colorValue: Value(colorValue),
      budgetPaise: budgetPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(budgetPaise),
      sortOrder: Value(sortOrder),
      isDefault: Value(isDefault),
    );
  }

  factory CategoryRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      iconName: serializer.fromJson<String>(json['iconName']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      budgetPaise: serializer.fromJson<int?>(json['budgetPaise']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'iconName': serializer.toJson<String>(iconName),
      'colorValue': serializer.toJson<int>(colorValue),
      'budgetPaise': serializer.toJson<int?>(budgetPaise),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isDefault': serializer.toJson<bool>(isDefault),
    };
  }

  CategoryRow copyWith(
          {String? id,
          String? name,
          String? iconName,
          int? colorValue,
          Value<int?> budgetPaise = const Value.absent(),
          int? sortOrder,
          bool? isDefault}) =>
      CategoryRow(
        id: id ?? this.id,
        name: name ?? this.name,
        iconName: iconName ?? this.iconName,
        colorValue: colorValue ?? this.colorValue,
        budgetPaise: budgetPaise.present ? budgetPaise.value : this.budgetPaise,
        sortOrder: sortOrder ?? this.sortOrder,
        isDefault: isDefault ?? this.isDefault,
      );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      iconName: data.iconName.present ? data.iconName.value : this.iconName,
      colorValue:
          data.colorValue.present ? data.colorValue.value : this.colorValue,
      budgetPaise:
          data.budgetPaise.present ? data.budgetPaise.value : this.budgetPaise,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconName: $iconName, ')
          ..write('colorValue: $colorValue, ')
          ..write('budgetPaise: $budgetPaise, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, name, iconName, colorValue, budgetPaise, sortOrder, isDefault);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.iconName == this.iconName &&
          other.colorValue == this.colorValue &&
          other.budgetPaise == this.budgetPaise &&
          other.sortOrder == this.sortOrder &&
          other.isDefault == this.isDefault);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> iconName;
  final Value<int> colorValue;
  final Value<int?> budgetPaise;
  final Value<int> sortOrder;
  final Value<bool> isDefault;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.iconName = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.budgetPaise = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String name,
    this.iconName = const Value.absent(),
    required int colorValue,
    this.budgetPaise = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        colorValue = Value(colorValue);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? iconName,
    Expression<int>? colorValue,
    Expression<int>? budgetPaise,
    Expression<int>? sortOrder,
    Expression<bool>? isDefault,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (iconName != null) 'icon_name': iconName,
      if (colorValue != null) 'color_value': colorValue,
      if (budgetPaise != null) 'budget_paise': budgetPaise,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isDefault != null) 'is_default': isDefault,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String>? iconName,
      Value<int>? colorValue,
      Value<int?>? budgetPaise,
      Value<int>? sortOrder,
      Value<bool>? isDefault,
      Value<int>? rowid}) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      colorValue: colorValue ?? this.colorValue,
      budgetPaise: budgetPaise ?? this.budgetPaise,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iconName.present) {
      map['icon_name'] = Variable<String>(iconName.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (budgetPaise.present) {
      map['budget_paise'] = Variable<int>(budgetPaise.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconName: $iconName, ')
          ..write('colorValue: $colorValue, ')
          ..write('budgetPaise: $budgetPaise, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KnownSendersTable extends KnownSenders
    with TableInfo<$KnownSendersTable, KnownSenderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KnownSendersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _senderPatternMeta =
      const VerificationMeta('senderPattern');
  @override
  late final GeneratedColumn<String> senderPattern = GeneratedColumn<String>(
      'sender_pattern', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bankOrBrandNameMeta =
      const VerificationMeta('bankOrBrandName');
  @override
  late final GeneratedColumn<String> bankOrBrandName = GeneratedColumn<String>(
      'bank_or_brand_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _defaultInstrumentMeta =
      const VerificationMeta('defaultInstrument');
  @override
  late final GeneratedColumn<String> defaultInstrument =
      GeneratedColumn<String>('default_instrument', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isEnabledMeta =
      const VerificationMeta('isEnabled');
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
      'is_enabled', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_enabled" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _isUserAddedMeta =
      const VerificationMeta('isUserAdded');
  @override
  late final GeneratedColumn<bool> isUserAdded = GeneratedColumn<bool>(
      'is_user_added', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_user_added" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        senderPattern,
        bankOrBrandName,
        defaultInstrument,
        isEnabled,
        isUserAdded
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'known_senders';
  @override
  VerificationContext validateIntegrity(Insertable<KnownSenderRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sender_pattern')) {
      context.handle(
          _senderPatternMeta,
          senderPattern.isAcceptableOrUnknown(
              data['sender_pattern']!, _senderPatternMeta));
    } else if (isInserting) {
      context.missing(_senderPatternMeta);
    }
    if (data.containsKey('bank_or_brand_name')) {
      context.handle(
          _bankOrBrandNameMeta,
          bankOrBrandName.isAcceptableOrUnknown(
              data['bank_or_brand_name']!, _bankOrBrandNameMeta));
    } else if (isInserting) {
      context.missing(_bankOrBrandNameMeta);
    }
    if (data.containsKey('default_instrument')) {
      context.handle(
          _defaultInstrumentMeta,
          defaultInstrument.isAcceptableOrUnknown(
              data['default_instrument']!, _defaultInstrumentMeta));
    }
    if (data.containsKey('is_enabled')) {
      context.handle(_isEnabledMeta,
          isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta));
    }
    if (data.containsKey('is_user_added')) {
      context.handle(
          _isUserAddedMeta,
          isUserAdded.isAcceptableOrUnknown(
              data['is_user_added']!, _isUserAddedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KnownSenderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KnownSenderRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      senderPattern: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender_pattern'])!,
      bankOrBrandName: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}bank_or_brand_name'])!,
      defaultInstrument: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}default_instrument']),
      isEnabled: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_enabled'])!,
      isUserAdded: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_user_added'])!,
    );
  }

  @override
  $KnownSendersTable createAlias(String alias) {
    return $KnownSendersTable(attachedDatabase, alias);
  }
}

class KnownSenderRow extends DataClass implements Insertable<KnownSenderRow> {
  final String id;
  final String senderPattern;
  final String bankOrBrandName;
  final String? defaultInstrument;
  final bool isEnabled;
  final bool isUserAdded;
  const KnownSenderRow(
      {required this.id,
      required this.senderPattern,
      required this.bankOrBrandName,
      this.defaultInstrument,
      required this.isEnabled,
      required this.isUserAdded});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['sender_pattern'] = Variable<String>(senderPattern);
    map['bank_or_brand_name'] = Variable<String>(bankOrBrandName);
    if (!nullToAbsent || defaultInstrument != null) {
      map['default_instrument'] = Variable<String>(defaultInstrument);
    }
    map['is_enabled'] = Variable<bool>(isEnabled);
    map['is_user_added'] = Variable<bool>(isUserAdded);
    return map;
  }

  KnownSendersCompanion toCompanion(bool nullToAbsent) {
    return KnownSendersCompanion(
      id: Value(id),
      senderPattern: Value(senderPattern),
      bankOrBrandName: Value(bankOrBrandName),
      defaultInstrument: defaultInstrument == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultInstrument),
      isEnabled: Value(isEnabled),
      isUserAdded: Value(isUserAdded),
    );
  }

  factory KnownSenderRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KnownSenderRow(
      id: serializer.fromJson<String>(json['id']),
      senderPattern: serializer.fromJson<String>(json['senderPattern']),
      bankOrBrandName: serializer.fromJson<String>(json['bankOrBrandName']),
      defaultInstrument:
          serializer.fromJson<String?>(json['defaultInstrument']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      isUserAdded: serializer.fromJson<bool>(json['isUserAdded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'senderPattern': serializer.toJson<String>(senderPattern),
      'bankOrBrandName': serializer.toJson<String>(bankOrBrandName),
      'defaultInstrument': serializer.toJson<String?>(defaultInstrument),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'isUserAdded': serializer.toJson<bool>(isUserAdded),
    };
  }

  KnownSenderRow copyWith(
          {String? id,
          String? senderPattern,
          String? bankOrBrandName,
          Value<String?> defaultInstrument = const Value.absent(),
          bool? isEnabled,
          bool? isUserAdded}) =>
      KnownSenderRow(
        id: id ?? this.id,
        senderPattern: senderPattern ?? this.senderPattern,
        bankOrBrandName: bankOrBrandName ?? this.bankOrBrandName,
        defaultInstrument: defaultInstrument.present
            ? defaultInstrument.value
            : this.defaultInstrument,
        isEnabled: isEnabled ?? this.isEnabled,
        isUserAdded: isUserAdded ?? this.isUserAdded,
      );
  KnownSenderRow copyWithCompanion(KnownSendersCompanion data) {
    return KnownSenderRow(
      id: data.id.present ? data.id.value : this.id,
      senderPattern: data.senderPattern.present
          ? data.senderPattern.value
          : this.senderPattern,
      bankOrBrandName: data.bankOrBrandName.present
          ? data.bankOrBrandName.value
          : this.bankOrBrandName,
      defaultInstrument: data.defaultInstrument.present
          ? data.defaultInstrument.value
          : this.defaultInstrument,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      isUserAdded:
          data.isUserAdded.present ? data.isUserAdded.value : this.isUserAdded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KnownSenderRow(')
          ..write('id: $id, ')
          ..write('senderPattern: $senderPattern, ')
          ..write('bankOrBrandName: $bankOrBrandName, ')
          ..write('defaultInstrument: $defaultInstrument, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('isUserAdded: $isUserAdded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, senderPattern, bankOrBrandName,
      defaultInstrument, isEnabled, isUserAdded);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KnownSenderRow &&
          other.id == this.id &&
          other.senderPattern == this.senderPattern &&
          other.bankOrBrandName == this.bankOrBrandName &&
          other.defaultInstrument == this.defaultInstrument &&
          other.isEnabled == this.isEnabled &&
          other.isUserAdded == this.isUserAdded);
}

class KnownSendersCompanion extends UpdateCompanion<KnownSenderRow> {
  final Value<String> id;
  final Value<String> senderPattern;
  final Value<String> bankOrBrandName;
  final Value<String?> defaultInstrument;
  final Value<bool> isEnabled;
  final Value<bool> isUserAdded;
  final Value<int> rowid;
  const KnownSendersCompanion({
    this.id = const Value.absent(),
    this.senderPattern = const Value.absent(),
    this.bankOrBrandName = const Value.absent(),
    this.defaultInstrument = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.isUserAdded = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KnownSendersCompanion.insert({
    required String id,
    required String senderPattern,
    required String bankOrBrandName,
    this.defaultInstrument = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.isUserAdded = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        senderPattern = Value(senderPattern),
        bankOrBrandName = Value(bankOrBrandName);
  static Insertable<KnownSenderRow> custom({
    Expression<String>? id,
    Expression<String>? senderPattern,
    Expression<String>? bankOrBrandName,
    Expression<String>? defaultInstrument,
    Expression<bool>? isEnabled,
    Expression<bool>? isUserAdded,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (senderPattern != null) 'sender_pattern': senderPattern,
      if (bankOrBrandName != null) 'bank_or_brand_name': bankOrBrandName,
      if (defaultInstrument != null) 'default_instrument': defaultInstrument,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (isUserAdded != null) 'is_user_added': isUserAdded,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KnownSendersCompanion copyWith(
      {Value<String>? id,
      Value<String>? senderPattern,
      Value<String>? bankOrBrandName,
      Value<String?>? defaultInstrument,
      Value<bool>? isEnabled,
      Value<bool>? isUserAdded,
      Value<int>? rowid}) {
    return KnownSendersCompanion(
      id: id ?? this.id,
      senderPattern: senderPattern ?? this.senderPattern,
      bankOrBrandName: bankOrBrandName ?? this.bankOrBrandName,
      defaultInstrument: defaultInstrument ?? this.defaultInstrument,
      isEnabled: isEnabled ?? this.isEnabled,
      isUserAdded: isUserAdded ?? this.isUserAdded,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (senderPattern.present) {
      map['sender_pattern'] = Variable<String>(senderPattern.value);
    }
    if (bankOrBrandName.present) {
      map['bank_or_brand_name'] = Variable<String>(bankOrBrandName.value);
    }
    if (defaultInstrument.present) {
      map['default_instrument'] = Variable<String>(defaultInstrument.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (isUserAdded.present) {
      map['is_user_added'] = Variable<bool>(isUserAdded.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KnownSendersCompanion(')
          ..write('id: $id, ')
          ..write('senderPattern: $senderPattern, ')
          ..write('bankOrBrandName: $bankOrBrandName, ')
          ..write('defaultInstrument: $defaultInstrument, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('isUserAdded: $isUserAdded, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BackfillStatesTable extends BackfillStates
    with TableInfo<$BackfillStatesTable, BackfillStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BackfillStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _isRunningMeta =
      const VerificationMeta('isRunning');
  @override
  late final GeneratedColumn<bool> isRunning = GeneratedColumn<bool>(
      'is_running', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_running" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isCompletedMeta =
      const VerificationMeta('isCompleted');
  @override
  late final GeneratedColumn<bool> isCompleted = GeneratedColumn<bool>(
      'is_completed', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_completed" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _totalCandidateSmsMeta =
      const VerificationMeta('totalCandidateSms');
  @override
  late final GeneratedColumn<int> totalCandidateSms = GeneratedColumn<int>(
      'total_candidate_sms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _processedSmsMeta =
      const VerificationMeta('processedSms');
  @override
  late final GeneratedColumn<int> processedSms = GeneratedColumn<int>(
      'processed_sms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _extractedCountMeta =
      const VerificationMeta('extractedCount');
  @override
  late final GeneratedColumn<int> extractedCount = GeneratedColumn<int>(
      'extracted_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _filteredOutCountMeta =
      const VerificationMeta('filteredOutCount');
  @override
  late final GeneratedColumn<int> filteredOutCount = GeneratedColumn<int>(
      'filtered_out_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _failedCountMeta =
      const VerificationMeta('failedCount');
  @override
  late final GeneratedColumn<int> failedCount = GeneratedColumn<int>(
      'failed_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _mergedCountMeta =
      const VerificationMeta('mergedCount');
  @override
  late final GeneratedColumn<int> mergedCount = GeneratedColumn<int>(
      'merged_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastProcessedSmsIdMeta =
      const VerificationMeta('lastProcessedSmsId');
  @override
  late final GeneratedColumn<int> lastProcessedSmsId = GeneratedColumn<int>(
      'last_processed_sms_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _lastProcessedSmsTimeMsMeta =
      const VerificationMeta('lastProcessedSmsTimeMs');
  @override
  late final GeneratedColumn<int> lastProcessedSmsTimeMs = GeneratedColumn<int>(
      'last_processed_sms_time_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _startedAtMsMeta =
      const VerificationMeta('startedAtMs');
  @override
  late final GeneratedColumn<int> startedAtMs = GeneratedColumn<int>(
      'started_at_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _completedAtMsMeta =
      const VerificationMeta('completedAtMs');
  @override
  late final GeneratedColumn<int> completedAtMs = GeneratedColumn<int>(
      'completed_at_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _currentBatchInfoMeta =
      const VerificationMeta('currentBatchInfo');
  @override
  late final GeneratedColumn<String> currentBatchInfo = GeneratedColumn<String>(
      'current_batch_info', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _lastErrorMeta =
      const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
      'last_error', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _scanWatermarkMsMeta =
      const VerificationMeta('scanWatermarkMs');
  @override
  late final GeneratedColumn<int> scanWatermarkMs = GeneratedColumn<int>(
      'scan_watermark_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _scanFloorMsMeta =
      const VerificationMeta('scanFloorMs');
  @override
  late final GeneratedColumn<int> scanFloorMs = GeneratedColumn<int>(
      'scan_floor_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _pausedUntilMsMeta =
      const VerificationMeta('pausedUntilMs');
  @override
  late final GeneratedColumn<int> pausedUntilMs = GeneratedColumn<int>(
      'paused_until_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        isRunning,
        isCompleted,
        totalCandidateSms,
        processedSms,
        extractedCount,
        filteredOutCount,
        failedCount,
        mergedCount,
        lastProcessedSmsId,
        lastProcessedSmsTimeMs,
        startedAtMs,
        completedAtMs,
        currentBatchInfo,
        lastError,
        scanWatermarkMs,
        scanFloorMs,
        pausedUntilMs
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'backfill_state';
  @override
  VerificationContext validateIntegrity(Insertable<BackfillStateRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('is_running')) {
      context.handle(_isRunningMeta,
          isRunning.isAcceptableOrUnknown(data['is_running']!, _isRunningMeta));
    }
    if (data.containsKey('is_completed')) {
      context.handle(
          _isCompletedMeta,
          isCompleted.isAcceptableOrUnknown(
              data['is_completed']!, _isCompletedMeta));
    }
    if (data.containsKey('total_candidate_sms')) {
      context.handle(
          _totalCandidateSmsMeta,
          totalCandidateSms.isAcceptableOrUnknown(
              data['total_candidate_sms']!, _totalCandidateSmsMeta));
    }
    if (data.containsKey('processed_sms')) {
      context.handle(
          _processedSmsMeta,
          processedSms.isAcceptableOrUnknown(
              data['processed_sms']!, _processedSmsMeta));
    }
    if (data.containsKey('extracted_count')) {
      context.handle(
          _extractedCountMeta,
          extractedCount.isAcceptableOrUnknown(
              data['extracted_count']!, _extractedCountMeta));
    }
    if (data.containsKey('filtered_out_count')) {
      context.handle(
          _filteredOutCountMeta,
          filteredOutCount.isAcceptableOrUnknown(
              data['filtered_out_count']!, _filteredOutCountMeta));
    }
    if (data.containsKey('failed_count')) {
      context.handle(
          _failedCountMeta,
          failedCount.isAcceptableOrUnknown(
              data['failed_count']!, _failedCountMeta));
    }
    if (data.containsKey('merged_count')) {
      context.handle(
          _mergedCountMeta,
          mergedCount.isAcceptableOrUnknown(
              data['merged_count']!, _mergedCountMeta));
    }
    if (data.containsKey('last_processed_sms_id')) {
      context.handle(
          _lastProcessedSmsIdMeta,
          lastProcessedSmsId.isAcceptableOrUnknown(
              data['last_processed_sms_id']!, _lastProcessedSmsIdMeta));
    }
    if (data.containsKey('last_processed_sms_time_ms')) {
      context.handle(
          _lastProcessedSmsTimeMsMeta,
          lastProcessedSmsTimeMs.isAcceptableOrUnknown(
              data['last_processed_sms_time_ms']!,
              _lastProcessedSmsTimeMsMeta));
    }
    if (data.containsKey('started_at_ms')) {
      context.handle(
          _startedAtMsMeta,
          startedAtMs.isAcceptableOrUnknown(
              data['started_at_ms']!, _startedAtMsMeta));
    }
    if (data.containsKey('completed_at_ms')) {
      context.handle(
          _completedAtMsMeta,
          completedAtMs.isAcceptableOrUnknown(
              data['completed_at_ms']!, _completedAtMsMeta));
    }
    if (data.containsKey('current_batch_info')) {
      context.handle(
          _currentBatchInfoMeta,
          currentBatchInfo.isAcceptableOrUnknown(
              data['current_batch_info']!, _currentBatchInfoMeta));
    }
    if (data.containsKey('last_error')) {
      context.handle(_lastErrorMeta,
          lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta));
    }
    if (data.containsKey('scan_watermark_ms')) {
      context.handle(
          _scanWatermarkMsMeta,
          scanWatermarkMs.isAcceptableOrUnknown(
              data['scan_watermark_ms']!, _scanWatermarkMsMeta));
    }
    if (data.containsKey('scan_floor_ms')) {
      context.handle(
          _scanFloorMsMeta,
          scanFloorMs.isAcceptableOrUnknown(
              data['scan_floor_ms']!, _scanFloorMsMeta));
    }
    if (data.containsKey('paused_until_ms')) {
      context.handle(
          _pausedUntilMsMeta,
          pausedUntilMs.isAcceptableOrUnknown(
              data['paused_until_ms']!, _pausedUntilMsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BackfillStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BackfillStateRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      isRunning: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_running'])!,
      isCompleted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_completed'])!,
      totalCandidateSms: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}total_candidate_sms'])!,
      processedSms: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}processed_sms'])!,
      extractedCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}extracted_count'])!,
      filteredOutCount: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}filtered_out_count'])!,
      failedCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}failed_count'])!,
      mergedCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}merged_count'])!,
      lastProcessedSmsId: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}last_processed_sms_id']),
      lastProcessedSmsTimeMs: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_processed_sms_time_ms']),
      startedAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}started_at_ms']),
      completedAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}completed_at_ms']),
      currentBatchInfo: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}current_batch_info']),
      lastError: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_error']),
      scanWatermarkMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}scan_watermark_ms']),
      scanFloorMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}scan_floor_ms']),
      pausedUntilMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}paused_until_ms']),
    );
  }

  @override
  $BackfillStatesTable createAlias(String alias) {
    return $BackfillStatesTable(attachedDatabase, alias);
  }
}

class BackfillStateRow extends DataClass
    implements Insertable<BackfillStateRow> {
  final int id;
  final bool isRunning;
  final bool isCompleted;
  final int totalCandidateSms;
  final int processedSms;
  final int extractedCount;
  final int filteredOutCount;
  final int failedCount;
  final int mergedCount;
  final int? lastProcessedSmsId;
  final int? lastProcessedSmsTimeMs;
  final int? startedAtMs;
  final int? completedAtMs;
  final String? currentBatchInfo;
  final String? lastError;
  final int? scanWatermarkMs;
  final int? scanFloorMs;
  final int? pausedUntilMs;
  const BackfillStateRow(
      {required this.id,
      required this.isRunning,
      required this.isCompleted,
      required this.totalCandidateSms,
      required this.processedSms,
      required this.extractedCount,
      required this.filteredOutCount,
      required this.failedCount,
      required this.mergedCount,
      this.lastProcessedSmsId,
      this.lastProcessedSmsTimeMs,
      this.startedAtMs,
      this.completedAtMs,
      this.currentBatchInfo,
      this.lastError,
      this.scanWatermarkMs,
      this.scanFloorMs,
      this.pausedUntilMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['is_running'] = Variable<bool>(isRunning);
    map['is_completed'] = Variable<bool>(isCompleted);
    map['total_candidate_sms'] = Variable<int>(totalCandidateSms);
    map['processed_sms'] = Variable<int>(processedSms);
    map['extracted_count'] = Variable<int>(extractedCount);
    map['filtered_out_count'] = Variable<int>(filteredOutCount);
    map['failed_count'] = Variable<int>(failedCount);
    map['merged_count'] = Variable<int>(mergedCount);
    if (!nullToAbsent || lastProcessedSmsId != null) {
      map['last_processed_sms_id'] = Variable<int>(lastProcessedSmsId);
    }
    if (!nullToAbsent || lastProcessedSmsTimeMs != null) {
      map['last_processed_sms_time_ms'] = Variable<int>(lastProcessedSmsTimeMs);
    }
    if (!nullToAbsent || startedAtMs != null) {
      map['started_at_ms'] = Variable<int>(startedAtMs);
    }
    if (!nullToAbsent || completedAtMs != null) {
      map['completed_at_ms'] = Variable<int>(completedAtMs);
    }
    if (!nullToAbsent || currentBatchInfo != null) {
      map['current_batch_info'] = Variable<String>(currentBatchInfo);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || scanWatermarkMs != null) {
      map['scan_watermark_ms'] = Variable<int>(scanWatermarkMs);
    }
    if (!nullToAbsent || scanFloorMs != null) {
      map['scan_floor_ms'] = Variable<int>(scanFloorMs);
    }
    if (!nullToAbsent || pausedUntilMs != null) {
      map['paused_until_ms'] = Variable<int>(pausedUntilMs);
    }
    return map;
  }

  BackfillStatesCompanion toCompanion(bool nullToAbsent) {
    return BackfillStatesCompanion(
      id: Value(id),
      isRunning: Value(isRunning),
      isCompleted: Value(isCompleted),
      totalCandidateSms: Value(totalCandidateSms),
      processedSms: Value(processedSms),
      extractedCount: Value(extractedCount),
      filteredOutCount: Value(filteredOutCount),
      failedCount: Value(failedCount),
      mergedCount: Value(mergedCount),
      lastProcessedSmsId: lastProcessedSmsId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastProcessedSmsId),
      lastProcessedSmsTimeMs: lastProcessedSmsTimeMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastProcessedSmsTimeMs),
      startedAtMs: startedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAtMs),
      completedAtMs: completedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAtMs),
      currentBatchInfo: currentBatchInfo == null && nullToAbsent
          ? const Value.absent()
          : Value(currentBatchInfo),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      scanWatermarkMs: scanWatermarkMs == null && nullToAbsent
          ? const Value.absent()
          : Value(scanWatermarkMs),
      scanFloorMs: scanFloorMs == null && nullToAbsent
          ? const Value.absent()
          : Value(scanFloorMs),
      pausedUntilMs: pausedUntilMs == null && nullToAbsent
          ? const Value.absent()
          : Value(pausedUntilMs),
    );
  }

  factory BackfillStateRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BackfillStateRow(
      id: serializer.fromJson<int>(json['id']),
      isRunning: serializer.fromJson<bool>(json['isRunning']),
      isCompleted: serializer.fromJson<bool>(json['isCompleted']),
      totalCandidateSms: serializer.fromJson<int>(json['totalCandidateSms']),
      processedSms: serializer.fromJson<int>(json['processedSms']),
      extractedCount: serializer.fromJson<int>(json['extractedCount']),
      filteredOutCount: serializer.fromJson<int>(json['filteredOutCount']),
      failedCount: serializer.fromJson<int>(json['failedCount']),
      mergedCount: serializer.fromJson<int>(json['mergedCount']),
      lastProcessedSmsId: serializer.fromJson<int?>(json['lastProcessedSmsId']),
      lastProcessedSmsTimeMs:
          serializer.fromJson<int?>(json['lastProcessedSmsTimeMs']),
      startedAtMs: serializer.fromJson<int?>(json['startedAtMs']),
      completedAtMs: serializer.fromJson<int?>(json['completedAtMs']),
      currentBatchInfo: serializer.fromJson<String?>(json['currentBatchInfo']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      scanWatermarkMs: serializer.fromJson<int?>(json['scanWatermarkMs']),
      scanFloorMs: serializer.fromJson<int?>(json['scanFloorMs']),
      pausedUntilMs: serializer.fromJson<int?>(json['pausedUntilMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'isRunning': serializer.toJson<bool>(isRunning),
      'isCompleted': serializer.toJson<bool>(isCompleted),
      'totalCandidateSms': serializer.toJson<int>(totalCandidateSms),
      'processedSms': serializer.toJson<int>(processedSms),
      'extractedCount': serializer.toJson<int>(extractedCount),
      'filteredOutCount': serializer.toJson<int>(filteredOutCount),
      'failedCount': serializer.toJson<int>(failedCount),
      'mergedCount': serializer.toJson<int>(mergedCount),
      'lastProcessedSmsId': serializer.toJson<int?>(lastProcessedSmsId),
      'lastProcessedSmsTimeMs': serializer.toJson<int?>(lastProcessedSmsTimeMs),
      'startedAtMs': serializer.toJson<int?>(startedAtMs),
      'completedAtMs': serializer.toJson<int?>(completedAtMs),
      'currentBatchInfo': serializer.toJson<String?>(currentBatchInfo),
      'lastError': serializer.toJson<String?>(lastError),
      'scanWatermarkMs': serializer.toJson<int?>(scanWatermarkMs),
      'scanFloorMs': serializer.toJson<int?>(scanFloorMs),
      'pausedUntilMs': serializer.toJson<int?>(pausedUntilMs),
    };
  }

  BackfillStateRow copyWith(
          {int? id,
          bool? isRunning,
          bool? isCompleted,
          int? totalCandidateSms,
          int? processedSms,
          int? extractedCount,
          int? filteredOutCount,
          int? failedCount,
          int? mergedCount,
          Value<int?> lastProcessedSmsId = const Value.absent(),
          Value<int?> lastProcessedSmsTimeMs = const Value.absent(),
          Value<int?> startedAtMs = const Value.absent(),
          Value<int?> completedAtMs = const Value.absent(),
          Value<String?> currentBatchInfo = const Value.absent(),
          Value<String?> lastError = const Value.absent(),
          Value<int?> scanWatermarkMs = const Value.absent(),
          Value<int?> scanFloorMs = const Value.absent(),
          Value<int?> pausedUntilMs = const Value.absent()}) =>
      BackfillStateRow(
        id: id ?? this.id,
        isRunning: isRunning ?? this.isRunning,
        isCompleted: isCompleted ?? this.isCompleted,
        totalCandidateSms: totalCandidateSms ?? this.totalCandidateSms,
        processedSms: processedSms ?? this.processedSms,
        extractedCount: extractedCount ?? this.extractedCount,
        filteredOutCount: filteredOutCount ?? this.filteredOutCount,
        failedCount: failedCount ?? this.failedCount,
        mergedCount: mergedCount ?? this.mergedCount,
        lastProcessedSmsId: lastProcessedSmsId.present
            ? lastProcessedSmsId.value
            : this.lastProcessedSmsId,
        lastProcessedSmsTimeMs: lastProcessedSmsTimeMs.present
            ? lastProcessedSmsTimeMs.value
            : this.lastProcessedSmsTimeMs,
        startedAtMs: startedAtMs.present ? startedAtMs.value : this.startedAtMs,
        completedAtMs:
            completedAtMs.present ? completedAtMs.value : this.completedAtMs,
        currentBatchInfo: currentBatchInfo.present
            ? currentBatchInfo.value
            : this.currentBatchInfo,
        lastError: lastError.present ? lastError.value : this.lastError,
        scanWatermarkMs: scanWatermarkMs.present
            ? scanWatermarkMs.value
            : this.scanWatermarkMs,
        scanFloorMs: scanFloorMs.present ? scanFloorMs.value : this.scanFloorMs,
        pausedUntilMs:
            pausedUntilMs.present ? pausedUntilMs.value : this.pausedUntilMs,
      );
  BackfillStateRow copyWithCompanion(BackfillStatesCompanion data) {
    return BackfillStateRow(
      id: data.id.present ? data.id.value : this.id,
      isRunning: data.isRunning.present ? data.isRunning.value : this.isRunning,
      isCompleted:
          data.isCompleted.present ? data.isCompleted.value : this.isCompleted,
      totalCandidateSms: data.totalCandidateSms.present
          ? data.totalCandidateSms.value
          : this.totalCandidateSms,
      processedSms: data.processedSms.present
          ? data.processedSms.value
          : this.processedSms,
      extractedCount: data.extractedCount.present
          ? data.extractedCount.value
          : this.extractedCount,
      filteredOutCount: data.filteredOutCount.present
          ? data.filteredOutCount.value
          : this.filteredOutCount,
      failedCount:
          data.failedCount.present ? data.failedCount.value : this.failedCount,
      mergedCount:
          data.mergedCount.present ? data.mergedCount.value : this.mergedCount,
      lastProcessedSmsId: data.lastProcessedSmsId.present
          ? data.lastProcessedSmsId.value
          : this.lastProcessedSmsId,
      lastProcessedSmsTimeMs: data.lastProcessedSmsTimeMs.present
          ? data.lastProcessedSmsTimeMs.value
          : this.lastProcessedSmsTimeMs,
      startedAtMs:
          data.startedAtMs.present ? data.startedAtMs.value : this.startedAtMs,
      completedAtMs: data.completedAtMs.present
          ? data.completedAtMs.value
          : this.completedAtMs,
      currentBatchInfo: data.currentBatchInfo.present
          ? data.currentBatchInfo.value
          : this.currentBatchInfo,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      scanWatermarkMs: data.scanWatermarkMs.present
          ? data.scanWatermarkMs.value
          : this.scanWatermarkMs,
      scanFloorMs:
          data.scanFloorMs.present ? data.scanFloorMs.value : this.scanFloorMs,
      pausedUntilMs: data.pausedUntilMs.present
          ? data.pausedUntilMs.value
          : this.pausedUntilMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BackfillStateRow(')
          ..write('id: $id, ')
          ..write('isRunning: $isRunning, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('totalCandidateSms: $totalCandidateSms, ')
          ..write('processedSms: $processedSms, ')
          ..write('extractedCount: $extractedCount, ')
          ..write('filteredOutCount: $filteredOutCount, ')
          ..write('failedCount: $failedCount, ')
          ..write('mergedCount: $mergedCount, ')
          ..write('lastProcessedSmsId: $lastProcessedSmsId, ')
          ..write('lastProcessedSmsTimeMs: $lastProcessedSmsTimeMs, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('completedAtMs: $completedAtMs, ')
          ..write('currentBatchInfo: $currentBatchInfo, ')
          ..write('lastError: $lastError, ')
          ..write('scanWatermarkMs: $scanWatermarkMs, ')
          ..write('scanFloorMs: $scanFloorMs, ')
          ..write('pausedUntilMs: $pausedUntilMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      isRunning,
      isCompleted,
      totalCandidateSms,
      processedSms,
      extractedCount,
      filteredOutCount,
      failedCount,
      mergedCount,
      lastProcessedSmsId,
      lastProcessedSmsTimeMs,
      startedAtMs,
      completedAtMs,
      currentBatchInfo,
      lastError,
      scanWatermarkMs,
      scanFloorMs,
      pausedUntilMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BackfillStateRow &&
          other.id == this.id &&
          other.isRunning == this.isRunning &&
          other.isCompleted == this.isCompleted &&
          other.totalCandidateSms == this.totalCandidateSms &&
          other.processedSms == this.processedSms &&
          other.extractedCount == this.extractedCount &&
          other.filteredOutCount == this.filteredOutCount &&
          other.failedCount == this.failedCount &&
          other.mergedCount == this.mergedCount &&
          other.lastProcessedSmsId == this.lastProcessedSmsId &&
          other.lastProcessedSmsTimeMs == this.lastProcessedSmsTimeMs &&
          other.startedAtMs == this.startedAtMs &&
          other.completedAtMs == this.completedAtMs &&
          other.currentBatchInfo == this.currentBatchInfo &&
          other.lastError == this.lastError &&
          other.scanWatermarkMs == this.scanWatermarkMs &&
          other.scanFloorMs == this.scanFloorMs &&
          other.pausedUntilMs == this.pausedUntilMs);
}

class BackfillStatesCompanion extends UpdateCompanion<BackfillStateRow> {
  final Value<int> id;
  final Value<bool> isRunning;
  final Value<bool> isCompleted;
  final Value<int> totalCandidateSms;
  final Value<int> processedSms;
  final Value<int> extractedCount;
  final Value<int> filteredOutCount;
  final Value<int> failedCount;
  final Value<int> mergedCount;
  final Value<int?> lastProcessedSmsId;
  final Value<int?> lastProcessedSmsTimeMs;
  final Value<int?> startedAtMs;
  final Value<int?> completedAtMs;
  final Value<String?> currentBatchInfo;
  final Value<String?> lastError;
  final Value<int?> scanWatermarkMs;
  final Value<int?> scanFloorMs;
  final Value<int?> pausedUntilMs;
  const BackfillStatesCompanion({
    this.id = const Value.absent(),
    this.isRunning = const Value.absent(),
    this.isCompleted = const Value.absent(),
    this.totalCandidateSms = const Value.absent(),
    this.processedSms = const Value.absent(),
    this.extractedCount = const Value.absent(),
    this.filteredOutCount = const Value.absent(),
    this.failedCount = const Value.absent(),
    this.mergedCount = const Value.absent(),
    this.lastProcessedSmsId = const Value.absent(),
    this.lastProcessedSmsTimeMs = const Value.absent(),
    this.startedAtMs = const Value.absent(),
    this.completedAtMs = const Value.absent(),
    this.currentBatchInfo = const Value.absent(),
    this.lastError = const Value.absent(),
    this.scanWatermarkMs = const Value.absent(),
    this.scanFloorMs = const Value.absent(),
    this.pausedUntilMs = const Value.absent(),
  });
  BackfillStatesCompanion.insert({
    this.id = const Value.absent(),
    this.isRunning = const Value.absent(),
    this.isCompleted = const Value.absent(),
    this.totalCandidateSms = const Value.absent(),
    this.processedSms = const Value.absent(),
    this.extractedCount = const Value.absent(),
    this.filteredOutCount = const Value.absent(),
    this.failedCount = const Value.absent(),
    this.mergedCount = const Value.absent(),
    this.lastProcessedSmsId = const Value.absent(),
    this.lastProcessedSmsTimeMs = const Value.absent(),
    this.startedAtMs = const Value.absent(),
    this.completedAtMs = const Value.absent(),
    this.currentBatchInfo = const Value.absent(),
    this.lastError = const Value.absent(),
    this.scanWatermarkMs = const Value.absent(),
    this.scanFloorMs = const Value.absent(),
    this.pausedUntilMs = const Value.absent(),
  });
  static Insertable<BackfillStateRow> custom({
    Expression<int>? id,
    Expression<bool>? isRunning,
    Expression<bool>? isCompleted,
    Expression<int>? totalCandidateSms,
    Expression<int>? processedSms,
    Expression<int>? extractedCount,
    Expression<int>? filteredOutCount,
    Expression<int>? failedCount,
    Expression<int>? mergedCount,
    Expression<int>? lastProcessedSmsId,
    Expression<int>? lastProcessedSmsTimeMs,
    Expression<int>? startedAtMs,
    Expression<int>? completedAtMs,
    Expression<String>? currentBatchInfo,
    Expression<String>? lastError,
    Expression<int>? scanWatermarkMs,
    Expression<int>? scanFloorMs,
    Expression<int>? pausedUntilMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (isRunning != null) 'is_running': isRunning,
      if (isCompleted != null) 'is_completed': isCompleted,
      if (totalCandidateSms != null) 'total_candidate_sms': totalCandidateSms,
      if (processedSms != null) 'processed_sms': processedSms,
      if (extractedCount != null) 'extracted_count': extractedCount,
      if (filteredOutCount != null) 'filtered_out_count': filteredOutCount,
      if (failedCount != null) 'failed_count': failedCount,
      if (mergedCount != null) 'merged_count': mergedCount,
      if (lastProcessedSmsId != null)
        'last_processed_sms_id': lastProcessedSmsId,
      if (lastProcessedSmsTimeMs != null)
        'last_processed_sms_time_ms': lastProcessedSmsTimeMs,
      if (startedAtMs != null) 'started_at_ms': startedAtMs,
      if (completedAtMs != null) 'completed_at_ms': completedAtMs,
      if (currentBatchInfo != null) 'current_batch_info': currentBatchInfo,
      if (lastError != null) 'last_error': lastError,
      if (scanWatermarkMs != null) 'scan_watermark_ms': scanWatermarkMs,
      if (scanFloorMs != null) 'scan_floor_ms': scanFloorMs,
      if (pausedUntilMs != null) 'paused_until_ms': pausedUntilMs,
    });
  }

  BackfillStatesCompanion copyWith(
      {Value<int>? id,
      Value<bool>? isRunning,
      Value<bool>? isCompleted,
      Value<int>? totalCandidateSms,
      Value<int>? processedSms,
      Value<int>? extractedCount,
      Value<int>? filteredOutCount,
      Value<int>? failedCount,
      Value<int>? mergedCount,
      Value<int?>? lastProcessedSmsId,
      Value<int?>? lastProcessedSmsTimeMs,
      Value<int?>? startedAtMs,
      Value<int?>? completedAtMs,
      Value<String?>? currentBatchInfo,
      Value<String?>? lastError,
      Value<int?>? scanWatermarkMs,
      Value<int?>? scanFloorMs,
      Value<int?>? pausedUntilMs}) {
    return BackfillStatesCompanion(
      id: id ?? this.id,
      isRunning: isRunning ?? this.isRunning,
      isCompleted: isCompleted ?? this.isCompleted,
      totalCandidateSms: totalCandidateSms ?? this.totalCandidateSms,
      processedSms: processedSms ?? this.processedSms,
      extractedCount: extractedCount ?? this.extractedCount,
      filteredOutCount: filteredOutCount ?? this.filteredOutCount,
      failedCount: failedCount ?? this.failedCount,
      mergedCount: mergedCount ?? this.mergedCount,
      lastProcessedSmsId: lastProcessedSmsId ?? this.lastProcessedSmsId,
      lastProcessedSmsTimeMs:
          lastProcessedSmsTimeMs ?? this.lastProcessedSmsTimeMs,
      startedAtMs: startedAtMs ?? this.startedAtMs,
      completedAtMs: completedAtMs ?? this.completedAtMs,
      currentBatchInfo: currentBatchInfo ?? this.currentBatchInfo,
      lastError: lastError ?? this.lastError,
      scanWatermarkMs: scanWatermarkMs ?? this.scanWatermarkMs,
      scanFloorMs: scanFloorMs ?? this.scanFloorMs,
      pausedUntilMs: pausedUntilMs ?? this.pausedUntilMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (isRunning.present) {
      map['is_running'] = Variable<bool>(isRunning.value);
    }
    if (isCompleted.present) {
      map['is_completed'] = Variable<bool>(isCompleted.value);
    }
    if (totalCandidateSms.present) {
      map['total_candidate_sms'] = Variable<int>(totalCandidateSms.value);
    }
    if (processedSms.present) {
      map['processed_sms'] = Variable<int>(processedSms.value);
    }
    if (extractedCount.present) {
      map['extracted_count'] = Variable<int>(extractedCount.value);
    }
    if (filteredOutCount.present) {
      map['filtered_out_count'] = Variable<int>(filteredOutCount.value);
    }
    if (failedCount.present) {
      map['failed_count'] = Variable<int>(failedCount.value);
    }
    if (mergedCount.present) {
      map['merged_count'] = Variable<int>(mergedCount.value);
    }
    if (lastProcessedSmsId.present) {
      map['last_processed_sms_id'] = Variable<int>(lastProcessedSmsId.value);
    }
    if (lastProcessedSmsTimeMs.present) {
      map['last_processed_sms_time_ms'] =
          Variable<int>(lastProcessedSmsTimeMs.value);
    }
    if (startedAtMs.present) {
      map['started_at_ms'] = Variable<int>(startedAtMs.value);
    }
    if (completedAtMs.present) {
      map['completed_at_ms'] = Variable<int>(completedAtMs.value);
    }
    if (currentBatchInfo.present) {
      map['current_batch_info'] = Variable<String>(currentBatchInfo.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (scanWatermarkMs.present) {
      map['scan_watermark_ms'] = Variable<int>(scanWatermarkMs.value);
    }
    if (scanFloorMs.present) {
      map['scan_floor_ms'] = Variable<int>(scanFloorMs.value);
    }
    if (pausedUntilMs.present) {
      map['paused_until_ms'] = Variable<int>(pausedUntilMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BackfillStatesCompanion(')
          ..write('id: $id, ')
          ..write('isRunning: $isRunning, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('totalCandidateSms: $totalCandidateSms, ')
          ..write('processedSms: $processedSms, ')
          ..write('extractedCount: $extractedCount, ')
          ..write('filteredOutCount: $filteredOutCount, ')
          ..write('failedCount: $failedCount, ')
          ..write('mergedCount: $mergedCount, ')
          ..write('lastProcessedSmsId: $lastProcessedSmsId, ')
          ..write('lastProcessedSmsTimeMs: $lastProcessedSmsTimeMs, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('completedAtMs: $completedAtMs, ')
          ..write('currentBatchInfo: $currentBatchInfo, ')
          ..write('lastError: $lastError, ')
          ..write('scanWatermarkMs: $scanWatermarkMs, ')
          ..write('scanFloorMs: $scanFloorMs, ')
          ..write('pausedUntilMs: $pausedUntilMs')
          ..write(')'))
        .toString();
  }
}

class $ScheduledMessagesTable extends ScheduledMessages
    with TableInfo<$ScheduledMessagesTable, ScheduledMessageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _threadIdMeta =
      const VerificationMeta('threadId');
  @override
  late final GeneratedColumn<int> threadId = GeneratedColumn<int>(
      'thread_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _addressMeta =
      const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
      'address', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _contactNameMeta =
      const VerificationMeta('contactName');
  @override
  late final GeneratedColumn<String> contactName = GeneratedColumn<String>(
      'contact_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'body', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _subscriptionIdMeta =
      const VerificationMeta('subscriptionId');
  @override
  late final GeneratedColumn<int> subscriptionId = GeneratedColumn<int>(
      'subscription_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _scheduledAtMsMeta =
      const VerificationMeta('scheduledAtMs');
  @override
  late final GeneratedColumn<int> scheduledAtMs = GeneratedColumn<int>(
      'scheduled_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMsMeta =
      const VerificationMeta('createdAtMs');
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
      'created_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        threadId,
        address,
        contactName,
        body,
        subscriptionId,
        scheduledAtMs,
        createdAtMs
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_messages';
  @override
  VerificationContext validateIntegrity(
      Insertable<ScheduledMessageRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('thread_id')) {
      context.handle(_threadIdMeta,
          threadId.isAcceptableOrUnknown(data['thread_id']!, _threadIdMeta));
    } else if (isInserting) {
      context.missing(_threadIdMeta);
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta,
          address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    if (data.containsKey('contact_name')) {
      context.handle(
          _contactNameMeta,
          contactName.isAcceptableOrUnknown(
              data['contact_name']!, _contactNameMeta));
    }
    if (data.containsKey('body')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('subscription_id')) {
      context.handle(
          _subscriptionIdMeta,
          subscriptionId.isAcceptableOrUnknown(
              data['subscription_id']!, _subscriptionIdMeta));
    }
    if (data.containsKey('scheduled_at_ms')) {
      context.handle(
          _scheduledAtMsMeta,
          scheduledAtMs.isAcceptableOrUnknown(
              data['scheduled_at_ms']!, _scheduledAtMsMeta));
    } else if (isInserting) {
      context.missing(_scheduledAtMsMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
          _createdAtMsMeta,
          createdAtMs.isAcceptableOrUnknown(
              data['created_at_ms']!, _createdAtMsMeta));
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduledMessageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledMessageRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      threadId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}thread_id'])!,
      address: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}address'])!,
      contactName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}contact_name']),
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body'])!,
      subscriptionId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}subscription_id']),
      scheduledAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}scheduled_at_ms'])!,
      createdAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at_ms'])!,
    );
  }

  @override
  $ScheduledMessagesTable createAlias(String alias) {
    return $ScheduledMessagesTable(attachedDatabase, alias);
  }
}

class ScheduledMessageRow extends DataClass
    implements Insertable<ScheduledMessageRow> {
  final int id;
  final int threadId;
  final String address;
  final String? contactName;
  final String body;
  final int? subscriptionId;
  final int scheduledAtMs;
  final int createdAtMs;
  const ScheduledMessageRow(
      {required this.id,
      required this.threadId,
      required this.address,
      this.contactName,
      required this.body,
      this.subscriptionId,
      required this.scheduledAtMs,
      required this.createdAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['thread_id'] = Variable<int>(threadId);
    map['address'] = Variable<String>(address);
    if (!nullToAbsent || contactName != null) {
      map['contact_name'] = Variable<String>(contactName);
    }
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || subscriptionId != null) {
      map['subscription_id'] = Variable<int>(subscriptionId);
    }
    map['scheduled_at_ms'] = Variable<int>(scheduledAtMs);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  ScheduledMessagesCompanion toCompanion(bool nullToAbsent) {
    return ScheduledMessagesCompanion(
      id: Value(id),
      threadId: Value(threadId),
      address: Value(address),
      contactName: contactName == null && nullToAbsent
          ? const Value.absent()
          : Value(contactName),
      body: Value(body),
      subscriptionId: subscriptionId == null && nullToAbsent
          ? const Value.absent()
          : Value(subscriptionId),
      scheduledAtMs: Value(scheduledAtMs),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory ScheduledMessageRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledMessageRow(
      id: serializer.fromJson<int>(json['id']),
      threadId: serializer.fromJson<int>(json['threadId']),
      address: serializer.fromJson<String>(json['address']),
      contactName: serializer.fromJson<String?>(json['contactName']),
      body: serializer.fromJson<String>(json['body']),
      subscriptionId: serializer.fromJson<int?>(json['subscriptionId']),
      scheduledAtMs: serializer.fromJson<int>(json['scheduledAtMs']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'threadId': serializer.toJson<int>(threadId),
      'address': serializer.toJson<String>(address),
      'contactName': serializer.toJson<String?>(contactName),
      'body': serializer.toJson<String>(body),
      'subscriptionId': serializer.toJson<int?>(subscriptionId),
      'scheduledAtMs': serializer.toJson<int>(scheduledAtMs),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  ScheduledMessageRow copyWith(
          {int? id,
          int? threadId,
          String? address,
          Value<String?> contactName = const Value.absent(),
          String? body,
          Value<int?> subscriptionId = const Value.absent(),
          int? scheduledAtMs,
          int? createdAtMs}) =>
      ScheduledMessageRow(
        id: id ?? this.id,
        threadId: threadId ?? this.threadId,
        address: address ?? this.address,
        contactName: contactName.present ? contactName.value : this.contactName,
        body: body ?? this.body,
        subscriptionId:
            subscriptionId.present ? subscriptionId.value : this.subscriptionId,
        scheduledAtMs: scheduledAtMs ?? this.scheduledAtMs,
        createdAtMs: createdAtMs ?? this.createdAtMs,
      );
  ScheduledMessageRow copyWithCompanion(ScheduledMessagesCompanion data) {
    return ScheduledMessageRow(
      id: data.id.present ? data.id.value : this.id,
      threadId: data.threadId.present ? data.threadId.value : this.threadId,
      address: data.address.present ? data.address.value : this.address,
      contactName:
          data.contactName.present ? data.contactName.value : this.contactName,
      body: data.body.present ? data.body.value : this.body,
      subscriptionId: data.subscriptionId.present
          ? data.subscriptionId.value
          : this.subscriptionId,
      scheduledAtMs: data.scheduledAtMs.present
          ? data.scheduledAtMs.value
          : this.scheduledAtMs,
      createdAtMs:
          data.createdAtMs.present ? data.createdAtMs.value : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledMessageRow(')
          ..write('id: $id, ')
          ..write('threadId: $threadId, ')
          ..write('address: $address, ')
          ..write('contactName: $contactName, ')
          ..write('body: $body, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('scheduledAtMs: $scheduledAtMs, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, threadId, address, contactName, body,
      subscriptionId, scheduledAtMs, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledMessageRow &&
          other.id == this.id &&
          other.threadId == this.threadId &&
          other.address == this.address &&
          other.contactName == this.contactName &&
          other.body == this.body &&
          other.subscriptionId == this.subscriptionId &&
          other.scheduledAtMs == this.scheduledAtMs &&
          other.createdAtMs == this.createdAtMs);
}

class ScheduledMessagesCompanion extends UpdateCompanion<ScheduledMessageRow> {
  final Value<int> id;
  final Value<int> threadId;
  final Value<String> address;
  final Value<String?> contactName;
  final Value<String> body;
  final Value<int?> subscriptionId;
  final Value<int> scheduledAtMs;
  final Value<int> createdAtMs;
  const ScheduledMessagesCompanion({
    this.id = const Value.absent(),
    this.threadId = const Value.absent(),
    this.address = const Value.absent(),
    this.contactName = const Value.absent(),
    this.body = const Value.absent(),
    this.subscriptionId = const Value.absent(),
    this.scheduledAtMs = const Value.absent(),
    this.createdAtMs = const Value.absent(),
  });
  ScheduledMessagesCompanion.insert({
    this.id = const Value.absent(),
    required int threadId,
    required String address,
    this.contactName = const Value.absent(),
    required String body,
    this.subscriptionId = const Value.absent(),
    required int scheduledAtMs,
    required int createdAtMs,
  })  : threadId = Value(threadId),
        address = Value(address),
        body = Value(body),
        scheduledAtMs = Value(scheduledAtMs),
        createdAtMs = Value(createdAtMs);
  static Insertable<ScheduledMessageRow> custom({
    Expression<int>? id,
    Expression<int>? threadId,
    Expression<String>? address,
    Expression<String>? contactName,
    Expression<String>? body,
    Expression<int>? subscriptionId,
    Expression<int>? scheduledAtMs,
    Expression<int>? createdAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (threadId != null) 'thread_id': threadId,
      if (address != null) 'address': address,
      if (contactName != null) 'contact_name': contactName,
      if (body != null) 'body': body,
      if (subscriptionId != null) 'subscription_id': subscriptionId,
      if (scheduledAtMs != null) 'scheduled_at_ms': scheduledAtMs,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
    });
  }

  ScheduledMessagesCompanion copyWith(
      {Value<int>? id,
      Value<int>? threadId,
      Value<String>? address,
      Value<String?>? contactName,
      Value<String>? body,
      Value<int?>? subscriptionId,
      Value<int>? scheduledAtMs,
      Value<int>? createdAtMs}) {
    return ScheduledMessagesCompanion(
      id: id ?? this.id,
      threadId: threadId ?? this.threadId,
      address: address ?? this.address,
      contactName: contactName ?? this.contactName,
      body: body ?? this.body,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      scheduledAtMs: scheduledAtMs ?? this.scheduledAtMs,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (threadId.present) {
      map['thread_id'] = Variable<int>(threadId.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (contactName.present) {
      map['contact_name'] = Variable<String>(contactName.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (subscriptionId.present) {
      map['subscription_id'] = Variable<int>(subscriptionId.value);
    }
    if (scheduledAtMs.present) {
      map['scheduled_at_ms'] = Variable<int>(scheduledAtMs.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledMessagesCompanion(')
          ..write('id: $id, ')
          ..write('threadId: $threadId, ')
          ..write('address: $address, ')
          ..write('contactName: $contactName, ')
          ..write('body: $body, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('scheduledAtMs: $scheduledAtMs, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ThreadMetasTable threadMetas = $ThreadMetasTable(this);
  late final $MessageMetasTable messageMetas = $MessageMetasTable(this);
  late final $LabelsTable labels = $LabelsTable(this);
  late final $BlockedSendersTable blockedSenders = $BlockedSendersTable(this);
  late final $MoneySmsRecordsTable moneySmsRecords =
      $MoneySmsRecordsTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $TransactionSourcesTable transactionSources =
      $TransactionSourcesTable(this);
  late final $MerchantsTable merchants = $MerchantsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $KnownSendersTable knownSenders = $KnownSendersTable(this);
  late final $BackfillStatesTable backfillStates = $BackfillStatesTable(this);
  late final $ScheduledMessagesTable scheduledMessages =
      $ScheduledMessagesTable(this);
  late final Index idxMessageMetaThread = Index('idx_message_meta_thread',
      'CREATE INDEX idx_message_meta_thread ON message_meta (thread_id)');
  late final Index idxMoneySmsStatus = Index('idx_money_sms_status',
      'CREATE INDEX idx_money_sms_status ON money_sms (status)');
  late final Index idxTransactionsRefId = Index('idx_transactions_ref_id',
      'CREATE INDEX idx_transactions_ref_id ON transactions (ref_id)');
  late final Index idxTransactionsAmountTime = Index(
      'idx_transactions_amount_time',
      'CREATE INDEX idx_transactions_amount_time ON transactions (amount_paise, txn_time)');
  late final Index idxTransactionSourcesSms = Index(
      'idx_transaction_sources_sms',
      'CREATE INDEX idx_transaction_sources_sms ON transaction_sources (sms_id)');
  late final Index idxScheduledMessagesDue = Index('idx_scheduled_messages_due',
      'CREATE INDEX idx_scheduled_messages_due ON scheduled_messages (scheduled_at_ms)');
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        threadMetas,
        messageMetas,
        labels,
        blockedSenders,
        moneySmsRecords,
        transactions,
        transactionSources,
        merchants,
        categories,
        knownSenders,
        backfillStates,
        scheduledMessages,
        idxMessageMetaThread,
        idxMoneySmsStatus,
        idxTransactionsRefId,
        idxTransactionsAmountTime,
        idxTransactionSourcesSms,
        idxScheduledMessagesDue
      ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('transactions',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('transaction_sources', kind: UpdateKind.delete),
            ],
          ),
        ],
      );
}

typedef $$ThreadMetasTableCreateCompanionBuilder = ThreadMetasCompanion
    Function({
  Value<int> threadId,
  Value<String> address,
  Value<String?> contactName,
  Value<String> snippet,
  Value<int> lastMessageAtMs,
  Value<int> unreadCount,
  Value<int> messageCount,
  Value<int?> subscriptionId,
  Value<String> primaryTab,
  Value<bool> isPinned,
  Value<bool> isArchived,
  Value<bool> isMuted,
  Value<String> labelIdsJson,
  Value<String?> lastOtpCode,
  required int updatedAtMs,
});
typedef $$ThreadMetasTableUpdateCompanionBuilder = ThreadMetasCompanion
    Function({
  Value<int> threadId,
  Value<String> address,
  Value<String?> contactName,
  Value<String> snippet,
  Value<int> lastMessageAtMs,
  Value<int> unreadCount,
  Value<int> messageCount,
  Value<int?> subscriptionId,
  Value<String> primaryTab,
  Value<bool> isPinned,
  Value<bool> isArchived,
  Value<bool> isMuted,
  Value<String> labelIdsJson,
  Value<String?> lastOtpCode,
  Value<int> updatedAtMs,
});

class $$ThreadMetasTableFilterComposer
    extends Composer<_$AppDatabase, $ThreadMetasTable> {
  $$ThreadMetasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get threadId => $composableBuilder(
      column: $table.threadId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contactName => $composableBuilder(
      column: $table.contactName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get snippet => $composableBuilder(
      column: $table.snippet, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastMessageAtMs => $composableBuilder(
      column: $table.lastMessageAtMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unreadCount => $composableBuilder(
      column: $table.unreadCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get messageCount => $composableBuilder(
      column: $table.messageCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get subscriptionId => $composableBuilder(
      column: $table.subscriptionId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get primaryTab => $composableBuilder(
      column: $table.primaryTab, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isPinned => $composableBuilder(
      column: $table.isPinned, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isMuted => $composableBuilder(
      column: $table.isMuted, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get labelIdsJson => $composableBuilder(
      column: $table.labelIdsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastOtpCode => $composableBuilder(
      column: $table.lastOtpCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnFilters(column));
}

class $$ThreadMetasTableOrderingComposer
    extends Composer<_$AppDatabase, $ThreadMetasTable> {
  $$ThreadMetasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get threadId => $composableBuilder(
      column: $table.threadId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contactName => $composableBuilder(
      column: $table.contactName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get snippet => $composableBuilder(
      column: $table.snippet, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastMessageAtMs => $composableBuilder(
      column: $table.lastMessageAtMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unreadCount => $composableBuilder(
      column: $table.unreadCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get messageCount => $composableBuilder(
      column: $table.messageCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get subscriptionId => $composableBuilder(
      column: $table.subscriptionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get primaryTab => $composableBuilder(
      column: $table.primaryTab, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isPinned => $composableBuilder(
      column: $table.isPinned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isMuted => $composableBuilder(
      column: $table.isMuted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get labelIdsJson => $composableBuilder(
      column: $table.labelIdsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastOtpCode => $composableBuilder(
      column: $table.lastOtpCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnOrderings(column));
}

class $$ThreadMetasTableAnnotationComposer
    extends Composer<_$AppDatabase, $ThreadMetasTable> {
  $$ThreadMetasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get threadId =>
      $composableBuilder(column: $table.threadId, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get contactName => $composableBuilder(
      column: $table.contactName, builder: (column) => column);

  GeneratedColumn<String> get snippet =>
      $composableBuilder(column: $table.snippet, builder: (column) => column);

  GeneratedColumn<int> get lastMessageAtMs => $composableBuilder(
      column: $table.lastMessageAtMs, builder: (column) => column);

  GeneratedColumn<int> get unreadCount => $composableBuilder(
      column: $table.unreadCount, builder: (column) => column);

  GeneratedColumn<int> get messageCount => $composableBuilder(
      column: $table.messageCount, builder: (column) => column);

  GeneratedColumn<int> get subscriptionId => $composableBuilder(
      column: $table.subscriptionId, builder: (column) => column);

  GeneratedColumn<String> get primaryTab => $composableBuilder(
      column: $table.primaryTab, builder: (column) => column);

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<bool> get isMuted =>
      $composableBuilder(column: $table.isMuted, builder: (column) => column);

  GeneratedColumn<String> get labelIdsJson => $composableBuilder(
      column: $table.labelIdsJson, builder: (column) => column);

  GeneratedColumn<String> get lastOtpCode => $composableBuilder(
      column: $table.lastOtpCode, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => column);
}

class $$ThreadMetasTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ThreadMetasTable,
    ThreadMetaRow,
    $$ThreadMetasTableFilterComposer,
    $$ThreadMetasTableOrderingComposer,
    $$ThreadMetasTableAnnotationComposer,
    $$ThreadMetasTableCreateCompanionBuilder,
    $$ThreadMetasTableUpdateCompanionBuilder,
    (
      ThreadMetaRow,
      BaseReferences<_$AppDatabase, $ThreadMetasTable, ThreadMetaRow>
    ),
    ThreadMetaRow,
    PrefetchHooks Function()> {
  $$ThreadMetasTableTableManager(_$AppDatabase db, $ThreadMetasTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ThreadMetasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ThreadMetasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ThreadMetasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> threadId = const Value.absent(),
            Value<String> address = const Value.absent(),
            Value<String?> contactName = const Value.absent(),
            Value<String> snippet = const Value.absent(),
            Value<int> lastMessageAtMs = const Value.absent(),
            Value<int> unreadCount = const Value.absent(),
            Value<int> messageCount = const Value.absent(),
            Value<int?> subscriptionId = const Value.absent(),
            Value<String> primaryTab = const Value.absent(),
            Value<bool> isPinned = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<bool> isMuted = const Value.absent(),
            Value<String> labelIdsJson = const Value.absent(),
            Value<String?> lastOtpCode = const Value.absent(),
            Value<int> updatedAtMs = const Value.absent(),
          }) =>
              ThreadMetasCompanion(
            threadId: threadId,
            address: address,
            contactName: contactName,
            snippet: snippet,
            lastMessageAtMs: lastMessageAtMs,
            unreadCount: unreadCount,
            messageCount: messageCount,
            subscriptionId: subscriptionId,
            primaryTab: primaryTab,
            isPinned: isPinned,
            isArchived: isArchived,
            isMuted: isMuted,
            labelIdsJson: labelIdsJson,
            lastOtpCode: lastOtpCode,
            updatedAtMs: updatedAtMs,
          ),
          createCompanionCallback: ({
            Value<int> threadId = const Value.absent(),
            Value<String> address = const Value.absent(),
            Value<String?> contactName = const Value.absent(),
            Value<String> snippet = const Value.absent(),
            Value<int> lastMessageAtMs = const Value.absent(),
            Value<int> unreadCount = const Value.absent(),
            Value<int> messageCount = const Value.absent(),
            Value<int?> subscriptionId = const Value.absent(),
            Value<String> primaryTab = const Value.absent(),
            Value<bool> isPinned = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<bool> isMuted = const Value.absent(),
            Value<String> labelIdsJson = const Value.absent(),
            Value<String?> lastOtpCode = const Value.absent(),
            required int updatedAtMs,
          }) =>
              ThreadMetasCompanion.insert(
            threadId: threadId,
            address: address,
            contactName: contactName,
            snippet: snippet,
            lastMessageAtMs: lastMessageAtMs,
            unreadCount: unreadCount,
            messageCount: messageCount,
            subscriptionId: subscriptionId,
            primaryTab: primaryTab,
            isPinned: isPinned,
            isArchived: isArchived,
            isMuted: isMuted,
            labelIdsJson: labelIdsJson,
            lastOtpCode: lastOtpCode,
            updatedAtMs: updatedAtMs,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ThreadMetasTable, ThreadMetaRow>(table),
                    BaseReferences<_$AppDatabase, $ThreadMetasTable,
                        ThreadMetaRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ThreadMetasTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ThreadMetasTable,
    ThreadMetaRow,
    $$ThreadMetasTableFilterComposer,
    $$ThreadMetasTableOrderingComposer,
    $$ThreadMetasTableAnnotationComposer,
    $$ThreadMetasTableCreateCompanionBuilder,
    $$ThreadMetasTableUpdateCompanionBuilder,
    (
      ThreadMetaRow,
      BaseReferences<_$AppDatabase, $ThreadMetasTable, ThreadMetaRow>
    ),
    ThreadMetaRow,
    PrefetchHooks Function()>;
typedef $$MessageMetasTableCreateCompanionBuilder = MessageMetasCompanion
    Function({
  Value<int> smsId,
  required int threadId,
  required String sender,
  Value<String> tab,
  Value<String?> otpCode,
  Value<bool> isStarred,
  Value<String> labelIdsJson,
  Value<int?> scheduledAtMs,
  required int updatedAtMs,
});
typedef $$MessageMetasTableUpdateCompanionBuilder = MessageMetasCompanion
    Function({
  Value<int> smsId,
  Value<int> threadId,
  Value<String> sender,
  Value<String> tab,
  Value<String?> otpCode,
  Value<bool> isStarred,
  Value<String> labelIdsJson,
  Value<int?> scheduledAtMs,
  Value<int> updatedAtMs,
});

class $$MessageMetasTableFilterComposer
    extends Composer<_$AppDatabase, $MessageMetasTable> {
  $$MessageMetasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get smsId => $composableBuilder(
      column: $table.smsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get threadId => $composableBuilder(
      column: $table.threadId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sender => $composableBuilder(
      column: $table.sender, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tab => $composableBuilder(
      column: $table.tab, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get otpCode => $composableBuilder(
      column: $table.otpCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isStarred => $composableBuilder(
      column: $table.isStarred, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get labelIdsJson => $composableBuilder(
      column: $table.labelIdsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get scheduledAtMs => $composableBuilder(
      column: $table.scheduledAtMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnFilters(column));
}

class $$MessageMetasTableOrderingComposer
    extends Composer<_$AppDatabase, $MessageMetasTable> {
  $$MessageMetasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get smsId => $composableBuilder(
      column: $table.smsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get threadId => $composableBuilder(
      column: $table.threadId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sender => $composableBuilder(
      column: $table.sender, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tab => $composableBuilder(
      column: $table.tab, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get otpCode => $composableBuilder(
      column: $table.otpCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isStarred => $composableBuilder(
      column: $table.isStarred, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get labelIdsJson => $composableBuilder(
      column: $table.labelIdsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get scheduledAtMs => $composableBuilder(
      column: $table.scheduledAtMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnOrderings(column));
}

class $$MessageMetasTableAnnotationComposer
    extends Composer<_$AppDatabase, $MessageMetasTable> {
  $$MessageMetasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get smsId =>
      $composableBuilder(column: $table.smsId, builder: (column) => column);

  GeneratedColumn<int> get threadId =>
      $composableBuilder(column: $table.threadId, builder: (column) => column);

  GeneratedColumn<String> get sender =>
      $composableBuilder(column: $table.sender, builder: (column) => column);

  GeneratedColumn<String> get tab =>
      $composableBuilder(column: $table.tab, builder: (column) => column);

  GeneratedColumn<String> get otpCode =>
      $composableBuilder(column: $table.otpCode, builder: (column) => column);

  GeneratedColumn<bool> get isStarred =>
      $composableBuilder(column: $table.isStarred, builder: (column) => column);

  GeneratedColumn<String> get labelIdsJson => $composableBuilder(
      column: $table.labelIdsJson, builder: (column) => column);

  GeneratedColumn<int> get scheduledAtMs => $composableBuilder(
      column: $table.scheduledAtMs, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => column);
}

class $$MessageMetasTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MessageMetasTable,
    MessageMetaRow,
    $$MessageMetasTableFilterComposer,
    $$MessageMetasTableOrderingComposer,
    $$MessageMetasTableAnnotationComposer,
    $$MessageMetasTableCreateCompanionBuilder,
    $$MessageMetasTableUpdateCompanionBuilder,
    (
      MessageMetaRow,
      BaseReferences<_$AppDatabase, $MessageMetasTable, MessageMetaRow>
    ),
    MessageMetaRow,
    PrefetchHooks Function()> {
  $$MessageMetasTableTableManager(_$AppDatabase db, $MessageMetasTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessageMetasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessageMetasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessageMetasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> smsId = const Value.absent(),
            Value<int> threadId = const Value.absent(),
            Value<String> sender = const Value.absent(),
            Value<String> tab = const Value.absent(),
            Value<String?> otpCode = const Value.absent(),
            Value<bool> isStarred = const Value.absent(),
            Value<String> labelIdsJson = const Value.absent(),
            Value<int?> scheduledAtMs = const Value.absent(),
            Value<int> updatedAtMs = const Value.absent(),
          }) =>
              MessageMetasCompanion(
            smsId: smsId,
            threadId: threadId,
            sender: sender,
            tab: tab,
            otpCode: otpCode,
            isStarred: isStarred,
            labelIdsJson: labelIdsJson,
            scheduledAtMs: scheduledAtMs,
            updatedAtMs: updatedAtMs,
          ),
          createCompanionCallback: ({
            Value<int> smsId = const Value.absent(),
            required int threadId,
            required String sender,
            Value<String> tab = const Value.absent(),
            Value<String?> otpCode = const Value.absent(),
            Value<bool> isStarred = const Value.absent(),
            Value<String> labelIdsJson = const Value.absent(),
            Value<int?> scheduledAtMs = const Value.absent(),
            required int updatedAtMs,
          }) =>
              MessageMetasCompanion.insert(
            smsId: smsId,
            threadId: threadId,
            sender: sender,
            tab: tab,
            otpCode: otpCode,
            isStarred: isStarred,
            labelIdsJson: labelIdsJson,
            scheduledAtMs: scheduledAtMs,
            updatedAtMs: updatedAtMs,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$MessageMetasTable, MessageMetaRow>(table),
                    BaseReferences<_$AppDatabase, $MessageMetasTable,
                        MessageMetaRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MessageMetasTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MessageMetasTable,
    MessageMetaRow,
    $$MessageMetasTableFilterComposer,
    $$MessageMetasTableOrderingComposer,
    $$MessageMetasTableAnnotationComposer,
    $$MessageMetasTableCreateCompanionBuilder,
    $$MessageMetasTableUpdateCompanionBuilder,
    (
      MessageMetaRow,
      BaseReferences<_$AppDatabase, $MessageMetasTable, MessageMetaRow>
    ),
    MessageMetaRow,
    PrefetchHooks Function()>;
typedef $$LabelsTableCreateCompanionBuilder = LabelsCompanion Function({
  required String id,
  required String name,
  required int colorValue,
  Value<String?> iconName,
  required int createdAtMs,
  Value<int> rowid,
});
typedef $$LabelsTableUpdateCompanionBuilder = LabelsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> colorValue,
  Value<String?> iconName,
  Value<int> createdAtMs,
  Value<int> rowid,
});

class $$LabelsTableFilterComposer
    extends Composer<_$AppDatabase, $LabelsTable> {
  $$LabelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get iconName => $composableBuilder(
      column: $table.iconName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnFilters(column));
}

class $$LabelsTableOrderingComposer
    extends Composer<_$AppDatabase, $LabelsTable> {
  $$LabelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get iconName => $composableBuilder(
      column: $table.iconName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnOrderings(column));
}

class $$LabelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LabelsTable> {
  $$LabelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<String> get iconName =>
      $composableBuilder(column: $table.iconName, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => column);
}

class $$LabelsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LabelsTable,
    LabelRow,
    $$LabelsTableFilterComposer,
    $$LabelsTableOrderingComposer,
    $$LabelsTableAnnotationComposer,
    $$LabelsTableCreateCompanionBuilder,
    $$LabelsTableUpdateCompanionBuilder,
    (LabelRow, BaseReferences<_$AppDatabase, $LabelsTable, LabelRow>),
    LabelRow,
    PrefetchHooks Function()> {
  $$LabelsTableTableManager(_$AppDatabase db, $LabelsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LabelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LabelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LabelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<String?> iconName = const Value.absent(),
            Value<int> createdAtMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LabelsCompanion(
            id: id,
            name: name,
            colorValue: colorValue,
            iconName: iconName,
            createdAtMs: createdAtMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            required int colorValue,
            Value<String?> iconName = const Value.absent(),
            required int createdAtMs,
            Value<int> rowid = const Value.absent(),
          }) =>
              LabelsCompanion.insert(
            id: id,
            name: name,
            colorValue: colorValue,
            iconName: iconName,
            createdAtMs: createdAtMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LabelsTable, LabelRow>(table),
                    BaseReferences<_$AppDatabase, $LabelsTable, LabelRow>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LabelsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $LabelsTable,
    LabelRow,
    $$LabelsTableFilterComposer,
    $$LabelsTableOrderingComposer,
    $$LabelsTableAnnotationComposer,
    $$LabelsTableCreateCompanionBuilder,
    $$LabelsTableUpdateCompanionBuilder,
    (LabelRow, BaseReferences<_$AppDatabase, $LabelsTable, LabelRow>),
    LabelRow,
    PrefetchHooks Function()>;
typedef $$BlockedSendersTableCreateCompanionBuilder = BlockedSendersCompanion
    Function({
  required String id,
  required String pattern,
  Value<String> matchType,
  Value<String?> reason,
  required int createdAtMs,
  Value<int> rowid,
});
typedef $$BlockedSendersTableUpdateCompanionBuilder = BlockedSendersCompanion
    Function({
  Value<String> id,
  Value<String> pattern,
  Value<String> matchType,
  Value<String?> reason,
  Value<int> createdAtMs,
  Value<int> rowid,
});

class $$BlockedSendersTableFilterComposer
    extends Composer<_$AppDatabase, $BlockedSendersTable> {
  $$BlockedSendersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pattern => $composableBuilder(
      column: $table.pattern, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get matchType => $composableBuilder(
      column: $table.matchType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reason => $composableBuilder(
      column: $table.reason, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnFilters(column));
}

class $$BlockedSendersTableOrderingComposer
    extends Composer<_$AppDatabase, $BlockedSendersTable> {
  $$BlockedSendersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pattern => $composableBuilder(
      column: $table.pattern, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get matchType => $composableBuilder(
      column: $table.matchType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason => $composableBuilder(
      column: $table.reason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnOrderings(column));
}

class $$BlockedSendersTableAnnotationComposer
    extends Composer<_$AppDatabase, $BlockedSendersTable> {
  $$BlockedSendersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => column);

  GeneratedColumn<String> get matchType =>
      $composableBuilder(column: $table.matchType, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => column);
}

class $$BlockedSendersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BlockedSendersTable,
    BlockedSenderRow,
    $$BlockedSendersTableFilterComposer,
    $$BlockedSendersTableOrderingComposer,
    $$BlockedSendersTableAnnotationComposer,
    $$BlockedSendersTableCreateCompanionBuilder,
    $$BlockedSendersTableUpdateCompanionBuilder,
    (
      BlockedSenderRow,
      BaseReferences<_$AppDatabase, $BlockedSendersTable, BlockedSenderRow>
    ),
    BlockedSenderRow,
    PrefetchHooks Function()> {
  $$BlockedSendersTableTableManager(
      _$AppDatabase db, $BlockedSendersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BlockedSendersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BlockedSendersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BlockedSendersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> pattern = const Value.absent(),
            Value<String> matchType = const Value.absent(),
            Value<String?> reason = const Value.absent(),
            Value<int> createdAtMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BlockedSendersCompanion(
            id: id,
            pattern: pattern,
            matchType: matchType,
            reason: reason,
            createdAtMs: createdAtMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String pattern,
            Value<String> matchType = const Value.absent(),
            Value<String?> reason = const Value.absent(),
            required int createdAtMs,
            Value<int> rowid = const Value.absent(),
          }) =>
              BlockedSendersCompanion.insert(
            id: id,
            pattern: pattern,
            matchType: matchType,
            reason: reason,
            createdAtMs: createdAtMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$BlockedSendersTable, BlockedSenderRow>(table),
                    BaseReferences<_$AppDatabase, $BlockedSendersTable,
                        BlockedSenderRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$BlockedSendersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BlockedSendersTable,
    BlockedSenderRow,
    $$BlockedSendersTableFilterComposer,
    $$BlockedSendersTableOrderingComposer,
    $$BlockedSendersTableAnnotationComposer,
    $$BlockedSendersTableCreateCompanionBuilder,
    $$BlockedSendersTableUpdateCompanionBuilder,
    (
      BlockedSenderRow,
      BaseReferences<_$AppDatabase, $BlockedSendersTable, BlockedSenderRow>
    ),
    BlockedSenderRow,
    PrefetchHooks Function()>;
typedef $$MoneySmsRecordsTableCreateCompanionBuilder = MoneySmsRecordsCompanion
    Function({
  Value<int> smsId,
  required int threadId,
  required String sender,
  required String body,
  required int smsTimeMs,
  required String status,
  Value<String?> dropReason,
  Value<bool> manuallyIncluded,
  Value<String?> errorMessage,
  Value<String?> extractedTransactionId,
  Value<int> attemptCount,
  Value<int?> cloudSyncedAtMs,
  required int createdAtMs,
  required int updatedAtMs,
});
typedef $$MoneySmsRecordsTableUpdateCompanionBuilder = MoneySmsRecordsCompanion
    Function({
  Value<int> smsId,
  Value<int> threadId,
  Value<String> sender,
  Value<String> body,
  Value<int> smsTimeMs,
  Value<String> status,
  Value<String?> dropReason,
  Value<bool> manuallyIncluded,
  Value<String?> errorMessage,
  Value<String?> extractedTransactionId,
  Value<int> attemptCount,
  Value<int?> cloudSyncedAtMs,
  Value<int> createdAtMs,
  Value<int> updatedAtMs,
});

class $$MoneySmsRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $MoneySmsRecordsTable> {
  $$MoneySmsRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get smsId => $composableBuilder(
      column: $table.smsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get threadId => $composableBuilder(
      column: $table.threadId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sender => $composableBuilder(
      column: $table.sender, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get smsTimeMs => $composableBuilder(
      column: $table.smsTimeMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dropReason => $composableBuilder(
      column: $table.dropReason, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get manuallyIncluded => $composableBuilder(
      column: $table.manuallyIncluded,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get errorMessage => $composableBuilder(
      column: $table.errorMessage, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get extractedTransactionId => $composableBuilder(
      column: $table.extractedTransactionId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get attemptCount => $composableBuilder(
      column: $table.attemptCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cloudSyncedAtMs => $composableBuilder(
      column: $table.cloudSyncedAtMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnFilters(column));
}

class $$MoneySmsRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $MoneySmsRecordsTable> {
  $$MoneySmsRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get smsId => $composableBuilder(
      column: $table.smsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get threadId => $composableBuilder(
      column: $table.threadId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sender => $composableBuilder(
      column: $table.sender, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get smsTimeMs => $composableBuilder(
      column: $table.smsTimeMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dropReason => $composableBuilder(
      column: $table.dropReason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get manuallyIncluded => $composableBuilder(
      column: $table.manuallyIncluded,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get errorMessage => $composableBuilder(
      column: $table.errorMessage,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get extractedTransactionId => $composableBuilder(
      column: $table.extractedTransactionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get attemptCount => $composableBuilder(
      column: $table.attemptCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cloudSyncedAtMs => $composableBuilder(
      column: $table.cloudSyncedAtMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnOrderings(column));
}

class $$MoneySmsRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MoneySmsRecordsTable> {
  $$MoneySmsRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get smsId =>
      $composableBuilder(column: $table.smsId, builder: (column) => column);

  GeneratedColumn<int> get threadId =>
      $composableBuilder(column: $table.threadId, builder: (column) => column);

  GeneratedColumn<String> get sender =>
      $composableBuilder(column: $table.sender, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get smsTimeMs =>
      $composableBuilder(column: $table.smsTimeMs, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get dropReason => $composableBuilder(
      column: $table.dropReason, builder: (column) => column);

  GeneratedColumn<bool> get manuallyIncluded => $composableBuilder(
      column: $table.manuallyIncluded, builder: (column) => column);

  GeneratedColumn<String> get errorMessage => $composableBuilder(
      column: $table.errorMessage, builder: (column) => column);

  GeneratedColumn<String> get extractedTransactionId => $composableBuilder(
      column: $table.extractedTransactionId, builder: (column) => column);

  GeneratedColumn<int> get attemptCount => $composableBuilder(
      column: $table.attemptCount, builder: (column) => column);

  GeneratedColumn<int> get cloudSyncedAtMs => $composableBuilder(
      column: $table.cloudSyncedAtMs, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => column);
}

class $$MoneySmsRecordsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MoneySmsRecordsTable,
    MoneySmsRow,
    $$MoneySmsRecordsTableFilterComposer,
    $$MoneySmsRecordsTableOrderingComposer,
    $$MoneySmsRecordsTableAnnotationComposer,
    $$MoneySmsRecordsTableCreateCompanionBuilder,
    $$MoneySmsRecordsTableUpdateCompanionBuilder,
    (
      MoneySmsRow,
      BaseReferences<_$AppDatabase, $MoneySmsRecordsTable, MoneySmsRow>
    ),
    MoneySmsRow,
    PrefetchHooks Function()> {
  $$MoneySmsRecordsTableTableManager(
      _$AppDatabase db, $MoneySmsRecordsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MoneySmsRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MoneySmsRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MoneySmsRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> smsId = const Value.absent(),
            Value<int> threadId = const Value.absent(),
            Value<String> sender = const Value.absent(),
            Value<String> body = const Value.absent(),
            Value<int> smsTimeMs = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> dropReason = const Value.absent(),
            Value<bool> manuallyIncluded = const Value.absent(),
            Value<String?> errorMessage = const Value.absent(),
            Value<String?> extractedTransactionId = const Value.absent(),
            Value<int> attemptCount = const Value.absent(),
            Value<int?> cloudSyncedAtMs = const Value.absent(),
            Value<int> createdAtMs = const Value.absent(),
            Value<int> updatedAtMs = const Value.absent(),
          }) =>
              MoneySmsRecordsCompanion(
            smsId: smsId,
            threadId: threadId,
            sender: sender,
            body: body,
            smsTimeMs: smsTimeMs,
            status: status,
            dropReason: dropReason,
            manuallyIncluded: manuallyIncluded,
            errorMessage: errorMessage,
            extractedTransactionId: extractedTransactionId,
            attemptCount: attemptCount,
            cloudSyncedAtMs: cloudSyncedAtMs,
            createdAtMs: createdAtMs,
            updatedAtMs: updatedAtMs,
          ),
          createCompanionCallback: ({
            Value<int> smsId = const Value.absent(),
            required int threadId,
            required String sender,
            required String body,
            required int smsTimeMs,
            required String status,
            Value<String?> dropReason = const Value.absent(),
            Value<bool> manuallyIncluded = const Value.absent(),
            Value<String?> errorMessage = const Value.absent(),
            Value<String?> extractedTransactionId = const Value.absent(),
            Value<int> attemptCount = const Value.absent(),
            Value<int?> cloudSyncedAtMs = const Value.absent(),
            required int createdAtMs,
            required int updatedAtMs,
          }) =>
              MoneySmsRecordsCompanion.insert(
            smsId: smsId,
            threadId: threadId,
            sender: sender,
            body: body,
            smsTimeMs: smsTimeMs,
            status: status,
            dropReason: dropReason,
            manuallyIncluded: manuallyIncluded,
            errorMessage: errorMessage,
            extractedTransactionId: extractedTransactionId,
            attemptCount: attemptCount,
            cloudSyncedAtMs: cloudSyncedAtMs,
            createdAtMs: createdAtMs,
            updatedAtMs: updatedAtMs,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$MoneySmsRecordsTable, MoneySmsRow>(table),
                    BaseReferences<_$AppDatabase, $MoneySmsRecordsTable,
                        MoneySmsRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MoneySmsRecordsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MoneySmsRecordsTable,
    MoneySmsRow,
    $$MoneySmsRecordsTableFilterComposer,
    $$MoneySmsRecordsTableOrderingComposer,
    $$MoneySmsRecordsTableAnnotationComposer,
    $$MoneySmsRecordsTableCreateCompanionBuilder,
    $$MoneySmsRecordsTableUpdateCompanionBuilder,
    (
      MoneySmsRow,
      BaseReferences<_$AppDatabase, $MoneySmsRecordsTable, MoneySmsRow>
    ),
    MoneySmsRow,
    PrefetchHooks Function()>;
typedef $$TransactionsTableCreateCompanionBuilder = TransactionsCompanion
    Function({
  required String id,
  required String kind,
  required String direction,
  required int amountPaise,
  Value<String> currency,
  Value<String> instrument,
  Value<String?> accountLast4,
  Value<String?> bankName,
  Value<String?> merchantId,
  Value<String?> merchantRaw,
  Value<String?> merchantDisplay,
  Value<String?> counterparty,
  Value<String> categoryId,
  Value<String?> refId,
  required int txnTime,
  Value<int?> balanceAfterPaise,
  Value<int> confidenceMilli,
  Value<String?> notes,
  Value<bool> isUserEdited,
  Value<bool> isVerified,
  required int createdAtMs,
  required int updatedAtMs,
  Value<int> rowid,
});
typedef $$TransactionsTableUpdateCompanionBuilder = TransactionsCompanion
    Function({
  Value<String> id,
  Value<String> kind,
  Value<String> direction,
  Value<int> amountPaise,
  Value<String> currency,
  Value<String> instrument,
  Value<String?> accountLast4,
  Value<String?> bankName,
  Value<String?> merchantId,
  Value<String?> merchantRaw,
  Value<String?> merchantDisplay,
  Value<String?> counterparty,
  Value<String> categoryId,
  Value<String?> refId,
  Value<int> txnTime,
  Value<int?> balanceAfterPaise,
  Value<int> confidenceMilli,
  Value<String?> notes,
  Value<bool> isUserEdited,
  Value<bool> isVerified,
  Value<int> createdAtMs,
  Value<int> updatedAtMs,
  Value<int> rowid,
});

final class $$TransactionsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionsTable, TransactionRow> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionSourcesTable,
      List<TransactionSourceRow>> _transactionSourcesRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.transactionSources,
          aliasName: 'transactions__id__transaction_sources__transaction_id');

  $$TransactionSourcesTableProcessedTableManager get transactionSourcesRefs {
    final manager = $$TransactionSourcesTableTableManager(
            $_db, $_db.transactionSources)
        .filter(
            (f) => f.transactionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_transactionSourcesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get direction => $composableBuilder(
      column: $table.direction, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountPaise => $composableBuilder(
      column: $table.amountPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get instrument => $composableBuilder(
      column: $table.instrument, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountLast4 => $composableBuilder(
      column: $table.accountLast4, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bankName => $composableBuilder(
      column: $table.bankName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get merchantId => $composableBuilder(
      column: $table.merchantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get merchantRaw => $composableBuilder(
      column: $table.merchantRaw, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get merchantDisplay => $composableBuilder(
      column: $table.merchantDisplay,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get counterparty => $composableBuilder(
      column: $table.counterparty, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get refId => $composableBuilder(
      column: $table.refId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get txnTime => $composableBuilder(
      column: $table.txnTime, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get balanceAfterPaise => $composableBuilder(
      column: $table.balanceAfterPaise,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get confidenceMilli => $composableBuilder(
      column: $table.confidenceMilli,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isUserEdited => $composableBuilder(
      column: $table.isUserEdited, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isVerified => $composableBuilder(
      column: $table.isVerified, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnFilters(column));

  Expression<bool> transactionSourcesRefs(
      Expression<bool> Function($$TransactionSourcesTableFilterComposer f) f) {
    final $$TransactionSourcesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.transactionSources,
        getReferencedColumn: (t) => t.transactionId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TransactionSourcesTableFilterComposer(
              $db: $db,
              $table: $db.transactionSources,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get direction => $composableBuilder(
      column: $table.direction, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountPaise => $composableBuilder(
      column: $table.amountPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get instrument => $composableBuilder(
      column: $table.instrument, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountLast4 => $composableBuilder(
      column: $table.accountLast4,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bankName => $composableBuilder(
      column: $table.bankName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get merchantId => $composableBuilder(
      column: $table.merchantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get merchantRaw => $composableBuilder(
      column: $table.merchantRaw, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get merchantDisplay => $composableBuilder(
      column: $table.merchantDisplay,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get counterparty => $composableBuilder(
      column: $table.counterparty,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get refId => $composableBuilder(
      column: $table.refId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get txnTime => $composableBuilder(
      column: $table.txnTime, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get balanceAfterPaise => $composableBuilder(
      column: $table.balanceAfterPaise,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get confidenceMilli => $composableBuilder(
      column: $table.confidenceMilli,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isUserEdited => $composableBuilder(
      column: $table.isUserEdited,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isVerified => $composableBuilder(
      column: $table.isVerified, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnOrderings(column));
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
      column: $table.amountPaise, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get instrument => $composableBuilder(
      column: $table.instrument, builder: (column) => column);

  GeneratedColumn<String> get accountLast4 => $composableBuilder(
      column: $table.accountLast4, builder: (column) => column);

  GeneratedColumn<String> get bankName =>
      $composableBuilder(column: $table.bankName, builder: (column) => column);

  GeneratedColumn<String> get merchantId => $composableBuilder(
      column: $table.merchantId, builder: (column) => column);

  GeneratedColumn<String> get merchantRaw => $composableBuilder(
      column: $table.merchantRaw, builder: (column) => column);

  GeneratedColumn<String> get merchantDisplay => $composableBuilder(
      column: $table.merchantDisplay, builder: (column) => column);

  GeneratedColumn<String> get counterparty => $composableBuilder(
      column: $table.counterparty, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get refId =>
      $composableBuilder(column: $table.refId, builder: (column) => column);

  GeneratedColumn<int> get txnTime =>
      $composableBuilder(column: $table.txnTime, builder: (column) => column);

  GeneratedColumn<int> get balanceAfterPaise => $composableBuilder(
      column: $table.balanceAfterPaise, builder: (column) => column);

  GeneratedColumn<int> get confidenceMilli => $composableBuilder(
      column: $table.confidenceMilli, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get isUserEdited => $composableBuilder(
      column: $table.isUserEdited, builder: (column) => column);

  GeneratedColumn<bool> get isVerified => $composableBuilder(
      column: $table.isVerified, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => column);

  Expression<T> transactionSourcesRefs<T extends Object>(
      Expression<T> Function($$TransactionSourcesTableAnnotationComposer a) f) {
    final $$TransactionSourcesTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.transactionSources,
            getReferencedColumn: (t) => t.transactionId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$TransactionSourcesTableAnnotationComposer(
                  $db: $db,
                  $table: $db.transactionSources,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$TransactionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TransactionsTable,
    TransactionRow,
    $$TransactionsTableFilterComposer,
    $$TransactionsTableOrderingComposer,
    $$TransactionsTableAnnotationComposer,
    $$TransactionsTableCreateCompanionBuilder,
    $$TransactionsTableUpdateCompanionBuilder,
    (TransactionRow, $$TransactionsTableReferences),
    TransactionRow,
    PrefetchHooks Function({bool transactionSourcesRefs})> {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<String> direction = const Value.absent(),
            Value<int> amountPaise = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> instrument = const Value.absent(),
            Value<String?> accountLast4 = const Value.absent(),
            Value<String?> bankName = const Value.absent(),
            Value<String?> merchantId = const Value.absent(),
            Value<String?> merchantRaw = const Value.absent(),
            Value<String?> merchantDisplay = const Value.absent(),
            Value<String?> counterparty = const Value.absent(),
            Value<String> categoryId = const Value.absent(),
            Value<String?> refId = const Value.absent(),
            Value<int> txnTime = const Value.absent(),
            Value<int?> balanceAfterPaise = const Value.absent(),
            Value<int> confidenceMilli = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<bool> isUserEdited = const Value.absent(),
            Value<bool> isVerified = const Value.absent(),
            Value<int> createdAtMs = const Value.absent(),
            Value<int> updatedAtMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TransactionsCompanion(
            id: id,
            kind: kind,
            direction: direction,
            amountPaise: amountPaise,
            currency: currency,
            instrument: instrument,
            accountLast4: accountLast4,
            bankName: bankName,
            merchantId: merchantId,
            merchantRaw: merchantRaw,
            merchantDisplay: merchantDisplay,
            counterparty: counterparty,
            categoryId: categoryId,
            refId: refId,
            txnTime: txnTime,
            balanceAfterPaise: balanceAfterPaise,
            confidenceMilli: confidenceMilli,
            notes: notes,
            isUserEdited: isUserEdited,
            isVerified: isVerified,
            createdAtMs: createdAtMs,
            updatedAtMs: updatedAtMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String kind,
            required String direction,
            required int amountPaise,
            Value<String> currency = const Value.absent(),
            Value<String> instrument = const Value.absent(),
            Value<String?> accountLast4 = const Value.absent(),
            Value<String?> bankName = const Value.absent(),
            Value<String?> merchantId = const Value.absent(),
            Value<String?> merchantRaw = const Value.absent(),
            Value<String?> merchantDisplay = const Value.absent(),
            Value<String?> counterparty = const Value.absent(),
            Value<String> categoryId = const Value.absent(),
            Value<String?> refId = const Value.absent(),
            required int txnTime,
            Value<int?> balanceAfterPaise = const Value.absent(),
            Value<int> confidenceMilli = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<bool> isUserEdited = const Value.absent(),
            Value<bool> isVerified = const Value.absent(),
            required int createdAtMs,
            required int updatedAtMs,
            Value<int> rowid = const Value.absent(),
          }) =>
              TransactionsCompanion.insert(
            id: id,
            kind: kind,
            direction: direction,
            amountPaise: amountPaise,
            currency: currency,
            instrument: instrument,
            accountLast4: accountLast4,
            bankName: bankName,
            merchantId: merchantId,
            merchantRaw: merchantRaw,
            merchantDisplay: merchantDisplay,
            counterparty: counterparty,
            categoryId: categoryId,
            refId: refId,
            txnTime: txnTime,
            balanceAfterPaise: balanceAfterPaise,
            confidenceMilli: confidenceMilli,
            notes: notes,
            isUserEdited: isUserEdited,
            isVerified: isVerified,
            createdAtMs: createdAtMs,
            updatedAtMs: updatedAtMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$TransactionsTable, TransactionRow>(table),
                    $$TransactionsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({transactionSourcesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (transactionSourcesRefs) db.transactionSources
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (transactionSourcesRefs)
                    await $_getPrefetchedDataByColumns<
                            TransactionRow,
                            $TransactionsTable,
                            TransactionSourceRow,
                            $TransactionSourcesTable>(
                        currentTable: table,
                        referencedTable: $$TransactionsTableReferences
                            ._transactionSourcesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$TransactionsTableReferences(db, table, p0)
                                .transactionSourcesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'transaction_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$TransactionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TransactionsTable,
    TransactionRow,
    $$TransactionsTableFilterComposer,
    $$TransactionsTableOrderingComposer,
    $$TransactionsTableAnnotationComposer,
    $$TransactionsTableCreateCompanionBuilder,
    $$TransactionsTableUpdateCompanionBuilder,
    (TransactionRow, $$TransactionsTableReferences),
    TransactionRow,
    PrefetchHooks Function({bool transactionSourcesRefs})>;
typedef $$TransactionSourcesTableCreateCompanionBuilder
    = TransactionSourcesCompanion Function({
  required String transactionId,
  required int smsId,
  required int linkedAtMs,
  Value<int> rowid,
});
typedef $$TransactionSourcesTableUpdateCompanionBuilder
    = TransactionSourcesCompanion Function({
  Value<String> transactionId,
  Value<int> smsId,
  Value<int> linkedAtMs,
  Value<int> rowid,
});

final class $$TransactionSourcesTableReferences extends BaseReferences<
    _$AppDatabase, $TransactionSourcesTable, TransactionSourceRow> {
  $$TransactionSourcesTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) =>
      db.transactions
          .createAlias('transaction_sources__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<String>('transaction_id')!;

    final manager = $$TransactionsTableTableManager($_db, $_db.transactions)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TransactionSourcesTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionSourcesTable> {
  $$TransactionSourcesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get smsId => $composableBuilder(
      column: $table.smsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get linkedAtMs => $composableBuilder(
      column: $table.linkedAtMs, builder: (column) => ColumnFilters(column));

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.transactionId,
        referencedTable: $db.transactions,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TransactionsTableFilterComposer(
              $db: $db,
              $table: $db.transactions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TransactionSourcesTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionSourcesTable> {
  $$TransactionSourcesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get smsId => $composableBuilder(
      column: $table.smsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get linkedAtMs => $composableBuilder(
      column: $table.linkedAtMs, builder: (column) => ColumnOrderings(column));

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.transactionId,
        referencedTable: $db.transactions,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TransactionsTableOrderingComposer(
              $db: $db,
              $table: $db.transactions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TransactionSourcesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionSourcesTable> {
  $$TransactionSourcesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get smsId =>
      $composableBuilder(column: $table.smsId, builder: (column) => column);

  GeneratedColumn<int> get linkedAtMs => $composableBuilder(
      column: $table.linkedAtMs, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.transactionId,
        referencedTable: $db.transactions,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TransactionsTableAnnotationComposer(
              $db: $db,
              $table: $db.transactions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TransactionSourcesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TransactionSourcesTable,
    TransactionSourceRow,
    $$TransactionSourcesTableFilterComposer,
    $$TransactionSourcesTableOrderingComposer,
    $$TransactionSourcesTableAnnotationComposer,
    $$TransactionSourcesTableCreateCompanionBuilder,
    $$TransactionSourcesTableUpdateCompanionBuilder,
    (TransactionSourceRow, $$TransactionSourcesTableReferences),
    TransactionSourceRow,
    PrefetchHooks Function({bool transactionId})> {
  $$TransactionSourcesTableTableManager(
      _$AppDatabase db, $TransactionSourcesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionSourcesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionSourcesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionSourcesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> transactionId = const Value.absent(),
            Value<int> smsId = const Value.absent(),
            Value<int> linkedAtMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TransactionSourcesCompanion(
            transactionId: transactionId,
            smsId: smsId,
            linkedAtMs: linkedAtMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String transactionId,
            required int smsId,
            required int linkedAtMs,
            Value<int> rowid = const Value.absent(),
          }) =>
              TransactionSourcesCompanion.insert(
            transactionId: transactionId,
            smsId: smsId,
            linkedAtMs: linkedAtMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$TransactionSourcesTable, TransactionSourceRow>(
                        table),
                    $$TransactionSourcesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({transactionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (transactionId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.transactionId,
                    referencedTable: $$TransactionSourcesTableReferences
                        ._transactionIdTable(db),
                    referencedColumn: $$TransactionSourcesTableReferences
                        ._transactionIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$TransactionSourcesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TransactionSourcesTable,
    TransactionSourceRow,
    $$TransactionSourcesTableFilterComposer,
    $$TransactionSourcesTableOrderingComposer,
    $$TransactionSourcesTableAnnotationComposer,
    $$TransactionSourcesTableCreateCompanionBuilder,
    $$TransactionSourcesTableUpdateCompanionBuilder,
    (TransactionSourceRow, $$TransactionSourcesTableReferences),
    TransactionSourceRow,
    PrefetchHooks Function({bool transactionId})>;
typedef $$MerchantsTableCreateCompanionBuilder = MerchantsCompanion Function({
  required String id,
  required String displayName,
  Value<String> defaultCategoryId,
  Value<String> aliasesJson,
  Value<bool> isUserCustomized,
  Value<int> rowid,
});
typedef $$MerchantsTableUpdateCompanionBuilder = MerchantsCompanion Function({
  Value<String> id,
  Value<String> displayName,
  Value<String> defaultCategoryId,
  Value<String> aliasesJson,
  Value<bool> isUserCustomized,
  Value<int> rowid,
});

class $$MerchantsTableFilterComposer
    extends Composer<_$AppDatabase, $MerchantsTable> {
  $$MerchantsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get displayName => $composableBuilder(
      column: $table.displayName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get defaultCategoryId => $composableBuilder(
      column: $table.defaultCategoryId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get aliasesJson => $composableBuilder(
      column: $table.aliasesJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isUserCustomized => $composableBuilder(
      column: $table.isUserCustomized,
      builder: (column) => ColumnFilters(column));
}

class $$MerchantsTableOrderingComposer
    extends Composer<_$AppDatabase, $MerchantsTable> {
  $$MerchantsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get displayName => $composableBuilder(
      column: $table.displayName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get defaultCategoryId => $composableBuilder(
      column: $table.defaultCategoryId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get aliasesJson => $composableBuilder(
      column: $table.aliasesJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isUserCustomized => $composableBuilder(
      column: $table.isUserCustomized,
      builder: (column) => ColumnOrderings(column));
}

class $$MerchantsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MerchantsTable> {
  $$MerchantsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
      column: $table.displayName, builder: (column) => column);

  GeneratedColumn<String> get defaultCategoryId => $composableBuilder(
      column: $table.defaultCategoryId, builder: (column) => column);

  GeneratedColumn<String> get aliasesJson => $composableBuilder(
      column: $table.aliasesJson, builder: (column) => column);

  GeneratedColumn<bool> get isUserCustomized => $composableBuilder(
      column: $table.isUserCustomized, builder: (column) => column);
}

class $$MerchantsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MerchantsTable,
    MerchantRow,
    $$MerchantsTableFilterComposer,
    $$MerchantsTableOrderingComposer,
    $$MerchantsTableAnnotationComposer,
    $$MerchantsTableCreateCompanionBuilder,
    $$MerchantsTableUpdateCompanionBuilder,
    (MerchantRow, BaseReferences<_$AppDatabase, $MerchantsTable, MerchantRow>),
    MerchantRow,
    PrefetchHooks Function()> {
  $$MerchantsTableTableManager(_$AppDatabase db, $MerchantsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MerchantsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MerchantsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MerchantsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> displayName = const Value.absent(),
            Value<String> defaultCategoryId = const Value.absent(),
            Value<String> aliasesJson = const Value.absent(),
            Value<bool> isUserCustomized = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MerchantsCompanion(
            id: id,
            displayName: displayName,
            defaultCategoryId: defaultCategoryId,
            aliasesJson: aliasesJson,
            isUserCustomized: isUserCustomized,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String displayName,
            Value<String> defaultCategoryId = const Value.absent(),
            Value<String> aliasesJson = const Value.absent(),
            Value<bool> isUserCustomized = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MerchantsCompanion.insert(
            id: id,
            displayName: displayName,
            defaultCategoryId: defaultCategoryId,
            aliasesJson: aliasesJson,
            isUserCustomized: isUserCustomized,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$MerchantsTable, MerchantRow>(table),
                    BaseReferences<_$AppDatabase, $MerchantsTable, MerchantRow>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MerchantsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MerchantsTable,
    MerchantRow,
    $$MerchantsTableFilterComposer,
    $$MerchantsTableOrderingComposer,
    $$MerchantsTableAnnotationComposer,
    $$MerchantsTableCreateCompanionBuilder,
    $$MerchantsTableUpdateCompanionBuilder,
    (MerchantRow, BaseReferences<_$AppDatabase, $MerchantsTable, MerchantRow>),
    MerchantRow,
    PrefetchHooks Function()>;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  required String name,
  Value<String> iconName,
  required int colorValue,
  Value<int?> budgetPaise,
  Value<int> sortOrder,
  Value<bool> isDefault,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> iconName,
  Value<int> colorValue,
  Value<int?> budgetPaise,
  Value<int> sortOrder,
  Value<bool> isDefault,
  Value<int> rowid,
});

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get iconName => $composableBuilder(
      column: $table.iconName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get budgetPaise => $composableBuilder(
      column: $table.budgetPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDefault => $composableBuilder(
      column: $table.isDefault, builder: (column) => ColumnFilters(column));
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get iconName => $composableBuilder(
      column: $table.iconName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get budgetPaise => $composableBuilder(
      column: $table.budgetPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDefault => $composableBuilder(
      column: $table.isDefault, builder: (column) => ColumnOrderings(column));
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get iconName =>
      $composableBuilder(column: $table.iconName, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<int> get budgetPaise => $composableBuilder(
      column: $table.budgetPaise, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);
}

class $$CategoriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CategoriesTable,
    CategoryRow,
    $$CategoriesTableFilterComposer,
    $$CategoriesTableOrderingComposer,
    $$CategoriesTableAnnotationComposer,
    $$CategoriesTableCreateCompanionBuilder,
    $$CategoriesTableUpdateCompanionBuilder,
    (CategoryRow, BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>),
    CategoryRow,
    PrefetchHooks Function()> {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> iconName = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<int?> budgetPaise = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<bool> isDefault = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CategoriesCompanion(
            id: id,
            name: name,
            iconName: iconName,
            colorValue: colorValue,
            budgetPaise: budgetPaise,
            sortOrder: sortOrder,
            isDefault: isDefault,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<String> iconName = const Value.absent(),
            required int colorValue,
            Value<int?> budgetPaise = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<bool> isDefault = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CategoriesCompanion.insert(
            id: id,
            name: name,
            iconName: iconName,
            colorValue: colorValue,
            budgetPaise: budgetPaise,
            sortOrder: sortOrder,
            isDefault: isDefault,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$CategoriesTable, CategoryRow>(table),
                    BaseReferences<_$AppDatabase, $CategoriesTable,
                        CategoryRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CategoriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CategoriesTable,
    CategoryRow,
    $$CategoriesTableFilterComposer,
    $$CategoriesTableOrderingComposer,
    $$CategoriesTableAnnotationComposer,
    $$CategoriesTableCreateCompanionBuilder,
    $$CategoriesTableUpdateCompanionBuilder,
    (CategoryRow, BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>),
    CategoryRow,
    PrefetchHooks Function()>;
typedef $$KnownSendersTableCreateCompanionBuilder = KnownSendersCompanion
    Function({
  required String id,
  required String senderPattern,
  required String bankOrBrandName,
  Value<String?> defaultInstrument,
  Value<bool> isEnabled,
  Value<bool> isUserAdded,
  Value<int> rowid,
});
typedef $$KnownSendersTableUpdateCompanionBuilder = KnownSendersCompanion
    Function({
  Value<String> id,
  Value<String> senderPattern,
  Value<String> bankOrBrandName,
  Value<String?> defaultInstrument,
  Value<bool> isEnabled,
  Value<bool> isUserAdded,
  Value<int> rowid,
});

class $$KnownSendersTableFilterComposer
    extends Composer<_$AppDatabase, $KnownSendersTable> {
  $$KnownSendersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get senderPattern => $composableBuilder(
      column: $table.senderPattern, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bankOrBrandName => $composableBuilder(
      column: $table.bankOrBrandName,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get defaultInstrument => $composableBuilder(
      column: $table.defaultInstrument,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isEnabled => $composableBuilder(
      column: $table.isEnabled, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isUserAdded => $composableBuilder(
      column: $table.isUserAdded, builder: (column) => ColumnFilters(column));
}

class $$KnownSendersTableOrderingComposer
    extends Composer<_$AppDatabase, $KnownSendersTable> {
  $$KnownSendersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get senderPattern => $composableBuilder(
      column: $table.senderPattern,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bankOrBrandName => $composableBuilder(
      column: $table.bankOrBrandName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get defaultInstrument => $composableBuilder(
      column: $table.defaultInstrument,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
      column: $table.isEnabled, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isUserAdded => $composableBuilder(
      column: $table.isUserAdded, builder: (column) => ColumnOrderings(column));
}

class $$KnownSendersTableAnnotationComposer
    extends Composer<_$AppDatabase, $KnownSendersTable> {
  $$KnownSendersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get senderPattern => $composableBuilder(
      column: $table.senderPattern, builder: (column) => column);

  GeneratedColumn<String> get bankOrBrandName => $composableBuilder(
      column: $table.bankOrBrandName, builder: (column) => column);

  GeneratedColumn<String> get defaultInstrument => $composableBuilder(
      column: $table.defaultInstrument, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<bool> get isUserAdded => $composableBuilder(
      column: $table.isUserAdded, builder: (column) => column);
}

class $$KnownSendersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $KnownSendersTable,
    KnownSenderRow,
    $$KnownSendersTableFilterComposer,
    $$KnownSendersTableOrderingComposer,
    $$KnownSendersTableAnnotationComposer,
    $$KnownSendersTableCreateCompanionBuilder,
    $$KnownSendersTableUpdateCompanionBuilder,
    (
      KnownSenderRow,
      BaseReferences<_$AppDatabase, $KnownSendersTable, KnownSenderRow>
    ),
    KnownSenderRow,
    PrefetchHooks Function()> {
  $$KnownSendersTableTableManager(_$AppDatabase db, $KnownSendersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KnownSendersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KnownSendersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KnownSendersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> senderPattern = const Value.absent(),
            Value<String> bankOrBrandName = const Value.absent(),
            Value<String?> defaultInstrument = const Value.absent(),
            Value<bool> isEnabled = const Value.absent(),
            Value<bool> isUserAdded = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              KnownSendersCompanion(
            id: id,
            senderPattern: senderPattern,
            bankOrBrandName: bankOrBrandName,
            defaultInstrument: defaultInstrument,
            isEnabled: isEnabled,
            isUserAdded: isUserAdded,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String senderPattern,
            required String bankOrBrandName,
            Value<String?> defaultInstrument = const Value.absent(),
            Value<bool> isEnabled = const Value.absent(),
            Value<bool> isUserAdded = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              KnownSendersCompanion.insert(
            id: id,
            senderPattern: senderPattern,
            bankOrBrandName: bankOrBrandName,
            defaultInstrument: defaultInstrument,
            isEnabled: isEnabled,
            isUserAdded: isUserAdded,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$KnownSendersTable, KnownSenderRow>(table),
                    BaseReferences<_$AppDatabase, $KnownSendersTable,
                        KnownSenderRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$KnownSendersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $KnownSendersTable,
    KnownSenderRow,
    $$KnownSendersTableFilterComposer,
    $$KnownSendersTableOrderingComposer,
    $$KnownSendersTableAnnotationComposer,
    $$KnownSendersTableCreateCompanionBuilder,
    $$KnownSendersTableUpdateCompanionBuilder,
    (
      KnownSenderRow,
      BaseReferences<_$AppDatabase, $KnownSendersTable, KnownSenderRow>
    ),
    KnownSenderRow,
    PrefetchHooks Function()>;
typedef $$BackfillStatesTableCreateCompanionBuilder = BackfillStatesCompanion
    Function({
  Value<int> id,
  Value<bool> isRunning,
  Value<bool> isCompleted,
  Value<int> totalCandidateSms,
  Value<int> processedSms,
  Value<int> extractedCount,
  Value<int> filteredOutCount,
  Value<int> failedCount,
  Value<int> mergedCount,
  Value<int?> lastProcessedSmsId,
  Value<int?> lastProcessedSmsTimeMs,
  Value<int?> startedAtMs,
  Value<int?> completedAtMs,
  Value<String?> currentBatchInfo,
  Value<String?> lastError,
  Value<int?> scanWatermarkMs,
  Value<int?> scanFloorMs,
  Value<int?> pausedUntilMs,
});
typedef $$BackfillStatesTableUpdateCompanionBuilder = BackfillStatesCompanion
    Function({
  Value<int> id,
  Value<bool> isRunning,
  Value<bool> isCompleted,
  Value<int> totalCandidateSms,
  Value<int> processedSms,
  Value<int> extractedCount,
  Value<int> filteredOutCount,
  Value<int> failedCount,
  Value<int> mergedCount,
  Value<int?> lastProcessedSmsId,
  Value<int?> lastProcessedSmsTimeMs,
  Value<int?> startedAtMs,
  Value<int?> completedAtMs,
  Value<String?> currentBatchInfo,
  Value<String?> lastError,
  Value<int?> scanWatermarkMs,
  Value<int?> scanFloorMs,
  Value<int?> pausedUntilMs,
});

class $$BackfillStatesTableFilterComposer
    extends Composer<_$AppDatabase, $BackfillStatesTable> {
  $$BackfillStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isRunning => $composableBuilder(
      column: $table.isRunning, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isCompleted => $composableBuilder(
      column: $table.isCompleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalCandidateSms => $composableBuilder(
      column: $table.totalCandidateSms,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get processedSms => $composableBuilder(
      column: $table.processedSms, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get extractedCount => $composableBuilder(
      column: $table.extractedCount,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get filteredOutCount => $composableBuilder(
      column: $table.filteredOutCount,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get failedCount => $composableBuilder(
      column: $table.failedCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get mergedCount => $composableBuilder(
      column: $table.mergedCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastProcessedSmsId => $composableBuilder(
      column: $table.lastProcessedSmsId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastProcessedSmsTimeMs => $composableBuilder(
      column: $table.lastProcessedSmsTimeMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startedAtMs => $composableBuilder(
      column: $table.startedAtMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get completedAtMs => $composableBuilder(
      column: $table.completedAtMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currentBatchInfo => $composableBuilder(
      column: $table.currentBatchInfo,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get scanWatermarkMs => $composableBuilder(
      column: $table.scanWatermarkMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get scanFloorMs => $composableBuilder(
      column: $table.scanFloorMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pausedUntilMs => $composableBuilder(
      column: $table.pausedUntilMs, builder: (column) => ColumnFilters(column));
}

class $$BackfillStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $BackfillStatesTable> {
  $$BackfillStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isRunning => $composableBuilder(
      column: $table.isRunning, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isCompleted => $composableBuilder(
      column: $table.isCompleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalCandidateSms => $composableBuilder(
      column: $table.totalCandidateSms,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get processedSms => $composableBuilder(
      column: $table.processedSms,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get extractedCount => $composableBuilder(
      column: $table.extractedCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get filteredOutCount => $composableBuilder(
      column: $table.filteredOutCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get failedCount => $composableBuilder(
      column: $table.failedCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get mergedCount => $composableBuilder(
      column: $table.mergedCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastProcessedSmsId => $composableBuilder(
      column: $table.lastProcessedSmsId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastProcessedSmsTimeMs => $composableBuilder(
      column: $table.lastProcessedSmsTimeMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startedAtMs => $composableBuilder(
      column: $table.startedAtMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get completedAtMs => $composableBuilder(
      column: $table.completedAtMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currentBatchInfo => $composableBuilder(
      column: $table.currentBatchInfo,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get scanWatermarkMs => $composableBuilder(
      column: $table.scanWatermarkMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get scanFloorMs => $composableBuilder(
      column: $table.scanFloorMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pausedUntilMs => $composableBuilder(
      column: $table.pausedUntilMs,
      builder: (column) => ColumnOrderings(column));
}

class $$BackfillStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $BackfillStatesTable> {
  $$BackfillStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get isRunning =>
      $composableBuilder(column: $table.isRunning, builder: (column) => column);

  GeneratedColumn<bool> get isCompleted => $composableBuilder(
      column: $table.isCompleted, builder: (column) => column);

  GeneratedColumn<int> get totalCandidateSms => $composableBuilder(
      column: $table.totalCandidateSms, builder: (column) => column);

  GeneratedColumn<int> get processedSms => $composableBuilder(
      column: $table.processedSms, builder: (column) => column);

  GeneratedColumn<int> get extractedCount => $composableBuilder(
      column: $table.extractedCount, builder: (column) => column);

  GeneratedColumn<int> get filteredOutCount => $composableBuilder(
      column: $table.filteredOutCount, builder: (column) => column);

  GeneratedColumn<int> get failedCount => $composableBuilder(
      column: $table.failedCount, builder: (column) => column);

  GeneratedColumn<int> get mergedCount => $composableBuilder(
      column: $table.mergedCount, builder: (column) => column);

  GeneratedColumn<int> get lastProcessedSmsId => $composableBuilder(
      column: $table.lastProcessedSmsId, builder: (column) => column);

  GeneratedColumn<int> get lastProcessedSmsTimeMs => $composableBuilder(
      column: $table.lastProcessedSmsTimeMs, builder: (column) => column);

  GeneratedColumn<int> get startedAtMs => $composableBuilder(
      column: $table.startedAtMs, builder: (column) => column);

  GeneratedColumn<int> get completedAtMs => $composableBuilder(
      column: $table.completedAtMs, builder: (column) => column);

  GeneratedColumn<String> get currentBatchInfo => $composableBuilder(
      column: $table.currentBatchInfo, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<int> get scanWatermarkMs => $composableBuilder(
      column: $table.scanWatermarkMs, builder: (column) => column);

  GeneratedColumn<int> get scanFloorMs => $composableBuilder(
      column: $table.scanFloorMs, builder: (column) => column);

  GeneratedColumn<int> get pausedUntilMs => $composableBuilder(
      column: $table.pausedUntilMs, builder: (column) => column);
}

class $$BackfillStatesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BackfillStatesTable,
    BackfillStateRow,
    $$BackfillStatesTableFilterComposer,
    $$BackfillStatesTableOrderingComposer,
    $$BackfillStatesTableAnnotationComposer,
    $$BackfillStatesTableCreateCompanionBuilder,
    $$BackfillStatesTableUpdateCompanionBuilder,
    (
      BackfillStateRow,
      BaseReferences<_$AppDatabase, $BackfillStatesTable, BackfillStateRow>
    ),
    BackfillStateRow,
    PrefetchHooks Function()> {
  $$BackfillStatesTableTableManager(
      _$AppDatabase db, $BackfillStatesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BackfillStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BackfillStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BackfillStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<bool> isRunning = const Value.absent(),
            Value<bool> isCompleted = const Value.absent(),
            Value<int> totalCandidateSms = const Value.absent(),
            Value<int> processedSms = const Value.absent(),
            Value<int> extractedCount = const Value.absent(),
            Value<int> filteredOutCount = const Value.absent(),
            Value<int> failedCount = const Value.absent(),
            Value<int> mergedCount = const Value.absent(),
            Value<int?> lastProcessedSmsId = const Value.absent(),
            Value<int?> lastProcessedSmsTimeMs = const Value.absent(),
            Value<int?> startedAtMs = const Value.absent(),
            Value<int?> completedAtMs = const Value.absent(),
            Value<String?> currentBatchInfo = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<int?> scanWatermarkMs = const Value.absent(),
            Value<int?> scanFloorMs = const Value.absent(),
            Value<int?> pausedUntilMs = const Value.absent(),
          }) =>
              BackfillStatesCompanion(
            id: id,
            isRunning: isRunning,
            isCompleted: isCompleted,
            totalCandidateSms: totalCandidateSms,
            processedSms: processedSms,
            extractedCount: extractedCount,
            filteredOutCount: filteredOutCount,
            failedCount: failedCount,
            mergedCount: mergedCount,
            lastProcessedSmsId: lastProcessedSmsId,
            lastProcessedSmsTimeMs: lastProcessedSmsTimeMs,
            startedAtMs: startedAtMs,
            completedAtMs: completedAtMs,
            currentBatchInfo: currentBatchInfo,
            lastError: lastError,
            scanWatermarkMs: scanWatermarkMs,
            scanFloorMs: scanFloorMs,
            pausedUntilMs: pausedUntilMs,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<bool> isRunning = const Value.absent(),
            Value<bool> isCompleted = const Value.absent(),
            Value<int> totalCandidateSms = const Value.absent(),
            Value<int> processedSms = const Value.absent(),
            Value<int> extractedCount = const Value.absent(),
            Value<int> filteredOutCount = const Value.absent(),
            Value<int> failedCount = const Value.absent(),
            Value<int> mergedCount = const Value.absent(),
            Value<int?> lastProcessedSmsId = const Value.absent(),
            Value<int?> lastProcessedSmsTimeMs = const Value.absent(),
            Value<int?> startedAtMs = const Value.absent(),
            Value<int?> completedAtMs = const Value.absent(),
            Value<String?> currentBatchInfo = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<int?> scanWatermarkMs = const Value.absent(),
            Value<int?> scanFloorMs = const Value.absent(),
            Value<int?> pausedUntilMs = const Value.absent(),
          }) =>
              BackfillStatesCompanion.insert(
            id: id,
            isRunning: isRunning,
            isCompleted: isCompleted,
            totalCandidateSms: totalCandidateSms,
            processedSms: processedSms,
            extractedCount: extractedCount,
            filteredOutCount: filteredOutCount,
            failedCount: failedCount,
            mergedCount: mergedCount,
            lastProcessedSmsId: lastProcessedSmsId,
            lastProcessedSmsTimeMs: lastProcessedSmsTimeMs,
            startedAtMs: startedAtMs,
            completedAtMs: completedAtMs,
            currentBatchInfo: currentBatchInfo,
            lastError: lastError,
            scanWatermarkMs: scanWatermarkMs,
            scanFloorMs: scanFloorMs,
            pausedUntilMs: pausedUntilMs,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$BackfillStatesTable, BackfillStateRow>(table),
                    BaseReferences<_$AppDatabase, $BackfillStatesTable,
                        BackfillStateRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$BackfillStatesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BackfillStatesTable,
    BackfillStateRow,
    $$BackfillStatesTableFilterComposer,
    $$BackfillStatesTableOrderingComposer,
    $$BackfillStatesTableAnnotationComposer,
    $$BackfillStatesTableCreateCompanionBuilder,
    $$BackfillStatesTableUpdateCompanionBuilder,
    (
      BackfillStateRow,
      BaseReferences<_$AppDatabase, $BackfillStatesTable, BackfillStateRow>
    ),
    BackfillStateRow,
    PrefetchHooks Function()>;
typedef $$ScheduledMessagesTableCreateCompanionBuilder
    = ScheduledMessagesCompanion Function({
  Value<int> id,
  required int threadId,
  required String address,
  Value<String?> contactName,
  required String body,
  Value<int?> subscriptionId,
  required int scheduledAtMs,
  required int createdAtMs,
});
typedef $$ScheduledMessagesTableUpdateCompanionBuilder
    = ScheduledMessagesCompanion Function({
  Value<int> id,
  Value<int> threadId,
  Value<String> address,
  Value<String?> contactName,
  Value<String> body,
  Value<int?> subscriptionId,
  Value<int> scheduledAtMs,
  Value<int> createdAtMs,
});

class $$ScheduledMessagesTableFilterComposer
    extends Composer<_$AppDatabase, $ScheduledMessagesTable> {
  $$ScheduledMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get threadId => $composableBuilder(
      column: $table.threadId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contactName => $composableBuilder(
      column: $table.contactName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get subscriptionId => $composableBuilder(
      column: $table.subscriptionId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get scheduledAtMs => $composableBuilder(
      column: $table.scheduledAtMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnFilters(column));
}

class $$ScheduledMessagesTableOrderingComposer
    extends Composer<_$AppDatabase, $ScheduledMessagesTable> {
  $$ScheduledMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get threadId => $composableBuilder(
      column: $table.threadId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contactName => $composableBuilder(
      column: $table.contactName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get subscriptionId => $composableBuilder(
      column: $table.subscriptionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get scheduledAtMs => $composableBuilder(
      column: $table.scheduledAtMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => ColumnOrderings(column));
}

class $$ScheduledMessagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScheduledMessagesTable> {
  $$ScheduledMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get threadId =>
      $composableBuilder(column: $table.threadId, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get contactName => $composableBuilder(
      column: $table.contactName, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get subscriptionId => $composableBuilder(
      column: $table.subscriptionId, builder: (column) => column);

  GeneratedColumn<int> get scheduledAtMs => $composableBuilder(
      column: $table.scheduledAtMs, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
      column: $table.createdAtMs, builder: (column) => column);
}

class $$ScheduledMessagesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ScheduledMessagesTable,
    ScheduledMessageRow,
    $$ScheduledMessagesTableFilterComposer,
    $$ScheduledMessagesTableOrderingComposer,
    $$ScheduledMessagesTableAnnotationComposer,
    $$ScheduledMessagesTableCreateCompanionBuilder,
    $$ScheduledMessagesTableUpdateCompanionBuilder,
    (
      ScheduledMessageRow,
      BaseReferences<_$AppDatabase, $ScheduledMessagesTable,
          ScheduledMessageRow>
    ),
    ScheduledMessageRow,
    PrefetchHooks Function()> {
  $$ScheduledMessagesTableTableManager(
      _$AppDatabase db, $ScheduledMessagesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduledMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScheduledMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScheduledMessagesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> threadId = const Value.absent(),
            Value<String> address = const Value.absent(),
            Value<String?> contactName = const Value.absent(),
            Value<String> body = const Value.absent(),
            Value<int?> subscriptionId = const Value.absent(),
            Value<int> scheduledAtMs = const Value.absent(),
            Value<int> createdAtMs = const Value.absent(),
          }) =>
              ScheduledMessagesCompanion(
            id: id,
            threadId: threadId,
            address: address,
            contactName: contactName,
            body: body,
            subscriptionId: subscriptionId,
            scheduledAtMs: scheduledAtMs,
            createdAtMs: createdAtMs,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int threadId,
            required String address,
            Value<String?> contactName = const Value.absent(),
            required String body,
            Value<int?> subscriptionId = const Value.absent(),
            required int scheduledAtMs,
            required int createdAtMs,
          }) =>
              ScheduledMessagesCompanion.insert(
            id: id,
            threadId: threadId,
            address: address,
            contactName: contactName,
            body: body,
            subscriptionId: subscriptionId,
            scheduledAtMs: scheduledAtMs,
            createdAtMs: createdAtMs,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ScheduledMessagesTable, ScheduledMessageRow>(
                        table),
                    BaseReferences<_$AppDatabase, $ScheduledMessagesTable,
                        ScheduledMessageRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ScheduledMessagesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ScheduledMessagesTable,
    ScheduledMessageRow,
    $$ScheduledMessagesTableFilterComposer,
    $$ScheduledMessagesTableOrderingComposer,
    $$ScheduledMessagesTableAnnotationComposer,
    $$ScheduledMessagesTableCreateCompanionBuilder,
    $$ScheduledMessagesTableUpdateCompanionBuilder,
    (
      ScheduledMessageRow,
      BaseReferences<_$AppDatabase, $ScheduledMessagesTable,
          ScheduledMessageRow>
    ),
    ScheduledMessageRow,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ThreadMetasTableTableManager get threadMetas =>
      $$ThreadMetasTableTableManager(_db, _db.threadMetas);
  $$MessageMetasTableTableManager get messageMetas =>
      $$MessageMetasTableTableManager(_db, _db.messageMetas);
  $$LabelsTableTableManager get labels =>
      $$LabelsTableTableManager(_db, _db.labels);
  $$BlockedSendersTableTableManager get blockedSenders =>
      $$BlockedSendersTableTableManager(_db, _db.blockedSenders);
  $$MoneySmsRecordsTableTableManager get moneySmsRecords =>
      $$MoneySmsRecordsTableTableManager(_db, _db.moneySmsRecords);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$TransactionSourcesTableTableManager get transactionSources =>
      $$TransactionSourcesTableTableManager(_db, _db.transactionSources);
  $$MerchantsTableTableManager get merchants =>
      $$MerchantsTableTableManager(_db, _db.merchants);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$KnownSendersTableTableManager get knownSenders =>
      $$KnownSendersTableTableManager(_db, _db.knownSenders);
  $$BackfillStatesTableTableManager get backfillStates =>
      $$BackfillStatesTableTableManager(_db, _db.backfillStates);
  $$ScheduledMessagesTableTableManager get scheduledMessages =>
      $$ScheduledMessagesTableTableManager(_db, _db.scheduledMessages);
}
