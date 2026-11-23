import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../finance/data/finance_models.dart';
import '../finance/data/finance_providers.dart';
import '../finance/ui/finance_widgets.dart';

/// The member's own in-app messages (`GET /notifications`), newest first, a page at a time. Opening a
/// message marks it read on the server; the app never changes a message itself.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context), t = Theme.of(context);
    final s = ref.watch(inboxProvider);
    final ctl = ref.read(inboxProvider.notifier);
    final anyUnread = s.items.any((m) => !m.read);
    return Scaffold(
      appBar: AppBar(title: Text(l.notifications), actions: [
        if (anyUnread)
          TextButton(
            onPressed: () async {
              try {
                await ctl.markAllRead();
              } on ApiException catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(FailureText.ofContext(context, e))));
              }
            },
            child: ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4), child: Text(l.markAllRead, maxLines: 3, textAlign: TextAlign.center)),
          ),
      ]),
      body: Builder(builder: (context) {
        if (s.initialLoading) return LoadingView(label: l.loading);
        if (s.error != null && s.items.isEmpty) return ErrorView(error: s.error!, onRetry: ctl.refresh);
        if (s.items.isEmpty) return EmptyState(icon: Icons.notifications_none, title: l.noNotificationsTitle, message: l.noNotificationsMessage);
        return RefreshIndicator(
          onRefresh: ctl.refresh,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: s.items.length + (s.hasMore ? 1 : 0),
            itemBuilder: (context, i) {
              if (i == s.items.length) {
                return Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: OutlinedButton(onPressed: s.loading ? null : ctl.loadMore, child: Text(l.loadMore)));
              }
              final m = s.items[i];
              final when = m.createdAt == null ? '' : f.dates.dateTime(m.createdAt!);
              final title = (m.subject == null || m.subject!.isEmpty) ? l.notificationNoSubject : m.subject!;
              return Semantics(
                label: '${m.read ? l.read : l.unread}. $title. $when',
                button: true,
                excludeSemantics: true,
                child: Card(
                  child: ListTile(
                    leading: Icon(m.read ? Icons.drafts_outlined : Icons.mark_email_unread, color: m.read ? null : t.colorScheme.primary),
                    title: Text(title, style: TextStyle(fontWeight: m.read ? FontWeight.w400 : FontWeight.w700)),
                    subtitle: Text(when),
                    trailing: m.read ? null : Container(width: 10, height: 10, decoration: BoxDecoration(color: t.colorScheme.primary, shape: BoxShape.circle)),
                    onTap: () async {
                      try {
                        await ctl.markRead(m);
                      } on ApiException {
                        // Reading still works; the read mark is retried the next time the message is opened.
                      }
                      if (!context.mounted) return;
                      await showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true, builder: (c) => _MessageSheet(m: m, when: when, title: title));
                    },
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}

class _MessageSheet extends StatelessWidget {
  const _MessageSheet({required this.m, required this.when, required this.title});
  final InboxMessage m;
  final String when, title;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(when, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: Spacing.md),
            Flexible(child: SingleChildScrollView(child: SelectableText(m.body))),
          ]),
        ),
      );
}
