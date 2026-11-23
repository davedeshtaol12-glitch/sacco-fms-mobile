import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/ui/theme.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';
import 'auth_controller.dart';
import 'otp_flow_controller.dart';

AppLocalizations _l(BuildContext c) => AppLocalizations.of(c);

/// Shows a failure the way the member should read it. Sign-in refusals are deliberately generic
/// (the API never says which part was wrong).
String signInMessage(AppLocalizations l, Object e) {
  if (e is UnauthenticatedFailure) return l.signInRefused;
  return FailureText.of(l, e);
}

mixin _Submit<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;
  String? error;

  Future<void> run(Future<void> Function() work, {String Function(AppLocalizations, Object)? message}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await work();
    } on ApiException catch (e) {
      if (mounted) setState(() => error = (message ?? FailureText.of)(_l(context), e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

/// A page title row with the back control, used by every step of enrolment, sign-in and recovery.
PreferredSizeWidget _bar(BuildContext context, String title, String backTo) => AppBar(title: Text(title), leading: BackButton(onPressed: () => context.go(backTo)));

// ------------------------------------------------------------------ boot and welcome
class BootScreen extends ConsumerWidget {
  const BootScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(authControllerProvider);
    return Scaffold(
      body: SafeArea(
        child: s is AuthBootFailed ? ErrorView(error: s.error, onRetry: () => ref.read(authControllerProvider.notifier).boot()) : LoadingView(label: _l(context).loadingStarting),
      ),
    );
  }
}

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _l(context), t = Theme.of(context), s = t.colorScheme;
    final b = ref.watch(appConfigProvider).branding;
    final auth = ref.watch(authControllerProvider);
    final reason = auth is SignedOut ? auth.reason : SignedOutReason.none;
    final note = switch (reason) {
      SignedOutReason.sessionExpired => l.failSessionExpired,
      SignedOutReason.deviceRemoved => l.noteDeviceRemoved,
      SignedOutReason.loggedOut => l.noteLoggedOut,
      SignedOutReason.none => null,
    };
    final contacts = [b.supportPhone, b.supportEmail].whereType<String>().join(' · ');
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: EdgeInsets.zero, children: [
          // brand header: the SACCO's own colors, name and mark
          Container(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
            decoration: BoxDecoration(color: s.primaryContainer, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32))),
            child: Column(children: [
              BrandMark(branding: b, size: 88),
              const SizedBox(height: Spacing.md),
              Semantics(header: true, child: Text(b.name, textAlign: TextAlign.center, style: t.textTheme.headlineSmall?.copyWith(color: s.onPrimaryContainer, fontWeight: FontWeight.w700))),
              const SizedBox(height: Spacing.xs),
              Text(l.welcomeTagline, textAlign: TextAlign.center, style: t.textTheme.bodyLarge?.copyWith(color: s.onPrimaryContainer)),
            ]),
          ),
          Padding(
            padding: Spacing.page,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (note != null) ...[InlineBanner(message: note, isError: reason == SignedOutReason.sessionExpired), const SizedBox(height: Spacing.md)],
              FilledButton(onPressed: () => context.go('/login'), child: Text(l.signIn)),
              const SizedBox(height: Spacing.sm),
              OutlinedButton(onPressed: () => context.go('/otp/start/enrol'), child: Text(l.enrolAsMember)),
              const SizedBox(height: Spacing.md),
              TextButton(onPressed: () => context.go('/otp/start/newDevice'), child: Text(l.useThisPhoneExisting, textAlign: TextAlign.center)),
              TextButton(onPressed: () => context.go('/otp/start/recovery'), child: Text(l.forgotOrLost, textAlign: TextAlign.center)),
              if (contacts.isNotEmpty) ...[
                const SizedBox(height: Spacing.md),
                Text(l.needHelp(contacts), textAlign: TextAlign.center, style: t.textTheme.bodySmall),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ sign in
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginState();
}

class _LoginState extends ConsumerState<LoginScreen> with _Submit<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _member = TextEditingController(), _credential = TextEditingController();

  @override
  void initState() {
    super.initState();
    ref.read(authRepositoryProvider).rememberedMember().then((m) {
      if (m != null && mounted && _member.text.isEmpty) _member.text = m;
    });
  }

  @override
  void dispose() {
    _member.dispose();
    _credential.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await run(() => ref.read(authControllerProvider.notifier).signIn(_member.text, _credential.text), message: signInMessage);
    _credential.clear(); // the credential is not kept in the field after use
  }

  @override
  Widget build(BuildContext context) {
    final l = _l(context);
    return Scaffold(
      appBar: _bar(context, l.signIn, '/welcome'),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: Spacing.page, children: [
            if (error != null) ...[Semantics(liveRegion: true, child: InlineBanner(message: error!)), const SizedBox(height: Spacing.md)],
            TextFormField(
              controller: _member,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.username],
              decoration: InputDecoration(labelText: l.memberNumber),
              validator: (v) => (v ?? '').trim().isEmpty ? l.enterMemberNumber : null,
            ),
            const SizedBox(height: Spacing.md),
            SecretField(controller: _credential, label: l.credentialPinPassword, textInputAction: TextInputAction.done, onSubmitted: (_) => _submit(), validator: (v) => (v ?? '').isEmpty ? l.enterCredential : null),
            const SizedBox(height: Spacing.lg),
            BusyButton(label: l.signIn, busy: busy, onPressed: _submit),
            const SizedBox(height: Spacing.sm),
            TextButton(onPressed: () => context.go('/otp/start/recovery'), child: Text(l.forgotCredential)),
            TextButton(onPressed: () => context.go('/otp/start/newDevice'), child: Text(l.newPhone)),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ one-time-code flows
OtpFlow flowOf(String? name) => OtpFlow.values.where((f) => f.name == name).firstOrNull ?? OtpFlow.enrol;

String _flowTitle(AppLocalizations l, OtpFlow f) => switch (f) { OtpFlow.enrol => l.enrolAsMember, OtpFlow.recovery => l.flowRecoveryTitle, OtpFlow.newDevice => l.flowNewDeviceTitle };

class OtpStartScreen extends ConsumerStatefulWidget {
  const OtpStartScreen({super.key, required this.flow});
  final OtpFlow flow;
  @override
  ConsumerState<OtpStartScreen> createState() => _OtpStartState();
}

class _OtpStartState extends ConsumerState<OtpStartScreen> with _Submit<OtpStartScreen> {
  final _form = GlobalKey<FormState>();
  final _member = TextEditingController(), _secret = TextEditingController();

  @override
  void dispose() {
    _member.dispose();
    _secret.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await run(() async {
      await ref.read(otpFlowProvider.notifier).start(widget.flow, _member.text, _secret.text);
      if (mounted) context.go('/otp/verify');
    });
    if (widget.flow == OtpFlow.newDevice) _secret.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = _l(context);
    final cfg = ref.watch(appConfigProvider);
    final needsCredential = widget.flow == OtpFlow.newDevice;
    return Scaffold(
      appBar: _bar(context, _flowTitle(l, widget.flow), '/welcome'),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: Spacing.page, children: [
            Text(needsCredential ? l.otpIntroCredential : l.otpIntroPhone, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Spacing.md),
            if (error != null) ...[Semantics(liveRegion: true, child: InlineBanner(message: error!)), const SizedBox(height: Spacing.md)],
            TextFormField(controller: _member, textInputAction: TextInputAction.next, autocorrect: false, decoration: InputDecoration(labelText: l.memberNumber), validator: (v) => (v ?? '').trim().isEmpty ? l.enterMemberNumber : null),
            const SizedBox(height: Spacing.md),
            if (needsCredential)
              SecretField(controller: _secret, label: l.credentialPinPassword, validator: (v) => (v ?? '').isEmpty ? l.enterCredential : null)
            else
              TextFormField(
                controller: _secret,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                decoration: InputDecoration(labelText: l.phoneNumber),
                validator: (v) => RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch((v ?? '').trim()) ? null : l.phoneInvalid,
              ),
            const SizedBox(height: Spacing.md),
            if (cfg.isDevelopment) InlineBanner(message: l.devOtpBanner, isError: false, icon: Icons.developer_mode),
            const SizedBox(height: Spacing.lg),
            BusyButton(label: l.sendCode, busy: busy, onPressed: _submit),
          ]),
        ),
      ),
    );
  }
}

class OtpVerifyScreen extends ConsumerStatefulWidget {
  const OtpVerifyScreen({super.key});
  @override
  ConsumerState<OtpVerifyScreen> createState() => _OtpVerifyState();
}

class _OtpVerifyState extends ConsumerState<OtpVerifyScreen> with _Submit<OtpVerifyScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await run(() async {
      final flow = ref.read(otpFlowProvider);
      await ref.read(otpFlowProvider.notifier).verify(_code.text);
      if (!mounted) return;
      if (flow.flow == OtpFlow.newDevice) {
        final r = await ref.read(otpFlowProvider.notifier).complete(null);
        if (mounted) context.go('/otp/done', extra: r);
      } else {
        context.go('/otp/credential');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = _l(context);
    final f = ref.watch(otpFlowProvider);
    return Scaffold(
      appBar: _bar(context, l.enterCodeTitle, '/otp/start/${f.flow.name}'),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: Spacing.page, children: [
            Text(l.otpSentInfo, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Spacing.md),
            if (error != null) ...[Semantics(liveRegion: true, child: InlineBanner(message: error!)), const SizedBox(height: Spacing.md)],
            CodeField(controller: _code, onSubmitted: (_) => _submit()),
            const SizedBox(height: Spacing.lg),
            BusyButton(label: l.verify, busy: busy, onPressed: _submit),
            const SizedBox(height: Spacing.sm),
            TextButton(onPressed: () => context.go('/otp/start/${f.flow.name}'), child: Text(l.sendNewCode)),
          ]),
        ),
      ),
    );
  }
}

/// Minimum length the app asks for. The SACCO sets its own minimum (default 8) and the API is the judge of whether a credential is acceptable.
const int minCredentialLength = 6;

String? credentialProblem(AppLocalizations l, String? v) {
  final s = v ?? '';
  if (s.length < minCredentialLength) return l.credMinLength(minCredentialLength);
  if (s.length > 64) return l.credMaxLength;
  return null;
}

class CredentialScreen extends ConsumerStatefulWidget {
  const CredentialScreen({super.key});
  @override
  ConsumerState<CredentialScreen> createState() => _CredentialState();
}

class _CredentialState extends ConsumerState<CredentialScreen> with _Submit<CredentialScreen> {
  final _form = GlobalKey<FormState>();
  final _one = TextEditingController(), _two = TextEditingController();

  @override
  void dispose() {
    _one.dispose();
    _two.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await run(() async {
      final r = await ref.read(otpFlowProvider.notifier).complete(_one.text);
      if (mounted) context.go('/otp/done', extra: r);
    });
    _one.clear();
    _two.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = _l(context);
    final recovery = ref.watch(otpFlowProvider).flow == OtpFlow.recovery;
    return Scaffold(
      appBar: _bar(context, recovery ? l.setNewCredential : l.chooseCredential, '/welcome'),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: Spacing.page, children: [
            Text(l.credentialAdvice, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Spacing.md),
            if (error != null) ...[Semantics(liveRegion: true, child: InlineBanner(message: error!)), const SizedBox(height: Spacing.md)],
            SecretField(controller: _one, label: recovery ? l.newCredential : l.credentialLabel, validator: (v) => credentialProblem(l, v), textInputAction: TextInputAction.next, autofillHints: const [AutofillHints.newPassword]),
            const SizedBox(height: Spacing.md),
            SecretField(controller: _two, label: l.repeatCredential, validator: (v) => v == _one.text ? null : l.entriesDontMatch, textInputAction: TextInputAction.done, onSubmitted: (_) => _submit()),
            const SizedBox(height: Spacing.lg),
            BusyButton(label: recovery ? l.resetAndAddPhone : l.finishEnrolment, busy: busy, onPressed: _submit),
          ]),
        ),
      ),
    );
  }
}

class FlowDoneScreen extends StatelessWidget {
  const FlowDoneScreen({super.key, required this.result});
  final EnrolmentStatus? result;
  @override
  Widget build(BuildContext context) {
    final l = _l(context);
    final r = result;
    final pending = r?.isPending ?? false;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: Spacing.page, children: [
          const SizedBox(height: Spacing.xl),
          Icon(pending ? Icons.hourglass_top : Icons.check_circle, size: 72, color: Theme.of(context).colorScheme.primary, semanticLabel: pending ? l.semWaitingApproval : l.semDone),
          const SizedBox(height: Spacing.md),
          Semantics(header: true, child: Text(pending ? l.doneWaitingTitle : l.doneSetUpTitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall)),
          const SizedBox(height: Spacing.sm),
          Text(r == null || r.message.isEmpty ? (pending ? l.doneWaitingBody : l.doneSetUpBody) : (completionText(l, r.message) ?? r.message), textAlign: TextAlign.center),
          const SizedBox(height: Spacing.xl),
          FilledButton(onPressed: () => context.go(pending ? '/welcome' : '/login'), child: Text(pending ? l.back : l.signIn)),
        ]),
      ),
    );
  }
}

/// The API's standard completion messages, said in the member's language; anything else is shown as the SACCO sent it (a note about an attestation result, for example).
String? completionText(AppLocalizations l, String m) {
  if (m == 'Mobile banking is active. Sign in with your credential.' || m == 'The device is registered. Sign in.' || m == 'Your credential and device are reset. Sign in.') return l.doneSetUpBody;
  if (m == 'Your request is waiting for approval by the SACCO.' || m == 'Your recovery is waiting for approval by the SACCO.') return l.doneWaitingBody;
  return null;
}
