import '../../../core/format/money.dart';
import '../../finance/data/finance_models.dart';

/// Typed models of docs/MOBILE_API.md section 15 (own-account transfers). Nothing here calculates a
/// financial value: amounts are shown as the API sent them, and every status is the API's.

/// `GET /transfers/options`: whether this member and this phone may transfer now, and with which accounts and limits.
class TransferOptions {
  const TransferOptions({
    required this.enabled,
    required this.stepUpActive,
    required this.intentSeconds,
    required this.dailyLimit,
    required this.usedToday,
    required this.remainingToday,
    required this.accounts,
    required this.keySecurityLevel,
    required this.minKeySecurity,
    required this.keyAllowed,
    required this.attestationStatus,
    required this.verifiedKeyLevel,
    required this.keyBlockCode,
    required this.keyBlockMessage,
  });

  /// The SACCO has switched member transfers on (and the installation allows them).
  final bool enabled;
  final bool stepUpActive;
  final int intentSeconds;
  final Money? dailyLimit, remainingToday;
  final Money usedToday;
  final List<SavingsAccount> accounts;

  /// The level the app reported for this phone's key (a claim) and what the SACCO's server verified. Only the server's decision, [keyAllowed], counts.
  final String keySecurityLevel, minKeySecurity, attestationStatus;
  final String? verifiedKeyLevel, keyBlockCode, keyBlockMessage;
  final bool keyAllowed;

  /// Transfers are on and this phone's key is accepted by the SACCO's server.
  bool get canTransfer => enabled && keyAllowed;

  List<SavingsAccount> get sources => accounts.where((a) => a.isActive && a.canDebit).toList();
  List<SavingsAccount> get destinations => accounts.where((a) => a.isActive && a.canCredit).toList();

  factory TransferOptions.fromJson(Map<String, dynamic> j) => TransferOptions(
        enabled: j['enabled'] == true,
        stepUpActive: j['stepUpActive'] == true,
        intentSeconds: (j['intentSeconds'] as num?)?.toInt() ?? 120,
        dailyLimit: j['dailyLimit'] == null ? null : Money.fromJson(j['dailyLimit']),
        usedToday: Money.fromJson(j['usedToday']),
        remainingToday: j['remainingToday'] == null ? null : Money.fromJson(j['remainingToday']),
        accounts: ((j['accounts'] as List?) ?? const []).map((e) => SavingsAccount.fromJson(e as Map<String, dynamic>)).toList(),
        keySecurityLevel: (j['keySecurityLevel'] as String?) ?? 'SOFTWARE',
        minKeySecurity: (j['minKeySecurity'] as String?) ?? 'HARDWARE',
        keyAllowed: j['keyAllowed'] == true,
        attestationStatus: (j['attestationStatus'] as String?) ?? 'NONE',
        verifiedKeyLevel: j['verifiedKeyLevel'] as String?,
        keyBlockCode: j['keyBlockCode'] as String?,
        keyBlockMessage: j['keyBlockMessage'] as String?,
      );
  @override
  String toString() => 'TransferOptions[redacted]';
}

/// `POST /transfers/quote`: an intent bound to this session and device. Nothing has moved. [message] is the exact text the device signs.
/// One charge of the SACCO's own fee schedules behind the quoted fee.
class QuoteCharge {
  const QuoteCharge({required this.code, required this.total, required this.waived});
  final String code;
  final Money total;
  final bool waived;
}

class TransferQuote {
  const TransferQuote({required this.intentId, required this.status, required this.sourceAccountNumber, required this.destinationAccountNumber, required this.amount, required this.fee, required this.totalDebit, required this.amountCredited, this.charges = const [], required this.reference, required this.expiresAt, required this.message, required this.nonce, required this.note});
  final String intentId, status, sourceAccountNumber, destinationAccountNumber, message, nonce, note;

  /// The SACCO's authoritative figures, fixed when the quote is made and part of the text the device signs: the amount, the charge (an explicit zero when there is none), the total taken from the source and the amount the destination receives.
  final Money amount, fee, totalDebit, amountCredited;
  final List<QuoteCharge> charges;
  final String? reference;
  final DateTime expiresAt;
  factory TransferQuote.fromJson(Map<String, dynamic> j) => TransferQuote(
        intentId: j['intentId'] as String,
        status: (j['status'] as String?) ?? 'QUOTED',
        sourceAccountNumber: j['sourceAccountNumber'] as String,
        destinationAccountNumber: j['destinationAccountNumber'] as String,
        amount: Money.fromJson(j['amount']),
        fee: Money.fromJson(j['fee']),
        totalDebit: Money.fromJson(j['totalDebit']),
        amountCredited: Money.fromJson(j['amountCredited']),
        charges: ((j['charges'] as List?) ?? const []).map((e) => QuoteCharge(code: (e as Map)['code'] as String, total: Money.fromJson(e['total']), waived: e['waived'] == true)).toList(),
        reference: j['reference'] as String?,
        expiresAt: DateTime.parse(j['expiresAt'] as String),
        message: j['message'] as String,
        nonce: j['nonce'] as String,
        note: (j['note'] as String?) ?? '',
      );
  @override
  String toString() => 'TransferQuote[redacted]';
}

/// The API's transfer states (section 15). Anything else is treated as not posted.
enum TransferStatus {
  quoted,
  submitted,
  pendingApproval,
  posted,
  failed,
  rejected,
  expired,
  reversed,
  unknown;

  static TransferStatus parse(String? s) => switch (s) {
        'QUOTED' => quoted,
        'SUBMITTED' => submitted,
        'PENDING_APPROVAL' => pendingApproval,
        'POSTED' => posted,
        'FAILED' => failed,
        'REJECTED' => rejected,
        'EXPIRED' => expired,
        'REVERSED' => reversed,
        _ => unknown,
      };

  /// Only these two mean the SACCO's books moved money.
  bool get movedMoney => this == posted || this == reversed;

  /// The state can still change by itself (processing or waiting for a staff decision).
  bool get inFlight => this == submitted || this == pendingApproval;
}

/// `POST /transfers/{id}/confirm`, `GET /transactions/{id}` and the items of `GET /transactions`.
class TransferTransaction {
  const TransferTransaction({required this.id, required this.statusText, required this.amount, required this.sourceAccountNumber, required this.destinationAccountNumber, required this.reference, required this.receiptNumber, required this.createdAt, required this.confirmedAt, required this.expiresAt, required this.sourceBalanceAfter, required this.awaitingApproval, required this.failureCode, required this.message, this.fee, this.totalDebit, this.amountCredited});
  final String id, statusText, sourceAccountNumber, destinationAccountNumber;
  final Money amount;
  final String? reference, receiptNumber, failureCode, message;
  final DateTime? createdAt, confirmedAt, expiresAt;
  final Money? sourceBalanceAfter, fee, totalDebit, amountCredited;
  final bool awaitingApproval;

  TransferStatus get status => TransferStatus.parse(statusText);

  factory TransferTransaction.fromJson(Map<String, dynamic> j) {
    DateTime? d(String k) => j[k] == null ? null : DateTime.tryParse(j[k] as String);
    return TransferTransaction(
      id: j['id'] as String,
      statusText: (j['status'] as String?) ?? '',
      amount: Money.fromJson(j['amount']),
      sourceAccountNumber: (j['sourceAccountNumber'] as String?) ?? '',
      destinationAccountNumber: (j['destinationAccountNumber'] as String?) ?? '',
      reference: j['reference'] as String?,
      receiptNumber: j['receiptNumber'] as String?,
      createdAt: d('createdAt'),
      confirmedAt: d('confirmedAt'),
      expiresAt: d('expiresAt'),
      sourceBalanceAfter: j['sourceBalanceAfter'] == null ? null : Money.fromJson(j['sourceBalanceAfter']),
      awaitingApproval: j['awaitingApproval'] == true,
      failureCode: j['failureCode'] as String?,
      message: j['message'] as String?,
      fee: j['fee'] == null ? null : Money.fromJson(j['fee']),
      totalDebit: j['totalDebit'] == null ? null : Money.fromJson(j['totalDebit']),
      amountCredited: j['amountCredited'] == null ? null : Money.fromJson(j['amountCredited']),
    );
  }
  @override
  String toString() => 'TransferTransaction[redacted]';
}

/// `GET /transactions/{id}/receipt`: exists only for posted (or reversed) transfers.
class TransferReceipt {
  const TransferReceipt({required this.receiptNumber, required this.status, required this.amount, required this.fee, required this.totalDebited, required this.fromAccount, required this.toAccount, required this.reference, required this.transactionDate, required this.postedAt, required this.balanceAfter});
  final String receiptNumber, status, fromAccount;
  final Money amount, fee, totalDebited;
  final Money? balanceAfter;
  final String? toAccount, reference;
  final DateTime? transactionDate, postedAt;
  factory TransferReceipt.fromJson(Map<String, dynamic> j) => TransferReceipt(
        receiptNumber: (j['receiptNumber'] as String?) ?? '',
        status: (j['status'] as String?) ?? '',
        amount: Money.fromJson(j['amount']),
        fee: Money.fromJson(j['fee']),
        totalDebited: Money.fromJson(j['totalDebited']),
        fromAccount: (j['fromAccount'] as String?) ?? '',
        toAccount: j['toAccount'] as String?,
        reference: j['reference'] as String?,
        transactionDate: j['transactionDate'] == null ? null : DateTime.tryParse(j['transactionDate'] as String),
        postedAt: j['postedAt'] == null ? null : DateTime.tryParse(j['postedAt'] as String),
        balanceAfter: j['balanceAfter'] == null ? null : Money.fromJson(j['balanceAfter']),
      );
  @override
  String toString() => 'TransferReceipt[redacted]';
}
