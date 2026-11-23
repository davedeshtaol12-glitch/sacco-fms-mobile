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
  String get lockTitle => 'Locked';

  @override
  String get lockMessage =>
      'For your security the app locked after a period of inactivity. Unlock it with your phone\'s fingerprint, face or screen lock.';

  @override
  String get unlock => 'Unlock';

  @override
  String get unlockReason => 'Unlock your banking app';

  @override
  String get unlockFailed => 'The phone did not unlock the app. Try again.';

  @override
  String get lockUnavailable =>
      'This phone has no screen lock or biometrics set up, so it cannot unlock the app. Sign out and sign in again.';

  @override
  String get keyProtection => 'Phone key protection';

  @override
  String get keyLevelSoftware => 'Software key';

  @override
  String get keyLevelTee => 'Hardware-backed key (secure hardware)';

  @override
  String get keyLevelStrongbox => 'Hardware-backed key (StrongBox)';

  @override
  String get keyLevelEnclave => 'Hardware-backed key (Secure Enclave)';

  @override
  String get keyProtectionSoftwareWarning =>
      'This phone\'s key is kept in software. You can see your accounts, but money transfers are not allowed from this phone.';

  @override
  String get keyProtectionHardwareOk =>
      'Your SACCO verified that this phone\'s key is protected by secure hardware.';

  @override
  String get keyProtectionNotVerified =>
      'This phone reports a hardware key, but your SACCO has not verified it, so money transfers are not allowed from this phone. Remove this phone from your devices and register it again to verify it.';

  @override
  String get keyAssertedNote =>
      'Reported by the app, not verified by your SACCO.';

  @override
  String get upgradeKey => 'Protect this phone with secure hardware';

  @override
  String get upgradeKeyTitle => 'Move to a hardware-protected key';

  @override
  String get upgradeKeyBody =>
      'Your SACCO will send a one-time code to the phone number on file. This phone then gets a key that never leaves its secure hardware, and the old software key is removed.';

  @override
  String get upgradeUnavailable =>
      'This phone cannot protect keys with secure hardware.';

  @override
  String get upgradeStart => 'Send code';

  @override
  String get upgradeFinish => 'Finish';

  @override
  String get upgradeDone => 'This phone now uses a hardware-protected key.';

  @override
  String get upgradeCredential => 'Credential (PIN or password)';

  @override
  String get upgradeCode => 'One-time code';

  @override
  String get upgradeNotNeeded =>
      'This phone already uses a hardware-protected key.';

  @override
  String get upgradeWorking => 'Working';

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

  @override
  String get tryAgain => 'Try again';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get noConnectionLabel => 'No connection';

  @override
  String get errorLabel => 'Error';

  @override
  String get loadingStarting => 'Starting';

  @override
  String showField(String label) {
    return 'Show $label';
  }

  @override
  String hideField(String label) {
    return 'Hide $label';
  }

  @override
  String get failNetwork =>
      'No connection to your SACCO. Check your internet and try again.';

  @override
  String get failTls => 'A secure connection to your SACCO could not be made.';

  @override
  String get failUnauthenticated => 'Invalid credentials';

  @override
  String get failForbidden => 'This is not allowed.';

  @override
  String get failNotFound => 'Not found.';

  @override
  String get failValidation => 'Please check what you entered.';

  @override
  String get failConflict => 'This conflicts with something already on record.';

  @override
  String get failRateLimited => 'Too many attempts. Please wait and try again.';

  @override
  String get failUnavailable =>
      'Mobile banking is not available from your SACCO right now.';

  @override
  String get failGone => 'This has expired.';

  @override
  String get failServer =>
      'Something went wrong at your SACCO. Please try again later.';

  @override
  String get failSessionExpired =>
      'Your session has ended. Please sign in again.';

  @override
  String get srvKeyNotAttested =>
      'This phone\'s key has not been verified by your SACCO, so money cannot be moved from it. Banking views still work.';

  @override
  String get srvKeyNotHardware =>
      'This phone\'s key is not protected by secure hardware, so money cannot be moved from it. Banking views still work.';

  @override
  String get srvAttestationExpired =>
      'This phone\'s hardware verification has expired. Register this phone again. Banking views still work.';

  @override
  String get srvAttestationRevoked =>
      'This phone\'s verification was revoked. Register this phone again or use another phone. Banking views still work.';

  @override
  String get srvAttestationRejected =>
      'Your SACCO did not accept this phone\'s hardware verification, so money cannot be moved from it. Banking views still work.';

  @override
  String get srvAttestationApp =>
      'This phone was verified for an app your SACCO no longer accepts. Register this phone again with the current app.';

  @override
  String get srvIos =>
      'Money transfers from iPhones are not available yet. Banking views still work.';

  @override
  String get srvChargesChanged =>
      'The charges for this transfer changed after the quote was made, so nothing was done. Get a new quote.';

  @override
  String get srvQuoteOutdated =>
      'This quote does not state its charges, so it cannot be confirmed. Get a new quote.';

  @override
  String get srvStepUp =>
      'The device check was not accepted. Please try again.';

  @override
  String get srvInsufficient =>
      'The amount, with any charges, is more than the account can pay.';

  @override
  String get srvDailyLimit =>
      'This transfer is over your daily transfer limit.';

  @override
  String get srvTransfersOff => 'Transfers are not enabled.';

  @override
  String get welcomeTagline => 'Member banking';

  @override
  String get signIn => 'Sign in';

  @override
  String get enrolAsMember => 'Enrol as a member';

  @override
  String get useThisPhoneExisting => 'Use this phone for my existing account';

  @override
  String get forgotOrLost => 'Forgot my credential or lost my phone';

  @override
  String needHelp(String contacts) {
    return 'Need help? $contacts';
  }

  @override
  String get noteDeviceRemoved =>
      'This phone was removed from your account. Use your member number and phone to enrol again, or recover your account.';

  @override
  String get noteLoggedOut => 'You have signed out.';

  @override
  String get memberNumber => 'Member number';

  @override
  String get enterMemberNumber => 'Enter your member number';

  @override
  String get credentialPinPassword => 'Credential (PIN or password)';

  @override
  String get enterCredential => 'Enter your credential';

  @override
  String get forgotCredential => 'Forgot my credential';

  @override
  String get newPhone => 'This is a new phone';

  @override
  String get signInRefused =>
      'The member number or credential is not correct. After several wrong attempts sign-in locks for a while.';

  @override
  String get flowRecoveryTitle => 'Recover my account';

  @override
  String get flowNewDeviceTitle => 'Use this phone';

  @override
  String get otpIntroCredential =>
      'Enter your member number and credential. We will send a one-time code to the phone number your SACCO has on file.';

  @override
  String get otpIntroPhone =>
      'Enter your member number and the phone number your SACCO has on file. We will send a one-time code to that phone.';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get devOtpBanner =>
      'Development installation: one-time codes are NOT sent by SMS. They are written to the SACCO API\'s development outbox for testers.';

  @override
  String get sendCode => 'Send code';

  @override
  String get enterCodeTitle => 'Enter the code';

  @override
  String get otpSentInfo =>
      'We sent a 6-digit code to the phone number your SACCO has on file. It works once and expires soon.';

  @override
  String get verify => 'Verify';

  @override
  String get sendNewCode => 'Send a new code';

  @override
  String get codeInvalid => 'Enter the 6-digit code';

  @override
  String get oneTimeCode => 'One-time code';

  @override
  String credMinLength(int n) {
    return 'Use at least $n characters (your SACCO may require more)';
  }

  @override
  String get credMaxLength => 'Use at most 64 characters';

  @override
  String get setNewCredential => 'Set a new credential';

  @override
  String get chooseCredential => 'Choose your credential';

  @override
  String get credentialAdvice =>
      'Your credential is a PIN or password you will use with this phone to sign in. Do not use your phone number, member number or a simple pattern like 12345678.';

  @override
  String get newCredential => 'New credential';

  @override
  String get credentialLabel => 'Credential';

  @override
  String get repeatCredential => 'Repeat credential';

  @override
  String get entriesDontMatch => 'The two entries do not match';

  @override
  String get resetAndAddPhone => 'Reset and add this phone';

  @override
  String get finishEnrolment => 'Finish enrolment';

  @override
  String get semWaitingApproval => 'Waiting for approval';

  @override
  String get semDone => 'Done';

  @override
  String get doneWaitingTitle => 'Waiting for your SACCO';

  @override
  String get doneSetUpTitle => 'You are set up';

  @override
  String get doneWaitingBody =>
      'Your SACCO must approve this phone before you can sign in.';

  @override
  String get doneSetUpBody =>
      'You can now sign in with your member number and credential.';

  @override
  String get back => 'Back';

  @override
  String reportLostTitle(String name) {
    return 'Report $name lost?';
  }

  @override
  String removeDeviceTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get thisPhoneLower => 'this phone';

  @override
  String get reportLostBody =>
      'The phone and all its sessions end at once. We recommend you also change your credential.';

  @override
  String get removeDeviceBody =>
      'The phone can no longer sign in to your account.';

  @override
  String get enrolAgainNote =>
      ' You will have to enrol again to use this phone.';

  @override
  String get reportLostAction => 'Report lost';

  @override
  String get removeAction => 'Remove';

  @override
  String reportedLostSnack(int n) {
    return 'Reported lost. $n session(s) ended.';
  }

  @override
  String get changeCredentialPrecaution =>
      ' Change your credential as a precaution.';

  @override
  String get loadingDevices => 'Loading devices';

  @override
  String get thisPhoneChip => 'This phone';

  @override
  String deviceAdded(String date) {
    return 'Added $date';
  }

  @override
  String deviceLastUsed(String date) {
    return 'Last used $date';
  }

  @override
  String deviceKey(String fingerprint) {
    return 'Key $fingerprint';
  }

  @override
  String deviceKeyProtection(String level) {
    return 'Key protection: $level';
  }

  @override
  String get keyProtSoftwareNoTransfers => 'software (no money transfers)';

  @override
  String get levelSecureHardware => 'secure hardware';

  @override
  String get levelStrongBox => 'StrongBox';

  @override
  String get levelEnclave => 'Secure Enclave';

  @override
  String keyProtVerified(String level) {
    return '$level, verified by your SACCO';
  }

  @override
  String keyProtClaimed(String level) {
    return '$level, not verified';
  }

  @override
  String get credentialChangedDone =>
      'Your credential was changed. Other phones were signed out.';

  @override
  String get currentCredentialWrong =>
      'Your current credential is not correct.';

  @override
  String get currentCredential => 'Current credential';

  @override
  String get enterCurrentCredential => 'Enter your current credential';

  @override
  String get repeatNewCredential => 'Repeat new credential';

  @override
  String get language => 'Language';

  @override
  String get languageHint => 'Choose the language of the app';

  @override
  String get languageSystem => 'Phone language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageAmharic => 'አማርኛ';

  @override
  String get transferTitle => 'Transfer between my accounts';

  @override
  String get transferHistory => 'Transfer history';

  @override
  String get fromAccount => 'From account';

  @override
  String get toAccount => 'To account';

  @override
  String get amountEtb => 'Amount (ETB)';

  @override
  String get referenceOptional => 'Reference (optional)';

  @override
  String get reviewTransfer => 'Review transfer';

  @override
  String get confirmTransfer => 'Confirm transfer';

  @override
  String get changeDetails => 'Change details';

  @override
  String get getNewQuote => 'Get a new quote';

  @override
  String get mobileCredential => 'Your mobile credential';

  @override
  String get checkStatus => 'Check status';

  @override
  String get refresh => 'Refresh';

  @override
  String get done => 'Done';

  @override
  String get newTransferAgain => 'Make another transfer';

  @override
  String get viewReceipt => 'View receipt';

  @override
  String get transfersUnavailableTitle => 'Transfers are not available';

  @override
  String get transfersUnavailableMessage =>
      'Your SACCO has not switched on transfers from the app.';

  @override
  String get phoneBlockedTitle => 'Transfers are not available from this phone';

  @override
  String get phoneBlockedDefault =>
      'Your SACCO has not verified this phone\'s key. Banking views still work.';

  @override
  String get noEligibleAccounts =>
      'You need at least two active savings accounts that allow this transfer.';

  @override
  String get nothingMovedYet =>
      'Nothing has moved yet. Money moves only after you confirm.';

  @override
  String get dailyLimitLabel => 'Daily transfer limit';

  @override
  String get usedTodayLabel => 'Used today';

  @override
  String get remainingTodayLabel => 'Remaining today';

  @override
  String get noDailyLimit => 'Your SACCO has not set a daily transfer limit.';

  @override
  String get availableLabel => 'Available';

  @override
  String get validUntil => 'Valid until';

  @override
  String get expiredWord => 'Expired';

  @override
  String secondsLeft(int n) {
    return '${n}s';
  }

  @override
  String get receiptNumberLabel => 'Receipt number';

  @override
  String get referenceLabel => 'Reference';

  @override
  String get balanceAfterTransfer => 'Balance after transfer';

  @override
  String get totalDebitedLabel => 'Total debited';

  @override
  String get feeLabel => 'Fee';

  @override
  String get amountWord => 'Amount';

  @override
  String get startedLabel => 'Started';

  @override
  String get confirmedLabel => 'Confirmed';

  @override
  String get postedLabel => 'Posted';

  @override
  String get receiptHeading => 'Receipt';

  @override
  String get transferWord => 'Transfer';

  @override
  String get emptyHistoryTitle => 'No transfers yet';

  @override
  String get emptyHistoryMessage =>
      'Transfers you make between your own accounts appear here, including those waiting for approval.';

  @override
  String get reviewHeading => 'Check your transfer';

  @override
  String get reviewFinalDebit => 'Total debited from your account';

  @override
  String get reviewCredited => 'Amount received by the destination';

  @override
  String get feeNone => 'No fee for this transfer';

  @override
  String feeBreakdownWaived(String code) {
    return '$code (waived)';
  }

  @override
  String get continueToConfirm => 'Continue to confirmation';

  @override
  String get reviewFirstHint =>
      'Check the total that will be debited. You will enter your credential on the next step.';

  @override
  String get quoteChargesNote =>
      'The charge is the one your SACCO\'s fee schedule gives now. If it changes before you confirm, the transfer is refused and you get a new quote.';

  @override
  String get quoteExpiredBanner => 'This quote has expired. Nothing has moved.';

  @override
  String get phaseStepUp => 'Checking this phone\'s key…';

  @override
  String get phaseSigning => 'Signing with this phone\'s key…';

  @override
  String get phaseSubmitting => 'Sending to your SACCO…';

  @override
  String get phaseWait => 'Please wait…';

  @override
  String get problemNoSource => 'Choose the account to take money from.';

  @override
  String get problemNoDestination => 'Choose the account to send money to.';

  @override
  String get problemSameAccount => 'Choose two different accounts.';

  @override
  String get problemBadAmount =>
      'Enter an amount with at most two decimals, for example 250.00.';

  @override
  String get problemZeroAmount => 'The amount must be more than zero.';

  @override
  String get problemSourceNotAllowed =>
      'Money cannot be taken from this account.';

  @override
  String get problemDestinationNotAllowed =>
      'Money cannot be sent to this account.';

  @override
  String get problemInsufficient =>
      'The amount is more than the available balance of the account.';

  @override
  String get problemOverDailyLimit =>
      'The amount is over what is left of your daily transfer limit.';

  @override
  String get problemReferenceTooLong =>
      'The reference can have at most 140 characters.';

  @override
  String get statusPosted => 'Transfer completed';

  @override
  String get statusPendingApproval => 'Waiting for approval';

  @override
  String get statusSubmitted => 'Being processed';

  @override
  String get statusFailed => 'Transfer not completed';

  @override
  String get statusRejected => 'Transfer rejected';

  @override
  String get statusExpired => 'Transfer expired';

  @override
  String get statusReversed => 'Transfer reversed';

  @override
  String get statusQuoted => 'Not yet confirmed';

  @override
  String get statusUnknown => 'Status unknown';

  @override
  String get bodyPosted => 'Your SACCO has recorded this transfer.';

  @override
  String get bodyPendingApproval =>
      'Your SACCO must approve this transfer first. No money has moved yet.';

  @override
  String get bodySubmitted =>
      'Your SACCO received the transfer and is processing it. It is not confirmed as posted yet.';

  @override
  String get bodyFailed =>
      'Your SACCO could not complete this transfer. No money has moved.';

  @override
  String get bodyRejected =>
      'Your SACCO did not approve this transfer. No money has moved.';

  @override
  String get bodyExpired =>
      'The transfer was not confirmed in time or was cancelled. No money has moved.';

  @override
  String get bodyReversed =>
      'This transfer was posted and later reversed by your SACCO.';

  @override
  String get bodyQuoted =>
      'This transfer has not been confirmed. No money has moved.';

  @override
  String get bodyUnknown =>
      'The status is not one this app knows. Treat it as not completed and ask your SACCO.';

  @override
  String get failureInsufficient => 'The available balance was not enough.';

  @override
  String get failureRestricted =>
      'One of the accounts is frozen or restricted.';

  @override
  String get failureNotActive => 'One of the accounts is not active.';

  @override
  String get failureLimit => 'A limit on the account was exceeded.';

  @override
  String get failurePolicy => 'The account\'s product rules do not allow it.';

  @override
  String get failureDaily => 'The daily transfer limit was reached.';

  @override
  String get failureCharges =>
      'The charges changed after the quote. Get a new quote.';

  @override
  String get failureQuoteOutdated =>
      'The quote did not state its charges. Get a new quote.';

  @override
  String get rejectionApprovalExpired => 'The approval request expired.';

  @override
  String get rejectionApprovalCancelled =>
      'The approval request was cancelled.';

  @override
  String get flowQuoteMismatch =>
      'The SACCO\'s answer did not match the transfer you asked for, so nothing was signed. Please try again.';

  @override
  String get flowCredentialRejected =>
      'The confirmation was not accepted. Check your mobile credential and try again. Nothing has moved.';

  @override
  String get flowExpired =>
      'This quote has expired. Nothing has moved. Get a new quote to continue.';

  @override
  String get flowSignFailed =>
      'This phone could not sign with its key. Nothing has moved.';

  @override
  String get flowUnknownOutcome =>
      'We could not confirm what happened to this transfer. Nothing will be sent again until its status is known. Check the status below.';

  @override
  String get flowStatusFailed =>
      'The status could not be read right now. Try again in a moment. Do not start the transfer again until you have seen its status.';

  @override
  String get flowSessionEnded =>
      'Your session ended before the outcome was known. Sign in and open Transfer history to see what happened. Do not repeat the transfer until you have checked.';

  @override
  String get flowNotSubmitted =>
      'This transfer was not submitted and no money moved. You can confirm it again while the quote is valid.';

  @override
  String get unknownOutcomeTitle =>
      'We are not sure this transfer went through';

  @override
  String get memberStatusActive => 'Active';

  @override
  String get memberStatusSuspended => 'Suspended';

  @override
  String get memberStatusExited => 'Exited';

  @override
  String get memberStatusDeceased => 'Deceased';

  @override
  String get memberStatusPending => 'Pending';

  @override
  String get memberStatusDormant => 'Dormant';
}
