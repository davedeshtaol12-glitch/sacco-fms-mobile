import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/network/api_exception.dart';
import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../auth/data/auth_models.dart';
import '../auth/presentation/auth_controller.dart';
import '../auth/presentation/auth_screens.dart';
import '../finance/ui/finance_widgets.dart';
import 'profile_providers.dart';

/// The name of a key protection level for the device list, in the member's language, saying only what the SACCO's server verified.
String deviceKeyText(AppLocalizations l, MyDevice d) {
  if (d.keySecurityLevel == 'SOFTWARE') return l.keyProtSoftwareNoTransfers;
  final level = switch (d.keySecurityLevel) { 'STRONGBOX' => l.levelStrongBox, 'SECURE_ENCLAVE' => l.levelEnclave, _ => l.levelSecureHardware };
  return d.isServerVerified ? l.keyProtVerified(level) : l.keyProtClaimed(level);
}

class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  Future<void> _lostOrRemove(BuildContext context, WidgetRef ref, MyDevice d, {required bool lost}) async {
    final l = AppLocalizations.of(context);
    final name = d.current ? l.thisPhoneLower : d.name;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(lost ? l.reportLostTitle(name) : l.removeDeviceTitle(name)),
        content: Text('${lost ? l.reportLostBody : l.removeDeviceBody}${d.current ? l.enrolAgainNote : ''}'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(lost ? l.reportLostAction : l.removeAction))],
      ),
    );
    if (ok != true) return;
    final repo = ref.read(authRepositoryProvider);
    try {
      if (lost) {
        final r = await repo.reportLost(d);
        if (!d.current && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${l.reportedLostSnack(r.sessionsEnded)}${r.credentialChangeRecommended ? l.changeCredentialPrecaution : ''}')));
      } else {
        await repo.removeDevice(d);
      }
      if (d.current) {
        ref.read(authControllerProvider.notifier).deviceRemoved();
      } else {
        ref.invalidate(devicesProvider);
      }
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(FailureText.ofContext(context, e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context), f = ref.formats(context), t = Theme.of(context);
    final devices = ref.watch(devicesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.myDevices)),
      body: devices.when(
        loading: () => LoadingView(label: l.loadingDevices),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(devicesProvider)),
        data: (list) => ListView(padding: Spacing.page, children: [
          for (final d in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(d.platform == 'IOS' ? Icons.phone_iphone : Icons.phone_android),
                      const SizedBox(width: 8),
                      Expanded(child: Text(d.name, style: t.textTheme.titleMedium)),
                      if (d.current) Chip(label: Text(l.thisPhoneChip)),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                      [
                        if (d.registeredAt != null) l.deviceAdded(f.dates.dateTime(d.registeredAt!.toLocal())),
                        if (d.lastSeenAt != null) l.deviceLastUsed(f.dates.dateTime(d.lastSeenAt!.toLocal())),
                        if (d.keyFingerprint != null) l.deviceKey(d.keyFingerprint!),
                        l.deviceKeyProtection(deviceKeyText(l, d)),
                      ].join('\n'),
                      style: t.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: [
                      TextButton.icon(icon: const Icon(Icons.report_gmailerrorred), label: Text(l.reportLostAction), onPressed: () => _lostOrRemove(context, ref, d, lost: true)),
                      TextButton.icon(icon: const Icon(Icons.delete_outline), label: Text(l.removeAction), onPressed: () => _lostOrRemove(context, ref, d, lost: false)),
                    ]),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class ChangeCredentialScreen extends ConsumerStatefulWidget {
  const ChangeCredentialScreen({super.key});
  @override
  ConsumerState<ChangeCredentialScreen> createState() => _ChangeState();
}

class _ChangeState extends ConsumerState<ChangeCredentialScreen> {
  final _form = GlobalKey<FormState>();
  final _cur = TextEditingController(), _one = TextEditingController(), _two = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _done;

  @override
  void dispose() {
    _cur.dispose();
    _one.dispose();
    _two.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await ref.read(authRepositoryProvider).changeCredential(_cur.text, _one.text);
      if (mounted) setState(() => _done = l.credentialChangedDone);
      _cur.clear();
      _one.clear();
      _two.clear();
      if (r.message.isEmpty) return;
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e is UnauthenticatedFailure ? l.currentCredentialWrong : FailureText.of(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.changeCredential)),
      body: Form(
        key: _form,
        child: ListView(padding: Spacing.page, children: [
          if (_done != null) ...[Semantics(liveRegion: true, child: InlineBanner(message: _done!, isError: false, icon: Icons.check_circle_outline)), const SizedBox(height: Spacing.md)],
          if (_error != null) ...[Semantics(liveRegion: true, child: InlineBanner(message: _error!)), const SizedBox(height: Spacing.md)],
          SecretField(controller: _cur, label: l.currentCredential, validator: (v) => (v ?? '').isEmpty ? l.enterCurrentCredential : null, textInputAction: TextInputAction.next),
          const SizedBox(height: Spacing.md),
          SecretField(controller: _one, label: l.newCredential, validator: (v) => credentialProblem(l, v), textInputAction: TextInputAction.next),
          const SizedBox(height: Spacing.md),
          SecretField(controller: _two, label: l.repeatNewCredential, validator: (v) => v == _one.text ? null : l.entriesDontMatch, textInputAction: TextInputAction.done, onSubmitted: (_) => _submit()),
          const SizedBox(height: Spacing.lg),
          BusyButton(label: l.changeCredential, busy: _busy, onPressed: _submit),
        ]),
      ),
    );
  }
}
