import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';

/// The state of an enrolment, recovery or new-device flow. Challenge ids and flow tokens are kept
/// here (in memory) and never put in routes or storage.
class OtpFlowState {
  const OtpFlowState({this.flow = OtpFlow.enrol, this.memberNumber = '', this.challenge, this.token});
  final OtpFlow flow;
  final String memberNumber;
  final OtpChallenge? challenge;
  final FlowToken? token;
  OtpFlowState copyWith({OtpChallenge? challenge, FlowToken? token}) => OtpFlowState(flow: flow, memberNumber: memberNumber, challenge: challenge ?? this.challenge, token: token ?? this.token);
}

class OtpFlowController extends Notifier<OtpFlowState> {
  @override
  OtpFlowState build() => const OtpFlowState();

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// [secret] is the phone number (enrolment, recovery) or the credential (new device).
  Future<void> start(OtpFlow flow, String memberNumber, String secret) async {
    final c = switch (flow) {
      OtpFlow.enrol => await _repo.startEnrol(memberNumber, secret),
      OtpFlow.recovery => await _repo.startRecovery(memberNumber, secret),
      OtpFlow.newDevice => await _repo.startNewDevice(memberNumber, secret),
    };
    state = OtpFlowState(flow: flow, memberNumber: memberNumber.trim(), challenge: c);
  }

  Future<void> verify(String code) async {
    final c = state.challenge;
    if (c == null) throw StateError('no challenge');
    final t = await _repo.verifyCode(state.flow, c.challengeId, code);
    state = state.copyWith(token: t);
  }

  Future<EnrolmentStatus> complete(String? credential) async {
    final t = state.token;
    if (t == null) throw StateError('no verified code');
    final r = switch (state.flow) {
      OtpFlow.enrol => await _repo.completeEnrol(t, credential!),
      OtpFlow.recovery => await _repo.completeRecovery(t, credential!),
      OtpFlow.newDevice => await _repo.completeNewDevice(t),
    };
    state = OtpFlowState(flow: state.flow, memberNumber: state.memberNumber);
    return r;
  }

  void reset() => state = const OtpFlowState();
}

final otpFlowProvider = NotifierProvider<OtpFlowController, OtpFlowState>(OtpFlowController.new);
