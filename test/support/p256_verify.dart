import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Verifies an ES256 signature (64-byte r||s) over a UTF-8 message against a base64 X.509 SPKI
/// public key, the way the SACCO's API does. Test-only.
bool p256Verify(String spkiBase64, String message, String signatureBase64) {
  final spki = base64.decode(spkiBase64);
  if (spki.length != 91) return false;
  final sig = base64.decode(signatureBase64);
  if (sig.length != 64) return false;
  BigInt n(List<int> b) => b.fold(BigInt.zero, (a, e) => (a << 8) | BigInt.from(e));
  final curve = ECDomainParameters('secp256r1');
  final q = curve.curve.createPoint(n(spki.sublist(27, 59)), n(spki.sublist(59, 91)));
  final v = ECDSASigner(SHA256Digest())..init(false, PublicKeyParameter<ECPublicKey>(ECPublicKey(q, curve)));
  return v.verifySignature(Uint8List.fromList(utf8.encode(message)), ECSignature(n(sig.sublist(0, 32)), n(sig.sublist(32))));
}
