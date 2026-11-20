import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import 'secure_store.dart';

/// The identity this installation presents to the SACCO's API: a label (device id) and the
/// public half of a P-256 key. The private half never leaves [DeviceKeyStore].
class DeviceIdentity {
  const DeviceIdentity({required this.deviceId, required this.publicKeyBase64, this.securityLevel = 'SOFTWARE', this.attestationChain});
  final String deviceId;
  final String publicKeyBase64;

  /// How the private key is protected: SOFTWARE (held in app-readable secure storage), TEE (Android
  /// Keystore in the trusted execution environment), STRONGBOX (Android StrongBox secure element) or
  /// SECURE_ENCLAVE (iOS). Money movement needs one of the last three.
  final String securityLevel;

  /// The Android Key Attestation certificate chain of this key (leaf first, base64 DER), when the platform produced one for the SACCO's challenge. The app does not interpret it; the SACCO's server verifies it.
  final List<String>? attestationChain;
  bool get isHardwareProtected => const {'TEE', 'STRONGBOX', 'SECURE_ENCLAVE'}.contains(securityLevel);

  /// The only algorithm this app registers (ECDSA, P-256, SHA-256). The backend also accepts
  /// ED25519; ES256 is what the Android Keystore and the iOS Secure Enclave support natively, so a
  /// hardware-held key can replace this one later without any API change.
  static const String algorithm = 'ES256';
}

/// Signing messages for the sign-in, registration and step-up protocols of docs/MOBILE_API.md.
///
/// The cryptography is the established PointyCastle library (ECDSA on secp256r1 with SHA-256,
/// secure random from the operating system); this class only encodes keys and signatures. The
/// private key is generated once and kept only in the platform secure store (iOS Keychain,
/// Android Keystore-protected storage), never in preferences or files.
///
/// Known limit (reported in the README): the key is held in secure storage and loaded into memory
/// to sign, so it is not a non-exportable hardware key. Moving signing into the Secure Enclave or
/// StrongBox needs a native plugin and a physical device to verify; the API contract does not change.
/// Anything that can prove a device key: the hardware-backed native signer, or the software key used by
/// installations created before Phase 7E-3A (and where the platform offers no secure hardware).
abstract class DeviceSigner {
  Future<DeviceIdentity> identity();

  /// The identity for registering with the SACCO. With a [challenge] from the server a hardware key is created for it and its attestation chain is included (only a key that was never registered can be created that way).
  Future<DeviceIdentity> identityWithAttestation(String? challenge);

  /// Called when the SACCO accepted this key's registration: from then on it is never replaced.
  Future<void> markRegistered();
  Future<bool> hasIdentity();
  Future<String> sign(String message);
  Future<void> wipe();
}

class DeviceKeyStore implements DeviceSigner {
  @override
  Future<DeviceIdentity> identityWithAttestation(String? challenge) => identity();
  @override
  Future<void> markRegistered() async {}

  DeviceKeyStore(this._store, {String platformPrefix = 'device', Random? random})
      : _prefix = platformPrefix,
        _random = random ?? Random.secure();

  final SecureStore _store;
  final String _prefix;
  final Random _random;

  static const _kId = 'device.id', _kD = 'device.key.d', _kX = 'device.key.x', _kY = 'device.key.y';

  static final ECDomainParameters _curve = ECDomainParameters('secp256r1');

  // ASN.1 header of a P-256 SubjectPublicKeyInfo followed by the uncompressed point marker 0x04.
  static const List<int> spkiPrefix = [
    0x30, 0x59, 0x30, 0x13, 0x06, 0x07, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01, 0x06, 0x08, 0x2a, //
    0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07, 0x03, 0x42, 0x00, 0x04,
  ];

  static Uint8List _bytes(BigInt v) {
    final out = Uint8List(32);
    var x = v;
    for (var i = 31; i >= 0; i--) {
      out[i] = (x & BigInt.from(0xff)).toInt();
      x = x >> 8;
    }
    if (x != BigInt.zero) throw StateError('unexpected key size');
    return out;
  }

  static BigInt _int(List<int> b) => b.fold(BigInt.zero, (a, e) => (a << 8) | BigInt.from(e));

  /// base64 of the X.509 SubjectPublicKeyInfo DER, the form the API expects.
  static String spki(List<int> x, List<int> y) => base64.encode([...spkiPrefix, ...x, ...y]);

  SecureRandom _secureRandom() {
    final r = FortunaRandom();
    r.seed(KeyParameter(Uint8List.fromList(List<int>.generate(32, (_) => _random.nextInt(256)))));
    return r;
  }

  String _newId() {
    final b = List<int>.generate(8, (_) => _random.nextInt(256));
    return '$_prefix-${b.map((e) => e.toRadixString(16).padLeft(2, '0')).join()}';
  }

  /// The device id and public key, creating both on first use.
  @override
  Future<DeviceIdentity> identity() async {
    var id = await _store.read(_kId);
    var d = await _store.read(_kD), x = await _store.read(_kX), y = await _store.read(_kY);
    if (d == null || x == null || y == null) {
      final gen = ECKeyGenerator()..init(ParametersWithRandom(ECKeyGeneratorParameters(_curve), _secureRandom()));
      final pair = gen.generateKeyPair();
      final priv = pair.privateKey, pub = pair.publicKey;
      d = base64.encode(_bytes(priv.d!));
      x = base64.encode(_bytes(pub.Q!.x!.toBigInteger()!));
      y = base64.encode(_bytes(pub.Q!.y!.toBigInteger()!));
      await _store.write(_kD, d);
      await _store.write(_kX, x);
      await _store.write(_kY, y);
    }
    if (id == null) {
      id = _newId();
      await _store.write(_kId, id);
    }
    return DeviceIdentity(deviceId: id, publicKeyBase64: spki(base64.decode(x), base64.decode(y)));
  }

  /// True when this installation already has a key and device id (it can sign in, or recover).
  @override
  Future<bool> hasIdentity() async => await _store.read(_kD) != null && await _store.read(_kId) != null;

  /// base64 of the 64-byte `r||s` ECDSA signature of the UTF-8 [message] (a form the API accepts).
  @override
  Future<String> sign(String message) async {
    await identity();
    final d = _int(base64.decode((await _store.read(_kD))!));
    final signer = ECDSASigner(SHA256Digest())..init(true, ParametersWithRandom(PrivateKeyParameter<ECPrivateKey>(ECPrivateKey(d, _curve)), _secureRandom()));
    final sig = signer.generateSignature(Uint8List.fromList(utf8.encode(message))) as ECSignature;
    return base64.encode([..._bytes(sig.r), ..._bytes(sig.s)]);
  }

  /// Removes the key and the device id. Used when this device is revoked or reported lost: the
  /// old key is useless to the SACCO and must not linger.
  @override
  Future<void> wipe() async {
    for (final k in [_kId, _kD, _kX, _kY]) {
      await _store.delete(k);
    }
  }
}

/// The exact texts the API asks the device to sign (docs/MOBILE_API.md section 2).
class SignedMessages {
  const SignedMessages._();
  static const String prefix = 'SACCO-MOBILE-V1';
  static String register(String deviceId, String registrationNonce) => '$prefix|REGISTER|$deviceId|$registrationNonce';
  static String login(String tenantCode, String memberNumber, String deviceId, String nonce) => '$prefix|LOGIN|${tenantCode.toUpperCase()}|$memberNumber|$deviceId|$nonce';
  static String stepUp(String sessionId, String deviceId, String nonce) => '$prefix|STEPUP|$sessionId|$deviceId|$nonce';
}
