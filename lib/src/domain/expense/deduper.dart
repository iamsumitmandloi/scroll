import '../entities/expense_entities.dart';

/// Which deduplication rule matched two transactions.
enum DedupeRule {
  refId,
  fuzzyWindow,
}

/// Match result identifying an existing transaction and the rule that matched.
class DedupeMatch {
  const DedupeMatch({
    required this.existing,
    required this.rule,
  });

  final MoneyTransaction existing;
  final DedupeRule rule;
}

/// Output of splitting a merged transaction to undo an incorrect merge.
class SplitResult {
  const SplitResult({
    this.remaining,
    required this.splitTransactions,
  });

  /// Updated original transaction with detached SMS ID(s) removed, or `null`
  /// when all source SMS IDs were split into standalone transactions.
  final MoneyTransaction? remaining;

  /// Newly created standalone transaction(s) for the detached SMS ID(s).
  final List<MoneyTransaction> splitTransactions;
}

/// Pure-Dart transaction deduplicator supporting:
/// - Rule 1: exact `refId` (UPI ref / RRN) merge
/// - Rule 2: fuzzy merge when `refId` is missing (same `amountPaise`, `direction`,
///   `accountLast4` or `counterparty`, merchant match, within configurable time window)
/// - `splitTransaction()` to undo an accidental merge while preserving `sourceSmsIds`
class Deduper {
  const Deduper({
    this.defaultWindow = const Duration(minutes: 10),
  });

  final Duration defaultWindow;

  /// Finds the first matching transaction in [candidates] using Rule 1 (exact `refId`)
  /// first, then Rule 2 (fuzzy window).
  DedupeMatch? findMatch(
    MoneyTransaction incoming,
    Iterable<MoneyTransaction> candidates, {
    Duration? window,
  }) {
    final effectiveWindow = window ?? defaultWindow;

    // Rule 1: Exact refId match takes priority regardless of small time skew.
    final incomingRef = _normalizeRefId(incoming.refId);
    if (incomingRef != null) {
      for (final candidate in candidates) {
        final candidateRef = _normalizeRefId(candidate.refId);
        if (candidateRef != null &&
            candidateRef == incomingRef &&
            _areCompatibleKindsForRefMerge(incoming, candidate)) {
          return DedupeMatch(existing: candidate, rule: DedupeRule.refId);
        }
      }
    }

    // Rule 2: No conflicting refId -> amountPaise + direction + (accountLast4 OR counterparty)
    // + merchant match + within time window.
    for (final candidate in candidates) {
      if (matchesFuzzyRule(incoming, candidate, window: effectiveWindow)) {
        return DedupeMatch(existing: candidate, rule: DedupeRule.fuzzyWindow);
      }
    }

    return null;
  }

  /// Evaluates Rule 2 between [a] and [b].
  bool matchesFuzzyRule(
    MoneyTransaction a,
    MoneyTransaction b, {
    Duration? window,
  }) {
    final effectiveWindow = window ?? defaultWindow;

    if (a.amountPaise <= 0 || a.amountPaise != b.amountPaise) {
      return false;
    }
    if (a.direction == TransactionDirection.none || a.direction != b.direction) {
      return false;
    }
    if (a.kind == TransactionKind.failed || b.kind == TransactionKind.failed) {
      return false;
    }

    // Do not fuzzy-merge two transactions that have different explicit refIds.
    final refA = _normalizeRefId(a.refId);
    final refB = _normalizeRefId(b.refId);
    if (refA != null && refB != null && refA != refB) {
      return false;
    }

    final diff = a.txnTime.difference(b.txnTime).abs();
    if (diff > effectiveWindow) {
      return false;
    }

    final sameAccount = _sameNonEmpty(a.accountLast4, b.accountLast4);
    final sameCounterparty = _partiesMatch(a.counterparty, b.counterparty);
    if (!sameAccount && !sameCounterparty) {
      return false;
    }

    return _merchantsMatch(a, b, counterpartyMatched: sameCounterparty);
  }

  /// Merges [incoming] into [existing], preserving all unique `sourceSmsIds`
  /// and keeping user edits intact.
  MoneyTransaction merge(
    MoneyTransaction existing,
    MoneyTransaction incoming, {
    DateTime? now,
  }) {
    final mergedSmsIds = <int>{
      ...existing.sourceSmsIds,
      ...incoming.sourceSmsIds,
    }.toList()
      ..sort();

    final timestamp = now ?? DateTime.now().toUtc();

    final bestRef = _normalizeRefId(existing.refId) != null
        ? existing.refId
        : incoming.refId;
    final bestBalance = existing.balanceAfterPaise ?? incoming.balanceAfterPaise;
    final bestAccountLast4 =
        _nonEmpty(existing.accountLast4) ?? _nonEmpty(incoming.accountLast4);
    final bestBankName =
        _nonEmpty(existing.bankName) ?? _nonEmpty(incoming.bankName);

    if (existing.isUserEdited) {
      return existing.copyWith(
        refId: bestRef,
        balanceAfterPaise: bestBalance,
        accountLast4: bestAccountLast4,
        bankName: bestBankName,
        sourceSmsIds: mergedSmsIds,
        updatedAt: timestamp,
      );
    }

    final bestInstrument = existing.instrument != Instrument.unknown
        ? existing.instrument
        : incoming.instrument;
    final bestDirection =
        (existing.direction == TransactionDirection.transfer ||
                incoming.direction == TransactionDirection.transfer)
            ? TransactionDirection.transfer
            : existing.direction;

    final bestMerchantId =
        _nonEmpty(existing.merchantId) ?? _nonEmpty(incoming.merchantId);
    final bestMerchantDisplay =
        _pickRicherName(existing.merchantDisplay, incoming.merchantDisplay);
    final bestMerchantRaw =
        _pickRicherName(existing.merchantRaw, incoming.merchantRaw);
    final bestCounterparty =
        _pickRicherName(existing.counterparty, incoming.counterparty);

    final bestCategory = existing.categoryId != 'other'
        ? existing.categoryId
        : incoming.categoryId;

    return existing.copyWith(
      direction: bestDirection,
      instrument: bestInstrument,
      accountLast4: bestAccountLast4,
      bankName: bestBankName,
      merchantId: bestMerchantId,
      merchantRaw: bestMerchantRaw,
      merchantDisplay: bestMerchantDisplay,
      counterparty: bestCounterparty,
      categoryId: bestCategory,
      refId: bestRef,
      txnTime: existing.txnTime.isBefore(incoming.txnTime)
          ? existing.txnTime
          : incoming.txnTime,
      balanceAfterPaise: bestBalance,
      sourceSmsIds: mergedSmsIds,
      confidence: existing.confidence >= incoming.confidence
          ? existing.confidence
          : incoming.confidence,
      updatedAt: timestamp,
    );
  }

  /// Deduplicates a list of candidate transactions in chronological order.
  List<MoneyTransaction> deduplicateAll(
    Iterable<MoneyTransaction> transactions, {
    Duration? window,
  }) {
    final sorted = transactions.toList()
      ..sort((a, b) => a.txnTime.compareTo(b.txnTime));
    final result = <MoneyTransaction>[];

    for (final txn in sorted) {
      final match = findMatch(txn, result, window: window);
      if (match == null) {
        result.add(txn);
      } else {
        final idx = result.indexWhere((t) => t.id == match.existing.id);
        result[idx] = merge(match.existing, txn);
      }
    }
    return result;
  }

  /// Splits a previously merged transaction back into separate transactions so
  /// an incorrect merge can be undone cleanly.
  ///
  /// - When [smsIdToSplitOut] is provided, only that SMS is detached from
  ///   [merged] into a new standalone transaction while [SplitResult.remaining]
  ///   retains the other `sourceSmsIds`.
  /// - When [smsIdToSplitOut] is `null`, every SMS in `merged.sourceSmsIds` is
  ///   split into its own standalone transaction and [SplitResult.remaining] is
  ///   `null`.
  /// - Pass [originalPerSmsTransactions] when available so split transactions
  ///   restore their original per-SMS fields (`refId`, `bankName`, `txnTime`, etc.).
  SplitResult splitTransaction({
    required MoneyTransaction merged,
    List<MoneyTransaction> originalPerSmsTransactions =
        const <MoneyTransaction>[],
    int? smsIdToSplitOut,
    DateTime? now,
  }) {
    final sourceIds = merged.sourceSmsIds.toSet().toList();
    if (sourceIds.length <= 1) {
      return SplitResult(
        remaining: merged,
        splitTransactions: const <MoneyTransaction>[],
      );
    }

    final timestamp = now ?? DateTime.now().toUtc();
    final bySmsId = <int, MoneyTransaction>{};
    for (final item in originalPerSmsTransactions) {
      for (final sid in item.sourceSmsIds) {
        bySmsId[sid] = item;
      }
    }

    if (smsIdToSplitOut != null) {
      if (!sourceIds.contains(smsIdToSplitOut)) {
        throw ArgumentError.value(
          smsIdToSplitOut,
          'smsIdToSplitOut',
          'SMS ID is not part of merged transaction ${merged.id}',
        );
      }

      final remainingIds =
          sourceIds.where((id) => id != smsIdToSplitOut).toList();
      final remaining = _rebuildFromSmsIds(
        base: merged,
        smsIds: remainingIds,
        bySmsId: bySmsId,
        preserveId: merged.id,
        now: timestamp,
      );
      final detached = _buildStandaloneForSms(
        fallback: merged,
        smsId: smsIdToSplitOut,
        original: bySmsId[smsIdToSplitOut],
        now: timestamp,
      );
      return SplitResult(
        remaining: remaining,
        splitTransactions: <MoneyTransaction>[detached],
      );
    }

    final splits = <MoneyTransaction>[
      for (final sid in sourceIds)
        _buildStandaloneForSms(
          fallback: merged,
          smsId: sid,
          original: bySmsId[sid],
          now: timestamp,
        ),
    ];
    return SplitResult(
      remaining: null,
      splitTransactions: splits,
    );
  }

  MoneyTransaction _rebuildFromSmsIds({
    required MoneyTransaction base,
    required List<int> smsIds,
    required Map<int, MoneyTransaction> bySmsId,
    required String preserveId,
    required DateTime now,
  }) {
    final originals = smsIds
        .map((id) => bySmsId[id])
        .whereType<MoneyTransaction>()
        .toList();
    if (originals.length == smsIds.length && originals.isNotEmpty) {
      var acc = originals.first.copyWith(
        id: preserveId,
        sourceSmsIds: <int>[smsIds.first],
        createdAt: base.createdAt,
        updatedAt: now,
      );
      for (var i = 1; i < originals.length; i++) {
        acc = merge(acc, originals[i], now: now);
      }
      return acc.copyWith(sourceSmsIds: smsIds, updatedAt: now);
    }

    return base.copyWith(
      sourceSmsIds: smsIds,
      updatedAt: now,
    );
  }

  MoneyTransaction _buildStandaloneForSms({
    required MoneyTransaction fallback,
    required int smsId,
    required MoneyTransaction? original,
    required DateTime now,
  }) {
    if (original != null) {
      return original.copyWith(
        id: 'txn_sms_$smsId',
        sourceSmsIds: <int>[smsId],
        createdAt: original.createdAt,
        updatedAt: now,
      );
    }
    return fallback.copyWith(
      id: '${fallback.id}_split_$smsId',
      sourceSmsIds: <int>[smsId],
      isUserEdited: false,
      createdAt: now,
      updatedAt: now,
    );
  }

  static bool _areCompatibleKindsForRefMerge(
    MoneyTransaction a,
    MoneyTransaction b,
  ) {
    if (a.kind == b.kind) return true;
    if (a.direction == TransactionDirection.transfer ||
        b.direction == TransactionDirection.transfer) {
      return a.kind != TransactionKind.refund &&
          b.kind != TransactionKind.refund &&
          a.kind != TransactionKind.failed &&
          b.kind != TransactionKind.failed;
    }
    return a.direction == b.direction;
  }

  static String? _normalizeRefId(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.trim().toUpperCase();
    if (cleaned.isEmpty ||
        cleaned == 'NULL' ||
        cleaned == 'N/A' ||
        cleaned == '-') {
      return null;
    }
    return cleaned;
  }

  static String? _nonEmpty(String? raw) {
    if (raw == null) return null;
    final t = raw.trim();
    return t.isEmpty ? null : t;
  }

  static bool _sameNonEmpty(String? a, String? b) {
    final na = _nonEmpty(a);
    final nb = _nonEmpty(b);
    if (na == null || nb == null) return false;
    return na.toLowerCase() == nb.toLowerCase();
  }

  static bool _partiesMatch(String? a, String? b) {
    final na = _normalizeParty(a);
    final nb = _normalizeParty(b);
    if (na == null || nb == null) return false;
    return na == nb || na.contains(nb) || nb.contains(na);
  }

  static bool _merchantsMatch(
    MoneyTransaction a,
    MoneyTransaction b, {
    required bool counterpartyMatched,
  }) {
    final idA = _nonEmpty(a.merchantId)?.toLowerCase();
    final idB = _nonEmpty(b.merchantId)?.toLowerCase();
    if (idA != null && idB != null) {
      return idA == idB;
    }

    final nameA = _normalizeParty(a.merchantDisplay ?? a.merchantRaw);
    final nameB = _normalizeParty(b.merchantDisplay ?? b.merchantRaw);
    if (nameA == null && nameB == null) {
      return counterpartyMatched;
    }
    if (nameA == null || nameB == null) {
      // Allow matching when one SMS carries counterparty equal to the other's merchant.
      final cpA = _normalizeParty(a.counterparty);
      final cpB = _normalizeParty(b.counterparty);
      if (nameA != null && cpB != null) {
        return nameA == cpB || nameA.contains(cpB) || cpB.contains(nameA);
      }
      if (nameB != null && cpA != null) {
        return nameB == cpA || nameB.contains(cpA) || cpA.contains(nameB);
      }
      return false;
    }
    return nameA == nameB || nameA.contains(nameB) || nameB.contains(nameA);
  }

  static String? _normalizeParty(String? raw) {
    if (raw == null) return null;
    final stripped = raw
        .toLowerCase()
        .replaceAll(RegExp(r'@[a-z0-9]+$'), '')
        .replaceAll(RegExp(r'\b(?:pvt|ltd|limited|india|systems|online|card\s+recharge)\b'), ' ')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
    return stripped.isEmpty ? null : stripped;
  }

  static String? _pickRicherName(String? a, String? b) {
    final na = _nonEmpty(a);
    final nb = _nonEmpty(b);
    if (na == null) return nb;
    if (nb == null) return na;
    // Prefer cleaner non-VPA display string when one is a raw VPA.
    if (na.contains('@') && !nb.contains('@')) return nb;
    if (nb.contains('@') && !na.contains('@')) return na;
    return na.length <= nb.length && !na.contains('*') ? na : nb;
  }
}
