import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/network/api_exception.dart';
import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../auth/presentation/auth_controller.dart';
import '../finance/data/finance_models.dart';
import '../finance/data/finance_providers.dart';
import '../finance/ui/finance_widgets.dart';
import 'profile_providers.dart';
import 'upgrade_key_screen.dart';

String updateFieldLabel(dynamic l, String f) => switch (f) { 'PHONE' => l.fieldPhone, 'EMAIL' => l.fieldEmail, 'ADDRESS' => l.fieldAddress, _ => f };
String updateStatusLabel(dynamic l, String s) => switch (s) { 'PENDING' => l.requestPending, 'APPROVED' => l.requestApproved, 'REJECTED' => l.requestRejected, 'CANCELLED' => l.requestCancelled, _ => s };

/// Member information from `GET /profile`: identity (identifiers masked by the API), branch, contact
/// details, linked accounts and the member's own contact-change requests, which staff decide.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<bool> _confirm(BuildContext context, String title, String body, String action) async {
    final l = tr(context);
    return (await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(title: Text(title), content: Text(body), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action))]),
        )) ??
        false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context), t = Theme.of(context), feat = ref.watch(appConfigProvider).features;
    final value = ref.watch(financeProfileProvider);
    return AsyncBody<MemberProfile>(
      value: value,
      onRetry: () => ref.invalidate(financeProfileProvider),
      builder: (context, p) => RefreshIndicator(
        onRefresh: () async => ref.refresh(financeProfileProvider.future),
        child: ListView(padding: Spacing.page, physics: const AlwaysScrollableScrollPhysics(), children: [
          Semantics(header: true, child: Text(l.navProfile, style: t.textTheme.headlineSmall)),
          const SizedBox(height: Spacing.md),
          Card(
            child: Column(children: [
              ListTile(leading: const Icon(Icons.badge_outlined), title: Text(p.fullName), subtitle: Text(l.memberNumberLine(p.memberNumber))),
              if (p.branchName != null) ListTile(leading: const Icon(Icons.apartment_outlined), title: Text(l.branch), subtitle: Text(p.branchName!)),
              if (p.joinedOn != null) ListTile(leading: const Icon(Icons.event_outlined), title: Text(l.memberSince), subtitle: Text(f.dates.date(p.joinedOn!))),
              if (p.maskedNationalId != null) ListTile(leading: const Icon(Icons.fingerprint), title: Text(l.nationalId), subtitle: Text(p.maskedNationalId!)),
              ListTile(leading: const Icon(Icons.verified_user_outlined), title: Text(l.membershipStatus), subtitle: Text(memberStatusLabel(l, p.status))),
            ]),
          ),
          SectionHeader(l.contactDetails),
          Card(
            child: Column(children: [
              _ContactRow(icon: Icons.phone_outlined, label: l.fieldPhone, value: p.maskedPhone, field: 'PHONE', canRequest: feat.profileUpdates && !p.pendingUpdates.any((u) => u.field == 'PHONE')),
              _ContactRow(icon: Icons.email_outlined, label: l.fieldEmail, value: p.email, field: 'EMAIL', canRequest: feat.profileUpdates && !p.pendingUpdates.any((u) => u.field == 'EMAIL')),
              _ContactRow(icon: Icons.home_outlined, label: l.fieldAddress, value: p.address, field: 'ADDRESS', canRequest: feat.profileUpdates && !p.pendingUpdates.any((u) => u.field == 'ADDRESS')),
            ]),
          ),
          if (p.pendingUpdates.isNotEmpty) ...[
            SectionHeader(l.pendingRequests),
            for (final u in p.pendingUpdates)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.hourglass_top),
                  title: Text('${updateFieldLabel(l, u.field)} → ${u.proposedValue}'),
                  subtitle: Text(l.waitingForSacco),
                  trailing: TextButton(
                    onPressed: () async {
                      try {
                        await ref.read(financeRepositoryProvider).cancelUpdate(u.id);
                        ref.invalidate(financeProfileProvider);
                      } on ApiException catch (e) {
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(FailureText.ofContext(context, e))));
                      }
                    },
                    child: Text(l.withdraw),
                  ),
                ),
              ),
          ],
          SectionHeader(l.linkedAccounts),
          if (p.linkedAccounts.isEmpty)
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(l.noLinkedAccounts)))
          else
            Card(child: Column(children: [for (final a in p.linkedAccounts) ListTile(leading: const Icon(Icons.link), title: Text(a.alias ?? a.accountNumber), subtitle: a.alias == null ? null : Text(a.accountNumber))])),
          SectionHeader(l.language),
          const Card(child: _LanguageTile()),
          SectionHeader(l.security),
          Card(
            child: Column(children: [
              const _KeyProtectionTile(),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.phone_android), title: Text(l.myDevices), subtitle: Text(l.myDevicesHint), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/profile/devices')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.password), title: Text(l.changeCredential), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/profile/credential')),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.devices_other),
                title: Text(l.signOutEverywhere),
                subtitle: Text(l.signOutEverywhereHint),
                onTap: () async {
                  if (!await _confirm(context, l.signOutEverywhereQuestion, l.signOutEverywhereBody, l.signOutEverywhere)) return;
                  try {
                    await ref.read(authRepositoryProvider).logoutEverywhere();
                    ref.read(authControllerProvider.notifier).ended();
                  } on ApiException catch (e) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(FailureText.ofContext(context, e))));
                  }
                },
              ),
            ]),
          ),
          const SizedBox(height: Spacing.lg),
          OutlinedButton.icon(icon: const Icon(Icons.logout), label: Text(l.signOut), onPressed: () => ref.read(authControllerProvider.notifier).signOut()),
        ]),
      ),
    );
  }
}

/// The language choice: the phone's language, English or Amharic. Takes effect at once and is remembered.
class _LanguageTile extends ConsumerWidget {
  const _LanguageTile();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context);
    final current = ref.watch(localeControllerProvider)?.languageCode;
    final name = switch (current) { 'en' => l.languageEnglish, 'am' => l.languageAmharic, _ => l.languageSystem };
    return ListTile(
      leading: const Icon(Icons.translate),
      title: Text(l.language),
      subtitle: Text(name),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final picked = await showDialog<String>(
          context: context,
          builder: (c) => SimpleDialog(title: Text(l.language), children: [
            RadioGroup<String?>(
              groupValue: current,
              onChanged: (v) => Navigator.pop(c, v ?? 'system'),
              child: Column(children: [for (final o in [(null, l.languageSystem), ('en', l.languageEnglish), ('am', l.languageAmharic)]) RadioListTile<String?>(value: o.$1, title: Text(o.$2))]),
            ),
          ]),
        );
        if (picked == null) return;
        await ref.read(localeControllerProvider.notifier).choose(picked == 'system' ? null : picked);
      },
    );
  }
}

class _ContactRow extends ConsumerWidget {
  const _ContactRow({required this.icon, required this.label, required this.value, required this.field, required this.canRequest});
  final IconData icon;
  final String label, field;
  final String? value;
  final bool canRequest;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context);
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value == null || value!.isEmpty ? l.notProvided : value!),
      trailing: canRequest ? TextButton(onPressed: () => showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true, builder: (c) => UpdateRequestSheet(field: field)), child: Text(l.requestChange)) : null,
    );
  }
}

/// Asks the SACCO to change a contact detail. The member record does not change until staff approve.
class UpdateRequestSheet extends ConsumerStatefulWidget {
  const UpdateRequestSheet({super.key, required this.field});
  final String field;
  @override
  ConsumerState<UpdateRequestSheet> createState() => _SheetState();
}

class _SheetState extends ConsumerState<UpdateRequestSheet> {
  final _form = GlobalKey<FormState>();
  final _value = TextEditingController(), _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _value.dispose();
    _reason.dispose();
    super.dispose();
  }

  String? _validate(String? v) {
    final l = tr(context), s = (v ?? '').trim();
    if (s.isEmpty) return l.valueRequired;
    if (widget.field == 'EMAIL' && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return l.emailInvalid;
    if (widget.field == 'PHONE' && !RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch(s)) return l.phoneInvalid;
    return null;
  }

  Future<void> _send() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(financeRepositoryProvider).requestUpdate(widget.field, _value.text.trim(), reason: _reason.text.trim());
      ref.invalidate(financeProfileProvider);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(context).requestSent)));
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = FailureText.ofContext(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = tr(context);
    final label = updateFieldLabel(l, widget.field);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.requestChangeTitle(label), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(l.requestChangeHint, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: Spacing.md),
          if (_error != null) ...[InlineBanner(message: _error!), const SizedBox(height: Spacing.md)],
          TextFormField(
            controller: _value,
            keyboardType: widget.field == 'PHONE' ? TextInputType.phone : widget.field == 'EMAIL' ? TextInputType.emailAddress : TextInputType.streetAddress,
            decoration: InputDecoration(labelText: l.newValue(label)),
            validator: _validate,
          ),
          const SizedBox(height: Spacing.md),
          TextFormField(controller: _reason, maxLength: 200, decoration: InputDecoration(labelText: l.reasonOptional)),
          const SizedBox(height: Spacing.sm),
          BusyButton(label: l.sendRequest, busy: _busy, onPressed: _send),
        ]),
      ),
    );
  }
}

String keyLevelLabel(dynamic l, String level) => switch (level) { 'TEE' => l.keyLevelTee, 'STRONGBOX' => l.keyLevelStrongbox, 'SECURE_ENCLAVE' => l.keyLevelEnclave, _ => l.keyLevelSoftware };

/// The protection of the key on THIS phone as the SACCO recorded it, with the way to upgrade a software key.
class _KeyProtectionTile extends ConsumerWidget {
  const _KeyProtectionTile();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context);
    final current = ref.watch(devicesProvider).value?.where((d) => d.current).firstOrNull;
    if (current == null) return ListTile(leading: const Icon(Icons.shield_outlined), title: Text(l.keyProtection));
    // What the app reports about its own key is shown as a claim; "protected by secure hardware" is said only when the SACCO's server verified it.
    final verified = current.isServerVerified;
    final claimsHardware = current.isHardwareProtected;
    final canUpgrade = !verified && !claimsHardware && (ref.watch(upgradeNeededProvider).value ?? false);
    return ListTile(
      leading: Icon(verified ? Icons.verified_user : Icons.shield_outlined, color: verified ? null : Theme.of(context).colorScheme.error),
      title: Text(l.keyProtection),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text([keyLevelLabel(l, current.keySecurityLevel), verified ? l.keyProtectionHardwareOk : claimsHardware ? l.keyProtectionNotVerified : l.keyProtectionSoftwareWarning, if (!verified && current.keySecuritySource == 'CLIENT_ASSERTED') l.keyAssertedNote].join('\n')),
        if (canUpgrade) Padding(padding: const EdgeInsets.only(top: 8), child: FilledButton.tonal(onPressed: () => context.push('/profile/upgrade-key'), child: Text(l.upgradeKey))),
      ]),
      isThreeLine: true,
    );
  }
}

/// The member's status as the SACCO recorded it, in the member's language (an unknown code is shown as sent).
String memberStatusLabel(dynamic l, String s) => switch (s) { 'ACTIVE' => l.memberStatusActive, 'SUSPENDED' => l.memberStatusSuspended, 'EXITED' => l.memberStatusExited, 'DECEASED' => l.memberStatusDeceased, 'PENDING' => l.memberStatusPending, 'DORMANT' => l.memberStatusDormant, _ => s };
