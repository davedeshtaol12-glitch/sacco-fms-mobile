import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/ui/widgets.dart';
import '../data/transfer_flow.dart';
import '../../../core/ui/failure_text.dart';
import '../../../l10n/app_localizations.dart';

/// Whether to offer transfers at all: the installation shows the module, the SACCO has transfers on, and the SACCO's server accepts this phone's key.
/// Anything else (loading, an error, switched off, a phone the server has not verified) shows no entry: the screens are never offered where the server would refuse them.
/// The server enforces all of this independently on every quote and confirmation.
final transferAvailableProvider = Provider.autoDispose<bool>((ref) {
  final f = ref.watch(appConfigProvider).features;
  if (!f.transfers || !f.savings) return false;
  final o = ref.watch(transferOptionsProvider).value;
  return o != null && o.canTransfer;
});

/// When transfers are on but this phone's key is not accepted, the reason (from the server), otherwise null.
final transferBlockedMessageProvider = Provider.autoDispose<String?>((ref) {
  final f = ref.watch(appConfigProvider).features;
  if (!f.transfers || !f.savings) return null;
  final o = ref.watch(transferOptionsProvider).value;
  if (o == null || !o.enabled || o.keyAllowed) return null;
  return o.keyBlockMessage ?? '';
});

/// The entry on the Savings screen: the transfer button and history, or an explanation when this phone cannot transfer.
class TransferEntryBar extends ConsumerWidget {
  const TransferEntryBar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(transferAvailableProvider)) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Row(children: [
          Expanded(child: FilledButton.tonalIcon(onPressed: () => context.push('/transfers'), icon: const Icon(Icons.swap_horiz), label: Text(AppLocalizations.of(context).transferTitle))),
          const SizedBox(width: 8),
          IconButton(tooltip: AppLocalizations.of(context).transferHistory, onPressed: () => context.push('/transfers/history'), icon: const Icon(Icons.history)),
        ]),
      );
    }
    final blocked = ref.watch(transferBlockedMessageProvider);
    if (blocked != null) return Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 0), child: InlineBanner(message: blocked.isEmpty ? AppLocalizations.of(context).phoneBlockedDefault : (serverText(AppLocalizations.of(context), blocked) ?? blocked), isError: false, icon: Icons.phonelink_lock_outlined));
    return const SizedBox.shrink();
  }
}

/// The quick link on Home.
class TransferHomeChip extends ConsumerWidget {
  const TransferHomeChip({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(transferAvailableProvider)) return const SizedBox.shrink();
    return ActionChip(avatar: const Icon(Icons.swap_horiz, size: 18), label: Text(AppLocalizations.of(context).transferTitle), onPressed: () => context.push('/transfers'));
  }
}
