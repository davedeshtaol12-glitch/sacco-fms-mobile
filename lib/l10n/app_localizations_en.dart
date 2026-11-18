// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navSavings => 'Savings';

  @override
  String get navLoans => 'Loans';

  @override
  String get navShares => 'Shares';

  @override
  String get navProfile => 'Profile';

  @override
  String get loading => 'Loading';

  @override
  String get loadingDashboard => 'Loading your accounts';

  @override
  String get staleNotice =>
      'Showing the last information loaded. Pull down to refresh when you are online.';

  @override
  String greeting(String name) {
    return 'Hello, $name';
  }

  @override
  String memberNumberLine(String number) {
    return 'Member $number';
  }

  @override
  String get totalSavings => 'Total savings';

  @override
  String get loansOutstanding => 'Loans outstanding';

  @override
  String get shareCapital => 'Share capital';

  @override
  String accountsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n accounts',
      one: '1 account',
      zero: 'No accounts',
    );
    return '$_temp0';
  }

  @override
  String overdueBanner(String amount) {
    return 'You have $amount overdue on your loans. Tap to review.';
  }

  @override
  String get dashboardEmptyTitle => 'Nothing to show yet';

  @override
  String get dashboardEmptyMessage =>
      'Your savings, loans and shares will appear here once your SACCO has recorded them.';

  @override
  String get whereYourMoneyIs => 'Where your money is';

  @override
  String get quickLinks => 'Quick links';

  @override
  String get statements => 'Statements';

  @override
  String get statement => 'Statement';

  @override
  String get recentTransactions => 'Recent transactions';

  @override
  String get seeAll => 'See all';

  @override
  String get noTransactionsYet => 'No transactions yet.';

  @override
  String asOf(String date) {
    return 'As of $date';
  }

  @override
  String get notifications => 'Notifications';

  @override
  String notificationsUnread(int n) {
    return 'Notifications, $n unread';
  }

  @override
  String get noNotificationsTitle => 'No notifications';

  @override
  String get noNotificationsMessage =>
      'Messages from your SACCO will appear here.';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get read => 'Read';

  @override
  String get unread => 'Unread';

  @override
  String get notificationNoSubject => 'Message from your SACCO';

  @override
  String get account => 'Account';

  @override
  String get balance => 'Balance';

  @override
  String get availableBalance => 'Available';

  @override
  String get onHold => 'On hold';

  @override
  String get transactions => 'Transactions';

  @override
  String get noAccountsTitle => 'No savings accounts';

  @override
  String get noAccountsMessage =>
      'You have no savings accounts with your SACCO yet.';

  @override
  String get statusActive => 'Active';

  @override
  String get statusFrozen => 'Frozen';

  @override
  String get statusClosed => 'Closed';

  @override
  String get filterAll => 'All';

  @override
  String get moneyIn => 'Money in';

  @override
  String get moneyOut => 'Money out';

  @override
  String get last30Days => 'Last 30 days';

  @override
  String get last90Days => 'Last 90 days';

  @override
  String get thisYear => 'This year';

  @override
  String get allTime => 'All time';

  @override
  String get loadMore => 'Load more';

  @override
  String get noTransactionsInPeriod => 'No transactions in this period.';

  @override
  String get noTransactionsForFilter =>
      'No transactions match this filter in the rows loaded. Load more or change the filter.';

  @override
  String balanceAfter(String amount) {
    return 'Balance $amount';
  }

  @override
  String balanceTrendLabel(int n) {
    return 'Balance trend over the last $n transactions';
  }

  @override
  String get openingBalance => 'Opening balance';

  @override
  String get closingBalance => 'Closing balance';

  @override
  String get totalIn => 'Total in';

  @override
  String get totalOut => 'Total out';

  @override
  String transactionsInPeriod(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n transactions in this period',
      one: '1 transaction in this period',
    );
    return '$_temp0';
  }

  @override
  String get kindDeposit => 'Deposit';

  @override
  String get kindWithdrawal => 'Withdrawal';

  @override
  String get kindInterest => 'Interest';

  @override
  String get kindFee => 'Fee';

  @override
  String get kindTransferIn => 'Transfer in';

  @override
  String get kindTransferOut => 'Transfer out';

  @override
  String get kindLoanDisbursement => 'Loan disbursement';

  @override
  String get kindLoanRepayment => 'Loan repayment';

  @override
  String get kindShareBuy => 'Share purchase';

  @override
  String get kindDividend => 'Dividend';

  @override
  String get kindReversal => 'Reversal';

  @override
  String get kindAdjustment => 'Adjustment';

  @override
  String get loan => 'Loan';

  @override
  String get activeLoans => 'Active loans';

  @override
  String get completedLoans => 'Completed loans';

  @override
  String get noLoansTitle => 'No loans';

  @override
  String get noLoansMessage => 'You have no loans with your SACCO.';

  @override
  String get loanActive => 'Active';

  @override
  String get loanClosed => 'Completed';

  @override
  String get loanWrittenOff => 'Written off';

  @override
  String get inArrears => 'In arrears';

  @override
  String get outstandingPrincipal => 'Outstanding principal';

  @override
  String get loanPrincipal => 'Loan amount';

  @override
  String nextDue(String date, String amount) {
    return 'Next payment on $date: $amount';
  }

  @override
  String overdueLine(String amount, int days) {
    return 'Overdue $amount · $days days late';
  }

  @override
  String payableNow(String amount) {
    return 'Payable now: $amount';
  }

  @override
  String loanTerms(String from, String to, int n) {
    return 'Disbursed $from · matures $to · $n installments';
  }

  @override
  String get arrears => 'Arrears';

  @override
  String arrearsSummary(int days, int n) {
    return '$days days past due · $n installments overdue';
  }

  @override
  String get overduePrincipal => 'Overdue principal';

  @override
  String get overdueInterest => 'Overdue interest';

  @override
  String get penalties => 'Penalties';

  @override
  String get totalOverdue => 'Total overdue';

  @override
  String get schedule => 'Schedule';

  @override
  String get repayments => 'Repayments';

  @override
  String get noSchedule => 'No schedule available.';

  @override
  String installmentLine(int number, String date) {
    return 'Installment $number · due $date';
  }

  @override
  String installmentDetail(String pd, String id, String pp, String ip) {
    return 'Principal due $pd, interest due $id. Paid so far: $pp principal, $ip interest.';
  }

  @override
  String get overdueChip => 'Overdue';

  @override
  String get installmentPaid => 'Paid';

  @override
  String get installmentPartial => 'Part paid';

  @override
  String get installmentUpcoming => 'Upcoming';

  @override
  String get installmentWaived => 'Waived';

  @override
  String get installmentSuperseded => 'Replaced';

  @override
  String get noRepaymentsTitle => 'No repayments yet';

  @override
  String get noRepaymentsMessage =>
      'Payments you make on this loan will be listed here.';

  @override
  String repaymentSplit(String p, String i) {
    return 'Principal $p, interest $i';
  }

  @override
  String get reversed => 'Reversed';

  @override
  String outstandingLine(String amount) {
    return 'Outstanding $amount';
  }

  @override
  String get noSharesTitle => 'No shares';

  @override
  String get noSharesMessage =>
      'You have no share account with your SACCO yet.';

  @override
  String get subscribedCapital => 'Subscribed capital';

  @override
  String get sharesHeld => 'Shares held';

  @override
  String nominalPerShare(String amount) {
    return 'Nominal value $amount per share';
  }

  @override
  String get dividends => 'Dividends';

  @override
  String get dividend => 'Dividend';

  @override
  String get patronageRefund => 'Patronage refund';

  @override
  String get noDividends => 'No dividends have been declared for you yet.';

  @override
  String dividendFigures(String a, String s, String o) {
    return 'Declared $a · paid $s · outstanding $o';
  }

  @override
  String get dividendHeld => 'On hold';

  @override
  String get shareTransactions => 'Share transactions';

  @override
  String get noShareTxnTitle => 'No share transactions';

  @override
  String get noShareTxnMessage =>
      'Subscriptions and other share movements will be listed here.';

  @override
  String sharesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n shares',
      one: '1 share',
    );
    return '$_temp0';
  }

  @override
  String sharesAfterLine(int n) {
    return '$n shares held after';
  }

  @override
  String sharesHeldLine(int n, String value) {
    return '$n shares worth $value';
  }

  @override
  String get shareSubscribe => 'Subscription';

  @override
  String get sharePurchase => 'Purchase';

  @override
  String get shareTransferOut => 'Transfer out';

  @override
  String get shareTransferIn => 'Transfer in';

  @override
  String get shareRedeem => 'Redemption';

  @override
  String get shareCancel => 'Cancellation';

  @override
  String get branch => 'Branch';

  @override
  String get memberSince => 'Member since';

  @override
  String get nationalId => 'National ID';

  @override
  String get membershipStatus => 'Membership status';

  @override
  String get contactDetails => 'Contact details';

  @override
  String get fieldPhone => 'Phone';

  @override
  String get fieldEmail => 'E-mail';

  @override
  String get fieldAddress => 'Address';

  @override
  String get notProvided => 'Not provided';

  @override
  String get requestChange => 'Request change';

  @override
  String requestChangeTitle(String label) {
    return 'Request a change of $label';
  }

  @override
  String get requestChangeHint =>
      'Your SACCO reviews every change. Your details are not changed until it approves.';

  @override
  String newValue(String label) {
    return 'New $label';
  }

  @override
  String get reasonOptional => 'Reason (optional)';

  @override
  String get sendRequest => 'Send request';

  @override
  String get requestSent => 'Your request was sent to your SACCO.';

  @override
  String get valueRequired => 'Enter a value';

  @override
  String get emailInvalid => 'Enter a valid e-mail address';

  @override
  String get phoneInvalid => 'Enter a valid phone number';

  @override
  String get pendingRequests => 'Requests waiting for your SACCO';

  @override
  String get waitingForSacco => 'Waiting for your SACCO to review';

  @override
  String get withdraw => 'Withdraw';

  @override
  String get requestPending => 'Pending';

  @override
  String get requestApproved => 'Approved';

  @override
  String get requestRejected => 'Rejected';

  @override
  String get requestCancelled => 'Withdrawn';

  @override
  String get linkedAccounts => 'Linked accounts';

  @override
  String get noLinkedAccounts => 'No accounts are linked to the app yet.';

  @override
  String get security => 'Security';

  @override
  String get myDevices => 'My devices';

  @override
  String get myDevicesHint => 'See, remove or report a lost phone';

  @override
  String get changeCredential => 'Change credential';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutEverywhere => 'Sign out everywhere';

  @override
  String get signOutEverywhereHint => 'Ends every session on every phone';

  @override
  String get signOutEverywhereQuestion => 'Sign out everywhere?';

  @override
  String get signOutEverywhereBody =>
      'Every phone signed in to your account will be signed out.';

  @override
  String get cancel => 'Cancel';
}
