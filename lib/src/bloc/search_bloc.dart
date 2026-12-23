import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/sms_entities.dart';
import '../domain/repositories/sms_repository.dart';

sealed class SearchEvent extends Equatable {
  const SearchEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class SearchInitialized extends SearchEvent {
  const SearchInitialized({this.initialStarredOnly = false});
  final bool initialStarredOnly;

  @override
  List<Object?> get props => <Object?>[initialStarredOnly];
}

final class SearchQueryChanged extends SearchEvent {
  const SearchQueryChanged(this.query);
  final String query;

  @override
  List<Object?> get props => <Object?>[query];
}

final class SearchTabChanged extends SearchEvent {
  const SearchTabChanged(this.tab);
  final SmsTab? tab;

  @override
  List<Object?> get props => <Object?>[tab];
}

final class SearchSenderChanged extends SearchEvent {
  const SearchSenderChanged(this.sender);
  final String? sender;

  @override
  List<Object?> get props => <Object?>[sender];
}

final class SearchDateRangeChanged extends SearchEvent {
  const SearchDateRangeChanged({this.from, this.to});
  final DateTime? from;
  final DateTime? to;

  @override
  List<Object?> get props => <Object?>[from, to];
}

final class SearchStarredOnlyToggled extends SearchEvent {
  const SearchStarredOnlyToggled(this.starredOnly);
  final bool starredOnly;

  @override
  List<Object?> get props => <Object?>[starredOnly];
}

final class SearchHasOtpOnlyToggled extends SearchEvent {
  const SearchHasOtpOnlyToggled(this.hasOtpOnly);
  final bool hasOtpOnly;

  @override
  List<Object?> get props => <Object?>[hasOtpOnly];
}

final class SearchFiltersCleared extends SearchEvent {
  const SearchFiltersCleared();
}

class SearchState extends Equatable {
  const SearchState({
    this.query = '',
    this.tab,
    this.senderFilter,
    this.from,
    this.to,
    this.starredOnly = false,
    this.hasOtpOnly = false,
    this.results = const <SmsMessage>[],
    this.knownSenders = const <String>[],
    this.isLoading = false,
    this.error,
  });

  final String query;
  final SmsTab? tab;
  final String? senderFilter;
  final DateTime? from;
  final DateTime? to;
  final bool starredOnly;
  final bool hasOtpOnly;
  final List<SmsMessage> results;
  final List<String> knownSenders;
  final bool isLoading;
  final String? error;

  bool get hasActiveFilters =>
      tab != null ||
      (senderFilter != null && senderFilter!.isNotEmpty) ||
      from != null ||
      to != null ||
      starredOnly ||
      hasOtpOnly;

  SearchState copyWith({
    String? query,
    SmsTab? tab,
    bool clearTab = false,
    String? senderFilter,
    bool clearSenderFilter = false,
    DateTime? from,
    DateTime? to,
    bool clearDateRange = false,
    bool? starredOnly,
    bool? hasOtpOnly,
    List<SmsMessage>? results,
    List<String>? knownSenders,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      tab: clearTab ? null : (tab ?? this.tab),
      senderFilter:
          clearSenderFilter ? null : (senderFilter ?? this.senderFilter),
      from: clearDateRange ? null : (from ?? this.from),
      to: clearDateRange ? null : (to ?? this.to),
      starredOnly: starredOnly ?? this.starredOnly,
      hasOtpOnly: hasOtpOnly ?? this.hasOtpOnly,
      results: results ?? this.results,
      knownSenders: knownSenders ?? this.knownSenders,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        query,
        tab,
        senderFilter,
        from,
        to,
        starredOnly,
        hasOtpOnly,
        results,
        knownSenders,
        isLoading,
        error,
      ];
}

/// Full-text and metadata search BLoC across SMS messages and senders.
class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc(this._smsRepository) : super(const SearchState()) {
    on<SearchInitialized>(_onInitialized);
    on<SearchQueryChanged>(_onQueryChanged);
    on<SearchTabChanged>(_onTabChanged);
    on<SearchSenderChanged>(_onSenderChanged);
    on<SearchDateRangeChanged>(_onDateRangeChanged);
    on<SearchStarredOnlyToggled>(_onStarredOnlyToggled);
    on<SearchHasOtpOnlyToggled>(_onHasOtpOnlyToggled);
    on<SearchFiltersCleared>(_onFiltersCleared);
  }

  final SmsRepository _smsRepository;

  Future<void> _onInitialized(
    SearchInitialized event,
    Emitter<SearchState> emit,
  ) async {
    emit(
      state.copyWith(
        starredOnly: event.initialStarredOnly,
        isLoading: true,
        clearError: true,
      ),
    );
    await _loadKnownSenders(emit);
    await _executeSearch(emit);
  }

  Future<void> _onQueryChanged(
    SearchQueryChanged event,
    Emitter<SearchState> emit,
  ) async {
    emit(state.copyWith(query: event.query, isLoading: true, clearError: true));
    await _executeSearch(emit);
  }

  Future<void> _onTabChanged(
    SearchTabChanged event,
    Emitter<SearchState> emit,
  ) async {
    emit(
      state.copyWith(
        tab: event.tab,
        clearTab: event.tab == null,
        isLoading: true,
        clearError: true,
      ),
    );
    await _executeSearch(emit);
  }

  Future<void> _onSenderChanged(
    SearchSenderChanged event,
    Emitter<SearchState> emit,
  ) async {
    emit(
      state.copyWith(
        senderFilter: event.sender,
        clearSenderFilter: event.sender == null || event.sender!.isEmpty,
        isLoading: true,
        clearError: true,
      ),
    );
    await _executeSearch(emit);
  }

  Future<void> _onDateRangeChanged(
    SearchDateRangeChanged event,
    Emitter<SearchState> emit,
  ) async {
    emit(
      state.copyWith(
        from: event.from,
        to: event.to,
        clearDateRange: event.from == null && event.to == null,
        isLoading: true,
        clearError: true,
      ),
    );
    await _executeSearch(emit);
  }

  Future<void> _onStarredOnlyToggled(
    SearchStarredOnlyToggled event,
    Emitter<SearchState> emit,
  ) async {
    emit(
      state.copyWith(
        starredOnly: event.starredOnly,
        isLoading: true,
        clearError: true,
      ),
    );
    await _executeSearch(emit);
  }

  Future<void> _onHasOtpOnlyToggled(
    SearchHasOtpOnlyToggled event,
    Emitter<SearchState> emit,
  ) async {
    emit(
      state.copyWith(
        hasOtpOnly: event.hasOtpOnly,
        isLoading: true,
        clearError: true,
      ),
    );
    await _executeSearch(emit);
  }

  Future<void> _onFiltersCleared(
    SearchFiltersCleared event,
    Emitter<SearchState> emit,
  ) async {
    emit(
      state.copyWith(
        clearTab: true,
        clearSenderFilter: true,
        clearDateRange: true,
        starredOnly: false,
        hasOtpOnly: false,
        isLoading: true,
        clearError: true,
      ),
    );
    await _executeSearch(emit);
  }

  Future<void> _loadKnownSenders(Emitter<SearchState> emit) async {
    try {
      final threads = await _smsRepository.getThreads(
        tab: SmsTab.all,
        pageSize: 100,
        includeArchived: true,
      );
      if (isClosed) return;
      final senders = threads
          .map((t) => t.displayName)
          .where((s) => s.trim().isNotEmpty)
          .toSet()
          .toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      emit(state.copyWith(knownSenders: List<String>.unmodifiable(senders)));
    } catch (_) {
      // Non-fatal: sender chip suggestions stay empty if threads fail to load.
    }
  }

  Future<void> _executeSearch(Emitter<SearchState> emit) async {
    try {
      final senderNeedle = state.senderFilter?.trim();
      final raw = await _smsRepository.searchMessages(
        SmsSearchQuery(
          query: state.query.trim(),
          tab: state.tab == SmsTab.all ? null : state.tab,
          sender: (senderNeedle != null && senderNeedle.isNotEmpty)
              ? senderNeedle
              : null,
          hasOtpOnly: state.hasOtpOnly ? true : null,
          starredOnly: state.starredOnly ? true : null,
          from: state.from,
          to: state.to,
          limit: 200,
        ),
      );
      if (isClosed) return;

      final lowerSender = senderNeedle?.toLowerCase();
      final filtered = raw.where((msg) {
        if (state.starredOnly && !msg.isStarred) return false;
        if (state.hasOtpOnly && !msg.hasOtp) return false;
        if (state.tab != null && state.tab != SmsTab.all && msg.tab != state.tab) {
          return false;
        }
        if (state.from != null && msg.timestamp.isBefore(state.from!)) {
          return false;
        }
        if (state.to != null && msg.timestamp.isAfter(state.to!)) {
          return false;
        }
        if (lowerSender != null && lowerSender.isNotEmpty) {
          final addressLower = msg.address.toLowerCase();
          final nameLower = (msg.contactName ?? '').toLowerCase();
          if (!addressLower.contains(lowerSender) &&
              !nameLower.contains(lowerSender)) {
            return false;
          }
        }
        return true;
      }).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

      emit(
        state.copyWith(
          results: List<SmsMessage>.unmodifiable(filtered),
          isLoading: false,
          clearError: true,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, error: 'Search failed: $e'));
    }
  }
}
