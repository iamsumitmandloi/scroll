import 'package:equatable/equatable.dart';

/// Primary inbox tabs for filtering and classifying SMS threads/messages.
enum SmsTab {
  all,
  personal,
  transactions,
  otp,
  promos,
}

/// Delivery/lifecycle state of an SMS/MMS message.
enum SmsStatus {
  received,
  sending,
  sent,
  delivered,
  failed,
  scheduled,
}

/// Matching mode for blocked sender rules.
enum BlockMatchType {
  exact,
  contains,
  prefix,
  regex,
}

/// Represents an active SIM card subscription on the device.
class SimCard extends Equatable {
  const SimCard({
    required this.subscriptionId,
    required this.slotIndex,
    required this.displayName,
    this.carrierName,
    this.phoneNumber,
    this.isDefault = false,
  });

  final int subscriptionId;
  final int slotIndex;
  final String displayName;
  final String? carrierName;
  final String? phoneNumber;
  final bool isDefault;

  SimCard copyWith({
    int? subscriptionId,
    int? slotIndex,
    String? displayName,
    String? carrierName,
    String? phoneNumber,
    bool? isDefault,
  }) {
    return SimCard(
      subscriptionId: subscriptionId ?? this.subscriptionId,
      slotIndex: slotIndex ?? this.slotIndex,
      displayName: displayName ?? this.displayName,
      carrierName: carrierName ?? this.carrierName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        subscriptionId,
        slotIndex,
        displayName,
        carrierName,
        phoneNumber,
        isDefault,
      ];
}

/// Represents a single SMS or MMS message.
class SmsMessage extends Equatable {
  const SmsMessage({
    required this.id,
    required this.threadId,
    required this.address,
    this.contactName,
    required this.body,
    required this.timestamp,
    required this.isIncoming,
    required this.status,
    this.isRead = true,
    this.subscriptionId,
    this.tab = SmsTab.personal,
    this.otpCode,
    this.isMms = false,
    this.attachmentUris = const <String>[],
    this.isStarred = false,
    this.labelIds = const <String>[],
    this.scheduledAt,
    this.errorCode,
  });

  final int id;
  final int threadId;
  final String address;
  final String? contactName;
  final String body;
  final DateTime timestamp;
  final bool isIncoming;
  final SmsStatus status;
  final bool isRead;
  final int? subscriptionId;
  final SmsTab tab;
  final String? otpCode;
  final bool isMms;
  final List<String> attachmentUris;
  final bool isStarred;
  final List<String> labelIds;
  final DateTime? scheduledAt;
  final String? errorCode;

  String get displayName =>
      (contactName != null && contactName!.trim().isNotEmpty)
          ? contactName!.trim()
          : address;

  bool get hasOtp => otpCode != null && otpCode!.isNotEmpty;

  SmsMessage copyWith({
    int? id,
    int? threadId,
    String? address,
    String? contactName,
    String? body,
    DateTime? timestamp,
    bool? isIncoming,
    SmsStatus? status,
    bool? isRead,
    int? subscriptionId,
    SmsTab? tab,
    String? otpCode,
    bool clearOtpCode = false,
    bool? isMms,
    List<String>? attachmentUris,
    bool? isStarred,
    List<String>? labelIds,
    DateTime? scheduledAt,
    String? errorCode,
  }) {
    return SmsMessage(
      id: id ?? this.id,
      threadId: threadId ?? this.threadId,
      address: address ?? this.address,
      contactName: contactName ?? this.contactName,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      isIncoming: isIncoming ?? this.isIncoming,
      status: status ?? this.status,
      isRead: isRead ?? this.isRead,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      tab: tab ?? this.tab,
      otpCode: clearOtpCode ? null : (otpCode ?? this.otpCode),
      isMms: isMms ?? this.isMms,
      attachmentUris: attachmentUris ?? this.attachmentUris,
      isStarred: isStarred ?? this.isStarred,
      labelIds: labelIds ?? this.labelIds,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      errorCode: errorCode ?? this.errorCode,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        threadId,
        address,
        contactName,
        body,
        timestamp,
        isIncoming,
        status,
        isRead,
        subscriptionId,
        tab,
        otpCode,
        isMms,
        attachmentUris,
        isStarred,
        labelIds,
        scheduledAt,
        errorCode,
      ];
}

/// Represents a conversation thread in the SMS inbox.
class SmsThread extends Equatable {
  const SmsThread({
    required this.threadId,
    required this.address,
    this.contactName,
    required this.snippet,
    required this.lastMessageAt,
    this.unreadCount = 0,
    this.messageCount = 0,
    this.subscriptionId,
    this.primaryTab = SmsTab.personal,
    this.isPinned = false,
    this.isArchived = false,
    this.isMuted = false,
    this.isBlocked = false,
    this.labelIds = const <String>[],
    this.lastOtpCode,
  });

  final int threadId;
  final String address;
  final String? contactName;
  final String snippet;
  final DateTime lastMessageAt;
  final int unreadCount;
  final int messageCount;
  final int? subscriptionId;
  final SmsTab primaryTab;
  final bool isPinned;
  final bool isArchived;
  final bool isMuted;
  final bool isBlocked;
  final List<String> labelIds;
  final String? lastOtpCode;

  String get displayName =>
      (contactName != null && contactName!.trim().isNotEmpty)
          ? contactName!.trim()
          : address;

  bool get isUnread => unreadCount > 0;

  SmsThread copyWith({
    int? threadId,
    String? address,
    String? contactName,
    String? snippet,
    DateTime? lastMessageAt,
    int? unreadCount,
    int? messageCount,
    int? subscriptionId,
    SmsTab? primaryTab,
    bool? isPinned,
    bool? isArchived,
    bool? isMuted,
    bool? isBlocked,
    List<String>? labelIds,
    String? lastOtpCode,
    bool clearLastOtpCode = false,
  }) {
    return SmsThread(
      threadId: threadId ?? this.threadId,
      address: address ?? this.address,
      contactName: contactName ?? this.contactName,
      snippet: snippet ?? this.snippet,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      messageCount: messageCount ?? this.messageCount,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      primaryTab: primaryTab ?? this.primaryTab,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isMuted: isMuted ?? this.isMuted,
      isBlocked: isBlocked ?? this.isBlocked,
      labelIds: labelIds ?? this.labelIds,
      lastOtpCode: clearLastOtpCode ? null : (lastOtpCode ?? this.lastOtpCode),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        threadId,
        address,
        contactName,
        snippet,
        lastMessageAt,
        unreadCount,
        messageCount,
        subscriptionId,
        primaryTab,
        isPinned,
        isArchived,
        isMuted,
        isBlocked,
        labelIds,
        lastOtpCode,
      ];
}

/// User-defined label for organizing SMS messages and threads.
class MessageLabel extends Equatable {
  const MessageLabel({
    required this.id,
    required this.name,
    required this.colorValue,
    this.iconName,
    required this.createdAt,
  });

  final String id;
  final String name;
  final int colorValue;
  final String? iconName;
  final DateTime createdAt;

  MessageLabel copyWith({
    String? id,
    String? name,
    int? colorValue,
    String? iconName,
    DateTime? createdAt,
  }) {
    return MessageLabel(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      iconName: iconName ?? this.iconName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        name,
        colorValue,
        iconName,
        createdAt,
      ];
}

/// Pattern used to block unwanted SMS senders.
class BlockedSenderPattern extends Equatable {
  const BlockedSenderPattern({
    required this.id,
    required this.pattern,
    this.matchType = BlockMatchType.exact,
    this.reason,
    required this.createdAt,
  });

  final String id;
  final String pattern;
  final BlockMatchType matchType;
  final String? reason;
  final DateTime createdAt;

  bool matches(String sender) {
    final normalizedSender = sender.trim().toLowerCase();
    final normalizedPattern = pattern.trim().toLowerCase();
    if (normalizedSender.isEmpty || normalizedPattern.isEmpty) {
      return false;
    }

    switch (matchType) {
      case BlockMatchType.exact:
        if (normalizedSender == normalizedPattern) return true;
        final senderDigits = _last10Digits(normalizedSender);
        final patternDigits = _last10Digits(normalizedPattern);
        return senderDigits != null &&
            patternDigits != null &&
            senderDigits == patternDigits;
      case BlockMatchType.contains:
        return normalizedSender.contains(normalizedPattern);
      case BlockMatchType.prefix:
        return normalizedSender.startsWith(normalizedPattern);
      case BlockMatchType.regex:
        try {
          return RegExp(pattern, caseSensitive: false).hasMatch(sender);
        } on FormatException {
          return false;
        }
    }
  }

  static String? _last10Digits(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) return null;
    return digits.substring(digits.length - 10);
  }

  /// Creates a [BlockedSenderPattern] supporting glob wildcards (`*` and `?`,
  /// e.g. `AD-*`) by compiling them into an anchored regex.
  factory BlockedSenderPattern.fromWildcard({
    required String id,
    required String wildcardPattern,
    String? reason,
    required DateTime createdAt,
  }) {
    final trimmed = wildcardPattern.trim();
    final buffer = StringBuffer('^');
    for (final rune in trimmed.runes) {
      final ch = String.fromCharCode(rune);
      if (ch == '*') {
        buffer.write('.*');
      } else if (ch == '?') {
        buffer.write('.');
      } else {
        buffer.write(RegExp.escape(ch));
      }
    }
    buffer.write(r'$');
    return BlockedSenderPattern(
      id: id,
      pattern: buffer.toString(),
      matchType: BlockMatchType.regex,
      reason: reason,
      createdAt: createdAt,
    );
  }

  BlockedSenderPattern copyWith({
    String? id,
    String? pattern,
    BlockMatchType? matchType,
    String? reason,
    DateTime? createdAt,
  }) {
    return BlockedSenderPattern(
      id: id ?? this.id,
      pattern: pattern ?? this.pattern,
      matchType: matchType ?? this.matchType,
      reason: reason ?? this.reason,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        pattern,
        matchType,
        reason,
        createdAt,
      ];
}

/// Target parsed from an external `sms:` / `smsto:` / `mms:` compose intent.
class ComposeTarget extends Equatable {
  const ComposeTarget({
    this.recipients = const <String>[],
    this.initialBody,
    this.subscriptionId,
    this.attachmentUris = const <String>[],
  });

  final List<String> recipients;
  final String? initialBody;
  final int? subscriptionId;
  final List<String> attachmentUris;

  bool get isEmpty =>
      recipients.isEmpty &&
      (initialBody == null || initialBody!.isEmpty) &&
      attachmentUris.isEmpty;

  ComposeTarget copyWith({
    List<String>? recipients,
    String? initialBody,
    int? subscriptionId,
    List<String>? attachmentUris,
  }) {
    return ComposeTarget(
      recipients: recipients ?? this.recipients,
      initialBody: initialBody ?? this.initialBody,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      attachmentUris: attachmentUris ?? this.attachmentUris,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        recipients,
        initialBody,
        subscriptionId,
        attachmentUris,
      ];
}

/// Search parameters for full-text and metadata SMS queries.
class SmsSearchQuery extends Equatable {
  const SmsSearchQuery({
    this.query = '',
    this.tab,
    this.threadId,
    this.subscriptionId,
    this.labelId,
    this.sender,
    this.unreadOnly,
    this.hasOtpOnly,
    this.starredOnly,
    this.from,
    this.to,
    this.limit = 50,
    this.offset = 0,
  });

  final String query;
  final SmsTab? tab;
  final int? threadId;
  final int? subscriptionId;
  final String? labelId;
  final String? sender;
  final bool? unreadOnly;
  final bool? hasOtpOnly;
  final bool? starredOnly;
  final DateTime? from;
  final DateTime? to;
  final int limit;
  final int offset;

  SmsSearchQuery copyWith({
    String? query,
    SmsTab? tab,
    int? threadId,
    int? subscriptionId,
    String? labelId,
    String? sender,
    bool? unreadOnly,
    bool? hasOtpOnly,
    bool? starredOnly,
    DateTime? from,
    DateTime? to,
    int? limit,
    int? offset,
  }) {
    return SmsSearchQuery(
      query: query ?? this.query,
      tab: tab ?? this.tab,
      threadId: threadId ?? this.threadId,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      labelId: labelId ?? this.labelId,
      sender: sender ?? this.sender,
      unreadOnly: unreadOnly ?? this.unreadOnly,
      hasOtpOnly: hasOtpOnly ?? this.hasOtpOnly,
      starredOnly: starredOnly ?? this.starredOnly,
      from: from ?? this.from,
      to: to ?? this.to,
      limit: limit ?? this.limit,
      offset: offset ?? this.offset,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        query,
        tab,
        threadId,
        subscriptionId,
        labelId,
        sender,
        unreadOnly,
        hasOtpOnly,
        starredOnly,
        from,
        to,
        limit,
        offset,
      ];
}
