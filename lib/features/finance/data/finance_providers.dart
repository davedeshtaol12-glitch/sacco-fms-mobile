import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import 'finance_models.dart';
import 'finance_repository.dart';

final financeRepositoryProvider = Provider<FinanceRepository>((ref) => FinanceRepository(ref.watch(apiClientProvider)));

/// Cache policy: financial data is cached **in memory only** (never written to disk or the keychain), only while a screen uses it (every provider is auto-disposed),
/// and every provider watches [dataEpochProvider], so sign-out, session expiry, device removal and a
/// different member signing in all discard it. A failed refresh keeps the last loaded value, which the
/// screens show with a notice.
FutureProvider<T> _cached<T>(Future<T> Function(FinanceRepository r) load) => FutureProvider.autoDispose<T>((ref) {
      ref.watch(dataEpochProvider);
      return load(ref.watch(financeRepositoryProvider));
    });



final dashboardProvider = _cached((r) => r.dashboard());
final accountsProvider = _cached((r) => r.accounts());
final loansProvider = _cached((r) => r.loans());
final sharesProvider = _cached((r) => r.shares());
final dividendsProvider = _cached((r) => r.dividends());
final financeProfileProvider = _cached((r) => r.profile());
final unreadCountProvider = _cached((r) => r.unreadCount());

final accountProvider = FutureProvider.autoDispose.family<SavingsAccount, String>((ref, id) {
  ref.watch(dataEpochProvider);
  return ref.watch(financeRepositoryProvider).account(id);
});
final loanDetailProvider = FutureProvider.autoDispose.family<LoanDetail, String>((ref, id) {
  ref.watch(dataEpochProvider);
  return ref.watch(financeRepositoryProvider).loan(id);
});
final scheduleProvider = FutureProvider.autoDispose.family<List<Installment>, String>((ref, id) {
  ref.watch(dataEpochProvider);
  return ref.watch(financeRepositoryProvider).schedule(id);
});
final repaymentsProvider = FutureProvider.autoDispose.family<List<Repayment>, String>((ref, id) {
  ref.watch(dataEpochProvider);
  return ref.watch(financeRepositoryProvider).repayments(id);
});
final shareTransactionsProvider = FutureProvider.autoDispose.family<List<ShareTransaction>, String>((ref, id) {
  ref.watch(dataEpochProvider);
  return ref.watch(financeRepositoryProvider).shareTransactions(id);
});

/// A period for statements and history filters (inclusive).
class DateRange {
  const DateRange(this.from, this.to);
  final DateTime from, to;
  @override
  bool operator ==(Object other) => other is DateRange && other.from == from && other.to == to;
  @override
  int get hashCode => Object.hash(from, to);
}

typedef StatementKey = ({String accountId, DateRange range});

final statementProvider = FutureProvider.autoDispose.family<AccountStatement, StatementKey>((ref, k) {
  ref.watch(dataEpochProvider);
  return ref.watch(financeRepositoryProvider).statement(k.accountId, k.range.from, k.range.to);
});
final memberStatementProvider = FutureProvider.autoDispose.family<MemberStatement, DateRange>((ref, range) {
  ref.watch(dataEpochProvider);
  return ref.watch(financeRepositoryProvider).memberStatement(range.from, range.to);
});

/// Server-side pagination state for a list.
class PagedState<T> {
  const PagedState({this.items = const [], this.nextPage = 0, this.hasMore = true, this.loading = false, this.error, this.total = 0});
  final List<T> items;
  final int nextPage;
  final bool hasMore, loading;
  final Object? error;
  final int total;
  bool get initialLoading => loading && items.isEmpty;
  PagedState<T> copyWith({List<T>? items, int? nextPage, bool? hasMore, bool? loading, Object? error, bool clearError = false, int? total}) => PagedState(
        items: items ?? this.items,
        nextPage: nextPage ?? this.nextPage,
        hasMore: hasMore ?? this.hasMore,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
        total: total ?? this.total,
      );
}

typedef TxnKey = ({String accountId, DateRange? range});

/// Transaction history of one account, a page at a time from the API (filters by period are the API's).
class TransactionsController extends Notifier<PagedState<AccountTransaction>> {
  TransactionsController(this.key);
  final TxnKey key;
  static const pageSize = 25;

  @override
  PagedState<AccountTransaction> build() {
    ref.watch(dataEpochProvider);
    Future.microtask(loadMore);
    return const PagedState(loading: true);
  }

  Future<void> loadMore() async {
    final s = state;
    if (!s.hasMore && s.items.isNotEmpty) return;
    if (s.loading && s.items.isNotEmpty) return;
    state = s.copyWith(loading: true, clearError: true);
    try {
      final p = await ref.read(financeRepositoryProvider).transactions(key.accountId, from: key.range?.from, to: key.range?.to, page: s.nextPage, size: pageSize);
      state = state.copyWith(items: [...state.items, ...p.items], nextPage: p.page + 1, hasMore: p.hasMore, loading: false, total: p.totalItems);
    } catch (e) {
      state = state.copyWith(loading: false, error: e);
    }
  }

  Future<void> refresh() async {
    state = const PagedState(loading: true);
    await loadMore();
  }
}

final transactionsProvider = NotifierProvider.autoDispose.family<TransactionsController, PagedState<AccountTransaction>, TxnKey>(TransactionsController.new);

/// The member's inbox, a page at a time.
class InboxController extends Notifier<PagedState<InboxMessage>> {
  static const pageSize = 25;

  @override
  PagedState<InboxMessage> build() {
    ref.watch(dataEpochProvider);
    Future.microtask(loadMore);
    return const PagedState(loading: true);
  }

  Future<void> loadMore() async {
    final s = state;
    if (!s.hasMore && s.items.isNotEmpty) return;
    if (s.loading && s.items.isNotEmpty) return;
    state = s.copyWith(loading: true, clearError: true);
    try {
      final p = await ref.read(financeRepositoryProvider).notifications(page: s.nextPage, size: pageSize);
      state = state.copyWith(items: [...state.items, ...p.items], nextPage: p.page + 1, hasMore: p.hasMore, loading: false, total: p.totalItems);
    } catch (e) {
      state = state.copyWith(loading: false, error: e);
    }
  }

  Future<void> refresh() async {
    state = const PagedState(loading: true);
    await loadMore();
    ref.invalidate(unreadCountProvider);
  }

  /// Marks one message read on the server, then in the list.
  Future<void> markRead(InboxMessage m) async {
    if (m.read) return;
    final updated = await ref.read(financeRepositoryProvider).markRead(m.id);
    state = state.copyWith(items: [for (final x in state.items) x.id == m.id ? updated : x]);
    ref.invalidate(unreadCountProvider);
    ref.invalidate(dashboardProvider);
  }

  Future<void> markAllRead() async {
    await ref.read(financeRepositoryProvider).markAllRead();
    state = state.copyWith(items: [for (final x in state.items) x.read ? x : x.asRead()]);
    ref.invalidate(unreadCountProvider);
    ref.invalidate(dashboardProvider);
  }
}

final inboxProvider = NotifierProvider.autoDispose<InboxController, PagedState<InboxMessage>>(InboxController.new);
