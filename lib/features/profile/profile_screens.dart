import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/network/api_exception.dart';
import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../auth/data/auth_models.dart';
import '../auth/presentation/auth_controller.dart';
import '../auth/presentation/auth_screens.dart';
import 'profile_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<bool> _confirm(BuildContext context, String title, String body, String action) async =>
      (await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(title: Text(title), content: Text(body), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action))]),
      )) ??
      false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(memberProvider);
    return ListView(padding: Spacing.page, children: [
      Semantics(header: true, child: Text('Profile', style: Theme.of(context).textTheme.headlineSmall)),
      const SizedBox(height: Spacing.md),
      me.when(
        loading: () => const LoadingView(label: 'Loading your details'),
        error: (e, _) => SizedBox(height: 200, child: ErrorView(error: e, onRetry: () => ref.invalidate(memberProvider))),
        data: (m) => Card(child: ListTile(leading: const Icon(Icons.badge_outlined), title: Text(m.name), subtitle: Text('Member ${m.memberNumber}\nStatus: ${m.enrollmentStatus}'), isThreeLine: true)),
      ),
      const SizedBox(height: Spacing.md),
      Card(
        child: Column(children: [
          ListTile(leading: const Icon(Icons.phone_android), title: const Text('My devices'), subtitle: const Text('See, remove or report a lost phone'), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/profile/devices')),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.password), title: const Text('Change credential'), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/profile/credential')),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.devices_other),
            title: const Text('Sign out everywhere'),
            subtitle: const Text('Ends every session on every phone'),
            onTap: () async {
              if (!await _confirm(context, 'Sign out everywhere?', 'Every phone signed in to your account will be signed out.', 'Sign out everywhere')) return;
              try {
                await ref.read(authRepositoryProvider).logoutEverywhere();
                ref.read(authControllerProvider.notifier).ended();
              } on ApiException catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(FailureText.of(e))));
              }
            },
          ),
        ]),
      ),
      const SizedBox(height: Spacing.lg),
      OutlinedButton.icon(icon: const Icon(Icons.logout), label: const Text('Sign out'), onPressed: () => ref.read(authControllerProvider.notifier).signOut()),
    ]);
  }
}

class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});
  static final _fmt = DateFormat.yMMMd().add_jm();

  Future<void> _lostOrRemove(BuildContext context, WidgetRef ref, MyDevice d, {required bool lost}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(lost ? 'Report ${d.current ? 'this phone' : d.name} lost?' : 'Remove ${d.current ? 'this phone' : d.name}?'),
        content: Text(lost ? 'The phone and all its sessions end at once. We recommend you also change your credential.${d.current ? ' You will have to enrol again to use this phone.' : ''}' : 'The phone can no longer sign in to your account.${d.current ? ' You will have to enrol again to use this phone.' : ''}'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(lost ? 'Report lost' : 'Remove'))],
      ),
    );
    if (ok != true) return;
    final repo = ref.read(authRepositoryProvider);
    try {
      if (lost) {
        final r = await repo.reportLost(d);
        if (!d.current && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reported lost. ${r.sessionsEnded} session(s) ended.${r.credentialChangeRecommended ? ' Change your credential as a precaution.' : ''}')));
      } else {
        await repo.removeDevice(d);
      }
      if (d.current) {
        ref.read(authControllerProvider.notifier).deviceRemoved();
      } else {
        ref.invalidate(devicesProvider);
      }
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(FailureText.of(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devices = ref.watch(devicesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('My devices')),
      body: devices.when(
        loading: () => const LoadingView(label: 'Loading devices'),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(devicesProvider)),
        data: (list) => ListView(padding: Spacing.page, children: [
          for (final d in list)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(d.platform == 'IOS' ? Icons.phone_iphone : Icons.phone_android),
                    const SizedBox(width: 8),
                    Expanded(child: Text(d.name, style: Theme.of(context).textTheme.titleMedium)),
                    if (d.current) const Chip(label: Text('This phone')),
                  ]),
                  const SizedBox(height: 4),
                  Text([if (d.registeredAt != null) 'Added ${_fmt.format(d.registeredAt!.toLocal())}', if (d.lastSeenAt != null) 'Last used ${_fmt.format(d.lastSeenAt!.toLocal())}', if (d.keyFingerprint != null) 'Key ${d.keyFingerprint}'].join('\n'), style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    TextButton.icon(icon: const Icon(Icons.report_gmailerrorred), label: const Text('Report lost'), onPressed: () => _lostOrRemove(context, ref, d, lost: true)),
                    TextButton.icon(icon: const Icon(Icons.delete_outline), label: const Text('Remove'), onPressed: () => _lostOrRemove(context, ref, d, lost: false)),
                  ]),
                ]),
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
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await ref.read(authRepositoryProvider).changeCredential(_cur.text, _one.text);
      if (mounted) setState(() => _done = r.message.isEmpty ? 'Your credential was changed. Other phones were signed out.' : r.message);
      _cur.clear();
      _one.clear();
      _two.clear();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e is UnauthenticatedFailure ? 'Your current credential is not correct.' : FailureText.of(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Change credential')),
        body: Form(
          key: _form,
          child: ListView(padding: Spacing.page, children: [
            if (_done != null) ...[InlineBanner(message: _done!, isError: false, icon: Icons.check_circle_outline), const SizedBox(height: Spacing.md)],
            if (_error != null) ...[InlineBanner(message: _error!), const SizedBox(height: Spacing.md)],
            SecretField(controller: _cur, label: 'Current credential', validator: (v) => (v ?? '').isEmpty ? 'Enter your current credential' : null, textInputAction: TextInputAction.next),
            const SizedBox(height: Spacing.md),
            SecretField(controller: _one, label: 'New credential', validator: credentialProblem, textInputAction: TextInputAction.next),
            const SizedBox(height: Spacing.md),
            SecretField(controller: _two, label: 'Repeat new credential', validator: (v) => v == _one.text ? null : 'The two entries do not match', textInputAction: TextInputAction.done, onSubmitted: (_) => _submit()),
            const SizedBox(height: Spacing.lg),
            BusyButton(label: 'Change credential', busy: _busy, onPressed: _submit),
          ]),
        ),
      );
}
