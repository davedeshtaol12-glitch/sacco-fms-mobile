import '../../core/format/money.dart';
import 'data/transfer_flow.dart' show ConfirmPhase;
import 'data/transfer_models.dart';
import 'data/transfer_rules.dart';

/// Every word of the transfer screens, in one place. English only for now (the app's Amharic translation is a separate open item); moving these into the ARB files changes no behaviour.
class TransferText {
  const TransferText._();
  static const title = 'Transfer between my accounts';
  static const entry = 'Transfer between my accounts';
  static const history = 'Transfer history';
  static const from = 'From account';
  static const to = 'To account';
  static const amount = 'Amount (ETB)';
  static const reference = 'Reference (optional)';
  static const review = 'Review transfer';
  static const confirm = 'Confirm transfer';
  static const edit = 'Change details';
  static const newQuote = 'Get a new quote';
  static const credential = 'Your mobile credential';
  static const checkStatus = 'Check status';
  static const refresh = 'Refresh';
  static const done = 'Done';
  static const newTransfer = 'Make another transfer';
  static const viewReceipt = 'View receipt';
  static const notAvailableTitle = 'Transfers are not available';
  static const notAvailableMessage = 'Your SACCO has not switched on transfers from the app.';
  static const phoneBlockedTitle = 'Transfers are not available from this phone';
  static const noEligible = 'You need at least two active savings accounts that allow this transfer.';
  static const feesNote = 'Any fee is decided by your SACCO when the transfer is posted. The receipt shows the total debited.';
  static const nothingMovedYet = 'Nothing has moved yet. Money moves only after you confirm.';
  static const dailyLimit = 'Daily transfer limit';
  static const usedToday = 'Used today';
  static const remainingToday = 'Remaining today';
  static const available = 'Available';
  static const expiresAt = 'Valid until';
  static const receiptNumber = 'Receipt number';
  static const referenceLabel = 'Reference';
  static const balanceAfter = 'Balance after transfer';
  static const totalDebited = 'Total debited';
  static const fee = 'Fee';
  static const emptyHistoryTitle = 'No transfers yet';
  static const emptyHistoryMessage = 'Transfers you make between your own accounts appear here, including those waiting for approval.';
  static const loadMore = 'Load more';

  static String phase(ConfirmPhase? p) => switch (p) {
        ConfirmPhase.stepUp => 'Checking this phone\'s key…',
        ConfirmPhase.signing => 'Signing with this phone\'s key…',
        ConfirmPhase.submitting => 'Sending to your SACCO…',
        null => 'Please wait…',
      };

  static String problem(TransferFormProblem p) => switch (p) {
        TransferFormProblem.noSource => 'Choose the account to take money from.',
        TransferFormProblem.noDestination => 'Choose the account to send money to.',
        TransferFormProblem.sameAccount => 'Choose two different accounts.',
        TransferFormProblem.badAmount => 'Enter an amount with at most two decimals, for example 250.00.',
        TransferFormProblem.zeroAmount => 'The amount must be more than zero.',
        TransferFormProblem.sourceNotAllowed => 'Money cannot be taken from this account.',
        TransferFormProblem.destinationNotAllowed => 'Money cannot be sent to this account.',
        TransferFormProblem.insufficient => 'The amount is more than the available balance of the account.',
        TransferFormProblem.overDailyLimit => 'The amount is over what is left of your daily transfer limit.',
        TransferFormProblem.referenceTooLong => 'The reference can have at most 140 characters.',
      };

  static String statusTitle(TransferStatus s) => switch (s) {
        TransferStatus.posted => 'Transfer completed',
        TransferStatus.pendingApproval => 'Waiting for approval',
        TransferStatus.submitted => 'Being processed',
        TransferStatus.failed => 'Transfer not completed',
        TransferStatus.rejected => 'Transfer rejected',
        TransferStatus.expired => 'Transfer expired',
        TransferStatus.reversed => 'Transfer reversed',
        TransferStatus.quoted => 'Not yet confirmed',
        TransferStatus.unknown => 'Status unknown',
      };

  /// What each state means for the member's money, in plain words. Only POSTED and REVERSED say money moved.
  static String statusBody(TransferTransaction t) => switch (t.status) {
        TransferStatus.posted => 'Your SACCO has recorded this transfer.',
        TransferStatus.pendingApproval => 'Your SACCO must approve this transfer first. No money has moved yet.',
        TransferStatus.submitted => 'Your SACCO received the transfer and is processing it. It is not confirmed as posted yet.',
        TransferStatus.failed => 'Your SACCO could not complete this transfer. No money has moved. ${failureReason(t.failureCode)}'.trim(),
        TransferStatus.rejected => 'Your SACCO did not approve this transfer. No money has moved. ${rejectionReason(t.failureCode)}'.trim(),
        TransferStatus.expired => 'The transfer was not confirmed in time or was cancelled. No money has moved.',
        TransferStatus.reversed => 'This transfer was posted and later reversed by your SACCO.',
        TransferStatus.quoted => 'This transfer has not been confirmed. No money has moved.',
        TransferStatus.unknown => 'The status is not one this app knows. Treat it as not completed and ask your SACCO.',
      };

  static String failureReason(String? code) => switch (code) {
        'INSUFFICIENT_FUNDS' => 'The available balance was not enough.',
        'ACCOUNT_RESTRICTED' => 'One of the accounts is frozen or restricted.',
        'ACCOUNT_NOT_ACTIVE' => 'One of the accounts is not active.',
        'LIMIT_EXCEEDED' => 'A limit on the account was exceeded.',
        'PRODUCT_POLICY' => 'The account\'s product rules do not allow it.',
        'DAILY_LIMIT' => 'The daily transfer limit was reached.',
        _ => '',
      };

  static String rejectionReason(String? code) => switch (code) {
        'APPROVAL_EXPIRED' => 'The approval request expired.',
        'APPROVAL_CANCELLED' => 'The approval request was cancelled.',
        _ => '',
      };

  static String listTitle(TransferTransaction t, MoneyFormat m) => '${m.format(t.amount)}  ·  ${statusTitle(t.status)}';
}
