import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Verifies an ES256 signature (64-byte r||s) over a UTF-8 message against a base64 X.509 SPKI
/// public key, the way the SACCO's API does. Test-only.
bool p256Verify(String spkiBase64, String message, String signatureBase64) {
  final spki = base64.decode(spkiBase64);
  if (spki.length != 91) return false;
  var sig = base64.decode(signatureBase64);
  BigInt n(List<int> b) => b.fold(BigInt.zero, (a, e) => (a << 8) | BigInt.from(e));
  if (sig.length != 64) {
    // ASN.1 DER: 30 len 02 rlen r 02 slen s (the form the Android Keystore and the Secure Enclave return)
    if (sig.length < 8 || sig[0] != 0x30 || sig[1] != sig.length - 2 || sig[2] != 0x02) return false;
    final rl = sig[3];
    if (sig[4 + rl] != 0x02) return false;
    final sl = sig[5 + rl];
    if (6 + rl + sl != sig.length) return false;
    final r = sig.sublist(4, 4 + rl), s = sig.sublist(6 + rl);
    List<int> pad(List<int> x) => [...List.filled(32 - (x.length > 32 ? 32 : x.length), 0), ...x.length > 32 ? x.sublist(x.length - 32) : x];
    sig = Uint8List.fromList([...pad(r), ...pad(s)]);
  }
  final curve = ECDomainParameters('secp256r1');
  final q = curve.curve.createPoint(n(spki.sublist(27, 59)), n(spki.sublist(59, 91)));
  final v = ECDSASigner(SHA256Digest())..init(false, PublicKeyParameter<ECPublicKey>(ECPublicKey(q, curve)));
  return v.verifySignature(Uint8List.fromList(utf8.encode(message)), ECSignature(n(sig.sublist(0, 32)), n(sig.sublist(32))));
}
