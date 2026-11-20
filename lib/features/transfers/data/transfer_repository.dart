import '../../../core/network/api_client.dart';
import '../../../core/security/device_key_store.dart';
import '../../auth/data/auth_models.dart';
import '../../finance/data/finance_models.dart';
import 'transfer_models.dart';

/// The member's own-account transfer API (docs/MOBILE_API.md section 15 and the step-up of section 5). No endpoint is invented.
/// Every call is for the signed-in member (the token decides the member); the app sends no tenant or member id.
class TransferRepository {
  TransferRepository({required this.api, required this.signer});
  final ApiClient api;

  /// The device key (hardware-backed where the SACCO verified it). It signs the step-up and the transaction text; it is never exported.
  final DeviceSigner signer;

  static const _m = '/api/v1/mobile';
  Map<String, dynamic> _o(Object? v) => v as Map<String, dynamic>;

  Future<TransferOptions> options() async => TransferOptions.fromJson(_o(await api.get('$_m/transfers/options')));

  /// Idempotent on [clientRequestId]: asking again with the same details returns the same intent (different details are 409).
  Future<TransferQuote> quote({required String clientRequestId, required String sourceId, required String destinationId, required String amount, String? reference}) async =>
      TransferQuote.fromJson(_o(await api.authedPost('$_m/transfers/quote', {
        'clientRequestId': clientRequestId,
        'sourceAccountId': sourceId,
        'destinationAccountId': destinationId,
        'amount': amount,
        if (reference != null && reference.trim().isNotEmpty) 'reference': reference.trim(),
      })));

  Future<SessionInfo> session() async => SessionInfo.fromJson(_o(await api.get('$_m/session')));

  /// Proves the device key now (valid five minutes): challenge, signature over the STEPUP text, verify. Returns the session whose id and device id the text names.
  Future<SessionInfo> stepUp() async {
    final s = await session();
    final ch = _o(await api.authedPost('$_m/device/challenge'));
    final signature = await signer.sign(SignedMessages.stepUp(s.sessionId, s.deviceId, ch['nonce'] as String));
    await api.authedPost('$_m/device/verify', {'challengeId': ch['challengeId'], 'signature': signature});
    return s;
  }

  /// The device's signature over the quote's exact text (the caller has checked the text against what the member reviewed).
  Future<String> sign(String message) => signer.sign(message);

  /// Submits the confirmation **once**. A refused or failed call is never repeated by the client (see [ApiClient.authedPostOnce]); after an ambiguous failure the caller reads [status] first.
  Future<TransferTransaction> confirm(String intentId, {required String signature, required String credential}) async =>
      TransferTransaction.fromJson(_o(await api.authedPostOnce('$_m/transfers/$intentId/confirm', {'signature': signature, 'credential': credential})));

  Future<TransferTransaction> status(String id) async => TransferTransaction.fromJson(_o(await api.get('$_m/transactions/$id')));

  Future<void> cancel(String intentId) async {
    await api.authedPost('$_m/transfers/$intentId/cancel');
  }

  Future<Page<TransferTransaction>> history({int page = 0, int size = 25}) async => Page.fromJson(_o(await api.get('$_m/transactions?page=$page&size=$size')), TransferTransaction.fromJson);

  Future<TransferReceipt> receipt(String id) async => TransferReceipt.fromJson(_o(await api.get('$_m/transactions/$id/receipt')));
}
