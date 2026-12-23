import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/sms_entities.dart';
import '../domain/repositories/sms_repository.dart';

/// Bulk actions available when multi-selecting threads in the inbox.
enum BulkThreadAction {
  archive,
  unarchive,
  mute,
  unmute,
  markRead,
  delete,
  applyLabel,
  blockSenderPattern,
}

sealed class ThreadsEvent extends Equatable {
  const ThreadsEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ThreadsStarted extends ThreadsEvent {
  const ThreadsStarted();
}

final class ThreadsTabChanged extends ThreadsEvent {
  const ThreadsTabChanged(this.tab);
  final SmsTab tab;

  @override
  List<Object?> get props => <Object?>[tab];
}

final class ThreadsArchivedViewToggled extends ThreadsEvent {
  const ThreadsArchivedViewToggled(this.showArchived);
  final bool showArchived;

  @override
  List<Object?> get props => <Object?>[showArchived];
}

final class ThreadsLabelFilterChanged extends ThreadsEvent {
  const ThreadsLabelFilterChanged(this.labelId);
  final String? labelId;

  @override
  List<Object?> get props => <Object?>[labelId];
}

final class ThreadsRefreshRequested extends ThreadsEvent {
  const ThreadsRefreshRequested();
}

final class _ThreadsUpdated extends ThreadsEvent {
  const _ThreadsUpdated(this.threads);
  final List<SmsThread> threads;

  @override
  List<Object?> get props => <Object?>[threads];
}

final class _ThreadsError extends ThreadsEvent {
  const _ThreadsError(this.message);
  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

final class ThreadPinToggled extends ThreadsEvent {
  const ThreadPinToggled(this.threadId, this.pinned);
  final int threadId;
  final bool pinned;

  @override
  List<Object?> get props => <Object?>[threadId, pinned];
}

final class ThreadArchiveToggled extends ThreadsEvent {
  const ThreadArchiveToggled(this.threadId, this.archived);
  final int threadId;
  final bool archived;

  @override
  List<Object?> get props => <Object?>[threadId, archived];
}

final class ThreadMuteToggled extends ThreadsEvent {
  const ThreadMuteToggled(this.threadId, this.muted);
  final int threadId;
  final bool muted;

  @override
  List<Object?> get props => <Object?>[threadId, muted];
}

final class ThreadMarkReadRequested extends ThreadsEvent {
  const ThreadMarkReadRequested(this.threadId);
  final int threadId;

  @override
  List<Object?> get props => <Object?>[threadId];
}

final class ThreadDeleteRequested extends ThreadsEvent {
  const ThreadDeleteRequested(this.threadId);
  final int threadId;

  @override
  List<Object?> get props => <Object?>[threadId];
}

final class ThreadSelectionToggled extends ThreadsEvent {
  const ThreadSelectionToggled(this.threadId);
  final int threadId;

  @override
  List<Object?> get props => <Object?>[threadId];
}

final class ThreadsSelectAllRequested extends ThreadsEvent {
  const ThreadsSelectAllRequested();
}

final class ThreadsClearSelection extends ThreadsEvent {
  const ThreadsClearSelection();
}

final class ThreadsBulkActionRequested extends ThreadsEvent {
  const ThreadsBulkActionRequested(
    this.action, {
    this.labelId,
    this.blockMatchType = BlockMatchType.exact,
    this.customBlockPattern,
  });

  final BulkThreadAction action;
  final String? labelId;
  final BlockMatchType blockMatchType;
  final String? customBlockPattern;

  @override
  List<Object?> get props => <Object?>[
        action,
        labelId,
        blockMatchType,
        customBlockPattern,
      ];
}

final class ThreadsStatusCleared extends ThreadsEvent {
  const ThreadsStatusCleared();
}

class ThreadsState extends Equatable {
  const ThreadsState({
    this.threads = const <SmsThread>[],
    this.activeTab = SmsTab.all,
    this.showArchived = false,
    this.activeLabelId,
    this.selectedThreadIds = const <int>{},
    this.isLoading = true,
    this.error,
    this.statusMessage,
  });

  final List<SmsThread> threads;
  final SmsTab activeTab;
  final bool showArchived;
  final String? activeLabelId;
  final Set<int> selectedThreadIds;
  final bool isLoading;
  final String? error;
  final String? statusMessage;

  bool get isInSelectionMode => selectedThreadIds.isNotEmpty;

  List<SmsThread> get pinnedThreads =>
      threads.where((t) => t.isPinned && !t.isArchived).toList(growable: false);

  List<SmsThread> get unpinnedThreads => threads
      .where((t) => !t.isPinned || t.isArchived)
      .toList(growable: false);

  int get totalUnreadCount =>
      threads.fold<int>(0, (sum, t) => sum + t.unreadCount);

  ThreadsState copyWith({
    List<SmsThread>? threads,
    SmsTab? activeTab,
    bool? showArchived,
    String? activeLabelId,
    bool clearActiveLabelId = false,
    Set<int>? selectedThreadIds,
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return ThreadsState(
      threads: threads ?? this.threads,
      activeTab: activeTab ?? this.activeTab,
      showArchived: showArchived ?? this.showArchived,
      activeLabelId:
          clearActiveLabelId ? null : (activeLabelId ?? this.activeLabelId),
      selectedThreadIds: selectedThreadIds ?? this.selectedThreadIds,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        threads,
        activeTab,
        showArchived,
        activeLabelId,
        selectedThreadIds,
        isLoading,
        error,
        statusMessage,
      ];
}

/// Manages inbox threads across auto-tabs, pinned state, swipe actions, and bulk selection.
class ThreadsBloc extends Bloc<ThreadsEvent, ThreadsState> {
  ThreadsBloc(this._smsRepository) : super(const ThreadsState()) {
    on<ThreadsStarted>(_onStarted);
    on<ThreadsTabChanged>(_onTabChanged);
    on<ThreadsArchivedViewToggled>(_onArchivedViewToggled);
    on<ThreadsLabelFilterChanged>(_onLabelFilterChanged);
    on<ThreadsRefreshRequested>(_onRefreshRequested);
    on<_ThreadsUpdated>(_onUpdated);
    on<_ThreadsError>(_onError);
    on<ThreadPinToggled>(_onPinToggled);
    on<ThreadArchiveToggled>(_onArchiveToggled);
    on<ThreadMuteToggled>(_onMuteToggled);
    on<ThreadMarkReadRequested>(_onMarkReadRequested);
    on<ThreadDeleteRequested>(_onDeleteRequested);
    on<ThreadSelectionToggled>(_onSelectionToggled);
    on<ThreadsSelectAllRequested>(_onSelectAll);
    on<ThreadsClearSelection>(_onClearSelection);
    on<ThreadsBulkActionRequested>(_onBulkActionRequested);
    on<ThreadsStatusCleared>(
      (event, emit) => emit(state.copyWith(clearStatusMessage: true)),
    );
  }

  final SmsRepository _smsRepository;
  StreamSubscription<List<SmsThread>>? _threadsSub;

  void _subscribe() {
    unawaited(_threadsSub?.cancel());
    _threadsSub = _smsRepository
        .watchThreads(
          tab: state.activeTab,
          includeArchived: state.showArchived,
          labelId: state.activeLabelId,
        )
        .listen(
          (threads) {
            if (!isClosed) add(_ThreadsUpdated(threads));
          },
          onError: (Object error) {
            if (!isClosed) add(_ThreadsError(error.toString()));
          },
        );
  }

  Future<void> _onStarted(
    ThreadsStarted event,
    Emitter<ThreadsState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    _subscribe();
  }

  Future<void> _onTabChanged(
    ThreadsTabChanged event,
    Emitter<ThreadsState> emit,
  ) async {
    if (event.tab == state.activeTab) return;
    emit(
      state.copyWith(
        activeTab: event.tab,
        selectedThreadIds: const <int>{},
        isLoading: true,
        clearError: true,
      ),
    );
    _subscribe();
  }

  Future<void> _onArchivedViewToggled(
    ThreadsArchivedViewToggled event,
    Emitter<ThreadsState> emit,
  ) async {
    emit(
      state.copyWith(
        showArchived: event.showArchived,
        selectedThreadIds: const <int>{},
        isLoading: true,
        clearError: true,
      ),
    );
    _subscribe();
  }

  Future<void> _onLabelFilterChanged(
    ThreadsLabelFilterChanged event,
    Emitter<ThreadsState> emit,
  ) async {
    emit(
      state.copyWith(
        activeLabelId: event.labelId,
        clearActiveLabelId: event.labelId == null,
        selectedThreadIds: const <int>{},
        isLoading: true,
        clearError: true,
      ),
    );
    _subscribe();
  }

  Future<void> _onRefreshRequested(
    ThreadsRefreshRequested event,
    Emitter<ThreadsState> emit,
  ) async {
    try {
      await _smsRepository.refresh();
    } catch (e) {
      emit(state.copyWith(error: 'Refresh failed: $e'));
    }
  }

  void _onUpdated(_ThreadsUpdated event, Emitter<ThreadsState> emit) {
    final visible = event.threads.where((t) {
      if (state.showArchived) {
        return t.isArchived && !t.isBlocked;
      }
      return !t.isArchived && !t.isBlocked;
    }).toList();

    visible.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.lastMessageAt.compareTo(a.lastMessageAt);
    });

    final validIds = visible.map((t) => t.threadId).toSet();
    final cleanedSelection =
        state.selectedThreadIds.where(validIds.contains).toSet();

    emit(
      state.copyWith(
        threads: List<SmsThread>.unmodifiable(visible),
        selectedThreadIds: cleanedSelection,
        isLoading: false,
        clearError: true,
      ),
    );
  }

  void _onError(_ThreadsError event, Emitter<ThreadsState> emit) {
    emit(state.copyWith(isLoading: false, error: event.message));
  }

  Future<void> _onPinToggled(
    ThreadPinToggled event,
    Emitter<ThreadsState> emit,
  ) async {
    await _smsRepository.setThreadPinned(event.threadId, event.pinned);
  }

  Future<void> _onArchiveToggled(
    ThreadArchiveToggled event,
    Emitter<ThreadsState> emit,
  ) async {
    final remaining = state.threads
        .where((t) => t.threadId != event.threadId)
        .toList(growable: false);
    emit(
      state.copyWith(
        threads: remaining,
        statusMessage:
            event.archived ? 'Conversation archived' : 'Moved to inbox',
      ),
    );
    await _smsRepository.setThreadArchived(event.threadId, event.archived);
  }

  Future<void> _onMuteToggled(
    ThreadMuteToggled event,
    Emitter<ThreadsState> emit,
  ) async {
    final updated = state.threads
        .map(
          (t) => t.threadId == event.threadId
              ? t.copyWith(isMuted: event.muted)
              : t,
        )
        .toList(growable: false);
    emit(
      state.copyWith(
        threads: updated,
        statusMessage:
            event.muted ? 'Notifications muted' : 'Notifications unmuted',
      ),
    );
    await _smsRepository.setThreadMuted(event.threadId, event.muted);
  }

  Future<void> _onMarkReadRequested(
    ThreadMarkReadRequested event,
    Emitter<ThreadsState> emit,
  ) async {
    await _smsRepository.markThreadRead(event.threadId);
  }

  Future<void> _onDeleteRequested(
    ThreadDeleteRequested event,
    Emitter<ThreadsState> emit,
  ) async {
    final remaining = state.threads
        .where((t) => t.threadId != event.threadId)
        .toList(growable: false);
    emit(
      state.copyWith(
        threads: remaining,
        statusMessage: 'Conversation deleted',
      ),
    );
    await _smsRepository.deleteThread(event.threadId);
  }

  void _onSelectionToggled(
    ThreadSelectionToggled event,
    Emitter<ThreadsState> emit,
  ) {
    final next = Set<int>.from(state.selectedThreadIds);
    if (next.contains(event.threadId)) {
      next.remove(event.threadId);
    } else {
      next.add(event.threadId);
    }
    emit(state.copyWith(selectedThreadIds: next));
  }

  void _onSelectAll(
    ThreadsSelectAllRequested event,
    Emitter<ThreadsState> emit,
  ) {
    emit(
      state.copyWith(
        selectedThreadIds: state.threads.map((t) => t.threadId).toSet(),
      ),
    );
  }

  void _onClearSelection(
    ThreadsClearSelection event,
    Emitter<ThreadsState> emit,
  ) {
    emit(state.copyWith(selectedThreadIds: const <int>{}));
  }

  Future<void> _onBulkActionRequested(
    ThreadsBulkActionRequested event,
    Emitter<ThreadsState> emit,
  ) async {
    final ids = state.selectedThreadIds.toList(growable: false);
    if (ids.isEmpty) return;

    final selectedThreads =
        state.threads.where((t) => state.selectedThreadIds.contains(t.threadId));

    switch (event.action) {
      case BulkThreadAction.archive:
        for (final id in ids) {
          await _smsRepository.setThreadArchived(id, true);
        }
        emit(
          state.copyWith(
            selectedThreadIds: const <int>{},
            statusMessage: 'Archived ${ids.length} conversation(s)',
          ),
        );
      case BulkThreadAction.unarchive:
        for (final id in ids) {
          await _smsRepository.setThreadArchived(id, false);
        }
        emit(
          state.copyWith(
            selectedThreadIds: const <int>{},
            statusMessage: 'Unarchived ${ids.length} conversation(s)',
          ),
        );
      case BulkThreadAction.mute:
        for (final id in ids) {
          await _smsRepository.setThreadMuted(id, true);
        }
        emit(
          state.copyWith(
            selectedThreadIds: const <int>{},
            statusMessage: 'Muted ${ids.length} conversation(s)',
          ),
        );
      case BulkThreadAction.unmute:
        for (final id in ids) {
          await _smsRepository.setThreadMuted(id, false);
        }
        emit(
          state.copyWith(
            selectedThreadIds: const <int>{},
            statusMessage: 'Unmuted ${ids.length} conversation(s)',
          ),
        );
      case BulkThreadAction.markRead:
        for (final id in ids) {
          await _smsRepository.markThreadRead(id);
        }
        emit(
          state.copyWith(
            selectedThreadIds: const <int>{},
            statusMessage: 'Marked ${ids.length} conversation(s) read',
          ),
        );
      case BulkThreadAction.delete:
        for (final id in ids) {
          await _smsRepository.deleteThread(id);
        }
        emit(
          state.copyWith(
            selectedThreadIds: const <int>{},
            statusMessage: 'Deleted ${ids.length} conversation(s)',
          ),
        );
      case BulkThreadAction.applyLabel:
        final labelId = event.labelId;
        if (labelId == null || labelId.isEmpty) return;
        for (final id in ids) {
          await _smsRepository.assignLabelToThread(id, labelId);
        }
        emit(
          state.copyWith(
            selectedThreadIds: const <int>{},
            statusMessage: 'Applied label to ${ids.length} conversation(s)',
          ),
        );
      case BulkThreadAction.blockSenderPattern:
        final custom = event.customBlockPattern?.trim();
        final patterns = (custom != null && custom.isNotEmpty)
            ? <String>[custom]
            : selectedThreads.map((t) => t.address).toSet().toList();
        final now = DateTime.now();
        for (var i = 0; i < patterns.length; i++) {
          await _smsRepository.blockSender(
            BlockedSenderPattern(
              id: 'blk_${now.microsecondsSinceEpoch}_$i',
              pattern: patterns[i],
              matchType: event.blockMatchType,
              reason: 'Blocked from inbox selection',
              createdAt: now,
            ),
          );
        }
        emit(
          state.copyWith(
            selectedThreadIds: const <int>{},
            statusMessage: 'Blocked ${patterns.length} sender pattern(s)',
          ),
        );
    }
  }

  @override
  Future<void> close() async {
    unawaited(_threadsSub?.cancel());
    return super.close();
  }
}
