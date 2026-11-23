import '../../core/ui/failure_text.dart';
import '../../l10n/app_localizations.dart';
import 'data/transfer_flow.dart';
import 'data/transfer_models.dart';
import 'data/transfer_rules.dart';

/// Every transfer message in the member's language. Messages the flow itself decides are enums (see [FlowIssue]); text from the SACCO's API is translated when it carries a known code
/// and otherwise shown as sent.
class TransferText {
  const TransferText._();

  static String phase(AppLocalizations l, ConfirmPhase? p) => switch (p) {
        ConfirmPhase.stepUp => l.phaseStepUp,
        ConfirmPhase.signing => l.phaseSigning,
        ConfirmPhase.submitting => l.phaseSubmitting,
        null => l.phaseWait,
      };

  static String problem(AppLocalizations l, TransferFormProblem p) => switch (p) {
        TransferFormProblem.noSource => l.problemNoSource,
        TransferFormProblem.noDestination => l.problemNoDestination,
        TransferFormProblem.sameAccount => l.problemSameAccount,
        TransferFormProblem.badAmount => l.problemBadAmount,
        TransferFormProblem.zeroAmount => l.problemZeroAmount,
        TransferFormProblem.sourceNotAllowed => l.problemSourceNotAllowed,
        TransferFormProblem.destinationNotAllowed => l.problemDestinationNotAllowed,
        TransferFormProblem.insufficient => l.problemInsufficient,
        TransferFormProblem.overDailyLimit => l.problemOverDailyLimit,
        TransferFormProblem.referenceTooLong => l.problemReferenceTooLong,
      };

  static String issue(AppLocalizations l, FlowIssue i) => switch (i) {
        FlowIssue.quoteMismatch => l.flowQuoteMismatch,
        FlowIssue.credentialRejected => l.flowCredentialRejected,
        FlowIssue.stepUpExpired => l.srvStepUp,
        FlowIssue.expired => l.flowExpired,
        FlowIssue.signFailed => l.flowSignFailed,
        FlowIssue.unknownOutcome => l.flowUnknownOutcome,
        FlowIssue.statusFailed => l.flowStatusFailed,
        FlowIssue.sessionEnded => l.flowSessionEnded,
        FlowIssue.notSubmitted => l.flowNotSubmitted,
      };

  /// The message to show for the flow's current problem, whichever kind it is, or null.
  static String? message(AppLocalizations l, TransferFlowState s) {
    if (s.issue != null) return issue(l, s.issue!);
    final e = s.error;
    if (e == null) return null;
    return serverText(l, e) ?? e;
  }

  static String statusTitle(AppLocalizations l, TransferStatus s) => switch (s) {
        TransferStatus.posted => l.statusPosted,
        TransferStatus.pendingApproval => l.statusPendingApproval,
        TransferStatus.submitted => l.statusSubmitted,
        TransferStatus.failed => l.statusFailed,
        TransferStatus.rejected => l.statusRejected,
        TransferStatus.expired => l.statusExpired,
        TransferStatus.reversed => l.statusReversed,
        TransferStatus.quoted => l.statusQuoted,
        TransferStatus.unknown => l.statusUnknown,
      };

  /// What each state means for the member's money, in plain words. Only POSTED and REVERSED say money moved.
  static String statusBody(AppLocalizations l, TransferTransaction t) => switch (t.status) {
        TransferStatus.posted => l.bodyPosted,
        TransferStatus.pendingApproval => l.bodyPendingApproval,
        TransferStatus.submitted => l.bodySubmitted,
        TransferStatus.failed => _join(l.bodyFailed, failureReason(l, t.failureCode)),
        TransferStatus.rejected => _join(l.bodyRejected, rejectionReason(l, t.failureCode)),
        TransferStatus.expired => l.bodyExpired,
        TransferStatus.reversed => l.bodyReversed,
        TransferStatus.quoted => l.bodyQuoted,
        TransferStatus.unknown => l.bodyUnknown,
      };

  static String _join(String a, String? b) => b == null || b.isEmpty ? a : '$a $b';

  static String? failureReason(AppLocalizations l, String? code) => switch (code) {
        'INSUFFICIENT_FUNDS' => l.failureInsufficient,
        'ACCOUNT_RESTRICTED' => l.failureRestricted,
        'ACCOUNT_NOT_ACTIVE' => l.failureNotActive,
        'LIMIT_EXCEEDED' => l.failureLimit,
        'PRODUCT_POLICY' => l.failurePolicy,
        'DAILY_LIMIT' => l.failureDaily,
        'CHARGES_CHANGED' => l.failureCharges,
        'QUOTE_OUTDATED' => l.failureQuoteOutdated,
        _ => null,
      };

  static String? rejectionReason(AppLocalizations l, String? code) => switch (code) {
        'APPROVAL_EXPIRED' => l.rejectionApprovalExpired,
        'APPROVAL_CANCELLED' => l.rejectionApprovalCancelled,
        _ => null,
      };
}
