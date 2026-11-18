import '../../../core/format/date_format.dart';
import '../../../core/network/api_client.dart';
import 'finance_models.dart';

/// Read-only access to the member financial API (docs/MOBILE_API.md Part 2). Every call is for the
/// signed-in member: the API derives tenant and member from the access token, and this class never
/// sends a member or tenant identifier. Nothing here posts, transfers or changes a financial record;
/// the only writes are the member's own read marks and contact-change requests.
class FinanceRepository {
  FinanceRepository(this.api);
  final ApiClient api;

  static const _m = '/api/v1/mobile';

  Map<String, dynamic> _o(Object? v) => v as Map<String, dynamic>;
  List<T> _l<T>(Object? v, T Function(Map<String, dynamic>) f) => (v as List).map((e) => f(e as Map<String, dynamic>)).toList();

  Future<Dashboard> dashboard() async => Dashboard.fromJson(_o(await api.get('$_m/dashboard')));

  // savings
  Future<List<SavingsAccount>> accounts() async => _l(await api.get('$_m/savings/accounts'), SavingsAccount.fromJson);
  Future<SavingsAccount> account(String id) async => SavingsAccount.fromJson(_o(await api.get('$_m/savings/accounts/$id')));
  Future<Page<AccountTransaction>> transactions(String accountId, {DateTime? from, DateTime? to, int page = 0, int size = 25}) async {
    final q = <String>['page=$page', 'size=$size', if (from != null) 'from=${AppDateFormat.apiDate(from)}', if (to != null) 'to=${AppDateFormat.apiDate(to)}'];
    return Page.fromJson(_o(await api.get('$_m/savings/accounts/$accountId/transactions?${q.join('&')}')), AccountTransaction.fromJson);
  }

  Future<AccountStatement> statement(String accountId, DateTime from, DateTime to) async =>
      AccountStatement.fromJson(_o(await api.get('$_m/savings/accounts/$accountId/statement?from=${AppDateFormat.apiDate(from)}&to=${AppDateFormat.apiDate(to)}')));

  // loans
  Future<List<Loan>> loans() async => _l(await api.get('$_m/loans'), Loan.fromJson);
  Future<LoanDetail> loan(String id) async => LoanDetail.fromJson(_o(await api.get('$_m/loans/$id')));
  Future<List<Installment>> schedule(String id) async => _l(await api.get('$_m/loans/$id/schedule'), Installment.fromJson);
  Future<List<Repayment>> repayments(String id) async => _l(await api.get('$_m/loans/$id/repayments'), Repayment.fromJson);

  // shares and dividends
  Future<List<ShareHolding>> shares() async => _l(await api.get('$_m/shares'), ShareHolding.fromJson);
  Future<List<ShareTransaction>> shareTransactions(String accountId) async => _l(await api.get('$_m/shares/$accountId/transactions'), ShareTransaction.fromJson);
  Future<List<Dividend>> dividends() async => _l(await api.get('$_m/dividends'), Dividend.fromJson);

  Future<MemberStatement> memberStatement(DateTime from, DateTime to) async =>
      MemberStatement.fromJson(_o(await api.get('$_m/statement?from=${AppDateFormat.apiDate(from)}&to=${AppDateFormat.apiDate(to)}')));

  // notifications
  Future<Page<InboxMessage>> notifications({bool unreadOnly = false, int page = 0, int size = 25}) async =>
      Page.fromJson(_o(await api.get('$_m/notifications?page=$page&size=$size${unreadOnly ? '&unread=true' : ''}')), InboxMessage.fromJson);
  Future<int> unreadCount() async => ((_o(await api.get('$_m/notifications/unread-count')))['unread'] as num).toInt();
  Future<InboxMessage> markRead(String id) async => InboxMessage.fromJson(_o(await api.authedPost('$_m/notifications/$id/read')));
  Future<int> markAllRead() async => ((_o(await api.authedPost('$_m/notifications/read-all')))['marked'] as num).toInt();

  // profile
  Future<MemberProfile> profile() async => MemberProfile.fromJson(_o(await api.get('$_m/profile')));
  Future<List<UpdateRequest>> updateRequests() async => _l(await api.get('$_m/profile/update-requests'), UpdateRequest.fromJson);
  Future<UpdateRequest> requestUpdate(String field, String value, {String? reason}) async =>
      UpdateRequest.fromJson(_o(await api.authedPost('$_m/profile/update-requests', {'field': field, 'value': value, if (reason != null && reason.isNotEmpty) 'reason': reason})));
  Future<UpdateRequest> cancelUpdate(String id) async => UpdateRequest.fromJson(_o(await api.authedDelete('$_m/profile/update-requests/$id')));
}
