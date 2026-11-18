import '../../../core/network/api_exception.dart';
import '../../../core/security/active_device_signer.dart';
import 'auth_models.dart';
import 'auth_repository.dart';

class UpgradeUnavailable implements Exception {
  const UpgradeUnavailable([this.message = 'This phone cannot protect keys with secure hardware.']);
  final String message;
  @override
  String toString() => 'UpgradeUnavailable($message)';
}

/// Moves a phone that signs with a software key (registered before hardware-backed keys, or on a phone
/// that could not offer one) to a hardware-backed key, without ever treating the software key as protected.
///
/// The member proves themselves the way the API already requires for a new phone (credential plus a
/// one-time code). Steps: the platform creates a non-exportable key; the SACCO registers it as a new device
/// (reporting its protection level); the app switches to it and signs in with it; the old software device
/// is removed on the server and its key is deleted from the phone. Until the last step the old device stays
/// registered, so a failure leaves the member able to sign in; the flow can be repeated.
class HardwareUpgrade {
  HardwareUpgrade({required this.auth, required this.signer});
  final AuthRepository auth;
  final ActiveDeviceSigner signer;

  /// True when the phone could create a hardware-backed key and the active key is not one already.
  Future<bool> needed() async => await signer.activeKind() == 'software' && await signer.canUpgrade();

  Future<OtpChallenge> start(String memberNumber, String credential) async {
    if (!await signer.canUpgrade()) throw const UpgradeUnavailable();
    final id = await signer.prepareNative();
    if (!id.isHardwareProtected) {
      await signer.discardNative();
      throw const UpgradeUnavailable();
    }
    return auth.startNewDevice(memberNumber, credential);
  }

  Future<FlowToken> verify(String challengeId, String code) => auth.verifyCode(OtpFlow.newDevice, challengeId, code);

  /// Registers the hardware key, switches to it and retires the software device. Returns the signed-in tokens' member number.
  Future<void> complete(FlowToken flow, String memberNumber, String credential) async {
    await signer.prepareNative();
    try {
      await auth.completeNewDevice(flow, signer: signer.native);
    } on ConflictFailure {
      // The same key is already registered (an earlier attempt got that far): carry on with sign-in below.
    }
    await signer.activateNative();
    await auth.login(memberNumber, credential);
    // Now signed in with the hardware key: the software devices of this member are retired (never the device just used).
    for (final d in await auth.devices()) {
      if (!d.current && !d.isHardwareProtected) {
        try {
          await auth.removeDevice(d);
        } on ApiException {
          // The retired device can also be removed later from the device list.
        }
      }
    }
  }
}
