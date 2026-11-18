import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money.dart';
import '../../../core/ui/theme.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../data/finance_models.dart';
import '../data/finance_providers.dart' show DateRange;

/// Money and date formatting for the active language and the SACCO's calendar.
class Formats {
  Formats(this.money, this.dates);
  final MoneyFormat money;
  final AppDateFormat dates;
  String m(Money v) => money.format(v);
}

final formatsProvider = Provider.family<Formats, String>((ref, locale) => Formats(MoneyFormat(locale), AppDateFormat(locale, calendar: ref.watch(appConfigProvider).calendar)));

extension FormatsContext on WidgetRef {
  Formats formats(BuildContext context) => watch(formatsProvider(Localizations.localeOf(context).toLanguageTag()));
}

AppLocalizations tr(BuildContext c) => AppLocalizations.of(c);

/// Renders an [AsyncValue] with the app's loading and error states. When a refresh fails but an
/// earlier value exists, that value is shown under a notice that it may be out of date.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({super.key, required this.value, required this.builder, required this.onRetry, this.loadingLabel});
  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback onRetry;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue && !value.isLoading) {
      final data = value.requireValue;
      if (value.hasError) {
        return Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: InlineBanner(message: tr(context).staleNotice, isError: false, icon: Icons.history)),
          Expanded(child: builder(context, data)),
        ]);
      }
      return builder(context, data);
    }
    if (value.hasValue) return builder(context, value.requireValue);
    if (value.hasError) return ErrorView(error: value.error!, onRetry: onRetry);
    return LoadingView(label: loadingLabel ?? tr(context).loading);
  }
}

class MoneyText extends ConsumerWidget {
  const MoneyText(this.value, {super.key, this.style, this.positiveColor = false});
  final Money value;
  final TextStyle? style;
  final bool positiveColor;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Text(ref.formats(context).m(value), style: style);
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action});
  final String title;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Spacing.lg, bottom: Spacing.sm),
        child: Row(children: [Expanded(child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium))), ?action]),
      );
}

/// A labelled amount, the building block of balance and loan cards.
class Figure extends ConsumerWidget {
  const Figure({super.key, required this.label, required this.value, this.emphasis = false, this.warn = false});
  final String label;
  final Money value;
  final bool emphasis, warn;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final text = ref.formats(context).m(value);
    return Semantics(
      label: '$label: $text',
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: t.textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(text, style: (emphasis ? t.textTheme.headlineSmall : t.textTheme.titleMedium)?.copyWith(color: warn ? t.colorScheme.error : null, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key, this.warn = false});
  final String label;
  final bool warn;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Chip(label: Text(label), visualDensity: VisualDensity.compact, backgroundColor: warn ? s.errorContainer : s.secondaryContainer, labelStyle: TextStyle(color: warn ? s.onErrorContainer : s.onSecondaryContainer));
  }
}

String transactionKindLabel(AppLocalizations l, String kind) => switch (kind) {
      'DEPOSIT' => l.kindDeposit,
      'WITHDRAWAL' => l.kindWithdrawal,
      'INTEREST' => l.kindInterest,
      'FEE' => l.kindFee,
      'TRANSFER_IN' => l.kindTransferIn,
      'TRANSFER_OUT' => l.kindTransferOut,
      'LOAN_DISB' => l.kindLoanDisbursement,
      'LOAN_REPAY' => l.kindLoanRepayment,
      'SHARE_BUY' => l.kindShareBuy,
      'DIV_PAY' => l.kindDividend,
      'REVERSAL' || 'LOAN_RVSL' || 'DIV_RVSL' => l.kindReversal,
      'ADJ_CREDIT' || 'ADJ_DEBIT' => l.kindAdjustment,
      _ => kind.replaceAll('_', ' ').toLowerCase(),
    };

class TransactionTile extends ConsumerWidget {
  const TransactionTile(this.t, {super.key, this.showBalance = true});
  final AccountTransaction t;
  final bool showBalance;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context), s = Theme.of(context).colorScheme;
    final kind = transactionKindLabel(l, t.kind);
    final amount = f.m(t.amount);
    final signed = t.isCredit ? '+ $amount' : '- $amount';
    final when = f.dates.date(t.date);
    return Semantics(
      label: '$kind, ${t.isCredit ? l.moneyIn : l.moneyOut}, $amount, $when',
      excludeSemantics: true,
      child: ListTile(
        leading: CircleAvatar(backgroundColor: t.isCredit ? s.primaryContainer : s.errorContainer, child: Icon(t.isCredit ? Icons.south_west : Icons.north_east, color: t.isCredit ? s.onPrimaryContainer : s.onErrorContainer, size: 20)),
        title: Text(kind),
        subtitle: Text(showBalance ? '$when · ${l.balanceAfter(f.m(t.balanceAfter))}' : when),
        trailing: Text(signed, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: t.isCredit ? s.primary : s.error, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

/// A bar for each amount, scaled to the largest. It only draws values the SACCO supplied.
class ProportionBars extends StatelessWidget {
  const ProportionBars({super.key, required this.entries});
  final List<({String label, Money value, Color color, String text})> entries;
  @override
  Widget build(BuildContext context) {
    final maxCents = entries.fold<int>(0, (a, e) => math.max(a, e.value.cents.abs()));
    return Column(children: [
      for (final e in entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Semantics(
            label: '${e.label}: ${e.text}',
            excludeSemantics: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(e.label, style: Theme.of(context).textTheme.bodySmall)), Text(e.text, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600))]),
              const SizedBox(height: 4),
              ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: maxCents == 0 ? 0 : e.value.cents.abs() / maxCents, minHeight: 8, color: e.color, backgroundColor: e.color.withValues(alpha: 0.15))),
            ]),
          ),
        ),
    ]);
  }
}

/// A line of the balances the SACCO recorded after each transaction (oldest first). Presentation only.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.semanticLabel, this.height = 56});
  final List<int> values;
  final String semanticLabel;
  final double height;
  @override
  Widget build(BuildContext context) => Semantics(
        label: semanticLabel,
        image: true,
        child: ExcludeSemantics(child: SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _SparkPainter(values, Theme.of(context).colorScheme.primary)))),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.v, this.color);
  final List<int> v;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    final lo = v.reduce(math.min), hi = v.reduce(math.max);
    final span = (hi - lo) == 0 ? 1 : (hi - lo);
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final x = size.width * i / (v.length - 1), y = size.height - (size.height - 8) * (v[i] - lo) / span - 4;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_SparkPainter o) => o.v != v || o.color != color;
}

/// Period choices for history and statements.
enum PeriodChoice { last30, last90, thisYear, all }

DateRange? rangeFor(PeriodChoice c, DateTime today) => switch (c) {
      PeriodChoice.last30 => DateRange(today.subtract(const Duration(days: 30)), today),
      PeriodChoice.last90 => DateRange(today.subtract(const Duration(days: 90)), today),
      PeriodChoice.thisYear => DateRange(DateTime(today.year, 1, 1), today),
      PeriodChoice.all => null,
    };

String periodLabel(AppLocalizations l, PeriodChoice c) => switch (c) { PeriodChoice.last30 => l.last30Days, PeriodChoice.last90 => l.last90Days, PeriodChoice.thisYear => l.thisYear, PeriodChoice.all => l.allTime };
