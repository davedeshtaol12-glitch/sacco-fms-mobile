import 'device_key_store.dart';
import 'native_device_key_store.dart';
import 'secure_store.dart';

/// Chooses which key this installation uses and keeps the choice stable.
///
/// * A fresh installation uses the platform's hardware-backed key when the phone has one.
/// * An installation created before Phase 7E-3A has a software key already registered with the SACCO. It
///   keeps using it (so nobody is locked out) but it is reported as SOFTWARE and is **never** treated as
///   hardware-protected: money movement stays refused until the member upgrades (adds a hardware-backed
///   key through the new-device flow, after which the software key is removed).
/// * A phone with no secure hardware at all (or no native support) uses a software key and says so.
///
/// The choice is recorded under `device.active` in the secure store.
class ActiveDeviceSigner implements DeviceSigner {
  ActiveDeviceSigner(this._store, {required this.software, required this.native});

  final SecureStore _store;
  final DeviceKeyStore software;
  final NativeKeys native;
  static const _kActive = 'device.active';

  Future<DeviceSigner> _active() async {
    final marker = await _store.read(_kActive);
    if (marker == 'native') return native;
    if (marker == 'software') return software;
    // first use
    if (await software.hasIdentity()) {
      await _store.write(_kActive, 'software'); // an existing registration: keep it, flagged as software
      return software;
    }
    final st = await native.status();
    if (st.available && st.hardware) {
      await _store.write(_kActive, 'native');
      return native;
    }
    await _store.write(_kActive, 'software'); // no secure hardware: read-only banking works, money movement is refused by the SACCO's rule
    return software;
  }

  /// 'native', 'software' or null before first use.
  Future<String?> activeKind() async {
    await _active();
    return _store.read(_kActive);
  }

  @override
  Future<DeviceIdentity> identity() async => (await _active()).identity();
  @override
  Future<DeviceIdentity> identityWithAttestation(String? challenge) async => (await _active()).identityWithAttestation(challenge);
  @override
  Future<void> markRegistered() async => (await _active()).markRegistered();
  @override
  Future<bool> hasIdentity() async => (await _active()).hasIdentity();
  @override
  Future<String> sign(String message) async => (await _active()).sign(message);

  @override
  Future<void> wipe() async {
    await software.wipe();
    await native.wipe();
    await _store.delete(_kActive);
  }

  // ---- migration of a software-key installation
  /// True when this phone has hardware-backed key support that an upgrade could use.
  Future<bool> canUpgrade() async => (await native.status()).hardware;

  /// Creates (or returns) the platform key as a candidate identity without switching to it.
  Future<DeviceIdentity> prepareNative() => native.identity();

  /// Switches to the hardware-backed key and removes the software key. Call only after the SACCO has registered the native key.
  Future<void> activateNative() async {
    await _store.write(_kActive, 'native');
    await software.wipe();
  }

  /// Gives up a prepared native key that was never registered.
  Future<void> discardNative() => native.wipe();
}
