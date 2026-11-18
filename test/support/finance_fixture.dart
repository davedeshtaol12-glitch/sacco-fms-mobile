import 'package:dio/dio.dart';

import 'fake_sacco.dart';

/// Canned member financial API responses with the shapes of docs/MOBILE_API.md Part 2, for widget
/// and repository tests. The values here are test data for a fake; the app never contains any.
class FinanceFixture {
  FinanceFixture() {
    for (var i = 0; i < 60; i++) {
      final credit = i.isEven;
      final day = DateTime(2026, 11, 17).subtract(Duration(days: i));
      txns.add({
        'id': 'tx-$i',
        'kind': credit ? 'DEPOSIT' : 'WITHDRAWAL',
        'direction': credit ? 'CREDIT' : 'DEBIT',
        'amount': 100.0 + i,
        'balanceAfter': 12500.50 - i * 10,
        'date': _d(day),
        'at': '${_d(day)}T09:00:00Z',
        'reference': 'TX-${i.toString().padLeft(12, '0')}',
      });
    }
  }

  static String _d(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  final List<Map<String, dynamic>> txns = [];
  final List<Map<String, dynamic>> messages = [
    {'id': 'n1', 'subject': 'Statement ready', 'body': 'Your October statement is ready.', 'purpose': 'SERVICE', 'createdAt': '2026-11-16T08:00:00Z', 'read': false, 'readAt': null},
    {'id': 'n2', 'subject': 'Loan reminder', 'body': 'An installment is overdue.', 'purpose': 'REMINDER', 'createdAt': '2026-11-15T08:00:00Z', 'read': false, 'readAt': null},
    {'id': 'n3', 'subject': null, 'body': 'Welcome to your SACCO app.', 'purpose': 'SERVICE', 'createdAt': '2026-11-01T08:00:00Z', 'read': true, 'readAt': '2026-11-02T08:00:00Z'},
  ];
  final List<Map<String, dynamic>> updateRequests = [];
  int dashboardCalls = 0, transactionPages = 0;
  bool noData = false; // an empty SACCO record: no accounts, loans or shares
  bool dashboardFails = false;

  Map<String, dynamic> get a1 => {'id': 'acct-1', 'accountNumber': 'SAV-001', 'productName': 'Ordinary savings', 'status': 'ACTIVE', 'balance': 12500.50, 'heldAmount': 500.00, 'availableBalance': 12000.50, 'canDebit': true, 'canCredit': true, 'openedAt': '2025-01-10T08:00:00Z'};
  Map<String, dynamic> get a2 => {'id': 'acct-2', 'accountNumber': 'SAV-002', 'productName': 'Holiday savings', 'status': 'ACTIVE', 'balance': 300.00, 'heldAmount': 0.00, 'availableBalance': 300.00, 'canDebit': true, 'canCredit': true, 'openedAt': '2025-06-01T08:00:00Z'};
  Map<String, dynamic> get l1 => {'id': 'loan-1', 'loanNumber': 'LN-2026-001', 'productName': 'Business loan', 'status': 'ACTIVE', 'principal': 6000.00, 'principalOutstanding': 5000.00, 'annualRate': 0.15, 'disbursementDate': '2026-03-01', 'maturityDate': '2026-09-01', 'installments': 6, 'daysPastDue': 12, 'totalOverdue': 150.00, 'payableNow': 650.00, 'nextDueDate': '2026-12-01', 'nextDueAmount': 1100.00};
  Map<String, dynamic> get l2 => {'id': 'loan-2', 'loanNumber': 'LN-2025-009', 'productName': 'School fees loan', 'status': 'CLOSED', 'principal': 2000.00, 'principalOutstanding': 0.00, 'annualRate': 0.12, 'disbursementDate': '2025-02-01', 'maturityDate': '2025-08-01', 'installments': 6, 'daysPastDue': 0, 'totalOverdue': 0.00, 'payableNow': 0.00, 'nextDueDate': null, 'nextDueAmount': null};
  Map<String, dynamic> get share => {'accountId': 'sh-1', 'accountNumber': 'SH-001', 'productName': 'Ordinary share', 'sharesHeld': 5, 'nominalValue': 100.00, 'value': 500.00, 'status': 'ACTIVE', 'openedOn': '2025-01-10'};

  List<Map<String, dynamic>> get accounts => noData ? [] : [a1, a2];
  List<Map<String, dynamic>> get loans => noData ? [] : [l1, l2];
  List<Map<String, dynamic>> get shares => noData ? [] : [share];

  Map<String, dynamic> get profile => {
        'memberNumber': 'M-0001',
        'fullName': 'Amina Test',
        'maskedPhone': '******344',
        'email': 'amina@example.org',
        'address': null,
        'maskedNationalId': '******789',
        'dateOfBirth': '1990-05-05',
        'status': 'ACTIVE',
        'branchName': 'Main branch',
        'joinedOn': '2020-01-15',
        'linkedAccounts': [
          {'id': 'acct-1', 'accountNumber': 'SAV-001', 'alias': 'Salary account'}
        ],
        'pendingUpdates': updateRequests.where((u) => u['status'] == 'PENDING').toList(),
      };

  Map<String, dynamic> get dashboard => {
        'asOf': '2026-11-17',
        'memberNumber': 'M-0001',
        'memberName': 'Amina Test',
        'totals': noData ? {'savingsBalance': 0.0, 'loanOutstanding': 0.0, 'loanOverdue': 0.0, 'sharesHeld': 0, 'sharesValue': 0.0} : {'savingsBalance': 12800.50, 'loanOutstanding': 5000.00, 'loanOverdue': 150.00, 'sharesHeld': 5, 'sharesValue': 500.00},
        'accounts': accounts,
        'loans': loans,
        'shares': shares,
        'recentTransactions': noData ? [] : txns.take(10).toList(),
        'unreadNotifications': messages.where((m) => m['read'] == false).length,
        'pendingTransactions': 0,
      };

  ResponseBody _notFound() => jsonBody(404, {'error': 'Account not found', 'code': 'NOT_FOUND', 'status': 404, 'message': 'Account not found'});
  ResponseBody _page(List<Map<String, dynamic>> all, int page, int size) {
    final from = page * size;
    final items = from >= all.length ? <Map<String, dynamic>>[] : all.sublist(from, (from + size).clamp(0, all.length));
    return jsonBody(200, {'items': items, 'page': page, 'size': size, 'totalItems': all.length, 'totalPages': all.isEmpty ? 0 : (all.length + size - 1) ~/ size});
  }

  /// Returns null for paths this fixture does not serve.
  ResponseBody? handle(RequestOptions o) {
    const m = '/api/v1/mobile';
    final path = Uri.parse(o.path).path;
    final p = path.startsWith(m) ? path.substring(m.length) : null;
    if (p == null) return null;
    final q = o.uri.queryParameters;
    int qi(String k, int d) => int.tryParse(q[k] ?? '') ?? d;
    if (p == '/dashboard') {
      dashboardCalls++;
      return dashboardFails ? jsonBody(500, {'error': 'x'}) : jsonBody(200, dashboard);
    }
    if (p == '/savings/accounts') return jsonBody(200, accounts);
    final acct = RegExp(r'^/savings/accounts/([^/]+)(/.*)?$').firstMatch(p);
    if (acct != null) {
      final id = acct.group(1)!, rest = acct.group(2) ?? '';
      final mine = accounts.where((a) => a['id'] == id).toList();
      if (mine.isEmpty) return _notFound();
      if (rest.isEmpty) return jsonBody(200, mine.first);
      if (rest == '/transactions') {
        transactionPages++;
        var rows = id == 'acct-1' ? txns : <Map<String, dynamic>>[];
        if (q['from'] != null) rows = rows.where((t) => (t['date'] as String).compareTo(q['from']!) >= 0).toList();
        if (q['to'] != null) rows = rows.where((t) => (t['date'] as String).compareTo(q['to']!) <= 0).toList();
        return _page(rows, qi('page', 0), qi('size', 25));
      }
      if (rest == '/statement') {
        final rows = id == 'acct-1' ? txns.take(3).toList() : <Map<String, dynamic>>[];
        return jsonBody(200, {'accountId': id, 'accountNumber': mine.first['accountNumber'], 'from': q['from'], 'to': q['to'], 'openingBalance': 1000.00, 'totalCredits': 11500.50, 'totalDebits': 0.00, 'closingBalance': 12500.50, 'transactions': rows});
      }
    }
    if (p == '/loans') return jsonBody(200, loans);
    final loan = RegExp(r'^/loans/([^/]+)(/.*)?$').firstMatch(p);
    if (loan != null) {
      final id = loan.group(1)!, rest = loan.group(2) ?? '';
      final mine = loans.where((l) => l['id'] == id).toList();
      if (mine.isEmpty) return jsonBody(404, {'error': 'Loan not found', 'code': 'NOT_FOUND', 'status': 404, 'message': 'Loan not found'});
      if (rest.isEmpty) {
        final overdue = id == 'loan-1';
        return jsonBody(200, {
          'loan': mine.first,
          'arrears': {'daysPastDue': overdue ? 12 : 0, 'overdueInstallments': overdue ? 1 : 0, 'oldestOverdueDate': overdue ? '2026-11-05' : null, 'overduePrincipal': overdue ? 100.00 : 0.0, 'overdueInterest': overdue ? 40.00 : 0.0, 'penalties': overdue ? 10.00 : 0.0, 'charges': 0.0, 'totalOverdue': overdue ? 150.00 : 0.0},
          'accruedInterestReceivable': overdue ? 25.00 : 0.0,
        });
      }
      if (rest == '/schedule') {
        return jsonBody(200, [
          for (var i = 1; i <= 6; i++)
            {
              'number': i,
              'dueDate': '2026-${(i + 6).toString().padLeft(2, '0')}-05',
              'principalDue': 1000.00,
              'principalPaid': i <= 2 ? 1000.00 : 0.0,
              'interestDue': 100.00 - i,
              'interestPaid': i <= 2 ? 100.00 - i : 0.0,
              'penaltyAccrued': i == 3 ? 10.00 : 0.0,
              'penaltyPaid': 0.0,
              'penaltyWaived': 0.0,
              'status': i <= 2 ? 'PAID' : 'OPEN',
              'overdue': i == 3,
            }
        ]);
      }
      if (rest == '/repayments') {
        return jsonBody(200, id == 'loan-1'
            ? [
                {'id': 'r2', 'amount': 1100.00, 'paymentDate': '2026-10-05', 'channel': 'SAVINGS_ACCOUNT', 'status': 'POSTED', 'reference': null, 'penaltyPaid': 0.0, 'feesPaid': 0.0, 'interestPaid': 100.00, 'principalPaid': 1000.00},
                {'id': 'r1', 'amount': 1100.00, 'paymentDate': '2026-09-05', 'channel': 'SAVINGS_ACCOUNT', 'status': 'POSTED', 'reference': 'R1', 'penaltyPaid': 0.0, 'feesPaid': 0.0, 'interestPaid': 100.00, 'principalPaid': 1000.00},
              ]
            : []);
      }
    }
    if (p == '/shares') return jsonBody(200, shares);
    final st = RegExp(r'^/shares/([^/]+)/transactions$').firstMatch(p);
    if (st != null) {
      if (!shares.any((s) => s['accountId'] == st.group(1))) return jsonBody(404, {'error': 'Share account not found', 'code': 'NOT_FOUND', 'status': 404, 'message': 'Share account not found'});
      return jsonBody(200, [
        {'id': 'st1', 'kind': 'SUBSCRIBE', 'shares': 5, 'nominalValue': 100.00, 'amount': 500.00, 'sharesAfter': 5, 'date': '2025-01-10', 'reference': null}
      ]);
    }
    if (p == '/dividends') {
      return jsonBody(200, noData
          ? []
          : [
              {'id': 'd1', 'declarationCode': 'DIV-2025', 'kind': 'DIVIDEND', 'periodStart': '2025-01-01', 'periodEnd': '2025-12-31', 'amount': 50.00, 'adjusted': 0.0, 'settled': 50.00, 'outstanding': 0.0, 'status': 'OPEN'},
              {'id': 'd2', 'declarationCode': 'PAT-2025', 'kind': 'PATRONAGE', 'periodStart': '2025-01-01', 'periodEnd': '2025-12-31', 'amount': 20.00, 'adjusted': 0.0, 'settled': 0.0, 'outstanding': 20.00, 'status': 'HELD'},
            ]);
    }
    if (p == '/statement') {
      return jsonBody(200, {'from': q['from'], 'to': q['to'], 'memberNumber': 'M-0001', 'memberName': 'Amina Test', 'savings': [], 'shares': shares, 'shareTransactions': [], 'loans': loans, 'repayments': [], 'dividends': []});
    }
    if (p == '/notifications') {
      final unread = q['unread'] == 'true';
      return _page(messages.where((x) => !unread || x['read'] == false).toList(), qi('page', 0), qi('size', 25));
    }
    if (p == '/notifications/unread-count') return jsonBody(200, {'unread': messages.where((x) => x['read'] == false).length});
    if (p == '/notifications/read-all') {
      final n = messages.where((x) => x['read'] == false).length;
      for (final x in messages) {
        x['read'] = true;
        x['readAt'] ??= '2026-11-17T10:00:00Z';
      }
      return jsonBody(200, {'marked': n});
    }
    final rd = RegExp(r'^/notifications/([^/]+)/read$').firstMatch(p);
    if (rd != null) {
      final found = messages.where((x) => x['id'] == rd.group(1)).toList();
      if (found.isEmpty) return jsonBody(404, {'error': 'Notification not found', 'code': 'NOT_FOUND', 'status': 404, 'message': 'Notification not found'});
      found.first['read'] = true;
      found.first['readAt'] = '2026-11-17T10:00:00Z';
      return jsonBody(200, found.first);
    }
    if (p == '/profile') return jsonBody(200, profile);
    if (p == '/profile/update-requests' && o.method == 'POST') {
      final b = (o.data as Map).cast<String, dynamic>();
      if (updateRequests.any((u) => u['field'] == b['field'] && u['status'] == 'PENDING')) return jsonBody(409, {'error': 'A change is already waiting', 'code': 'CONFLICT', 'status': 409, 'message': 'A change to your ${(b['field'] as String).toLowerCase()} is already waiting for the SACCO'});
      final u = {'id': 'u${updateRequests.length + 1}', 'field': b['field'], 'proposedValue': b['value'], 'status': 'PENDING', 'reason': b['reason'], 'decisionNote': null, 'createdAt': '2026-11-17T10:00:00Z', 'decidedAt': null};
      updateRequests.add(u);
      return jsonBody(200, u);
    }
    final del = RegExp(r'^/profile/update-requests/([^/]+)$').firstMatch(p);
    if (del != null && o.method == 'DELETE') {
      final found = updateRequests.where((u) => u['id'] == del.group(1) && u['status'] == 'PENDING').toList();
      if (found.isEmpty) return jsonBody(404, {'error': 'Pending request not found', 'code': 'NOT_FOUND', 'status': 404, 'message': 'Pending request not found'});
      found.first['status'] = 'CANCELLED';
      return jsonBody(200, found.first);
    }
    return null;
  }
}
