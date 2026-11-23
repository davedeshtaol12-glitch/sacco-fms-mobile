import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import 'transfer_models.dart';

/// Input handling and the check that the text the phone is about to sign is the transfer the member reviewed.
/// None of this decides a financial outcome: the SACCO's API validates everything again and posts nothing unless every check passes.
class TransferRules {
  const TransferRules._();

  /// Whole cents from what the member typed ("1,250.5", "12", "0.07"), or null when it is not a plain amount with at most two decimals.
  /// Uses integer arithmetic only (no floating point), so nothing is rounded on the phone.
  static int? parseCents(String input) {
    final s = input.trim().replaceAll(',', '');
    final m = RegExp(r'^(\d{1,12})(?:\.(\d{0,2}))?$').firstMatch(s);
    if (m == null) return null;
    final whole = int.parse(m.group(1)!);
    final frac = (m.group(2) ?? '').padRight(2, '0');
    return whole * 100 + int.parse(frac);
  }

  /// The exact decimal string the API expects ("12.50") from whole cents.
  static String plain(int cents) => '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

  /// A fresh idempotency key for one transfer attempt (128 random bits, 32 hex characters).
  static String newRequestId([Random? random]) {
    final r = random ?? Random.secure();
    return List<int>.generate(16, (_) => r.nextInt(256)).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Why the entered values cannot be quoted (checked locally to save a round trip; the SACCO checks again), or null.
  static TransferFormProblem? validate({required TransferOptions options, required String? sourceId, required String? destinationId, required String amountText, required String reference}) {
    if (sourceId == null) return TransferFormProblem.noSource;
    if (destinationId == null) return TransferFormProblem.noDestination;
    if (sourceId == destinationId) return TransferFormProblem.sameAccount;
    final cents = parseCents(amountText);
    if (cents == null) return TransferFormProblem.badAmount;
    if (cents <= 0) return TransferFormProblem.zeroAmount;
    final src = options.accounts.where((a) => a.id == sourceId).firstOrNull;
    if (src == null || !src.isActive || !src.canDebit) return TransferFormProblem.sourceNotAllowed;
    final dst = options.accounts.where((a) => a.id == destinationId).firstOrNull;
    if (dst == null || !dst.isActive || !dst.canCredit) return TransferFormProblem.destinationNotAllowed;
    if (cents > src.availableBalance.cents) return TransferFormProblem.insufficient;
    final remaining = options.remainingToday;
    if (remaining != null && cents > remaining.cents) return TransferFormProblem.overDailyLimit;
    if (reference.trim().length > 140) return TransferFormProblem.referenceTooLong;
    return null;
  }

  static String sha256Hex(String s) {
    final d = SHA256Digest().process(Uint8List.fromList(utf8.encode(s)));
    return d.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Checks the quote against what the member selected and the text to sign against the quote, field by field, before anything is signed:
  /// `SACCO-MOBILE-V2|TXN|tenant|enrollment|device|intent|TRANSFER|source|destination|amount|fee|totalDebit|amountCredited|sha256(reference)|nonce|expiresAtEpochSeconds`.
  /// A mismatch means the response is not the transfer that was asked for, and the app refuses to sign. Returns a problem description, or null.
  static String? checkQuote(TransferQuote q, {required String sourceId, required String destinationId, required String sourceNumber, required String destinationNumber, required int cents, required String reference, String? deviceId}) {
    if (q.amount.cents != cents) return 'amount';
    // the SACCO's figures must add up on their own terms: the destination receives the amount, and the source is debited exactly the amount plus the charge
    if (q.fee.cents < 0 || q.amountCredited.cents != q.amount.cents || q.totalDebit.cents != q.amount.cents + q.fee.cents) return 'charges';
    if (q.sourceAccountNumber != sourceNumber || q.destinationAccountNumber != destinationNumber) return 'accounts';
    if ((q.reference ?? '') != reference.trim()) return 'reference';
    final p = q.message.split('|');
    if (p.length != 16 || p[0] != 'SACCO-MOBILE-V2' || p[1] != 'TXN' || p[6] != 'TRANSFER') return 'format';
    if (p[5] != q.intentId) return 'intent';
    if (p[7] != sourceId || p[8] != destinationId) return 'accounts';
    if (parseCents(p[9]) != cents) return 'amount';
    if (parseCents(p[10]) != q.fee.cents || parseCents(p[11]) != q.totalDebit.cents || parseCents(p[12]) != q.amountCredited.cents) return 'charges';
    if (p[13] != sha256Hex(reference.trim())) return 'reference';
    if (p[14] != q.nonce) return 'nonce';
    if (p[15] != (q.expiresAt.millisecondsSinceEpoch ~/ 1000).toString()) return 'expiry';
    if (deviceId != null && p[4] != deviceId) return 'device';
    return null;
  }
}

enum TransferFormProblem { noSource, noDestination, sameAccount, badAmount, zeroAmount, sourceNotAllowed, destinationNotAllowed, insufficient, overDailyLimit, referenceTooLong }
