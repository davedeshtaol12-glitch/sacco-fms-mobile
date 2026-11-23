import 'package:dio/dio.dart';
import 'package:sacco_fms_mobile/features/transfers/data/transfer_rules.dart';

import 'fake_sacco.dart';

/// The transfer part of a stand-in for the SACCO's API (docs/MOBILE_API.md section 15). It enforces what the real one enforces for what the app sends: the step-up, the signature over the exact text (verified with
/// the registered key), the credential, single use and expiry of an intent, idempotent quotes, and states that are the server's alone. Scripted outcomes let a test produce every state and every failure.
class FakeTransferApi {
  FakeTransferApi() {
    reset();
  }

  bool enabled = true, keyAllowed = true;
  String keyBlockCode = 'KEY_NOT_ATTESTED', keyBlockMessage = 'KEY_NOT_ATTESTED: this phone\'s key has not been verified by the server. Banking views still work.';
  double dailyLimit = 5000, used = 0;

  /// The charge the SACCO's fee schedule produces for a transfer (0 = an explicit zero). Changing it after a quote makes the confirmation refuse with CHARGES_CHANGED.
  double fee = 0;
  final String good = 'Sunrise-4829';

  /// What a correct confirmation produces: POSTED, PENDING_APPROVAL, SUBMITTED, FAILED or REJECTED.
  String outcome = 'POSTED';
  String failureCode = 'INSUFFICIENT_FUNDS';

  /// The confirmation is processed by the "server" and then the response is lost (the phone sees a dropped connection).
  bool dropAfterProcessing = false;

  /// The confirmation never reaches the "server": the phone sees a dropped connection.
  bool dropBeforeProcessing = false;
  bool statusFails = false;

  int quoteCalls = 0, confirmCalls = 0, stepUps = 0, journalsPosted = 0, cancelCalls = 0;
  final List<String> confirmedIntents = [];
  final List<Map<String, dynamic>> accounts = [];
  final Map<String, Map<String, dynamic>> intents = {};
  final List<String> intentOrder = [];
  bool stepUpActive = false;
  int _nonce = 0, _intent = 0;
  DateTime Function() now = DateTime.now;
  int quoteSeconds = 120;

  void reset() {
    accounts
      ..clear()
      ..addAll([_acct('a1', 'SAV-0001', 'Regular savings', 12500.50), _acct('a2', 'SAV-0002', 'Holiday savings', 300.00), _acct('a3', 'SAV-0003', 'Frozen savings', 900.00, status: 'FROZEN', debit: false, credit: false)]);
    intents.clear();
    intentOrder.clear();
    quoteCalls = confirmCalls = stepUps = journalsPosted = cancelCalls = 0;
    confirmedIntents.clear();
    stepUpActive = false;
    used = 0;
  }

  Map<String, dynamic> _acct(String id, String no, String product, double bal, {String status = 'ACTIVE', bool debit = true, bool credit = true}) =>
      {'id': id, 'accountNumber': no, 'productName': product, 'status': status, 'balance': bal, 'heldAmount': 0.0, 'availableBalance': bal, 'canDebit': debit, 'canCredit': credit, 'openedAt': '2025-01-01'};

  Map<String, dynamic> _acc(String id) => accounts.firstWhere((a) => a['id'] == id);

  Map<String, dynamic> options() => {
        'enabled': enabled,
        'stepUpActive': stepUpActive,
        'intentSeconds': quoteSeconds,
        'dailyLimit': dailyLimit,
        'usedToday': used,
        'remainingToday': dailyLimit - used,
        'accounts': accounts,
        'keySecurityLevel': 'TEE',
        'minKeySecurity': 'HARDWARE',
        'keyAllowed': keyAllowed,
        'attestationStatus': keyAllowed ? 'VERIFIED' : 'NONE',
        'verifiedKeyLevel': keyAllowed ? 'TEE' : null,
        'keyBlockCode': keyAllowed ? null : keyBlockCode,
        'keyBlockMessage': keyAllowed ? null : keyBlockMessage,
      };

  Map<String, dynamic> txn(String id) {
    final i = intents[id]!;
    return {
      'id': id,
      'kind': 'TRANSFER',
      'status': i['status'],
      'amount': i['amount'],
      'sourceAccountNumber': _acc(i['src'] as String)['accountNumber'],
      'destinationAccountNumber': _acc(i['dst'] as String)['accountNumber'],
      'reference': i['reference'],
      'receiptNumber': i['status'] == 'POSTED' ? 'TX-${id.toUpperCase().padLeft(12, '0')}' : null,
      'createdAt': '2026-11-20T08:00:00Z',
      'confirmedAt': i['confirmed'] == true ? '2026-11-20T08:00:30Z' : null,
      'expiresAt': (i['expires'] as DateTime).toUtc().toIso8601String(),
      'sourceBalanceAfter': i['status'] == 'POSTED' ? _acc(i['src'] as String)['balance'] : null,
      'fee': i['fee'],
      'totalDebit': (i['amount'] as double) + (i['fee'] as double),
      'amountCredited': i['amount'],
      'awaitingApproval': i['status'] == 'PENDING_APPROVAL',
      'failureCode': i['status'] == 'FAILED' ? failureCode : (i['status'] == 'REJECTED' ? 'APPROVAL_REJECTED' : null),
      'message': null,
    };
  }

  String _message(String id, String deviceId) {
    final i = intents[id]!;
    final ref = (i['reference'] as String?) ?? '';
    final amount = (i['amount'] as double), fee = (i['fee'] as double);
    return 'SACCO-MOBILE-V2|TXN|tenant-1|enrol-1|$deviceId|$id|TRANSFER|${i['src']}|${i['dst']}|${amount.toStringAsFixed(2)}|${fee.toStringAsFixed(2)}|${(amount + fee).toStringAsFixed(2)}|${amount.toStringAsFixed(2)}|${TransferRules.sha256Hex(ref)}|${i['nonce']}|${(i['expires'] as DateTime).millisecondsSinceEpoch ~/ 1000}';
  }

  ResponseBody _err(int s, String m) => jsonBody(s, {'error': m, 'code': 'X', 'status': s, 'message': m});

  /// Handles the transfer, step-up and transaction calls; null for any other path.
  Future<ResponseBody?> handle(RequestOptions o, Map<String, dynamic> body, bool authed, Future<bool> Function(String message, String signature) verify, String? deviceId) async {
    final p = o.path.split("?").first;
    const m = '/api/v1/mobile';
    final isMine = p == '$m/session' || p.startsWith('$m/device/') || p.startsWith('$m/transfers') || p.startsWith('$m/transactions');
    if (!isMine) return null;
    if (!authed) return _err(401, 'Unauthorized');
    if (p == '$m/session') return jsonBody(200, {'sessionId': 'sess-1', 'deviceId': deviceId, 'stepUpActive': stepUpActive});
    if (p == '$m/device/challenge') return jsonBody(200, {'challengeId': 'sc-${++_nonce}', 'nonce': 'nonce-$_nonce', 'expiresInSeconds': 120});
    if (p == '$m/device/verify') {
      final sig = body['signature'] as String? ?? '';
      if (!await verify('SACCO-MOBILE-V1|STEPUP|sess-1|$deviceId|nonce-$_nonce', sig)) return _err(401, 'The device proof is not valid');
      stepUps++;
      stepUpActive = true;
      return jsonBody(200, {'stepUpUntil': now().add(const Duration(minutes: 5)).toUtc().toIso8601String()});
    }
    if (p == '$m/transfers/options') return jsonBody(200, options());
    if (p == '$m/transfers/quote') {
      if (!enabled) return _err(403, 'Transfers are not enabled');
      if (!keyAllowed) return _err(403, keyBlockMessage);
      quoteCalls++;
      final cid = body['clientRequestId'] as String;
      final src = accounts.where((a) => a['id'] == body['sourceAccountId']).firstOrNull, dst = accounts.where((a) => a['id'] == body['destinationAccountId']).firstOrNull;
      if (src == null || dst == null) return _err(404, 'Account not found');
      if (src['status'] != 'ACTIVE' || dst['status'] != 'ACTIVE') return _err(409, 'The account is not active');
      final amount = double.parse(body['amount'] as String);
      final ref = (body['reference'] as String?)?.trim();
      final prior = intents.entries.where((e) => e.value['cid'] == cid).firstOrNull;
      if (prior != null) {
        final v = prior.value;
        if (v['src'] != src['id'] || v['dst'] != dst['id'] || v['amount'] != amount || v['reference'] != ref) return _err(409, 'That request id was used for different details');
        return jsonBody(200, _quote(prior.key, deviceId!));
      }
      if (amount + fee > (src['availableBalance'] as double)) return _err(400, 'Insufficient funds: the available balance is not enough');
      if (used + amount > dailyLimit) return _err(400, 'This transfer is over your daily mobile transfer limit');
      final id = 'i${++_intent}';
      intents[id] = {'cid': cid, 'src': src['id'], 'dst': dst['id'], 'amount': amount, 'reference': ref, 'fee': fee, 'nonce': 'q-nonce-$id', 'expires': now().add(Duration(seconds: quoteSeconds)), 'status': 'QUOTED', 'confirmed': false};
      intentOrder.add(id);
      return jsonBody(200, _quote(id, deviceId!));
    }
    final conf = RegExp(r'^/api/v1/mobile/transfers/([^/]+)/confirm$').firstMatch(p);
    if (conf != null) {
      confirmCalls++;
      final id = conf.group(1)!;
      confirmedIntents.add(id);
      final i = intents[id];
      if (i == null) return _err(404, 'Not found');
      if (!enabled) return _err(403, 'Transfers are not enabled');
      if (!keyAllowed) return _err(403, keyBlockMessage);
      if (!stepUpActive) return _err(403, 'STEP_UP_REQUIRED: prove the device key and confirm again');
      if (i['status'] != 'QUOTED') return _err(409, 'This transfer was already submitted');
      if (!now().isBefore(i['expires'] as DateTime)) return _err(410, 'This quote has expired');
      if (!await verify(_message(id, deviceId!), body['signature'] as String? ?? '') || body['credential'] != good) return _err(401, 'The confirmation is not valid');
      if (i['fee'] != fee) {
        i['status'] = 'FAILED';
        failureCode = 'CHARGES_CHANGED';
        return _err(409, 'CHARGES_CHANGED: the charges for this transfer changed after the quote was made; request a new quote');
      }
      if (dropBeforeProcessing) throw DioException.connectionError(requestOptions: o, reason: 'dropped');
      i['confirmed'] = true;
      switch (outcome) {
        case 'POSTED':
          i['status'] = 'POSTED';
          journalsPosted += 2;
          final amt = i['amount'] as double;
          _acc(i['src'] as String)['balance'] = (_acc(i['src'] as String)['balance'] as double) - amt - (i['fee'] as double);
          _acc(i['src'] as String)['availableBalance'] = _acc(i['src'] as String)['balance'];
          _acc(i['dst'] as String)['balance'] = (_acc(i['dst'] as String)['balance'] as double) + amt;
          _acc(i['dst'] as String)['availableBalance'] = _acc(i['dst'] as String)['balance'];
          used += amt;
        case 'PENDING_APPROVAL':
          i['status'] = 'PENDING_APPROVAL';
        case 'SUBMITTED':
          i['status'] = 'SUBMITTED';
        case 'FAILED':
          i['status'] = 'FAILED';
        case 'REJECTED':
          i['status'] = 'REJECTED';
      }
      if (dropAfterProcessing) throw DioException.connectionError(requestOptions: o, reason: 'response lost');
      return jsonBody(200, txn(id));
    }
    final cancel = RegExp(r'^/api/v1/mobile/transfers/([^/]+)/cancel$').firstMatch(p);
    if (cancel != null) {
      cancelCalls++;
      final i = intents[cancel.group(1)!];
      if (i != null && i['status'] == 'QUOTED') i['status'] = 'EXPIRED';
      return jsonBody(200, {});
    }
    if (p == '$m/transactions') {
      final ids = intentOrder.reversed.toList();
      return jsonBody(200, {'items': [for (final id in ids) txn(id)], 'page': 0, 'size': 25, 'totalItems': ids.length, 'totalPages': 1});
    }
    final rec = RegExp(r'^/api/v1/mobile/transactions/([^/]+)/receipt$').firstMatch(p);
    if (rec != null) {
      final id = rec.group(1)!;
      final i = intents[id];
      if (i == null) return _err(404, 'Not found');
      if (i['status'] != 'POSTED') return _err(409, 'There is no receipt for a transfer that is not posted');
      return jsonBody(200, {'receiptNumber': 'TX-${id.toUpperCase().padLeft(12, '0')}', 'type': 'TRANSFER', 'status': 'POSTED', 'amount': i['amount'], 'fee': i['fee'], 'totalDebited': (i['amount'] as double) + (i['fee'] as double), 'fromAccount': _acc(i['src'] as String)['accountNumber'], 'toAccount': _acc(i['dst'] as String)['accountNumber'], 'reference': i['reference'], 'transactionDate': '2026-11-20', 'postedAt': '2026-11-20T08:00:31Z', 'balanceAfter': _acc(i['src'] as String)['balance']});
    }
    final st = RegExp(r'^/api/v1/mobile/transactions/([^/]+)$').firstMatch(p);
    if (st != null) {
      if (statusFails) throw DioException.connectionError(requestOptions: o, reason: 'offline');
      final id = st.group(1)!;
      if (!intents.containsKey(id)) return _err(404, 'Not found');
      return jsonBody(200, txn(id));
    }
    return _err(404, 'Not found');
  }

  Map<String, dynamic> _quote(String id, String deviceId) {
    final i = intents[id]!;
    return {
      'intentId': id,
      'status': 'QUOTED',
      'sourceAccountNumber': _acc(i['src'] as String)['accountNumber'],
      'destinationAccountNumber': _acc(i['dst'] as String)['accountNumber'],
      'amount': i['amount'],
      'fee': i['fee'],
      'totalDebit': (i['amount'] as double) + (i['fee'] as double),
      'amountCredited': i['amount'],
      'charges': (i['fee'] as double) == 0 ? [] : [{'code': 'TRF', 'fee': i['fee'], 'tax': 0.0, 'total': i['fee'], 'waived': false}],
      'reference': i['reference'],
      'expiresAt': (i['expires'] as DateTime).toUtc().toIso8601String(),
      'keyAlgorithmHint': 'ES256',
      'message': _message(id, deviceId),
      'nonce': i['nonce'],
      'stepUpActive': stepUpActive,
      'note': 'Sign the message, then confirm.',
    };
  }

  /// Administrative moves a test makes between steps (an approver decides, the SACCO processes).
  void setStatus(String id, String status) {
    intents[id]!['status'] = status;
    if (status == 'POSTED') journalsPosted += 2;
  }
}
