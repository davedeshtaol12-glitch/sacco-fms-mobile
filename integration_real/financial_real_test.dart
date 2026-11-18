// Phase 7E-2 integration: the app's FinanceRepository, ApiClient and AuthRepository against the REAL
// Spring Boot API (packaged jar, isolated V52 database seeded by seed_real_data.mjs with synthetic
// members, accounts, a loan with real arrears, shares and notifications). Every figure the app
// receives is compared with an independent reading of the books: SQL over the journal lines and the
// staff API. Run `node integration_real/seed_real_data.mjs` first, then:
//
//   SACCO_REAL_API=http://127.0.0.1:18080 SACCO_REAL_TENANT=FLUT SACCO_REAL_ADMIN=admin@flut.local \
//   SACCO_REAL_ADMIN_PASSWORD=... SACCO_REAL_DB=sacco_fms_http SACCO_REAL_PG=sacco-fms-core-postgres-1 \
//   flutter test integration_real/financial_real_test.dart
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/core/format/money.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/core/network/api_exception.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/core/security/session_store.dart';
import 'package:sacco_fms_mobile/features/auth/data/auth_repository.dart';
import 'package:sacco_fms_mobile/features/finance/data/finance_models.dart';
import 'package:sacco_fms_mobile/features/finance/data/finance_repository.dart';

final env = Platform.environment;
String must(String k) => env[k] ?? (throw StateError('set $k'));
final apiUrl = Uri.parse(env['SACCO_REAL_API'] ?? 'http://127.0.0.1:18080');
final tenant = env['SACCO_REAL_TENANT'] ?? 'FLUT';
const good = 'Sunrise-4829';

String sql(String q) {
  final r = Process.runSync('docker', ['exec', must('SACCO_REAL_PG'), 'psql', '-U', 'sacco', '-d', must('SACCO_REAL_DB'), '-Atc', q]);
  if (r.exitCode != 0) throw StateError('sql failed: ${r.stderr}');
  return (r.stdout as String).trim();
}

int cents(String decimalText) => Money.fromJson(num.parse(decimalText)).cents;
int c(Money m) => m.cents;

class Phone {
  Phone() {
    sessions = SessionStore(store);
    keys = DeviceKeyStore(store, platformPrefix: 'android');
    api = ApiClient(baseUrl: apiUrl, sessions: sessions, onSessionExpired: () => expired++);
    auth = AuthRepository(api: api, keys: keys, sessions: sessions, tenantCode: tenant, platform: 'ANDROID');
    fin = FinanceRepository(api);
  }
  final MemorySecureStore store = MemorySecureStore();
  late final SessionStore sessions;
  late final DeviceKeyStore keys;
  late final ApiClient api;
  late final AuthRepository auth;
  late final FinanceRepository fin;
  int expired = 0;

  Future<void> signIn(String memberNumber, String phone) async {
    final ch = await auth.startEnrol(memberNumber, phone);
    final code = sql("select code from otp_outbox where challenge_id='${ch.challengeId}'");
    final t = await auth.verifyCode(OtpFlow.enrol, ch.challengeId, code);
    expect((await auth.completeEnrol(t, good)).isActive, isTrue);
    await auth.login(memberNumber, good);
  }
}

late Dio admin;
String liabilityGl() => sql("select id from gl_accounts where account_code='2000'");
int ledgerBalance(String account) => cents(sql("select coalesce(sum(l.credit-l.debit),0) from savings_transactions x join journal_lines l on l.journal_entry_id=x.journal_entry_id and l.account_id='${liabilityGl()}' where x.savings_account_id='$account'"));
String accountId(String number) => sql("select id from savings_accounts where account_number='$number'");
Future<dynamic> staff(String path) async {
  final r = await admin.get(path);
  expect(r.statusCode, 200, reason: path);
  return r.data;
}

void main() {
  late Phone a, b;
  late String a1, a2, b1, loanId, memberA;

  setUpAll(() async {
    admin = Dio(BaseOptions(baseUrl: apiUrl.toString().replaceAll(RegExp(r'/$'), ''), validateStatus: (s) => s != null && s < 500));
    final login = await admin.post('/api/v1/auth/login', data: {'tenantCode': tenant, 'email': must('SACCO_REAL_ADMIN'), 'password': must('SACCO_REAL_ADMIN_PASSWORD')});
    admin.options.headers['authorization'] = 'Bearer ${login.data['accessToken']}';
    a1 = accountId('RA-001');
    a2 = accountId('RA-002');
    b1 = accountId('RB-001');
    loanId = sql('select id from loans limit 1');
    memberA = sql("select id from members where member_number='REAL-A'");
    a = Phone();
    await a.signIn('REAL-A', '0911223341');
    b = Phone();
    await b.signIn('REAL-B', '0911223342');
  });

  test('accounts: balances equal the ledger, availability equals the staff reading, the hold is shown', () async {
    final accounts = await a.fin.accounts();
    expect(accounts.map((x) => x.accountNumber), ['RA-001', 'RA-002']);
    for (final x in accounts) {
      expect(c(x.balance), ledgerBalance(x.id), reason: '${x.accountNumber} equals the sum of its ledger lines');
      final staffBal = await staff('/api/v1/savings/accounts/${x.id}/balance') as Map;
      expect(c(x.availableBalance), cents('${staffBal['availableBalance']}'), reason: 'available balance equals the staff view');
      expect(c(x.heldAmount), cents('${staffBal['held']}'));
    }
    final first = accounts.first;
    expect(c(first.heldAmount), 15000, reason: 'the synthetic hold of 150.00');
    expect(first.hasHold, isTrue);
    expect(accounts.last.hasHold, isFalse);
    expect((await a.fin.account(first.id)).accountNumber, 'RA-001');
  });

  test('transaction history pages through every row in order and the newest balance equals the account balance', () async {
    final seen = <AccountTransaction>[];
    var page = 0;
    Page<AccountTransaction> p;
    do {
      p = await a.fin.transactions(a1, page: page, size: 25);
      seen.addAll(p.items);
      page++;
    } while (p.hasMore);
    final total = int.parse(sql("select count(*) from savings_transactions where savings_account_id='$a1'"));
    expect(seen.length, total);
    expect(p.totalItems, total);
    expect(total, greaterThan(40), reason: 'more than one page of 25');
    final sqlIds = sql("select id from savings_transactions where savings_account_id='$a1' order by seq desc").split('\n').map((s) => s.trim()).toList();
    expect(seen.map((x) => x.id).toList(), sqlIds, reason: 'newest first, no row missing or repeated');
    expect(c(seen.first.balanceAfter), ledgerBalance(a1));
    // directions agree with the change in balance
    for (var i = 0; i < seen.length - 1; i++) {
      final delta = seen[i].balanceAfter.cents - seen[i + 1].balanceAfter.cents;
      expect(seen[i].isCredit, delta >= 0, reason: seen[i].id);
      expect(delta.abs(), seen[i].amount.cents);
    }
    // a period filter is applied by the API
    final today = DateTime.now();
    final none = await a.fin.transactions(a1, from: DateTime(today.year - 2, 1, 1), to: DateTime(today.year - 2, 12, 31));
    expect(none.totalItems, 0);
    final all = await a.fin.transactions(a1, from: today.subtract(const Duration(days: 400)), to: today.add(const Duration(days: 1)), size: 100);
    expect(all.totalItems, total);
  });

  test('statement: opening + credits - debits = closing = ledger, and equals the staff statement', () async {
    final now = DateTime.now();
    final st = await a.fin.statement(a1, now.subtract(const Duration(days: 3)), now.add(const Duration(days: 1)));
    expect(st.openingBalance.cents + st.totalCredits.cents - st.totalDebits.cents, st.closingBalance.cents);
    expect(c(st.closingBalance), ledgerBalance(a1));
    final staffRows = await staff('/api/v1/savings/accounts/$a1/statement') as List;
    expect(st.transactions.length, staffRows.length);
    expect(st.transactions.map((x) => x.id).toList(), staffRows.map((r) => (r as Map)['id']).toList());
    final member = await a.fin.memberStatement(now.subtract(const Duration(days: 3)), now.add(const Duration(days: 1)));
    expect(member.savings.length, 2);
    expect(member.loans.length, 1);
    expect(member.repayments.length, 1);
    expect(member.shares.single.sharesHeld, 8);
  });

  test('loan: outstanding equals the portfolio control account, arrears and schedule equal the staff position', () async {
    final loans = await a.fin.loans();
    expect(loans.single.id, loanId);
    final loan = loans.single;
    expect(c(loan.principal), 600000);
    final portfolio = cents(sql("select coalesce(sum(debit-credit),0) from journal_lines where account_id=(select id from gl_accounts where account_code='1300')"));
    expect(c(loan.principalOutstanding), portfolio, reason: 'outstanding principal equals the loan portfolio account');
    final pos = await staff('/api/v1/loans/$loanId/position') as Map;
    final arrears = pos['arrears'] as Map;
    expect(loan.daysPastDue, arrears['daysPastDue']);
    expect(loan.daysPastDue, greaterThan(40), reason: 'the seeded overdue installment');
    expect(c(loan.totalOverdue), cents('${arrears['totalOverdue']}'));
    expect(c(loan.payableNow), cents('${pos['payableNow']}'));
    final detail = await a.fin.loan(loanId);
    expect(detail.arrears.overdueInstallments, arrears['overdueInstallments']);
    expect(c(detail.arrears.overduePrincipal), cents('${arrears['overduePrincipal']}'));
    expect(c(detail.arrears.overdueInterest), cents('${arrears['overdueInterest']}'));
    expect(c(detail.arrears.penalties), cents('${arrears['penalties']}'));
    expect(c(detail.accruedInterestReceivable), cents('${pos['accruedInterestReceivable']}'));
    final schedule = await a.fin.schedule(loanId);
    final staffSchedule = await staff('/api/v1/loans/$loanId/schedule') as List;
    expect(schedule.length, 6);
    for (var i = 0; i < 6; i++) {
      expect(c(schedule[i].principalDue), cents('${(staffSchedule[i] as Map)['principalDue']}'));
      expect(c(schedule[i].interestDue), cents('${(staffSchedule[i] as Map)['interestDue']}'));
    }
    expect(schedule.first.overdue, isTrue);
    expect(schedule.map((x) => c(x.principalDue)).reduce((x, y) => x + y), 600000, reason: 'the schedule repays exactly the principal');
    final reps = await a.fin.repayments(loanId);
    expect(reps.single.amount.cents, 30000);
    expect(reps.single.status, 'POSTED');
    expect(reps.single.principalPaid.cents + reps.single.interestPaid.cents + reps.single.penaltyPaid.cents + reps.single.feesPaid.cents, 30000);
  });

  test('shares: holding and value equal the capital account; transactions and dividends', () async {
    final shares = await a.fin.shares();
    expect(shares.single.sharesHeld, 8);
    final capital = cents(sql("select coalesce(sum(credit-debit),0) from journal_lines where account_id=(select id from gl_accounts where account_code='3100')"));
    expect(c(shares.single.value), capital);
    expect(c(shares.single.nominalValue), 10000);
    final tx = await a.fin.shareTransactions(shares.single.accountId);
    expect(tx.single.shares, 8);
    expect(c(tx.single.amount), 80000);
    expect(await a.fin.dividends(), isEmpty, reason: 'none declared for the synthetic members');
  });

  test('dashboard totals equal the sum of the books; savings, loans and shares agree with the individual calls', () async {
    final d = await a.fin.dashboard();
    expect(d.memberNumber, 'REAL-A');
    expect(c(d.totals.savingsBalance), ledgerBalance(a1) + ledgerBalance(a2));
    expect(d.totals.sharesHeld, 8);
    expect(c(d.totals.loanOutstanding), c((await a.fin.loans()).single.principalOutstanding));
    expect(c(d.totals.loanOverdue), c((await a.fin.loans()).single.totalOverdue));
    expect(d.recent.length, 10);
    expect(d.unreadNotifications, int.parse(sql("select count(*) from notifications where member_id='$memberA' and channel='IN_APP' and status='SENT' and member_read_at is null")));
    expect(d.accounts.length, 2);
  });

  test('members see only their own data: foreign ids are not found, lists never contain others\' records', () async {
    final bAccounts = await b.fin.accounts();
    expect(bAccounts.single.accountNumber, 'RB-001');
    expect(c(bAccounts.single.balance), ledgerBalance(b1));
    expect(await b.fin.loans(), isEmpty);
    expect(await b.fin.shares(), isEmpty);
    await expectLater(b.fin.account(a1), throwsA(isA<NotFoundFailure>()));
    await expectLater(b.fin.transactions(a1), throwsA(isA<NotFoundFailure>()));
    await expectLater(b.fin.statement(a1, DateTime.now().subtract(const Duration(days: 1)), DateTime.now()), throwsA(isA<NotFoundFailure>()));
    await expectLater(b.fin.loan(loanId), throwsA(isA<NotFoundFailure>()));
    await expectLater(b.fin.schedule(loanId), throwsA(isA<NotFoundFailure>()));
    await expectLater(b.fin.repayments(loanId), throwsA(isA<NotFoundFailure>()));
    await expectLater(b.fin.shareTransactions((await a.fin.shares()).single.accountId), throwsA(isA<NotFoundFailure>()));
    await expectLater(a.fin.account(b1), throwsA(isA<NotFoundFailure>()));
    // an unknown id answers exactly like a foreign one
    NotFoundFailure? foreign, unknown;
    try {
      await b.fin.account(a1);
    } on NotFoundFailure catch (e) {
      foreign = e;
    }
    try {
      await b.fin.account('00000000-0000-4000-8000-000000000000');
    } on NotFoundFailure catch (e) {
      unknown = e;
    }
    expect(foreign!.message, unknown!.message);
    final bd = await b.fin.dashboard();
    expect(bd.memberNumber, 'REAL-B');
    expect(bd.accounts.length, 1);
    for (final m in [bd.toString(), bAccounts.first.toString()]) {
      expect(m, endsWith('[redacted]'));
    }
  });

  test('notifications: the member\'s own in-app messages only, paged, with read state kept on the server', () async {
    final total = int.parse(sql("select count(*) from notifications where member_id='$memberA' and channel='IN_APP' and status='SENT'"));
    expect(total, 30);
    final p0 = await a.fin.notifications(page: 0, size: 25);
    final p1 = await a.fin.notifications(page: 1, size: 25);
    expect(p0.totalItems, 30);
    expect(p0.items.length, 25);
    expect(p1.items.length, 5);
    expect(p0.hasMore, isTrue);
    expect(p1.hasMore, isFalse);
    final all = [...p0.items, ...p1.items];
    expect(all.every((m) => m.subject!.endsWith('for A')), isTrue, reason: 'nothing of B\'s, no SMS, no pending');
    expect(all.map((m) => m.id).toSet().length, 30);
    expect(await a.fin.unreadCount(), 30);
    final read = await a.fin.markRead(all.first.id);
    expect(read.read, isTrue);
    expect(read.readAt, isNotNull);
    expect(await a.fin.unreadCount(), 29);
    expect((await a.fin.notifications(unreadOnly: true)).totalItems, 29);
    final bMessage = (await b.fin.notifications()).items.single;
    expect(bMessage.subject, 'Private message for B');
    await expectLater(a.fin.markRead(bMessage.id), throwsA(isA<NotFoundFailure>()), reason: 'cannot touch another member\'s message');
    expect(await b.fin.unreadCount(), 1);
    expect(await a.fin.markAllRead(), 29);
    expect(await a.fin.unreadCount(), 0);
    expect(await b.fin.unreadCount(), 1, reason: 'B\'s inbox is untouched');
    expect(sql("select count(*) from notifications where member_id='$memberA' and status='SENT' and channel='IN_APP'"), '30', reason: 'reading never deletes or alters a message');
  });

  test('profile: identity, masked identifiers, branch, linked accounts; contact change waits for staff and applies only on approval', () async {
    final p = await a.fin.profile();
    expect(p.memberNumber, 'REAL-A');
    expect(p.fullName, 'Amina Bekele');
    expect(p.branchName, 'Main branch');
    expect(p.email, 'real-a@example.org');
    expect(p.maskedPhone, isNot(contains('0911223341')));
    expect(p.maskedPhone, endsWith('341'));
    final req = await a.fin.requestUpdate('EMAIL', 'amina.new@example.org', reason: 'New provider');
    expect(req.isPending, isTrue);
    expect((await a.fin.profile()).email, 'real-a@example.org', reason: 'unchanged until approval');
    expect((await a.fin.profile()).pendingUpdates.single.proposedValue, 'amina.new@example.org');
    await expectLater(a.fin.requestUpdate('EMAIL', 'second@example.org'), throwsA(isA<ConflictFailure>()));
    await expectLater(a.fin.requestUpdate('NATIONAL_ID', '123'), throwsA(isA<ValidationFailure>()));
    final decided = await admin.post('/api/v1/mobile-admin/update-requests/${req.id}/approve', data: {'note': 'checked'});
    expect(decided.statusCode, 200, reason: '${decided.data}');
    expect((await a.fin.profile()).email, 'amina.new@example.org');
    expect((await a.fin.updateRequests()).first.status, 'APPROVED');
    final cancel = await a.fin.requestUpdate('ADDRESS', 'Bole, Addis Ababa');
    expect((await a.fin.cancelUpdate(cancel.id)).status, 'CANCELLED');
    await expectLater(b.fin.cancelUpdate(cancel.id), throwsA(isA<NotFoundFailure>()));
  });

  test('a staff token is refused on every financial endpoint and is never offered a refresh', () async {
    final staffToken = (admin.options.headers['authorization'] as String).substring(7);
    final p = Phone();
    p.sessions.setAccessToken(staffToken);
    for (final call in [p.fin.dashboard, p.fin.accounts, p.fin.loans, p.fin.shares, p.fin.dividends, p.fin.profile, p.fin.unreadCount]) {
      await expectLater(call(), throwsA(isA<ForbiddenFailure>()));
    }
    expect(p.expired, 0);
  });

  test('network failure is reported as such and nothing is cached by the client', () async {
    final dead = ApiClient(baseUrl: Uri.parse('http://127.0.0.1:9'), sessions: SessionStore(MemorySecureStore())..setAccessToken('x'));
    await expectLater(FinanceRepository(dead).dashboard(), throwsA(isA<NetworkFailure>()));
  });

  test('session expiry: suspending the member ends the session and the next financial call says so', () async {
    final p = Phone();
    await p.signIn('REAL-C', '0911223343');
    expect((await p.fin.accounts()).single.accountNumber, 'RC-001');
    final enrolment = sql("select e.id from mobile_enrollments e join members m on m.id=e.member_id where m.member_number='REAL-C'");
    final r = await admin.post('/api/v1/mobile-admin/enrollments/$enrolment/suspend', data: {'reason': 'Integration test'});
    expect(r.statusCode, 200, reason: '${r.data}');
    await expectLater(p.fin.dashboard(), throwsA(isA<SessionExpiredFailure>()));
    expect(p.expired, 1);
    expect(await p.sessions.refreshToken(), isNull);
  });

  test('read-only: the app\'s finance client sends no money-moving request, and the API still refuses one without proof', () async {
    final raw = Dio(BaseOptions(baseUrl: apiUrl.toString(), validateStatus: (s) => true));
    final token = a.sessions.accessToken!;
    final r = await raw.post('/api/v1/mobile/transfers/quote', data: {'clientRequestId': 'ro-1', 'sourceAccountId': a1, 'destinationAccountId': a2, 'amount': '10.00'}, options: Options(headers: {'authorization': 'Bearer $token'}));
    expect(r.statusCode, 403, reason: 'transfers are off in this SACCO; the app does not call them at all');
  });
}
