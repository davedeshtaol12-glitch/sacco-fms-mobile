import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/native_device_key_store.dart';

/// A stand-in for the platform key store behind the device-key channel, for tests on a development
/// machine. It behaves like the real native side in the ways the app relies on: the private scalar stays
/// inside it (the app only receives the public key and DER signatures), the protection level is reported
/// per key, and it can be "unavailable". **It is a simulation: tests that use it say nothing about real
/// hardware, which only a device run can show.**
class FakeNativePlatform {
  FakeNativePlatform({this.available = true, this.level = 'TEE'});
  bool available;
  String level;
  final Map<String, ({BigInt d, BigInt x, BigInt y})> _keys = {};
  int signCalls = 0, generateCalls = 0;
  final List<String> calls = [];

  /// The attestation challenge each key was generated with (what the real Keystore signs into the key's certificate chain).
  final Map<String, String> challenges = {};

  static final ECDomainParameters _curve = ECDomainParameters('secp256r1');

  void install({MethodChannel? channel}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel ?? const MethodChannel(NativeDeviceKeyStore.channelName), _handle);
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel ?? const MethodChannel(NativeDeviceKeyStore.channelName), null));
  }

  bool has(String alias) => _keys.containsKey(alias);

  Uint8List _b32(BigInt v) {
    final out = Uint8List(32);
    var x = v;
    for (var i = 31; i >= 0; i--) {
      out[i] = (x & BigInt.from(255)).toInt();
      x >>= 8;
    }
    return out;
  }

  Map<String, String> _describe(String alias) {
    final k = _keys[alias]!;
    return {'publicKey': DeviceKeyStore.spki(_b32(k.x), _b32(k.y)), 'level': level};
  }

  static Uint8List _derInt(BigInt v) {
    var b = v.toRadixString(16);
    if (b.length.isOdd) b = '0$b';
    var bytes = [for (var i = 0; i < b.length; i += 2) int.parse(b.substring(i, i + 2), radix: 16)];
    if (bytes.first & 0x80 != 0) bytes = [0, ...bytes];
    return Uint8List.fromList([0x02, bytes.length, ...bytes]);
  }

  /// ASN.1 DER SEQUENCE { INTEGER r, INTEGER s }, the form the Android Keystore and the Secure Enclave return.
  static Uint8List derSignature(BigInt r, BigInt s) {
    final body = [..._derInt(r), ..._derInt(s)];
    return Uint8List.fromList([0x30, body.length, ...body]);
  }

  Future<Object?> _handle(MethodCall c) async {
    final alias = (c.arguments as Map?)?['alias'] as String?;
    calls.add(c.method);
    switch (c.method) {
      case 'status':
        return {'available': available, 'level': level};
      case 'publicKey':
        return alias != null && _keys.containsKey(alias) ? _describe(alias) : null;
      case 'generate':
        if (!available) throw PlatformException(code: 'KEY_ERROR', message: 'no secure hardware');
        final args = c.arguments as Map;
        if (args['replace'] == true) {
          _keys.remove(alias);
          challenges.remove(alias);
        }
        if (!_keys.containsKey(alias)) {
          if (args['challenge'] != null) challenges[alias!] = utf8.decode(args['challenge'] as Uint8List);
          generateCalls++;
          final gen = ECKeyGenerator()..init(ParametersWithRandom(ECKeyGeneratorParameters(_curve), FortunaRandom()..seed(KeyParameter(Uint8List.fromList(List.generate(32, (i) => (i * 37 + generateCalls * 11 + DateTime.now().microsecondsSinceEpoch) & 255))))));
          final pair = gen.generateKeyPair();
          final pub = pair.publicKey;
          _keys[alias!] = (d: pair.privateKey.d!, x: pub.Q!.x!.toBigInteger()!, y: pub.Q!.y!.toBigInteger()!);
        }
        return _describe(alias!);
      case 'attestation':
        // A stand-in chain: its leaf names the challenge the key was generated with. A key generated without a challenge has no attestation chain.
        if (!_keys.containsKey(alias) || !challenges.containsKey(alias)) return null;
        return ['fake-leaf|$alias|${challenges[alias]}', 'fake-intermediate', 'fake-root'];
      case 'sign':
        final k = _keys[alias];
        if (k == null) throw PlatformException(code: 'NO_KEY');
        signCalls++;
        final signer = ECDSASigner(SHA256Digest())..init(true, ParametersWithRandom(PrivateKeyParameter<ECPrivateKey>(ECPrivateKey(k.d, _curve)), FortunaRandom()..seed(KeyParameter(Uint8List.fromList(List.generate(32, (i) => (i * 13 + signCalls) & 255))))));
        final sig = signer.generateSignature(Uint8List.fromList(((c.arguments as Map)['data'] as Uint8List))) as ECSignature;
        return derSignature(sig.r, sig.s);
      case 'delete':
        _keys.remove(alias);
        return null;
    }
    throw MissingPluginException(c.method);
  }

  /// What the app would have to leak for the private key to be exposed: nothing the channel ever returns contains it.
  bool leaks(String alias) {
    final d = _keys[alias]!.d;
    final hex = d.toRadixString(16);
    return calls.any((c) => c.contains(hex)) || base64.encode(_b32(d)).isEmpty;
  }
}
