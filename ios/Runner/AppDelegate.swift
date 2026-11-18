import Flutter
import Security
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(name: "org.saccofms.sacco_fms_mobile/device_key", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, result in DeviceKey.handle(call, result) }
  }
}

/// The device key lives in the iOS Secure Enclave: an EC P-256 key created INSIDE the enclave with
/// kSecAttrTokenIDSecureEnclave. The private key can never be read or exported, by this code or any
/// other; this code can only ask the enclave to sign (SecKeyCreateSignature, ECDSA over SHA-256, ASN.1
/// DER). The public key is returned as X.509 SubjectPublicKeyInfo. Where there is no Secure Enclave (the
/// iOS Simulator, very old devices) the channel reports it unavailable and the app falls back to the
/// software key, which the SACCO's rule refuses for money movement.
///
/// NOTE: this file could not be compiled or run in the Phase 7E-3A environment (a Windows machine); it
/// must be built and tested on a Mac and a physical iPhone before it is relied on.
enum DeviceKey {
  // Header of a P-256 SubjectPublicKeyInfo; the SEC1 uncompressed point (0x04 || X || Y) follows.
  private static let spkiPrefix: [UInt8] = [0x30, 0x59, 0x30, 0x13, 0x06, 0x07, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01, 0x06, 0x08, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07, 0x03, 0x42, 0x00]

  private static func tag(_ alias: String) -> Data { alias.data(using: .utf8)! }

  private static func privateKey(_ alias: String) -> SecKey? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassKey,
      kSecAttrApplicationTag as String: tag(alias),
      kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
      kSecReturnRef as String: true,
    ]
    var item: CFTypeRef?
    return SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess ? (item as! SecKey) : nil
  }

  private static func describe(_ key: SecKey) -> [String: String]? {
    guard let pub = SecKeyCopyPublicKey(key), let raw = SecKeyCopyExternalRepresentation(pub, nil) as Data? else { return nil }
    return ["publicKey": (Data(spkiPrefix) + raw).base64EncodedString(), "level": "SECURE_ENCLAVE"]
  }

  private static func generate(_ alias: String) -> [String: String]? {
    guard let access = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, .privateKeyUsage, nil) else { return nil }
    let attributes: [String: Any] = [
      kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
      kSecAttrKeySizeInBits as String: 256,
      kSecAttrTokenID as String: kSecAttrTokenIDSecureEnclave,
      kSecPrivateKeyAttrs as String: [
        kSecAttrIsPermanent as String: true,
        kSecAttrApplicationTag as String: tag(alias),
        kSecAttrAccessControl as String: access,
      ],
    ]
    var error: Unmanaged<CFError>?
    guard let key = SecKeyCreateRandomKey(attributes as CFDictionary, &error) else { return nil }
    return describe(key)
  }

  static func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    let alias = args?["alias"] as? String ?? ""
    switch call.method {
    case "status":
      #if targetEnvironment(simulator)
      result(["available": false, "level": "SOFTWARE"])
      #else
      // Probe with a throwaway enclave key so the answer is what a new key would really get.
      let probe = "org.saccofms.probe"
      let ok = generate(probe) != nil
      SecItemDelete([kSecClass as String: kSecClassKey, kSecAttrApplicationTag as String: tag(probe)] as CFDictionary)
      result(["available": ok, "level": ok ? "SECURE_ENCLAVE" : "SOFTWARE"])
      #endif
    case "publicKey":
      if let key = privateKey(alias) { result(describe(key)) } else { result(nil) }
    case "generate":
      if let key = privateKey(alias), let d = describe(key) { result(d) } else if let d = generate(alias) { result(d) } else { result(FlutterError(code: "KEY_ERROR", message: "no secure enclave", details: nil)) }
    case "sign":
      guard let key = privateKey(alias), let data = (args?["data"] as? FlutterStandardTypedData)?.data else { result(FlutterError(code: "NO_KEY", message: "no key", details: nil)); return }
      var error: Unmanaged<CFError>?
      if let sig = SecKeyCreateSignature(key, .ecdsaSignatureMessageX962SHA256, data as CFData, &error) as Data? {
        result(FlutterStandardTypedData(bytes: sig))
      } else {
        result(FlutterError(code: "KEY_ERROR", message: "signing failed", details: nil))
      }
    case "delete":
      SecItemDelete([kSecClass as String: kSecClassKey, kSecAttrApplicationTag as String: tag(alias)] as CFDictionary)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
