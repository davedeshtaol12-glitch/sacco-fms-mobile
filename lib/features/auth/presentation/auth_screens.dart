import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/ui/theme.dart';
import '../../../core/ui/widgets.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';
import 'auth_controller.dart';
import 'otp_flow_controller.dart';

/// Shows a failure the way the member should read it. Sign-in refusals are deliberately generic
/// (the API never says which part was wrong).
String signInMessage(Object e) {
  if (e is UnauthenticatedFailure) return 'The member number or credential is not correct. After several wrong attempts sign-in locks for a while.';
  return FailureText.of(e);
}

mixin _Submit<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;
  String? error;

  Future<void> run(Future<void> Function() work, {String Function(Object)? message}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await work();
    } on ApiException catch (e) {
      if (mounted) setState(() => error = (message ?? FailureText.of)(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

// ------------------------------------------------------------------ boot and welcome
class BootScreen extends ConsumerWidget {
  const BootScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(authControllerProvider);
    return Scaffold(
      body: SafeArea(
        child: s is AuthBootFailed ? ErrorView(error: s.error, onRetry: () => ref.read(authControllerProvider.notifier).boot()) : const LoadingView(label: 'Starting'),
      ),
    );
  }
}

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(appConfigProvider).branding;
    final s = ref.watch(authControllerProvider);
    final reason = s is SignedOut ? s.reason : SignedOutReason.none;
    final note = switch (reason) {
      SignedOutReason.sessionExpired => 'Your session has ended. Please sign in again.',
      SignedOutReason.deviceRemoved => 'This phone was removed from your account. Use your member number and phone to enrol again, or recover your account.',
      SignedOutReason.loggedOut => 'You have signed out.',
      SignedOutReason.none => null,
    };
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: Spacing.page, children: [
          const SizedBox(height: Spacing.xl),
          Center(child: BrandMark(branding: b, size: 88)),
          const SizedBox(height: Spacing.md),
          Semantics(header: true, child: Text(b.name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall)),
          const SizedBox(height: Spacing.xs),
          Text('Member banking', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: Spacing.lg),
          if (note != null) ...[InlineBanner(message: note, isError: reason == SignedOutReason.sessionExpired), const SizedBox(height: Spacing.md)],
          FilledButton(onPressed: () => context.go('/login'), child: const Text('Sign in')),
          const SizedBox(height: Spacing.sm),
          OutlinedButton(onPressed: () => context.go('/otp/start/enrol'), child: const Text('Enrol as a member')),
          const SizedBox(height: Spacing.md),
          TextButton(onPressed: () => context.go('/otp/start/newDevice'), child: const Text('Use this phone for my existing account')),
          TextButton(onPressed: () => context.go('/otp/start/recovery'), child: const Text('Forgot my credential or lost my phone')),
          if (b.supportPhone != null || b.supportEmail != null) ...[
            const SizedBox(height: Spacing.md),
            Text('Need help? ${[b.supportPhone, b.supportEmail].whereType<String>().join(' · ')}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          ],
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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Sign in'), leading: BackButton(onPressed: () => context.go('/welcome'))),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(padding: Spacing.page, children: [
              if (error != null) ...[InlineBanner(message: error!), const SizedBox(height: Spacing.md)],
              TextFormField(
                controller: _member,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.username],
                decoration: const InputDecoration(labelText: 'Member number'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your member number' : null,
              ),
              const SizedBox(height: Spacing.md),
              SecretField(controller: _credential, label: 'Credential (PIN or password)', textInputAction: TextInputAction.done, onSubmitted: (_) => _submit(), validator: (v) => (v ?? '').isEmpty ? 'Enter your credential' : null),
              const SizedBox(height: Spacing.lg),
              BusyButton(label: 'Sign in', busy: busy, onPressed: _submit),
              const SizedBox(height: Spacing.sm),
              TextButton(onPressed: () => context.go('/otp/start/recovery'), child: const Text('Forgot my credential')),
              TextButton(onPressed: () => context.go('/otp/start/newDevice'), child: const Text('This is a new phone')),
            ]),
          ),
        ),
      );
}

// ------------------------------------------------------------------ one-time-code flows
OtpFlow flowOf(String? name) => OtpFlow.values.where((f) => f.name == name).firstOrNull ?? OtpFlow.enrol;

String _flowTitle(OtpFlow f) => switch (f) { OtpFlow.enrol => 'Enrol as a member', OtpFlow.recovery => 'Recover my account', OtpFlow.newDevice => 'Use this phone' };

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
    final cfg = ref.watch(appConfigProvider);
    final needsCredential = widget.flow == OtpFlow.newDevice;
    return Scaffold(
      appBar: AppBar(title: Text(_flowTitle(widget.flow)), leading: BackButton(onPressed: () => context.go('/welcome'))),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: Spacing.page, children: [
            Text(needsCredential ? 'Enter your member number and credential. We will send a one-time code to the phone number your SACCO has on file.' : 'Enter your member number and the phone number your SACCO has on file. We will send a one-time code to that phone.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Spacing.md),
            if (error != null) ...[InlineBanner(message: error!), const SizedBox(height: Spacing.md)],
            TextFormField(controller: _member, textInputAction: TextInputAction.next, autocorrect: false, decoration: const InputDecoration(labelText: 'Member number'), validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your member number' : null),
            const SizedBox(height: Spacing.md),
            if (needsCredential)
              SecretField(controller: _secret, label: 'Credential (PIN or password)', validator: (v) => (v ?? '').isEmpty ? 'Enter your credential' : null)
            else
              TextFormField(
                controller: _secret,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                decoration: const InputDecoration(labelText: 'Phone number'),
                validator: (v) => RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid phone number',
              ),
            const SizedBox(height: Spacing.md),
            if (cfg.isDevelopment) const InlineBanner(message: 'Development installation: one-time codes are NOT sent by SMS. They are written to the SACCO API\'s development outbox for testers.', isError: false, icon: Icons.developer_mode),
            const SizedBox(height: Spacing.lg),
            BusyButton(label: 'Send code', busy: busy, onPressed: _submit),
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
    final f = ref.watch(otpFlowProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Enter the code'), leading: BackButton(onPressed: () => context.go('/otp/start/${f.flow.name}'))),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: Spacing.page, children: [
            Text('We sent a 6-digit code to the phone number your SACCO has on file. It works once and expires soon.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Spacing.md),
            if (error != null) ...[InlineBanner(message: error!), const SizedBox(height: Spacing.md)],
            CodeField(controller: _code, onSubmitted: (_) => _submit()),
            const SizedBox(height: Spacing.lg),
            BusyButton(label: 'Verify', busy: busy, onPressed: _submit),
            const SizedBox(height: Spacing.sm),
            TextButton(onPressed: () => context.go('/otp/start/${f.flow.name}'), child: const Text('Send a new code')),
          ]),
        ),
      ),
    );
  }
}

/// Minimum length the app asks for. The SACCO sets its own minimum (default 8) and the API is the judge of whether a credential is acceptable.
const int minCredentialLength = 6;

String? credentialProblem(String? v) {
  final s = v ?? '';
  if (s.length < minCredentialLength) return 'Use at least $minCredentialLength characters (your SACCO may require more)';
  if (s.length > 64) return 'Use at most 64 characters';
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
    final recovery = ref.watch(otpFlowProvider).flow == OtpFlow.recovery;
    return Scaffold(
      appBar: AppBar(title: Text(recovery ? 'Set a new credential' : 'Choose your credential'), leading: BackButton(onPressed: () => context.go('/welcome'))),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: Spacing.page, children: [
            Text('Your credential is a PIN or password you will use with this phone to sign in. Do not use your phone number, member number or a simple pattern like 12345678.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Spacing.md),
            if (error != null) ...[InlineBanner(message: error!), const SizedBox(height: Spacing.md)],
            SecretField(controller: _one, label: recovery ? 'New credential' : 'Credential', validator: credentialProblem, textInputAction: TextInputAction.next, autofillHints: const [AutofillHints.newPassword]),
            const SizedBox(height: Spacing.md),
            SecretField(controller: _two, label: 'Repeat credential', validator: (v) => v == _one.text ? null : 'The two entries do not match', textInputAction: TextInputAction.done, onSubmitted: (_) => _submit()),
            const SizedBox(height: Spacing.lg),
            BusyButton(label: recovery ? 'Reset and add this phone' : 'Finish enrolment', busy: busy, onPressed: _submit),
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
    final r = result;
    final pending = r?.isPending ?? false;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: Spacing.page, children: [
          const SizedBox(height: Spacing.xl),
          Icon(pending ? Icons.hourglass_top : Icons.check_circle, size: 72, color: Theme.of(context).colorScheme.primary, semanticLabel: pending ? 'Waiting for approval' : 'Done'),
          const SizedBox(height: Spacing.md),
          Semantics(header: true, child: Text(pending ? 'Waiting for your SACCO' : 'You are set up', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall)),
          const SizedBox(height: Spacing.sm),
          Text(r == null || r.message.isEmpty ? (pending ? 'Your SACCO must approve this phone before you can sign in.' : 'You can now sign in with your member number and credential.') : r.message, textAlign: TextAlign.center),
          const SizedBox(height: Spacing.xl),
          FilledButton(onPressed: () => context.go(pending ? '/welcome' : '/login'), child: Text(pending ? 'Back' : 'Sign in')),
        ]),
      ),
    );
  }
}
