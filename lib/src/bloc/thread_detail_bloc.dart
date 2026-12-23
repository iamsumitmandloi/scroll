import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/sms_entities.dart';
import '../domain/repositories/expense_repository.dart';
import '../domain/repositories/sms_repository.dart';

/// Queued outgoing message waiting through the 5-second undo-send window.
class PendingSendMessage extends Equatable {
  const PendingSendMessage({
    required this.address,
    required this.body,
    required this.remainingSeconds,
    required this.totalSeconds,
    this.subscriptionId,
    this.attachmentUris = const <String>[],
    this.scheduledAt,
  });

  final String address;
  final String body;
  final int remainingSeconds;
  final int totalSeconds;
  final int? subscriptionId;
  final List<String> attachmentUris;
  final DateTime? scheduledAt;

  double get progress =>
      totalSeconds <= 0 ? 0.0 : (remainingSeconds / totalSeconds).clamp(0.0, 1.0);

  PendingSendMessage copyWith({
    int? remainingSeconds,
  }) {
    return PendingSendMessage(
      address: address,
      body: body,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      totalSeconds: totalSeconds,
      subscriptionId: subscriptionId,
      attachmentUris: attachmentUris,
      scheduledAt: scheduledAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        address,
        body,
        remainingSeconds,
        totalSeconds,
        subscriptionId,
        attachmentUris,
        scheduledAt,
      ];
}

sealed class ThreadDetailEvent extends Equatable {
  const ThreadDetailEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ThreadDetailStarted extends ThreadDetailEvent {
  const ThreadDetailStarted(
    this.threadId, {
    this.fallbackAddress,
    this.fallbackContactName,
    this.defaultSubscriptionId,
  });

  final int threadId;
  final String? fallbackAddress;
  final String? fallbackContactName;
  final int? defaultSubscriptionId;

  @override
  List<Object?> get props => <Object?>[
        threadId,
        fallbackAddress,
        fallbackContactName,
        defaultSubscriptionId,
      ];
}

final class _ThreadMessagesUpdated extends ThreadDetailEvent {
  const _ThreadMessagesUpdated(this.messages);
  final List<SmsMessage> messages;

  @override
  List<Object?> get props => <Object?>[messages];
}

final class _ThreadMessagesError extends ThreadDetailEvent {
  const _ThreadMessagesError(this.error);
  final String error;

  @override
  List<Object?> get props => <Object?>[error];
}

final class ThreadSimSelected extends ThreadDetailEvent {
  const ThreadSimSelected(this.subscriptionId);
  final int? subscriptionId;

  @override
  List<Object?> get props => <Object?>[subscriptionId];
}

final class ThreadAttachmentAdded extends ThreadDetailEvent {
  const ThreadAttachmentAdded(this.attachmentUri);
  final String attachmentUri;

  @override
  List<Object?> get props => <Object?>[attachmentUri];
}

final class ThreadAttachmentRemoved extends ThreadDetailEvent {
  const ThreadAttachmentRemoved(this.attachmentUri);
  final String attachmentUri;

  @override
  List<Object?> get props => <Object?>[attachmentUri];
}

final class ThreadScheduledAtChanged extends ThreadDetailEvent {
  const ThreadScheduledAtChanged(this.scheduledAt);
  final DateTime? scheduledAt;

  @override
  List<Object?> get props => <Object?>[scheduledAt];
}

final class ThreadMessageSendQueued extends ThreadDetailEvent {
  const ThreadMessageSendQueued(this.body);
  final String body;

  @override
  List<Object?> get props => <Object?>[body];
}

final class _ThreadUndoCountdownTicked extends ThreadDetailEvent {
  const _ThreadUndoCountdownTicked();
}

final class ThreadMessageSendCancelled extends ThreadDetailEvent {
  const ThreadMessageSendCancelled();
}

final class ThreadMessageSendNowRequested extends ThreadDetailEvent {
  const ThreadMessageSendNowRequested();
}

final class ThreadRestoredDraftConsumed extends ThreadDetailEvent {
  const ThreadRestoredDraftConsumed();
}

final class ThreadMessageStarToggled extends ThreadDetailEvent {
  const ThreadMessageStarToggled(this.messageId, this.starred);
  final int messageId;
  final bool starred;

  @override
  List<Object?> get props => <Object?>[messageId, starred];
}

final class ThreadMessageLabelToggled extends ThreadDetailEvent {
  const ThreadMessageLabelToggled({
    required this.messageId,
    required this.labelId,
    required this.assign,
  });

  final int messageId;
  final String labelId;
  final bool assign;

  @override
  List<Object?> get props => <Object?>[messageId, labelId, assign];
}

final class ThreadMessageDeleted extends ThreadDetailEvent {
  const ThreadMessageDeleted(this.messageId);
  final int messageId;

  @override
  List<Object?> get props => <Object?>[messageId];
}

final class ThreadMissedTransactionReported extends ThreadDetailEvent {
  const ThreadMissedTransactionReported(this.message);
  final SmsMessage message;

  @override
  List<Object?> get props => <Object?>[message];
}

final class ThreadFeedbackCleared extends ThreadDetailEvent {
  const ThreadFeedbackCleared();
}

class ThreadDetailState extends Equatable {
  const ThreadDetailState({
    this.threadId = 0,
    this.thread,
    this.messages = const <SmsMessage>[],
    this.simCards = const <SimCard>[],
    this.selectedSubscriptionId,
    this.draftAttachments = const <String>[],
    this.scheduledAt,
    this.pendingSend,
    this.restoredDraftBody,
    this.isSending = false,
    this.isLoading = true,
    this.error,
    this.actionFeedback,
  });

  final int threadId;
  final SmsThread? thread;
  final List<SmsMessage> messages;
  final List<SimCard> simCards;
  final int? selectedSubscriptionId;
  final List<String> draftAttachments;
  final DateTime? scheduledAt;
  final PendingSendMessage? pendingSend;
  final String? restoredDraftBody;
  final bool isSending;
  final bool isLoading;
  final String? error;
  final String? actionFeedback;

  SimCard? get activeSim {
    if (simCards.isEmpty) return null;
    for (final sim in simCards) {
      if (sim.subscriptionId == selectedSubscriptionId) return sim;
    }
    return simCards.first;
  }

  ThreadDetailState copyWith({
    int? threadId,
    SmsThread? thread,
    List<SmsMessage>? messages,
    List<SimCard>? simCards,
    int? selectedSubscriptionId,
    List<String>? draftAttachments,
    DateTime? scheduledAt,
    bool clearScheduledAt = false,
    PendingSendMessage? pendingSend,
    bool clearPendingSend = false,
    String? restoredDraftBody,
    bool clearRestoredDraftBody = false,
    bool? isSending,
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? actionFeedback,
    bool clearActionFeedback = false,
  }) {
    return ThreadDetailState(
      threadId: threadId ?? this.threadId,
      thread: thread ?? this.thread,
      messages: messages ?? this.messages,
      simCards: simCards ?? this.simCards,
      selectedSubscriptionId:
          selectedSubscriptionId ?? this.selectedSubscriptionId,
      draftAttachments: draftAttachments ?? this.draftAttachments,
      scheduledAt:
          clearScheduledAt ? null : (scheduledAt ?? this.scheduledAt),
      pendingSend:
          clearPendingSend ? null : (pendingSend ?? this.pendingSend),
      restoredDraftBody: clearRestoredDraftBody
          ? null
          : (restoredDraftBody ?? this.restoredDraftBody),
      isSending: isSending ?? this.isSending,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      actionFeedback: clearActionFeedback
          ? null
          : (actionFeedback ?? this.actionFeedback),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        threadId,
        thread,
        messages,
        simCards,
        selectedSubscriptionId,
        draftAttachments,
        scheduledAt,
        pendingSend,
        restoredDraftBody,
        isSending,
        isLoading,
        error,
        actionFeedback,
      ];
}

/// Manages single-thread message stream, dual-SIM selection, MMS attachments,
/// scheduled send, 5-second undo-send countdown, OTP/star/label actions, and
/// manual expense flagging.
class ThreadDetailBloc extends Bloc<ThreadDetailEvent, ThreadDetailState> {
  ThreadDetailBloc({
    required SmsRepository smsRepository,
    ExpenseRepository? expenseRepository,
    Future<void> Function(SmsMessage message)? onManualExpenseRequested,
    Duration undoSendDuration = const Duration(seconds: 5),
  })  : _smsRepository = smsRepository,
        _expenseRepository = expenseRepository,
        _onManualExpenseRequested = onManualExpenseRequested,
        _undoSendDuration = undoSendDuration,
        super(const ThreadDetailState()) {
    on<ThreadDetailStarted>(_onStarted);
    on<_ThreadMessagesUpdated>(_onMessagesUpdated);
    on<_ThreadMessagesError>(_onMessagesError);
    on<ThreadSimSelected>(
      (event, emit) => emit(state.copyWith(selectedSubscriptionId: event.subscriptionId)),
    );
    on<ThreadAttachmentAdded>(_onAttachmentAdded);
    on<ThreadAttachmentRemoved>(_onAttachmentRemoved);
    on<ThreadScheduledAtChanged>(
      (event, emit) => emit(
        state.copyWith(
          scheduledAt: event.scheduledAt,
          clearScheduledAt: event.scheduledAt == null,
        ),
      ),
    );
    on<ThreadMessageSendQueued>(_onSendQueued);
    on<_ThreadUndoCountdownTicked>(_onUndoCountdownTicked);
    on<ThreadMessageSendCancelled>(_onSendCancelled);
    on<ThreadMessageSendNowRequested>(_onSendNowRequested);
    on<ThreadRestoredDraftConsumed>(
      (event, emit) => emit(state.copyWith(clearRestoredDraftBody: true)),
    );
    on<ThreadMessageStarToggled>(_onStarToggled);
    on<ThreadMessageLabelToggled>(_onLabelToggled);
    on<ThreadMessageDeleted>(_onMessageDeleted);
    on<ThreadMissedTransactionReported>(_onMissedTransactionReported);
    on<ThreadFeedbackCleared>(
      (event, emit) => emit(state.copyWith(clearActionFeedback: true)),
    );
  }

  final SmsRepository _smsRepository;
  final ExpenseRepository? _expenseRepository;
  final Future<void> Function(SmsMessage message)? _onManualExpenseRequested;
  final Duration _undoSendDuration;

  StreamSubscription<List<SmsMessage>>? _messagesSub;
  Timer? _undoTimer;
  String? _fallbackAddress;

  Future<void> _onStarted(
    ThreadDetailStarted event,
    Emitter<ThreadDetailState> emit,
  ) async {
    _fallbackAddress = event.fallbackAddress;
    emit(
      state.copyWith(
        threadId: event.threadId,
        isLoading: true,
        clearError: true,
      ),
    );

    unawaited(_messagesSub?.cancel());
    _messagesSub = _smsRepository.watchMessages(event.threadId).listen(
      (messages) {
        if (!isClosed) add(_ThreadMessagesUpdated(messages));
      },
      onError: (Object error) {
        if (!isClosed) add(_ThreadMessagesError(error.toString()));
      },
    );

    try {
      final thread = await _smsRepository.getThreadById(event.threadId);
      final sims = await _smsRepository.getSimCards();
      await _smsRepository.markThreadRead(event.threadId);

      if (isClosed) return;
      final defaultSimId = event.defaultSubscriptionId ??
          thread?.subscriptionId ??
          (sims.isNotEmpty
              ? sims.firstWhere((s) => s.isDefault, orElse: () => sims.first).subscriptionId
              : null);

      emit(
        state.copyWith(
          thread: thread ??
              (event.fallbackAddress != null
                  ? SmsThread(
                      threadId: event.threadId,
                      address: event.fallbackAddress!,
                      contactName: event.fallbackContactName,
                      snippet: '',
                      lastMessageAt: DateTime.now(),
                    )
                  : null),
          simCards: sims,
          selectedSubscriptionId: defaultSimId,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: 'Failed to load conversation: $e'));
    }
  }

  void _onMessagesUpdated(
    _ThreadMessagesUpdated event,
    Emitter<ThreadDetailState> emit,
  ) {
    final sorted = List<SmsMessage>.from(event.messages)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    if (sorted.any((m) => !m.isRead)) {
      unawaited(_smsRepository.markThreadRead(state.threadId));
    }

    emit(
      state.copyWith(
        messages: List<SmsMessage>.unmodifiable(sorted),
        isLoading: false,
        clearError: true,
      ),
    );
  }

  void _onMessagesError(
    _ThreadMessagesError event,
    Emitter<ThreadDetailState> emit,
  ) {
    emit(state.copyWith(isLoading: false, error: event.error));
  }

  void _onAttachmentAdded(
    ThreadAttachmentAdded event,
    Emitter<ThreadDetailState> emit,
  ) {
    final next = List<String>.from(state.draftAttachments);
    if (!next.contains(event.attachmentUri)) {
      next.add(event.attachmentUri);
    }
    emit(state.copyWith(draftAttachments: List<String>.unmodifiable(next)));
  }

  void _onAttachmentRemoved(
    ThreadAttachmentRemoved event,
    Emitter<ThreadDetailState> emit,
  ) {
    final next = state.draftAttachments
        .where((uri) => uri != event.attachmentUri)
        .toList(growable: false);
    emit(state.copyWith(draftAttachments: next));
  }

  Future<void> _onSendQueued(
    ThreadMessageSendQueued event,
    Emitter<ThreadDetailState> emit,
  ) async {
    final body = event.body.trim();
    if (body.isEmpty && state.draftAttachments.isEmpty) return;

    // If another message is still in undo countdown, flush it immediately first.
    if (state.pendingSend != null) {
      _undoTimer?.cancel();
      await _dispatchPending(state.pendingSend!, emit);
    }

    final address = state.thread?.address ??
        (state.messages.isNotEmpty ? state.messages.last.address : null) ??
        _fallbackAddress ??
        '';
    if (address.isEmpty) {
      emit(state.copyWith(error: 'No recipient address for this thread.'));
      return;
    }

    final totalSeconds = _undoSendDuration.inSeconds;
    final pending = PendingSendMessage(
      address: address,
      body: body,
      remainingSeconds: totalSeconds,
      totalSeconds: totalSeconds,
      subscriptionId: state.selectedSubscriptionId,
      attachmentUris: state.draftAttachments,
      scheduledAt: state.scheduledAt,
    );

    if (totalSeconds <= 0) {
      await _dispatchPending(pending, emit);
      return;
    }

    emit(
      state.copyWith(
        pendingSend: pending,
        draftAttachments: const <String>[],
        clearScheduledAt: true,
        clearError: true,
      ),
    );

    _undoTimer?.cancel();
    _undoTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) add(const _ThreadUndoCountdownTicked());
    });
  }

  Future<void> _onUndoCountdownTicked(
    _ThreadUndoCountdownTicked event,
    Emitter<ThreadDetailState> emit,
  ) async {
    final pending = state.pendingSend;
    if (pending == null) {
      _undoTimer?.cancel();
      return;
    }

    final nextSeconds = pending.remainingSeconds - 1;
    if (nextSeconds <= 0) {
      _undoTimer?.cancel();
      await _dispatchPending(pending, emit);
    } else {
      emit(
        state.copyWith(
          pendingSend: pending.copyWith(remainingSeconds: nextSeconds),
        ),
      );
    }
  }

  void _onSendCancelled(
    ThreadMessageSendCancelled event,
    Emitter<ThreadDetailState> emit,
  ) {
    final pending = state.pendingSend;
    _undoTimer?.cancel();
    if (pending == null) return;
    emit(
      state.copyWith(
        clearPendingSend: true,
        restoredDraftBody: pending.body,
        draftAttachments: pending.attachmentUris,
        scheduledAt: pending.scheduledAt,
        actionFeedback: 'Send cancelled — draft restored',
      ),
    );
  }

  Future<void> _onSendNowRequested(
    ThreadMessageSendNowRequested event,
    Emitter<ThreadDetailState> emit,
  ) async {
    final pending = state.pendingSend;
    if (pending == null) return;
    _undoTimer?.cancel();
    await _dispatchPending(pending, emit);
  }

  Future<void> _dispatchPending(
    PendingSendMessage pending,
    Emitter<ThreadDetailState> emit,
  ) async {
    emit(
      state.copyWith(
        clearPendingSend: true,
        isSending: true,
        clearError: true,
      ),
    );
    try {
      await _sendThroughRepository(pending);
      if (isClosed) return;
      emit(
        state.copyWith(
          isSending: false,
          actionFeedback: pending.scheduledAt != null
              ? 'Message scheduled'
              : 'Message sent',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isSending: false,
          error: 'Failed to send message: $e',
          restoredDraftBody: pending.body,
        ),
      );
    }
  }

  Future<void> _onStarToggled(
    ThreadMessageStarToggled event,
    Emitter<ThreadDetailState> emit,
  ) async {
    await _smsRepository.setMessageStarred(event.messageId, event.starred);
    emit(
      state.copyWith(
        actionFeedback: event.starred ? 'Message starred' : 'Star removed',
      ),
    );
  }

  Future<void> _onLabelToggled(
    ThreadMessageLabelToggled event,
    Emitter<ThreadDetailState> emit,
  ) async {
    if (event.assign) {
      await _smsRepository.assignLabelToMessage(event.messageId, event.labelId);
    } else {
      await _smsRepository.removeLabelFromMessage(
        event.messageId,
        event.labelId,
      );
    }
  }

  Future<void> _onMessageDeleted(
    ThreadMessageDeleted event,
    Emitter<ThreadDetailState> emit,
  ) async {
    await _smsRepository.deleteMessage(event.messageId);
    emit(state.copyWith(actionFeedback: 'Message deleted'));
  }

  Future<void> _onMissedTransactionReported(
    ThreadMissedTransactionReported event,
    Emitter<ThreadDetailState> emit,
  ) async {
    try {
      await _expenseRepository?.markSmsManuallyIncluded(event.message.id);
      if (_onManualExpenseRequested != null) {
        await _onManualExpenseRequested(event.message);
      }
      if (isClosed) return;
      emit(
        state.copyWith(
          actionFeedback: 'Added message to Expenses review queue',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: 'Could not add expense: $e'));
    }
  }

  /// Hands [pending] to the repository. Used by the normal dispatch path and
  /// by [close], so both send the exact same way.
  Future<void> _sendThroughRepository(PendingSendMessage pending) async {
    if (pending.attachmentUris.isNotEmpty) {
      await _smsRepository.sendMms(
        addresses: <String>[pending.address],
        body: pending.body.isEmpty ? null : pending.body,
        attachmentUris: pending.attachmentUris,
        subscriptionId: pending.subscriptionId,
      );
    } else {
      await _smsRepository.sendSms(
        address: pending.address,
        body: pending.body,
        subscriptionId: pending.subscriptionId,
        scheduledAt: pending.scheduledAt,
      );
    }
  }

  @override
  Future<void> close() async {
    _undoTimer?.cancel();
    unawaited(_messagesSub?.cancel());
    // Leaving the screen during the undo window means "I didn't undo", so the
    // queued message must still go out. The repository outlives this bloc.
    final pending = state.pendingSend;
    if (pending != null) {
      try {
        await _sendThroughRepository(pending);
      } catch (_) {
        // Nothing left to show the error on. The repository / platform layer
        // records a failed send in the provider, so the thread shows it.
      }
    }
    return super.close();
  }
}
