import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../branding/branding.dart';
import 'failure_text.dart';
import '../network/api_exception.dart';
import 'theme.dart';

/// The SACCO's logo, or its monogram when no logo is configured.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.branding, this.size = 72});
  final Branding branding;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '${branding.name} logo',
      image: true,
      child: ExcludeSemantics(
        child: branding.logoAsset != null
            ? Image.asset(branding.logoAsset!, width: size, height: size, errorBuilder: (_, _, _) => _monogram(scheme))
            : _monogram(scheme),
      ),
    );
  }

  Widget _monogram(ColorScheme s) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: s.primary, borderRadius: BorderRadius.circular(size / 4)),
        child: Text(branding.monogram, style: TextStyle(color: s.onPrimary, fontSize: size / 3, fontWeight: FontWeight.w700)),
      );
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});
  final String? label;
  @override
  Widget build(BuildContext context) => Center(
        child: Semantics(
          label: label ?? AppLocalizations.of(context).loading,
          liveRegion: true,
          child: const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
        ),
      );
}

/// What to tell the member for a failure, and whether trying again can help.
class FailureText {
  const FailureText._();
  /// The words for a failure in the member's language. Messages the app itself produces are translated; messages that come from the SACCO's API are translated when they carry a code the app knows and are otherwise shown as the SACCO sent them.
  static String of(AppLocalizations l, Object e) => failureText(l, e);
  static String ofContext(BuildContext c, Object e) => failureText(AppLocalizations.of(c), e);
  static bool retryable(Object e) => e is NetworkFailure || e is ServerFailure || e is UnavailableFailure;
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = error is NetworkFailure;
    return Center(
      child: Padding(
        padding: Spacing.page,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(offline ? Icons.wifi_off : Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error, semanticLabel: offline ? AppLocalizations.of(context).noConnectionLabel : AppLocalizations.of(context).errorLabel),
          const SizedBox(height: Spacing.md),
          Semantics(liveRegion: true, child: Text(FailureText.of(AppLocalizations.of(context), error), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge)),
          if (onRetry != null && FailureText.retryable(error)) ...[
            const SizedBox(height: Spacing.md),
            FilledButton.tonal(onPressed: onRetry, child: Text(AppLocalizations.of(context).tryAgain)),
          ],
        ]),
      ),
    );
  }
}

/// A clearly identified "nothing here yet" state; [phase] says when the feature arrives.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.phase});
  final IconData icon;
  final String title;
  final String message;
  final String? phase;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight.isFinite ? box.maxHeight : 0),
          child: Center(
      child: Padding(
        padding: Spacing.page,
        child: Semantics(
          container: true,
          label: '$title. $message${phase == null ? '' : ' $phase'}',
          child: ExcludeSemantics(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 56, color: t.colorScheme.primary),
              const SizedBox(height: Spacing.md),
              Text(title, style: t.textTheme.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: Spacing.sm),
              Text(message, style: t.textTheme.bodyMedium, textAlign: TextAlign.center),
              if (phase != null) ...[
                const SizedBox(height: Spacing.md),
                Chip(label: Text(phase!), avatar: const Icon(Icons.schedule, size: 18)),
              ],
            ]),
          ),
        ),
      ),
    ),
        ),
      ),
    );
  }
}

/// An inline message that screen readers announce when it appears.
class InlineBanner extends StatelessWidget {
  const InlineBanner({super.key, required this.message, this.isError = true, this.icon});
  final String message;
  final bool isError;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final bg = isError ? s.errorContainer : s.secondaryContainer, fg = isError ? s.onErrorContainer : s.onSecondaryContainer;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon ?? (isError ? Icons.error_outline : Icons.info_outline), color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: TextStyle(color: fg))),
        ]),
      ),
    );
  }
}

/// A button that shows progress and ignores taps while busy (so a request is never sent twice).
class BusyButton extends StatelessWidget {
  const BusyButton({super.key, required this.label, required this.busy, required this.onPressed, this.outlined = false});
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final child = busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)) : Text(label);
    final cb = busy ? null : onPressed;
    return Semantics(
      button: true,
      label: busy ? '$label, please wait' : label,
      excludeSemantics: true,
      child: outlined ? OutlinedButton(onPressed: cb, child: child) : FilledButton(onPressed: cb, child: child),
    );
  }
}

/// A text field for secrets (credential, one-time code): obscured by default with a reveal
/// switch, no suggestions, no autocorrect, and excluded from the keyboard's learning.
class SecretField extends StatefulWidget {
  const SecretField({super.key, required this.controller, required this.label, this.validator, this.textInputAction, this.onSubmitted, this.autofillHints});
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  @override
  State<SecretField> createState() => _SecretFieldState();
}

class _SecretFieldState extends State<SecretField> {
  bool _hide = true;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _hide,
        enableSuggestions: false,
        autocorrect: false,
        enableIMEPersonalizedLearning: false,
        keyboardType: TextInputType.visiblePassword,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        onFieldSubmitted: widget.onSubmitted,
        validator: widget.validator,
        decoration: InputDecoration(
          labelText: widget.label,
          suffixIcon: IconButton(
            tooltip: _hide ? AppLocalizations.of(context).showField(widget.label) : AppLocalizations.of(context).hideField(widget.label),
            icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => _hide = !_hide),
          ),
        ),
      );
}

class CodeField extends StatelessWidget {
  const CodeField({super.key, required this.controller, this.onSubmitted});
  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        enableSuggestions: false,
        autocorrect: false,
        autofillHints: const [AutofillHints.oneTimeCode],
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 8),
        onFieldSubmitted: onSubmitted,
        validator: (v) => (v ?? '').length == 6 ? null : AppLocalizations.of(context).codeInvalid,
        decoration: InputDecoration(labelText: AppLocalizations.of(context).oneTimeCode, counterText: ''),
      );
}
