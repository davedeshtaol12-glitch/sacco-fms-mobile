import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/network/api_exception.dart';
import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../auth/data/auth_models.dart';
import '../auth/data/hardware_upgrade.dart';
import '../auth/presentation/auth_controller.dart';
import '../finance/ui/finance_widgets.dart';
import 'profile_providers.dart';

final hardwareUpgradeProvider = Provider<HardwareUpgrade>((ref) => HardwareUpgrade(auth: ref.watch(authRepositoryProvider), signer: ref.watch(activeSignerProvider)));

/// True while this phone signs with a software key that a hardware-backed key could replace.
final upgradeNeededProvider = FutureProvider.autoDispose<bool>((ref) => ref.watch(hardwareUpgradeProvider).needed());

/// Moves this phone from a software key to a hardware-backed one: credential, one-time code, done.
class UpgradeKeyScreen extends ConsumerStatefulWidget {
  const UpgradeKeyScreen({super.key});
  @override
  ConsumerState<UpgradeKeyScreen> createState() => _State();
}

class _State extends ConsumerState<UpgradeKeyScreen> {
  final _credential = TextEditingController(), _code = TextEditingController();
  OtpChallenge? _challenge;
  FlowToken? _token;
  bool _busy = false, _done = false;
  String? _error;

  @override
  void dispose() {
    _credential.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } on UpgradeUnavailable {
      if (mounted) setState(() => _error = tr(context).upgradeUnavailable);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e is UnauthenticatedFailure ? tr(context).upgradeCredential : FailureText.ofContext(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? get _member => (ref.read(authControllerProvider) as SignedIn).memberNumber;

  @override
  Widget build(BuildContext context) {
    final l = tr(context);
    final up = ref.read(hardwareUpgradeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.upgradeKeyTitle)),
      body: ListView(padding: Spacing.page, children: [
        if (_done) ...[
          InlineBanner(message: l.upgradeDone, isError: false, icon: Icons.verified_user),
          const SizedBox(height: Spacing.lg),
          FilledButton(onPressed: () => context.pop(), child: Text(l.upgradeFinish)),
        ] else ...[
          Text(l.upgradeKeyBody, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: Spacing.md),
          if (_error != null) ...[InlineBanner(message: _error!), const SizedBox(height: Spacing.md)],
          if (_challenge == null) ...[
            SecretField(controller: _credential, label: l.upgradeCredential),
            const SizedBox(height: Spacing.lg),
            BusyButton(
              label: l.upgradeStart,
              busy: _busy,
              onPressed: () => _run(() async {
                final m = _member;
                if (m == null || _credential.text.isEmpty) return;
                final c = await up.start(m, _credential.text);
                if (mounted) setState(() => _challenge = c);
              }),
            ),
          ] else ...[
            CodeField(controller: _code),
            const SizedBox(height: Spacing.lg),
            BusyButton(
              label: l.upgradeFinish,
              busy: _busy,
              onPressed: () => _run(() async {
                final m = _member;
                if (m == null || _code.text.length != 6) return;
                final t = _token ?? await up.verify(_challenge!.challengeId, _code.text);
                _token = t;
                await up.complete(t, m, _credential.text);
                _credential.clear();
                ref.invalidate(devicesProvider);
                ref.invalidate(upgradeNeededProvider);
                if (mounted) setState(() => _done = true);
              }),
            ),
          ],
        ],
      ]),
    );
  }
}
