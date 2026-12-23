import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/sms_entities.dart';
import '../domain/repositories/sms_repository.dart';

class OrganizeState extends Equatable {
  const OrganizeState({
    this.labels = const <MessageLabel>[],
    this.blockedSenders = const <BlockedSenderPattern>[],
    this.isLoading = true,
    this.error,
  });

  final List<MessageLabel> labels;
  final List<BlockedSenderPattern> blockedSenders;
  final bool isLoading;
  final String? error;

  MessageLabel? findLabel(String labelId) {
    for (final label in labels) {
      if (label.id == labelId) return label;
    }
    return null;
  }

  OrganizeState copyWith({
    List<MessageLabel>? labels,
    List<BlockedSenderPattern>? blockedSenders,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return OrganizeState(
      labels: labels ?? this.labels,
      blockedSenders: blockedSenders ?? this.blockedSenders,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        labels,
        blockedSenders,
        isLoading,
        error,
      ];
}

/// Manages user message labels and blocked sender ID rules (exact, prefix, contains, wildcard/regex).
class OrganizeCubit extends Cubit<OrganizeState> {
  OrganizeCubit(this._smsRepository) : super(const OrganizeState());

  final SmsRepository _smsRepository;
  StreamSubscription<List<MessageLabel>>? _labelsSub;
  StreamSubscription<List<BlockedSenderPattern>>? _blockedSub;

  /// Converts a shell-style wildcard pattern like `AD-*` or `*-MYNTRA` into
  /// a valid case-insensitive regex string like `^AD-.*$`.
  static String wildcardToRegex(String glob) {
    final buffer = StringBuffer('^');
    for (var i = 0; i < glob.length; i++) {
      final ch = glob[i];
      if (ch == '*') {
        buffer.write('.*');
      } else if (ch == '?') {
        buffer.write('.');
      } else {
        buffer.write(RegExp.escape(ch));
      }
    }
    buffer.write(r'$');
    return buffer.toString();
  }

  void startWatching() {
    emit(state.copyWith(isLoading: true, clearError: true));
    unawaited(_labelsSub?.cancel());
    unawaited(_blockedSub?.cancel());

    _labelsSub = _smsRepository.watchLabels().listen(
      (labels) {
        if (isClosed) return;
        emit(state.copyWith(labels: labels, isLoading: false));
      },
      onError: (Object error) {
        if (isClosed) return;
        emit(state.copyWith(isLoading: false, error: error.toString()));
      },
    );

    _blockedSub = _smsRepository.watchBlockedSenders().listen(
      (blocked) {
        if (isClosed) return;
        emit(state.copyWith(blockedSenders: blocked, isLoading: false));
      },
      onError: (Object error) {
        if (isClosed) return;
        emit(state.copyWith(isLoading: false, error: error.toString()));
      },
    );
  }

  Future<void> _refreshLabels() async {
    final labels = await _smsRepository.getLabels();
    if (!isClosed) {
      emit(state.copyWith(labels: labels, isLoading: false));
    }
  }

  Future<void> _refreshBlocked() async {
    final blocked = await _smsRepository.getBlockedSenders();
    if (!isClosed) {
      emit(state.copyWith(blockedSenders: blocked, isLoading: false));
    }
  }

  Future<void> saveLabel({
    String? id,
    required String name,
    required int colorValue,
    String? iconName,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now();
    await _smsRepository.saveLabel(
      MessageLabel(
        id: id ?? 'lbl_${now.microsecondsSinceEpoch}',
        name: trimmed,
        colorValue: colorValue,
        iconName: iconName,
        createdAt: now,
      ),
    );
    await _refreshLabels();
  }

  Future<void> deleteLabel(String labelId) async {
    await _smsRepository.deleteLabel(labelId);
    await _refreshLabels();
  }

  /// Adds a blocked sender rule. When [treatAsWildcard] is true (e.g. `AD-*`),
  /// delegates to [BlockedSenderPattern.fromWildcard].
  Future<void> addBlockedPattern({
    required String pattern,
    BlockMatchType matchType = BlockMatchType.exact,
    bool treatAsWildcard = false,
    String? reason,
  }) async {
    final trimmed = pattern.trim();
    if (trimmed.isEmpty) return;

    final now = DateTime.now();
    final trimmedReason =
        reason?.trim().isEmpty ?? true ? null : reason!.trim();
    final rule = treatAsWildcard
        ? BlockedSenderPattern.fromWildcard(
            id: 'blk_${now.microsecondsSinceEpoch}',
            wildcardPattern: trimmed,
            reason: trimmedReason,
            createdAt: now,
          )
        : BlockedSenderPattern(
            id: 'blk_${now.microsecondsSinceEpoch}',
            pattern: trimmed,
            matchType: matchType,
            reason: trimmedReason,
            createdAt: now,
          );

    await _smsRepository.blockSender(rule);
    await _refreshBlocked();
  }

  Future<void> removeBlockedPattern(String patternId) async {
    await _smsRepository.unblockSender(patternId);
    await _refreshBlocked();
  }

  @override
  Future<void> close() async {
    unawaited(_labelsSub?.cancel());
    unawaited(_blockedSub?.cancel());
    return super.close();
  }
}
