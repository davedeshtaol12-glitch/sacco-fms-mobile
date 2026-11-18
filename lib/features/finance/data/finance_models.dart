import '../../../core/format/date_format.dart';
import '../../../core/format/money.dart';

/// Typed models of the member financial API (docs/MOBILE_API.md Part 2). They carry the values the
/// SACCO's books produced; the app never derives a balance, an instalment or an arrears figure.
/// Every model hides its content from toString so nothing financial can reach a log.

String _s(Map<String, dynamic> j, String k) => (j[k] as String?) ?? '';
DateTime _d(Map<String, dynamic> j, String k) => AppDateFormat.parseDate(j[k]) ?? DateTime.fromMillisecondsSinceEpoch(0);
DateTime? _dn(Map<String, dynamic> j, String k) => AppDateFormat.parseDate(j[k]);
DateTime? _i(Map<String, dynamic> j, String k) => AppDateFormat.parseInstant(j[k]);
Money _m(Map<String, dynamic> j, String k) => Money.fromJson(j[k]);
int _n(Map<String, dynamic> j, String k) => (j[k] as num?)?.toInt() ?? 0;
List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) => ((v as List?) ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

class Page<T> {
  const Page({required this.items, required this.page, required this.size, required this.totalItems, required this.totalPages});
  final List<T> items;
  final int page, size, totalItems, totalPages;
  bool get hasMore => page + 1 < totalPages;
  factory Page.fromJson(Map<String, dynamic> j, T Function(Map<String, dynamic>) f) =>
      Page(items: _list(j['items'], f), page: _n(j, 'page'), size: _n(j, 'size'), totalItems: _n(j, 'totalItems'), totalPages: _n(j, 'totalPages'));
  @override
  String toString() => 'Page[redacted]';
}

class SavingsAccount {
  const SavingsAccount({required this.id, required this.accountNumber, required this.productName, required this.status, required this.balance, required this.heldAmount, required this.availableBalance, required this.canDebit, required this.canCredit, required this.openedAt});
  final String id, accountNumber, productName, status;
  final Money balance, heldAmount, availableBalance;
  final bool canDebit, canCredit;
  final DateTime? openedAt;
  bool get hasHold => !heldAmount.isZero;
  bool get isActive => status == 'ACTIVE';
  factory SavingsAccount.fromJson(Map<String, dynamic> j) => SavingsAccount(
        id: _s(j, 'id'),
        accountNumber: _s(j, 'accountNumber'),
        productName: _s(j, 'productName'),
        status: _s(j, 'status'),
        balance: _m(j, 'balance'),
        heldAmount: _m(j, 'heldAmount'),
        availableBalance: _m(j, 'availableBalance'),
        canDebit: j['canDebit'] == true,
        canCredit: j['canCredit'] == true,
        openedAt: _i(j, 'openedAt'),
      );
  @override
  String toString() => 'SavingsAccount[redacted]';
}

class AccountTransaction {
  const AccountTransaction({required this.id, required this.kind, required this.direction, required this.amount, required this.balanceAfter, required this.date, required this.at, required this.reference});
  final String id, kind, direction, reference;
  final Money amount, balanceAfter;
  final DateTime date;
  final DateTime? at;
  bool get isCredit => direction == 'CREDIT';
  factory AccountTransaction.fromJson(Map<String, dynamic> j) => AccountTransaction(id: _s(j, 'id'), kind: _s(j, 'kind'), direction: _s(j, 'direction'), amount: _m(j, 'amount'), balanceAfter: _m(j, 'balanceAfter'), date: _d(j, 'date'), at: _i(j, 'at'), reference: _s(j, 'reference'));
  @override
  String toString() => 'AccountTransaction[redacted]';
}

class AccountStatement {
  const AccountStatement({required this.accountId, required this.accountNumber, required this.from, required this.to, required this.openingBalance, required this.totalCredits, required this.totalDebits, required this.closingBalance, required this.transactions});
  final String accountId, accountNumber;
  final DateTime from, to;
  final Money openingBalance, totalCredits, totalDebits, closingBalance;
  final List<AccountTransaction> transactions;
  factory AccountStatement.fromJson(Map<String, dynamic> j) => AccountStatement(
        accountId: _s(j, 'accountId'),
        accountNumber: _s(j, 'accountNumber'),
        from: _d(j, 'from'),
        to: _d(j, 'to'),
        openingBalance: _m(j, 'openingBalance'),
        totalCredits: _m(j, 'totalCredits'),
        totalDebits: _m(j, 'totalDebits'),
        closingBalance: _m(j, 'closingBalance'),
        transactions: _list(j['transactions'], AccountTransaction.fromJson),
      );
  @override
  String toString() => 'AccountStatement[redacted]';
}

class Loan {
  const Loan({required this.id, required this.loanNumber, required this.productName, required this.status, required this.principal, required this.principalOutstanding, required this.annualRate, required this.disbursementDate, required this.maturityDate, required this.installments, required this.daysPastDue, required this.totalOverdue, required this.payableNow, required this.nextDueDate, required this.nextDueAmount});
  final String id, loanNumber, productName, status;
  final Money principal, principalOutstanding, totalOverdue, payableNow;
  final Money? nextDueAmount;
  final double annualRate;
  final DateTime disbursementDate, maturityDate;
  final DateTime? nextDueDate;
  final int installments, daysPastDue;
  bool get isActive => status == 'ACTIVE';
  bool get isInArrears => daysPastDue > 0 || !totalOverdue.isZero;
  factory Loan.fromJson(Map<String, dynamic> j) => Loan(
        id: _s(j, 'id'),
        loanNumber: _s(j, 'loanNumber'),
        productName: _s(j, 'productName'),
        status: _s(j, 'status'),
        principal: _m(j, 'principal'),
        principalOutstanding: _m(j, 'principalOutstanding'),
        annualRate: (j['annualRate'] as num?)?.toDouble() ?? 0,
        disbursementDate: _d(j, 'disbursementDate'),
        maturityDate: _d(j, 'maturityDate'),
        installments: _n(j, 'installments'),
        daysPastDue: _n(j, 'daysPastDue'),
        totalOverdue: _m(j, 'totalOverdue'),
        payableNow: _m(j, 'payableNow'),
        nextDueDate: _dn(j, 'nextDueDate'),
        nextDueAmount: j['nextDueAmount'] == null ? null : _m(j, 'nextDueAmount'),
      );
  @override
  String toString() => 'Loan[redacted]';
}

class LoanArrears {
  const LoanArrears({required this.daysPastDue, required this.overdueInstallments, required this.oldestOverdueDate, required this.overduePrincipal, required this.overdueInterest, required this.penalties, required this.charges, required this.totalOverdue});
  final int daysPastDue, overdueInstallments;
  final DateTime? oldestOverdueDate;
  final Money overduePrincipal, overdueInterest, penalties, charges, totalOverdue;
  factory LoanArrears.fromJson(Map<String, dynamic> j) => LoanArrears(daysPastDue: _n(j, 'daysPastDue'), overdueInstallments: _n(j, 'overdueInstallments'), oldestOverdueDate: _dn(j, 'oldestOverdueDate'), overduePrincipal: _m(j, 'overduePrincipal'), overdueInterest: _m(j, 'overdueInterest'), penalties: _m(j, 'penalties'), charges: _m(j, 'charges'), totalOverdue: _m(j, 'totalOverdue'));
  @override
  String toString() => 'LoanArrears[redacted]';
}

class LoanDetail {
  const LoanDetail({required this.loan, required this.arrears, required this.accruedInterestReceivable});
  final Loan loan;
  final LoanArrears arrears;
  final Money accruedInterestReceivable;
  factory LoanDetail.fromJson(Map<String, dynamic> j) => LoanDetail(loan: Loan.fromJson(j['loan'] as Map<String, dynamic>), arrears: LoanArrears.fromJson(j['arrears'] as Map<String, dynamic>), accruedInterestReceivable: _m(j, 'accruedInterestReceivable'));
  @override
  String toString() => 'LoanDetail[redacted]';
}

class Installment {
  const Installment({required this.number, required this.dueDate, required this.principalDue, required this.principalPaid, required this.interestDue, required this.interestPaid, required this.penaltyAccrued, required this.penaltyPaid, required this.penaltyWaived, required this.status, required this.overdue});
  final int number;
  final DateTime dueDate;
  final Money principalDue, principalPaid, interestDue, interestPaid, penaltyAccrued, penaltyPaid, penaltyWaived;
  final String status;
  final bool overdue;
  factory Installment.fromJson(Map<String, dynamic> j) => Installment(number: _n(j, 'number'), dueDate: _d(j, 'dueDate'), principalDue: _m(j, 'principalDue'), principalPaid: _m(j, 'principalPaid'), interestDue: _m(j, 'interestDue'), interestPaid: _m(j, 'interestPaid'), penaltyAccrued: _m(j, 'penaltyAccrued'), penaltyPaid: _m(j, 'penaltyPaid'), penaltyWaived: _m(j, 'penaltyWaived'), status: _s(j, 'status'), overdue: j['overdue'] == true);
  @override
  String toString() => 'Installment[redacted]';
}

class Repayment {
  const Repayment({required this.id, required this.amount, required this.paymentDate, required this.channel, required this.status, required this.reference, required this.penaltyPaid, required this.feesPaid, required this.interestPaid, required this.principalPaid});
  final String id, channel, status;
  final String? reference;
  final Money amount, penaltyPaid, feesPaid, interestPaid, principalPaid;
  final DateTime paymentDate;
  factory Repayment.fromJson(Map<String, dynamic> j) => Repayment(id: _s(j, 'id'), amount: _m(j, 'amount'), paymentDate: _d(j, 'paymentDate'), channel: _s(j, 'channel'), status: _s(j, 'status'), reference: j['reference'] as String?, penaltyPaid: _m(j, 'penaltyPaid'), feesPaid: _m(j, 'feesPaid'), interestPaid: _m(j, 'interestPaid'), principalPaid: _m(j, 'principalPaid'));
  @override
  String toString() => 'Repayment[redacted]';
}

class ShareHolding {
  const ShareHolding({required this.accountId, required this.accountNumber, required this.productName, required this.sharesHeld, required this.nominalValue, required this.value, required this.status, required this.openedOn});
  final String accountId, accountNumber, productName, status;
  final int sharesHeld;
  final Money nominalValue, value;
  final DateTime openedOn;
  factory ShareHolding.fromJson(Map<String, dynamic> j) => ShareHolding(accountId: _s(j, 'accountId'), accountNumber: _s(j, 'accountNumber'), productName: _s(j, 'productName'), sharesHeld: _n(j, 'sharesHeld'), nominalValue: _m(j, 'nominalValue'), value: _m(j, 'value'), status: _s(j, 'status'), openedOn: _d(j, 'openedOn'));
  @override
  String toString() => 'ShareHolding[redacted]';
}

class ShareTransaction {
  const ShareTransaction({required this.id, required this.kind, required this.shares, required this.nominalValue, required this.amount, required this.sharesAfter, required this.date, required this.reference});
  final String id, kind;
  final String? reference;
  final int shares, sharesAfter;
  final Money nominalValue, amount;
  final DateTime date;
  factory ShareTransaction.fromJson(Map<String, dynamic> j) => ShareTransaction(id: _s(j, 'id'), kind: _s(j, 'kind'), shares: _n(j, 'shares'), nominalValue: _m(j, 'nominalValue'), amount: _m(j, 'amount'), sharesAfter: _n(j, 'sharesAfter'), date: _d(j, 'date'), reference: j['reference'] as String?);
  @override
  String toString() => 'ShareTransaction[redacted]';
}

class Dividend {
  const Dividend({required this.id, required this.declarationCode, required this.kind, required this.periodStart, required this.periodEnd, required this.amount, required this.adjusted, required this.settled, required this.outstanding, required this.status});
  final String id, declarationCode, kind, status;
  final DateTime periodStart, periodEnd;
  final Money amount, adjusted, settled, outstanding;
  bool get isHeld => status == 'HELD';
  factory Dividend.fromJson(Map<String, dynamic> j) => Dividend(id: _s(j, 'id'), declarationCode: _s(j, 'declarationCode'), kind: _s(j, 'kind'), periodStart: _d(j, 'periodStart'), periodEnd: _d(j, 'periodEnd'), amount: _m(j, 'amount'), adjusted: _m(j, 'adjusted'), settled: _m(j, 'settled'), outstanding: _m(j, 'outstanding'), status: _s(j, 'status'));
  @override
  String toString() => 'Dividend[redacted]';
}

class DashboardTotals {
  const DashboardTotals({required this.savingsBalance, required this.loanOutstanding, required this.loanOverdue, required this.sharesHeld, required this.sharesValue});
  final Money savingsBalance, loanOutstanding, loanOverdue, sharesValue;
  final int sharesHeld;
  factory DashboardTotals.fromJson(Map<String, dynamic> j) => DashboardTotals(savingsBalance: _m(j, 'savingsBalance'), loanOutstanding: _m(j, 'loanOutstanding'), loanOverdue: _m(j, 'loanOverdue'), sharesHeld: _n(j, 'sharesHeld'), sharesValue: _m(j, 'sharesValue'));
  @override
  String toString() => 'DashboardTotals[redacted]';
}

class Dashboard {
  const Dashboard({required this.asOf, required this.memberNumber, required this.memberName, required this.totals, required this.accounts, required this.loans, required this.shares, required this.recent, required this.unreadNotifications, required this.pendingTransactions});
  final DateTime asOf;
  final String memberNumber, memberName;
  final DashboardTotals totals;
  final List<SavingsAccount> accounts;
  final List<Loan> loans;
  final List<ShareHolding> shares;
  final List<AccountTransaction> recent;
  final int unreadNotifications, pendingTransactions;
  factory Dashboard.fromJson(Map<String, dynamic> j) => Dashboard(
        asOf: _d(j, 'asOf'),
        memberNumber: _s(j, 'memberNumber'),
        memberName: _s(j, 'memberName'),
        totals: DashboardTotals.fromJson(j['totals'] as Map<String, dynamic>),
        accounts: _list(j['accounts'], SavingsAccount.fromJson),
        loans: _list(j['loans'], Loan.fromJson),
        shares: _list(j['shares'], ShareHolding.fromJson),
        recent: _list(j['recentTransactions'], AccountTransaction.fromJson),
        unreadNotifications: _n(j, 'unreadNotifications'),
        pendingTransactions: _n(j, 'pendingTransactions'),
      );
  @override
  String toString() => 'Dashboard[redacted]';
}

class MemberStatement {
  const MemberStatement({required this.from, required this.to, required this.memberNumber, required this.memberName, required this.savings, required this.shares, required this.shareTransactions, required this.loans, required this.repayments, required this.dividends});
  final DateTime from, to;
  final String memberNumber, memberName;
  final List<AccountStatement> savings;
  final List<ShareHolding> shares;
  final List<ShareTransaction> shareTransactions;
  final List<Loan> loans;
  final List<Repayment> repayments;
  final List<Dividend> dividends;
  factory MemberStatement.fromJson(Map<String, dynamic> j) => MemberStatement(
        from: _d(j, 'from'),
        to: _d(j, 'to'),
        memberNumber: _s(j, 'memberNumber'),
        memberName: _s(j, 'memberName'),
        savings: _list(j['savings'], AccountStatement.fromJson),
        shares: _list(j['shares'], ShareHolding.fromJson),
        shareTransactions: _list(j['shareTransactions'], ShareTransaction.fromJson),
        loans: _list(j['loans'], Loan.fromJson),
        repayments: _list(j['repayments'], Repayment.fromJson),
        dividends: _list(j['dividends'], Dividend.fromJson),
      );
  @override
  String toString() => 'MemberStatement[redacted]';
}

class InboxMessage {
  const InboxMessage({required this.id, required this.subject, required this.body, required this.purpose, required this.createdAt, required this.read, required this.readAt});
  final String id, body, purpose;
  final String? subject;
  final DateTime? createdAt, readAt;
  final bool read;
  factory InboxMessage.fromJson(Map<String, dynamic> j) => InboxMessage(id: _s(j, 'id'), subject: j['subject'] as String?, body: _s(j, 'body'), purpose: _s(j, 'purpose'), createdAt: _i(j, 'createdAt'), read: j['read'] == true, readAt: _i(j, 'readAt'));
  InboxMessage asRead() => InboxMessage(id: id, subject: subject, body: body, purpose: purpose, createdAt: createdAt, read: true, readAt: readAt ?? DateTime.now());
  @override
  String toString() => 'InboxMessage[redacted]';
}

class LinkedAccount {
  const LinkedAccount({required this.id, required this.accountNumber, required this.alias});
  final String id, accountNumber;
  final String? alias;
  factory LinkedAccount.fromJson(Map<String, dynamic> j) => LinkedAccount(id: _s(j, 'id'), accountNumber: _s(j, 'accountNumber'), alias: j['alias'] as String?);
  @override
  String toString() => 'LinkedAccount[redacted]';
}

class UpdateRequest {
  const UpdateRequest({required this.id, required this.field, required this.proposedValue, required this.status, required this.reason, required this.decisionNote, required this.createdAt, required this.decidedAt});
  final String id, field, proposedValue, status;
  final String? reason, decisionNote;
  final DateTime? createdAt, decidedAt;
  bool get isPending => status == 'PENDING';
  factory UpdateRequest.fromJson(Map<String, dynamic> j) => UpdateRequest(id: _s(j, 'id'), field: _s(j, 'field'), proposedValue: _s(j, 'proposedValue'), status: _s(j, 'status'), reason: j['reason'] as String?, decisionNote: j['decisionNote'] as String?, createdAt: _i(j, 'createdAt'), decidedAt: _i(j, 'decidedAt'));
  @override
  String toString() => 'UpdateRequest[redacted]';
}

class MemberProfile {
  const MemberProfile({required this.memberNumber, required this.fullName, required this.maskedPhone, required this.email, required this.address, required this.maskedNationalId, required this.dateOfBirth, required this.status, required this.branchName, required this.joinedOn, required this.linkedAccounts, required this.pendingUpdates});
  final String memberNumber, fullName, status;
  final String? maskedPhone, email, address, maskedNationalId, branchName;
  final DateTime? dateOfBirth, joinedOn;
  final List<LinkedAccount> linkedAccounts;
  final List<UpdateRequest> pendingUpdates;
  factory MemberProfile.fromJson(Map<String, dynamic> j) => MemberProfile(
        memberNumber: _s(j, 'memberNumber'),
        fullName: _s(j, 'fullName'),
        maskedPhone: j['maskedPhone'] as String?,
        email: j['email'] as String?,
        address: j['address'] as String?,
        maskedNationalId: j['maskedNationalId'] as String?,
        dateOfBirth: _dn(j, 'dateOfBirth'),
        status: _s(j, 'status'),
        branchName: j['branchName'] as String?,
        joinedOn: _dn(j, 'joinedOn'),
        linkedAccounts: _list(j['linkedAccounts'], LinkedAccount.fromJson),
        pendingUpdates: _list(j['pendingUpdates'], UpdateRequest.fromJson),
      );
  @override
  String toString() => 'MemberProfile[redacted]';
}
