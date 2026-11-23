import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_am.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('am'),
    Locale('en'),
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get navSavings;

  /// No description provided for @navLoans.
  ///
  /// In en, this message translates to:
  /// **'Loans'**
  String get navLoans;

  /// No description provided for @navShares.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get navShares;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @loadingDashboard.
  ///
  /// In en, this message translates to:
  /// **'Loading your accounts'**
  String get loadingDashboard;

  /// No description provided for @staleNotice.
  ///
  /// In en, this message translates to:
  /// **'Showing the last information loaded. Pull down to refresh when you are online.'**
  String get staleNotice;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String greeting(String name);

  /// No description provided for @memberNumberLine.
  ///
  /// In en, this message translates to:
  /// **'Member {number}'**
  String memberNumberLine(String number);

  /// No description provided for @totalSavings.
  ///
  /// In en, this message translates to:
  /// **'Total savings'**
  String get totalSavings;

  /// No description provided for @loansOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Loans outstanding'**
  String get loansOutstanding;

  /// No description provided for @shareCapital.
  ///
  /// In en, this message translates to:
  /// **'Share capital'**
  String get shareCapital;

  /// No description provided for @accountsCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No accounts} =1{1 account} other{{n} accounts}}'**
  String accountsCount(int n);

  /// No description provided for @overdueBanner.
  ///
  /// In en, this message translates to:
  /// **'You have {amount} overdue on your loans. Tap to review.'**
  String overdueBanner(String amount);

  /// No description provided for @dashboardEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show yet'**
  String get dashboardEmptyTitle;

  /// No description provided for @dashboardEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Your savings, loans and shares will appear here once your SACCO has recorded them.'**
  String get dashboardEmptyMessage;

  /// No description provided for @whereYourMoneyIs.
  ///
  /// In en, this message translates to:
  /// **'Where your money is'**
  String get whereYourMoneyIs;

  /// No description provided for @quickLinks.
  ///
  /// In en, this message translates to:
  /// **'Quick links'**
  String get quickLinks;

  /// No description provided for @statements.
  ///
  /// In en, this message translates to:
  /// **'Statements'**
  String get statements;

  /// No description provided for @statement.
  ///
  /// In en, this message translates to:
  /// **'Statement'**
  String get statement;

  /// No description provided for @recentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get recentTransactions;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @noTransactionsYet.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get noTransactionsYet;

  /// No description provided for @asOf.
  ///
  /// In en, this message translates to:
  /// **'As of {date}'**
  String asOf(String date);

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationsUnread.
  ///
  /// In en, this message translates to:
  /// **'Notifications, {n} unread'**
  String notificationsUnread(int n);

  /// No description provided for @noNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get noNotificationsTitle;

  /// No description provided for @noNotificationsMessage.
  ///
  /// In en, this message translates to:
  /// **'Messages from your SACCO will appear here.'**
  String get noNotificationsMessage;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// No description provided for @read.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get read;

  /// No description provided for @unread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unread;

  /// No description provided for @notificationNoSubject.
  ///
  /// In en, this message translates to:
  /// **'Message from your SACCO'**
  String get notificationNoSubject;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @availableBalance.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get availableBalance;

  /// No description provided for @onHold.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get onHold;

  /// No description provided for @transactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// No description provided for @noAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'No savings accounts'**
  String get noAccountsTitle;

  /// No description provided for @noAccountsMessage.
  ///
  /// In en, this message translates to:
  /// **'You have no savings accounts with your SACCO yet.'**
  String get noAccountsMessage;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get statusFrozen;

  /// No description provided for @statusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get statusClosed;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @moneyIn.
  ///
  /// In en, this message translates to:
  /// **'Money in'**
  String get moneyIn;

  /// No description provided for @moneyOut.
  ///
  /// In en, this message translates to:
  /// **'Money out'**
  String get moneyOut;

  /// No description provided for @last30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get last30Days;

  /// No description provided for @last90Days.
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get last90Days;

  /// No description provided for @thisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get thisYear;

  /// No description provided for @allTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get allTime;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @noTransactionsInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period.'**
  String get noTransactionsInPeriod;

  /// No description provided for @noTransactionsForFilter.
  ///
  /// In en, this message translates to:
  /// **'No transactions match this filter in the rows loaded. Load more or change the filter.'**
  String get noTransactionsForFilter;

  /// No description provided for @balanceAfter.
  ///
  /// In en, this message translates to:
  /// **'Balance {amount}'**
  String balanceAfter(String amount);

  /// No description provided for @balanceTrendLabel.
  ///
  /// In en, this message translates to:
  /// **'Balance trend over the last {n} transactions'**
  String balanceTrendLabel(int n);

  /// No description provided for @openingBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingBalance;

  /// No description provided for @closingBalance.
  ///
  /// In en, this message translates to:
  /// **'Closing balance'**
  String get closingBalance;

  /// No description provided for @totalIn.
  ///
  /// In en, this message translates to:
  /// **'Total in'**
  String get totalIn;

  /// No description provided for @totalOut.
  ///
  /// In en, this message translates to:
  /// **'Total out'**
  String get totalOut;

  /// No description provided for @transactionsInPeriod.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 transaction in this period} other{{n} transactions in this period}}'**
  String transactionsInPeriod(int n);

  /// No description provided for @kindDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get kindDeposit;

  /// No description provided for @kindWithdrawal.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal'**
  String get kindWithdrawal;

  /// No description provided for @kindInterest.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get kindInterest;

  /// No description provided for @kindFee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get kindFee;

  /// No description provided for @kindTransferIn.
  ///
  /// In en, this message translates to:
  /// **'Transfer in'**
  String get kindTransferIn;

  /// No description provided for @kindTransferOut.
  ///
  /// In en, this message translates to:
  /// **'Transfer out'**
  String get kindTransferOut;

  /// No description provided for @kindLoanDisbursement.
  ///
  /// In en, this message translates to:
  /// **'Loan disbursement'**
  String get kindLoanDisbursement;

  /// No description provided for @kindLoanRepayment.
  ///
  /// In en, this message translates to:
  /// **'Loan repayment'**
  String get kindLoanRepayment;

  /// No description provided for @kindShareBuy.
  ///
  /// In en, this message translates to:
  /// **'Share purchase'**
  String get kindShareBuy;

  /// No description provided for @kindDividend.
  ///
  /// In en, this message translates to:
  /// **'Dividend'**
  String get kindDividend;

  /// No description provided for @kindReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get kindReversal;

  /// No description provided for @kindAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get kindAdjustment;

  /// No description provided for @loan.
  ///
  /// In en, this message translates to:
  /// **'Loan'**
  String get loan;

  /// No description provided for @activeLoans.
  ///
  /// In en, this message translates to:
  /// **'Active loans'**
  String get activeLoans;

  /// No description provided for @completedLoans.
  ///
  /// In en, this message translates to:
  /// **'Completed loans'**
  String get completedLoans;

  /// No description provided for @noLoansTitle.
  ///
  /// In en, this message translates to:
  /// **'No loans'**
  String get noLoansTitle;

  /// No description provided for @noLoansMessage.
  ///
  /// In en, this message translates to:
  /// **'You have no loans with your SACCO.'**
  String get noLoansMessage;

  /// No description provided for @loanActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get loanActive;

  /// No description provided for @loanClosed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get loanClosed;

  /// No description provided for @loanWrittenOff.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get loanWrittenOff;

  /// No description provided for @inArrears.
  ///
  /// In en, this message translates to:
  /// **'In arrears'**
  String get inArrears;

  /// No description provided for @outstandingPrincipal.
  ///
  /// In en, this message translates to:
  /// **'Outstanding principal'**
  String get outstandingPrincipal;

  /// No description provided for @loanPrincipal.
  ///
  /// In en, this message translates to:
  /// **'Loan amount'**
  String get loanPrincipal;

  /// No description provided for @nextDue.
  ///
  /// In en, this message translates to:
  /// **'Next payment on {date}: {amount}'**
  String nextDue(String date, String amount);

  /// No description provided for @overdueLine.
  ///
  /// In en, this message translates to:
  /// **'Overdue {amount} · {days} days late'**
  String overdueLine(String amount, int days);

  /// No description provided for @payableNow.
  ///
  /// In en, this message translates to:
  /// **'Payable now: {amount}'**
  String payableNow(String amount);

  /// No description provided for @loanTerms.
  ///
  /// In en, this message translates to:
  /// **'Disbursed {from} · matures {to} · {n} installments'**
  String loanTerms(String from, String to, int n);

  /// No description provided for @arrears.
  ///
  /// In en, this message translates to:
  /// **'Arrears'**
  String get arrears;

  /// No description provided for @arrearsSummary.
  ///
  /// In en, this message translates to:
  /// **'{days} days past due · {n} installments overdue'**
  String arrearsSummary(int days, int n);

  /// No description provided for @overduePrincipal.
  ///
  /// In en, this message translates to:
  /// **'Overdue principal'**
  String get overduePrincipal;

  /// No description provided for @overdueInterest.
  ///
  /// In en, this message translates to:
  /// **'Overdue interest'**
  String get overdueInterest;

  /// No description provided for @penalties.
  ///
  /// In en, this message translates to:
  /// **'Penalties'**
  String get penalties;

  /// No description provided for @totalOverdue.
  ///
  /// In en, this message translates to:
  /// **'Total overdue'**
  String get totalOverdue;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @repayments.
  ///
  /// In en, this message translates to:
  /// **'Repayments'**
  String get repayments;

  /// No description provided for @noSchedule.
  ///
  /// In en, this message translates to:
  /// **'No schedule available.'**
  String get noSchedule;

  /// No description provided for @installmentLine.
  ///
  /// In en, this message translates to:
  /// **'Installment {number} · due {date}'**
  String installmentLine(int number, String date);

  /// No description provided for @installmentDetail.
  ///
  /// In en, this message translates to:
  /// **'Principal due {pd}, interest due {id}. Paid so far: {pp} principal, {ip} interest.'**
  String installmentDetail(String pd, String id, String pp, String ip);

  /// No description provided for @overdueChip.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdueChip;

  /// No description provided for @installmentPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get installmentPaid;

  /// No description provided for @installmentPartial.
  ///
  /// In en, this message translates to:
  /// **'Part paid'**
  String get installmentPartial;

  /// No description provided for @installmentUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get installmentUpcoming;

  /// No description provided for @installmentWaived.
  ///
  /// In en, this message translates to:
  /// **'Waived'**
  String get installmentWaived;

  /// No description provided for @installmentSuperseded.
  ///
  /// In en, this message translates to:
  /// **'Replaced'**
  String get installmentSuperseded;

  /// No description provided for @noRepaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'No repayments yet'**
  String get noRepaymentsTitle;

  /// No description provided for @noRepaymentsMessage.
  ///
  /// In en, this message translates to:
  /// **'Payments you make on this loan will be listed here.'**
  String get noRepaymentsMessage;

  /// No description provided for @repaymentSplit.
  ///
  /// In en, this message translates to:
  /// **'Principal {p}, interest {i}'**
  String repaymentSplit(String p, String i);

  /// No description provided for @reversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get reversed;

  /// No description provided for @outstandingLine.
  ///
  /// In en, this message translates to:
  /// **'Outstanding {amount}'**
  String outstandingLine(String amount);

  /// No description provided for @noSharesTitle.
  ///
  /// In en, this message translates to:
  /// **'No shares'**
  String get noSharesTitle;

  /// No description provided for @noSharesMessage.
  ///
  /// In en, this message translates to:
  /// **'You have no share account with your SACCO yet.'**
  String get noSharesMessage;

  /// No description provided for @subscribedCapital.
  ///
  /// In en, this message translates to:
  /// **'Subscribed capital'**
  String get subscribedCapital;

  /// No description provided for @sharesHeld.
  ///
  /// In en, this message translates to:
  /// **'Shares held'**
  String get sharesHeld;

  /// No description provided for @nominalPerShare.
  ///
  /// In en, this message translates to:
  /// **'Nominal value {amount} per share'**
  String nominalPerShare(String amount);

  /// No description provided for @dividends.
  ///
  /// In en, this message translates to:
  /// **'Dividends'**
  String get dividends;

  /// No description provided for @dividend.
  ///
  /// In en, this message translates to:
  /// **'Dividend'**
  String get dividend;

  /// No description provided for @patronageRefund.
  ///
  /// In en, this message translates to:
  /// **'Patronage refund'**
  String get patronageRefund;

  /// No description provided for @noDividends.
  ///
  /// In en, this message translates to:
  /// **'No dividends have been declared for you yet.'**
  String get noDividends;

  /// No description provided for @dividendFigures.
  ///
  /// In en, this message translates to:
  /// **'Declared {a} · paid {s} · outstanding {o}'**
  String dividendFigures(String a, String s, String o);

  /// No description provided for @dividendHeld.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get dividendHeld;

  /// No description provided for @shareTransactions.
  ///
  /// In en, this message translates to:
  /// **'Share transactions'**
  String get shareTransactions;

  /// No description provided for @noShareTxnTitle.
  ///
  /// In en, this message translates to:
  /// **'No share transactions'**
  String get noShareTxnTitle;

  /// No description provided for @noShareTxnMessage.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions and other share movements will be listed here.'**
  String get noShareTxnMessage;

  /// No description provided for @sharesCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 share} other{{n} shares}}'**
  String sharesCount(int n);

  /// No description provided for @sharesAfterLine.
  ///
  /// In en, this message translates to:
  /// **'{n} shares held after'**
  String sharesAfterLine(int n);

  /// No description provided for @sharesHeldLine.
  ///
  /// In en, this message translates to:
  /// **'{n} shares worth {value}'**
  String sharesHeldLine(int n, String value);

  /// No description provided for @shareSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get shareSubscribe;

  /// No description provided for @sharePurchase.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get sharePurchase;

  /// No description provided for @shareTransferOut.
  ///
  /// In en, this message translates to:
  /// **'Transfer out'**
  String get shareTransferOut;

  /// No description provided for @shareTransferIn.
  ///
  /// In en, this message translates to:
  /// **'Transfer in'**
  String get shareTransferIn;

  /// No description provided for @shareRedeem.
  ///
  /// In en, this message translates to:
  /// **'Redemption'**
  String get shareRedeem;

  /// No description provided for @shareCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancellation'**
  String get shareCancel;

  /// No description provided for @branch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get branch;

  /// No description provided for @memberSince.
  ///
  /// In en, this message translates to:
  /// **'Member since'**
  String get memberSince;

  /// No description provided for @nationalId.
  ///
  /// In en, this message translates to:
  /// **'National ID'**
  String get nationalId;

  /// No description provided for @membershipStatus.
  ///
  /// In en, this message translates to:
  /// **'Membership status'**
  String get membershipStatus;

  /// No description provided for @contactDetails.
  ///
  /// In en, this message translates to:
  /// **'Contact details'**
  String get contactDetails;

  /// No description provided for @fieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get fieldPhone;

  /// No description provided for @fieldEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get fieldEmail;

  /// No description provided for @fieldAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get fieldAddress;

  /// No description provided for @notProvided.
  ///
  /// In en, this message translates to:
  /// **'Not provided'**
  String get notProvided;

  /// No description provided for @requestChange.
  ///
  /// In en, this message translates to:
  /// **'Request change'**
  String get requestChange;

  /// No description provided for @requestChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Request a change of {label}'**
  String requestChangeTitle(String label);

  /// No description provided for @requestChangeHint.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO reviews every change. Your details are not changed until it approves.'**
  String get requestChangeHint;

  /// No description provided for @newValue.
  ///
  /// In en, this message translates to:
  /// **'New {label}'**
  String newValue(String label);

  /// No description provided for @reasonOptional.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get reasonOptional;

  /// No description provided for @sendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get sendRequest;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Your request was sent to your SACCO.'**
  String get requestSent;

  /// No description provided for @valueRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a value'**
  String get valueRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid e-mail address'**
  String get emailInvalid;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get phoneInvalid;

  /// No description provided for @pendingRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests waiting for your SACCO'**
  String get pendingRequests;

  /// No description provided for @waitingForSacco.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your SACCO to review'**
  String get waitingForSacco;

  /// No description provided for @withdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get withdraw;

  /// No description provided for @requestPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get requestPending;

  /// No description provided for @requestApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get requestApproved;

  /// No description provided for @requestRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get requestRejected;

  /// No description provided for @requestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get requestCancelled;

  /// No description provided for @linkedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Linked accounts'**
  String get linkedAccounts;

  /// No description provided for @noLinkedAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts are linked to the app yet.'**
  String get noLinkedAccounts;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get lockTitle;

  /// No description provided for @lockMessage.
  ///
  /// In en, this message translates to:
  /// **'For your security the app locked after a period of inactivity. Unlock it with your phone\'s fingerprint, face or screen lock.'**
  String get lockMessage;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @unlockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock your banking app'**
  String get unlockReason;

  /// No description provided for @unlockFailed.
  ///
  /// In en, this message translates to:
  /// **'The phone did not unlock the app. Try again.'**
  String get unlockFailed;

  /// No description provided for @lockUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This phone has no screen lock or biometrics set up, so it cannot unlock the app. Sign out and sign in again.'**
  String get lockUnavailable;

  /// No description provided for @keyProtection.
  ///
  /// In en, this message translates to:
  /// **'Phone key protection'**
  String get keyProtection;

  /// No description provided for @keyLevelSoftware.
  ///
  /// In en, this message translates to:
  /// **'Software key'**
  String get keyLevelSoftware;

  /// No description provided for @keyLevelTee.
  ///
  /// In en, this message translates to:
  /// **'Hardware-backed key (secure hardware)'**
  String get keyLevelTee;

  /// No description provided for @keyLevelStrongbox.
  ///
  /// In en, this message translates to:
  /// **'Hardware-backed key (StrongBox)'**
  String get keyLevelStrongbox;

  /// No description provided for @keyLevelEnclave.
  ///
  /// In en, this message translates to:
  /// **'Hardware-backed key (Secure Enclave)'**
  String get keyLevelEnclave;

  /// No description provided for @keyProtectionSoftwareWarning.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s key is kept in software. You can see your accounts, but money transfers are not allowed from this phone.'**
  String get keyProtectionSoftwareWarning;

  /// No description provided for @keyProtectionHardwareOk.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO verified that this phone\'s key is protected by secure hardware.'**
  String get keyProtectionHardwareOk;

  /// No description provided for @keyProtectionNotVerified.
  ///
  /// In en, this message translates to:
  /// **'This phone reports a hardware key, but your SACCO has not verified it, so money transfers are not allowed from this phone. Remove this phone from your devices and register it again to verify it.'**
  String get keyProtectionNotVerified;

  /// No description provided for @keyAssertedNote.
  ///
  /// In en, this message translates to:
  /// **'Reported by the app, not verified by your SACCO.'**
  String get keyAssertedNote;

  /// No description provided for @upgradeKey.
  ///
  /// In en, this message translates to:
  /// **'Protect this phone with secure hardware'**
  String get upgradeKey;

  /// No description provided for @upgradeKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to a hardware-protected key'**
  String get upgradeKeyTitle;

  /// No description provided for @upgradeKeyBody.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO will send a one-time code to the phone number on file. This phone then gets a key that never leaves its secure hardware, and the old software key is removed.'**
  String get upgradeKeyBody;

  /// No description provided for @upgradeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This phone cannot protect keys with secure hardware.'**
  String get upgradeUnavailable;

  /// No description provided for @upgradeStart.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get upgradeStart;

  /// No description provided for @upgradeFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get upgradeFinish;

  /// No description provided for @upgradeDone.
  ///
  /// In en, this message translates to:
  /// **'This phone now uses a hardware-protected key.'**
  String get upgradeDone;

  /// No description provided for @upgradeCredential.
  ///
  /// In en, this message translates to:
  /// **'Credential (PIN or password)'**
  String get upgradeCredential;

  /// No description provided for @upgradeCode.
  ///
  /// In en, this message translates to:
  /// **'One-time code'**
  String get upgradeCode;

  /// No description provided for @upgradeNotNeeded.
  ///
  /// In en, this message translates to:
  /// **'This phone already uses a hardware-protected key.'**
  String get upgradeNotNeeded;

  /// No description provided for @upgradeWorking.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get upgradeWorking;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @myDevices.
  ///
  /// In en, this message translates to:
  /// **'My devices'**
  String get myDevices;

  /// No description provided for @myDevicesHint.
  ///
  /// In en, this message translates to:
  /// **'See, remove or report a lost phone'**
  String get myDevicesHint;

  /// No description provided for @changeCredential.
  ///
  /// In en, this message translates to:
  /// **'Change credential'**
  String get changeCredential;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Sign out everywhere'**
  String get signOutEverywhere;

  /// No description provided for @signOutEverywhereHint.
  ///
  /// In en, this message translates to:
  /// **'Ends every session on every phone'**
  String get signOutEverywhereHint;

  /// No description provided for @signOutEverywhereQuestion.
  ///
  /// In en, this message translates to:
  /// **'Sign out everywhere?'**
  String get signOutEverywhereQuestion;

  /// No description provided for @signOutEverywhereBody.
  ///
  /// In en, this message translates to:
  /// **'Every phone signed in to your account will be signed out.'**
  String get signOutEverywhereBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @noConnectionLabel.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get noConnectionLabel;

  /// No description provided for @errorLabel.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get errorLabel;

  /// No description provided for @loadingStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get loadingStarting;

  /// No description provided for @showField.
  ///
  /// In en, this message translates to:
  /// **'Show {label}'**
  String showField(String label);

  /// No description provided for @hideField.
  ///
  /// In en, this message translates to:
  /// **'Hide {label}'**
  String hideField(String label);

  /// No description provided for @failNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to your SACCO. Check your internet and try again.'**
  String get failNetwork;

  /// No description provided for @failTls.
  ///
  /// In en, this message translates to:
  /// **'A secure connection to your SACCO could not be made.'**
  String get failTls;

  /// No description provided for @failUnauthenticated.
  ///
  /// In en, this message translates to:
  /// **'Invalid credentials'**
  String get failUnauthenticated;

  /// No description provided for @failForbidden.
  ///
  /// In en, this message translates to:
  /// **'This is not allowed.'**
  String get failForbidden;

  /// No description provided for @failNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found.'**
  String get failNotFound;

  /// No description provided for @failValidation.
  ///
  /// In en, this message translates to:
  /// **'Please check what you entered.'**
  String get failValidation;

  /// No description provided for @failConflict.
  ///
  /// In en, this message translates to:
  /// **'This conflicts with something already on record.'**
  String get failConflict;

  /// No description provided for @failRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait and try again.'**
  String get failRateLimited;

  /// No description provided for @failUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Mobile banking is not available from your SACCO right now.'**
  String get failUnavailable;

  /// No description provided for @failGone.
  ///
  /// In en, this message translates to:
  /// **'This has expired.'**
  String get failGone;

  /// No description provided for @failServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong at your SACCO. Please try again later.'**
  String get failServer;

  /// No description provided for @failSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please sign in again.'**
  String get failSessionExpired;

  /// No description provided for @srvKeyNotAttested.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s key has not been verified by your SACCO, so money cannot be moved from it. Banking views still work.'**
  String get srvKeyNotAttested;

  /// No description provided for @srvKeyNotHardware.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s key is not protected by secure hardware, so money cannot be moved from it. Banking views still work.'**
  String get srvKeyNotHardware;

  /// No description provided for @srvAttestationExpired.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s hardware verification has expired. Register this phone again. Banking views still work.'**
  String get srvAttestationExpired;

  /// No description provided for @srvAttestationRevoked.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s verification was revoked. Register this phone again or use another phone. Banking views still work.'**
  String get srvAttestationRevoked;

  /// No description provided for @srvAttestationRejected.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO did not accept this phone\'s hardware verification, so money cannot be moved from it. Banking views still work.'**
  String get srvAttestationRejected;

  /// No description provided for @srvAttestationApp.
  ///
  /// In en, this message translates to:
  /// **'This phone was verified for an app your SACCO no longer accepts. Register this phone again with the current app.'**
  String get srvAttestationApp;

  /// No description provided for @srvIos.
  ///
  /// In en, this message translates to:
  /// **'Money transfers from iPhones are not available yet. Banking views still work.'**
  String get srvIos;

  /// No description provided for @srvChargesChanged.
  ///
  /// In en, this message translates to:
  /// **'The charges for this transfer changed after the quote was made, so nothing was done. Get a new quote.'**
  String get srvChargesChanged;

  /// No description provided for @srvQuoteOutdated.
  ///
  /// In en, this message translates to:
  /// **'This quote does not state its charges, so it cannot be confirmed. Get a new quote.'**
  String get srvQuoteOutdated;

  /// No description provided for @srvStepUp.
  ///
  /// In en, this message translates to:
  /// **'The device check was not accepted. Please try again.'**
  String get srvStepUp;

  /// No description provided for @srvInsufficient.
  ///
  /// In en, this message translates to:
  /// **'The amount, with any charges, is more than the account can pay.'**
  String get srvInsufficient;

  /// No description provided for @srvDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'This transfer is over your daily transfer limit.'**
  String get srvDailyLimit;

  /// No description provided for @srvTransfersOff.
  ///
  /// In en, this message translates to:
  /// **'Transfers are not enabled.'**
  String get srvTransfersOff;

  /// No description provided for @welcomeTagline.
  ///
  /// In en, this message translates to:
  /// **'Member banking'**
  String get welcomeTagline;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @enrolAsMember.
  ///
  /// In en, this message translates to:
  /// **'Enrol as a member'**
  String get enrolAsMember;

  /// No description provided for @useThisPhoneExisting.
  ///
  /// In en, this message translates to:
  /// **'Use this phone for my existing account'**
  String get useThisPhoneExisting;

  /// No description provided for @forgotOrLost.
  ///
  /// In en, this message translates to:
  /// **'Forgot my credential or lost my phone'**
  String get forgotOrLost;

  /// No description provided for @needHelp.
  ///
  /// In en, this message translates to:
  /// **'Need help? {contacts}'**
  String needHelp(String contacts);

  /// No description provided for @noteDeviceRemoved.
  ///
  /// In en, this message translates to:
  /// **'This phone was removed from your account. Use your member number and phone to enrol again, or recover your account.'**
  String get noteDeviceRemoved;

  /// No description provided for @noteLoggedOut.
  ///
  /// In en, this message translates to:
  /// **'You have signed out.'**
  String get noteLoggedOut;

  /// No description provided for @memberNumber.
  ///
  /// In en, this message translates to:
  /// **'Member number'**
  String get memberNumber;

  /// No description provided for @enterMemberNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter your member number'**
  String get enterMemberNumber;

  /// No description provided for @credentialPinPassword.
  ///
  /// In en, this message translates to:
  /// **'Credential (PIN or password)'**
  String get credentialPinPassword;

  /// No description provided for @enterCredential.
  ///
  /// In en, this message translates to:
  /// **'Enter your credential'**
  String get enterCredential;

  /// No description provided for @forgotCredential.
  ///
  /// In en, this message translates to:
  /// **'Forgot my credential'**
  String get forgotCredential;

  /// No description provided for @newPhone.
  ///
  /// In en, this message translates to:
  /// **'This is a new phone'**
  String get newPhone;

  /// No description provided for @signInRefused.
  ///
  /// In en, this message translates to:
  /// **'The member number or credential is not correct. After several wrong attempts sign-in locks for a while.'**
  String get signInRefused;

  /// No description provided for @flowRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recover my account'**
  String get flowRecoveryTitle;

  /// No description provided for @flowNewDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Use this phone'**
  String get flowNewDeviceTitle;

  /// No description provided for @otpIntroCredential.
  ///
  /// In en, this message translates to:
  /// **'Enter your member number and credential. We will send a one-time code to the phone number your SACCO has on file.'**
  String get otpIntroCredential;

  /// No description provided for @otpIntroPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter your member number and the phone number your SACCO has on file. We will send a one-time code to that phone.'**
  String get otpIntroPhone;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @devOtpBanner.
  ///
  /// In en, this message translates to:
  /// **'Development installation: one-time codes are NOT sent by SMS. They are written to the SACCO API\'s development outbox for testers.'**
  String get devOtpBanner;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @enterCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get enterCodeTitle;

  /// No description provided for @otpSentInfo.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to the phone number your SACCO has on file. It works once and expires soon.'**
  String get otpSentInfo;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @sendNewCode.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get sendNewCode;

  /// No description provided for @codeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get codeInvalid;

  /// No description provided for @oneTimeCode.
  ///
  /// In en, this message translates to:
  /// **'One-time code'**
  String get oneTimeCode;

  /// No description provided for @credMinLength.
  ///
  /// In en, this message translates to:
  /// **'Use at least {n} characters (your SACCO may require more)'**
  String credMinLength(int n);

  /// No description provided for @credMaxLength.
  ///
  /// In en, this message translates to:
  /// **'Use at most 64 characters'**
  String get credMaxLength;

  /// No description provided for @setNewCredential.
  ///
  /// In en, this message translates to:
  /// **'Set a new credential'**
  String get setNewCredential;

  /// No description provided for @chooseCredential.
  ///
  /// In en, this message translates to:
  /// **'Choose your credential'**
  String get chooseCredential;

  /// No description provided for @credentialAdvice.
  ///
  /// In en, this message translates to:
  /// **'Your credential is a PIN or password you will use with this phone to sign in. Do not use your phone number, member number or a simple pattern like 12345678.'**
  String get credentialAdvice;

  /// No description provided for @newCredential.
  ///
  /// In en, this message translates to:
  /// **'New credential'**
  String get newCredential;

  /// No description provided for @credentialLabel.
  ///
  /// In en, this message translates to:
  /// **'Credential'**
  String get credentialLabel;

  /// No description provided for @repeatCredential.
  ///
  /// In en, this message translates to:
  /// **'Repeat credential'**
  String get repeatCredential;

  /// No description provided for @entriesDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The two entries do not match'**
  String get entriesDontMatch;

  /// No description provided for @resetAndAddPhone.
  ///
  /// In en, this message translates to:
  /// **'Reset and add this phone'**
  String get resetAndAddPhone;

  /// No description provided for @finishEnrolment.
  ///
  /// In en, this message translates to:
  /// **'Finish enrolment'**
  String get finishEnrolment;

  /// No description provided for @semWaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get semWaitingApproval;

  /// No description provided for @semDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get semDone;

  /// No description provided for @doneWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your SACCO'**
  String get doneWaitingTitle;

  /// No description provided for @doneSetUpTitle.
  ///
  /// In en, this message translates to:
  /// **'You are set up'**
  String get doneSetUpTitle;

  /// No description provided for @doneWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO must approve this phone before you can sign in.'**
  String get doneWaitingBody;

  /// No description provided for @doneSetUpBody.
  ///
  /// In en, this message translates to:
  /// **'You can now sign in with your member number and credential.'**
  String get doneSetUpBody;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @reportLostTitle.
  ///
  /// In en, this message translates to:
  /// **'Report {name} lost?'**
  String reportLostTitle(String name);

  /// No description provided for @removeDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String removeDeviceTitle(String name);

  /// No description provided for @thisPhoneLower.
  ///
  /// In en, this message translates to:
  /// **'this phone'**
  String get thisPhoneLower;

  /// No description provided for @reportLostBody.
  ///
  /// In en, this message translates to:
  /// **'The phone and all its sessions end at once. We recommend you also change your credential.'**
  String get reportLostBody;

  /// No description provided for @removeDeviceBody.
  ///
  /// In en, this message translates to:
  /// **'The phone can no longer sign in to your account.'**
  String get removeDeviceBody;

  /// No description provided for @enrolAgainNote.
  ///
  /// In en, this message translates to:
  /// **' You will have to enrol again to use this phone.'**
  String get enrolAgainNote;

  /// No description provided for @reportLostAction.
  ///
  /// In en, this message translates to:
  /// **'Report lost'**
  String get reportLostAction;

  /// No description provided for @removeAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeAction;

  /// No description provided for @reportedLostSnack.
  ///
  /// In en, this message translates to:
  /// **'Reported lost. {n} session(s) ended.'**
  String reportedLostSnack(int n);

  /// No description provided for @changeCredentialPrecaution.
  ///
  /// In en, this message translates to:
  /// **' Change your credential as a precaution.'**
  String get changeCredentialPrecaution;

  /// No description provided for @loadingDevices.
  ///
  /// In en, this message translates to:
  /// **'Loading devices'**
  String get loadingDevices;

  /// No description provided for @thisPhoneChip.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get thisPhoneChip;

  /// No description provided for @deviceAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {date}'**
  String deviceAdded(String date);

  /// No description provided for @deviceLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used {date}'**
  String deviceLastUsed(String date);

  /// No description provided for @deviceKey.
  ///
  /// In en, this message translates to:
  /// **'Key {fingerprint}'**
  String deviceKey(String fingerprint);

  /// No description provided for @deviceKeyProtection.
  ///
  /// In en, this message translates to:
  /// **'Key protection: {level}'**
  String deviceKeyProtection(String level);

  /// No description provided for @keyProtSoftwareNoTransfers.
  ///
  /// In en, this message translates to:
  /// **'software (no money transfers)'**
  String get keyProtSoftwareNoTransfers;

  /// No description provided for @levelSecureHardware.
  ///
  /// In en, this message translates to:
  /// **'secure hardware'**
  String get levelSecureHardware;

  /// No description provided for @levelStrongBox.
  ///
  /// In en, this message translates to:
  /// **'StrongBox'**
  String get levelStrongBox;

  /// No description provided for @levelEnclave.
  ///
  /// In en, this message translates to:
  /// **'Secure Enclave'**
  String get levelEnclave;

  /// No description provided for @keyProtVerified.
  ///
  /// In en, this message translates to:
  /// **'{level}, verified by your SACCO'**
  String keyProtVerified(String level);

  /// No description provided for @keyProtClaimed.
  ///
  /// In en, this message translates to:
  /// **'{level}, not verified'**
  String keyProtClaimed(String level);

  /// No description provided for @credentialChangedDone.
  ///
  /// In en, this message translates to:
  /// **'Your credential was changed. Other phones were signed out.'**
  String get credentialChangedDone;

  /// No description provided for @currentCredentialWrong.
  ///
  /// In en, this message translates to:
  /// **'Your current credential is not correct.'**
  String get currentCredentialWrong;

  /// No description provided for @currentCredential.
  ///
  /// In en, this message translates to:
  /// **'Current credential'**
  String get currentCredential;

  /// No description provided for @enterCurrentCredential.
  ///
  /// In en, this message translates to:
  /// **'Enter your current credential'**
  String get enterCurrentCredential;

  /// No description provided for @repeatNewCredential.
  ///
  /// In en, this message translates to:
  /// **'Repeat new credential'**
  String get repeatNewCredential;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the language of the app'**
  String get languageHint;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageAmharic.
  ///
  /// In en, this message translates to:
  /// **'አማርኛ'**
  String get languageAmharic;

  /// No description provided for @transferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer between my accounts'**
  String get transferTitle;

  /// No description provided for @transferHistory.
  ///
  /// In en, this message translates to:
  /// **'Transfer history'**
  String get transferHistory;

  /// No description provided for @fromAccount.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get fromAccount;

  /// No description provided for @toAccount.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get toAccount;

  /// No description provided for @amountEtb.
  ///
  /// In en, this message translates to:
  /// **'Amount (ETB)'**
  String get amountEtb;

  /// No description provided for @referenceOptional.
  ///
  /// In en, this message translates to:
  /// **'Reference (optional)'**
  String get referenceOptional;

  /// No description provided for @reviewTransfer.
  ///
  /// In en, this message translates to:
  /// **'Review transfer'**
  String get reviewTransfer;

  /// No description provided for @confirmTransfer.
  ///
  /// In en, this message translates to:
  /// **'Confirm transfer'**
  String get confirmTransfer;

  /// No description provided for @changeDetails.
  ///
  /// In en, this message translates to:
  /// **'Change details'**
  String get changeDetails;

  /// No description provided for @getNewQuote.
  ///
  /// In en, this message translates to:
  /// **'Get a new quote'**
  String get getNewQuote;

  /// No description provided for @mobileCredential.
  ///
  /// In en, this message translates to:
  /// **'Your mobile credential'**
  String get mobileCredential;

  /// No description provided for @checkStatus.
  ///
  /// In en, this message translates to:
  /// **'Check status'**
  String get checkStatus;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @newTransferAgain.
  ///
  /// In en, this message translates to:
  /// **'Make another transfer'**
  String get newTransferAgain;

  /// No description provided for @viewReceipt.
  ///
  /// In en, this message translates to:
  /// **'View receipt'**
  String get viewReceipt;

  /// No description provided for @transfersUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfers are not available'**
  String get transfersUnavailableTitle;

  /// No description provided for @transfersUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO has not switched on transfers from the app.'**
  String get transfersUnavailableMessage;

  /// No description provided for @phoneBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfers are not available from this phone'**
  String get phoneBlockedTitle;

  /// No description provided for @phoneBlockedDefault.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO has not verified this phone\'s key. Banking views still work.'**
  String get phoneBlockedDefault;

  /// No description provided for @noEligibleAccounts.
  ///
  /// In en, this message translates to:
  /// **'You need at least two active savings accounts that allow this transfer.'**
  String get noEligibleAccounts;

  /// No description provided for @nothingMovedYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing has moved yet. Money moves only after you confirm.'**
  String get nothingMovedYet;

  /// No description provided for @dailyLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily transfer limit'**
  String get dailyLimitLabel;

  /// No description provided for @usedTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Used today'**
  String get usedTodayLabel;

  /// No description provided for @remainingTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Remaining today'**
  String get remainingTodayLabel;

  /// No description provided for @noDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO has not set a daily transfer limit.'**
  String get noDailyLimit;

  /// No description provided for @availableLabel.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get availableLabel;

  /// No description provided for @validUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get validUntil;

  /// No description provided for @expiredWord.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expiredWord;

  /// No description provided for @secondsLeft.
  ///
  /// In en, this message translates to:
  /// **'{n}s'**
  String secondsLeft(int n);

  /// No description provided for @receiptNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Receipt number'**
  String get receiptNumberLabel;

  /// No description provided for @referenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get referenceLabel;

  /// No description provided for @balanceAfterTransfer.
  ///
  /// In en, this message translates to:
  /// **'Balance after transfer'**
  String get balanceAfterTransfer;

  /// No description provided for @totalDebitedLabel.
  ///
  /// In en, this message translates to:
  /// **'Total debited'**
  String get totalDebitedLabel;

  /// No description provided for @feeLabel.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get feeLabel;

  /// No description provided for @amountWord.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountWord;

  /// No description provided for @startedLabel.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get startedLabel;

  /// No description provided for @confirmedLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get confirmedLabel;

  /// No description provided for @postedLabel.
  ///
  /// In en, this message translates to:
  /// **'Posted'**
  String get postedLabel;

  /// No description provided for @receiptHeading.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptHeading;

  /// No description provided for @transferWord.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transferWord;

  /// No description provided for @emptyHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'No transfers yet'**
  String get emptyHistoryTitle;

  /// No description provided for @emptyHistoryMessage.
  ///
  /// In en, this message translates to:
  /// **'Transfers you make between your own accounts appear here, including those waiting for approval.'**
  String get emptyHistoryMessage;

  /// No description provided for @reviewHeading.
  ///
  /// In en, this message translates to:
  /// **'Check your transfer'**
  String get reviewHeading;

  /// No description provided for @reviewFinalDebit.
  ///
  /// In en, this message translates to:
  /// **'Total debited from your account'**
  String get reviewFinalDebit;

  /// No description provided for @reviewCredited.
  ///
  /// In en, this message translates to:
  /// **'Amount received by the destination'**
  String get reviewCredited;

  /// No description provided for @feeNone.
  ///
  /// In en, this message translates to:
  /// **'No fee for this transfer'**
  String get feeNone;

  /// No description provided for @feeBreakdownWaived.
  ///
  /// In en, this message translates to:
  /// **'{code} (waived)'**
  String feeBreakdownWaived(String code);

  /// No description provided for @continueToConfirm.
  ///
  /// In en, this message translates to:
  /// **'Continue to confirmation'**
  String get continueToConfirm;

  /// No description provided for @reviewFirstHint.
  ///
  /// In en, this message translates to:
  /// **'Check the total that will be debited. You will enter your credential on the next step.'**
  String get reviewFirstHint;

  /// No description provided for @quoteChargesNote.
  ///
  /// In en, this message translates to:
  /// **'The charge is the one your SACCO\'s fee schedule gives now. If it changes before you confirm, the transfer is refused and you get a new quote.'**
  String get quoteChargesNote;

  /// No description provided for @quoteExpiredBanner.
  ///
  /// In en, this message translates to:
  /// **'This quote has expired. Nothing has moved.'**
  String get quoteExpiredBanner;

  /// No description provided for @phaseStepUp.
  ///
  /// In en, this message translates to:
  /// **'Checking this phone\'s key…'**
  String get phaseStepUp;

  /// No description provided for @phaseSigning.
  ///
  /// In en, this message translates to:
  /// **'Signing with this phone\'s key…'**
  String get phaseSigning;

  /// No description provided for @phaseSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Sending to your SACCO…'**
  String get phaseSubmitting;

  /// No description provided for @phaseWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait…'**
  String get phaseWait;

  /// No description provided for @problemNoSource.
  ///
  /// In en, this message translates to:
  /// **'Choose the account to take money from.'**
  String get problemNoSource;

  /// No description provided for @problemNoDestination.
  ///
  /// In en, this message translates to:
  /// **'Choose the account to send money to.'**
  String get problemNoDestination;

  /// No description provided for @problemSameAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose two different accounts.'**
  String get problemSameAccount;

  /// No description provided for @problemBadAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount with at most two decimals, for example 250.00.'**
  String get problemBadAmount;

  /// No description provided for @problemZeroAmount.
  ///
  /// In en, this message translates to:
  /// **'The amount must be more than zero.'**
  String get problemZeroAmount;

  /// No description provided for @problemSourceNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Money cannot be taken from this account.'**
  String get problemSourceNotAllowed;

  /// No description provided for @problemDestinationNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Money cannot be sent to this account.'**
  String get problemDestinationNotAllowed;

  /// No description provided for @problemInsufficient.
  ///
  /// In en, this message translates to:
  /// **'The amount is more than the available balance of the account.'**
  String get problemInsufficient;

  /// No description provided for @problemOverDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'The amount is over what is left of your daily transfer limit.'**
  String get problemOverDailyLimit;

  /// No description provided for @problemReferenceTooLong.
  ///
  /// In en, this message translates to:
  /// **'The reference can have at most 140 characters.'**
  String get problemReferenceTooLong;

  /// No description provided for @statusPosted.
  ///
  /// In en, this message translates to:
  /// **'Transfer completed'**
  String get statusPosted;

  /// No description provided for @statusPendingApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get statusPendingApproval;

  /// No description provided for @statusSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Being processed'**
  String get statusSubmitted;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Transfer not completed'**
  String get statusFailed;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Transfer rejected'**
  String get statusRejected;

  /// No description provided for @statusExpired.
  ///
  /// In en, this message translates to:
  /// **'Transfer expired'**
  String get statusExpired;

  /// No description provided for @statusReversed.
  ///
  /// In en, this message translates to:
  /// **'Transfer reversed'**
  String get statusReversed;

  /// No description provided for @statusQuoted.
  ///
  /// In en, this message translates to:
  /// **'Not yet confirmed'**
  String get statusQuoted;

  /// No description provided for @statusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get statusUnknown;

  /// No description provided for @bodyPosted.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO has recorded this transfer.'**
  String get bodyPosted;

  /// No description provided for @bodyPendingApproval.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO must approve this transfer first. No money has moved yet.'**
  String get bodyPendingApproval;

  /// No description provided for @bodySubmitted.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO received the transfer and is processing it. It is not confirmed as posted yet.'**
  String get bodySubmitted;

  /// No description provided for @bodyFailed.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO could not complete this transfer. No money has moved.'**
  String get bodyFailed;

  /// No description provided for @bodyRejected.
  ///
  /// In en, this message translates to:
  /// **'Your SACCO did not approve this transfer. No money has moved.'**
  String get bodyRejected;

  /// No description provided for @bodyExpired.
  ///
  /// In en, this message translates to:
  /// **'The transfer was not confirmed in time or was cancelled. No money has moved.'**
  String get bodyExpired;

  /// No description provided for @bodyReversed.
  ///
  /// In en, this message translates to:
  /// **'This transfer was posted and later reversed by your SACCO.'**
  String get bodyReversed;

  /// No description provided for @bodyQuoted.
  ///
  /// In en, this message translates to:
  /// **'This transfer has not been confirmed. No money has moved.'**
  String get bodyQuoted;

  /// No description provided for @bodyUnknown.
  ///
  /// In en, this message translates to:
  /// **'The status is not one this app knows. Treat it as not completed and ask your SACCO.'**
  String get bodyUnknown;

  /// No description provided for @failureInsufficient.
  ///
  /// In en, this message translates to:
  /// **'The available balance was not enough.'**
  String get failureInsufficient;

  /// No description provided for @failureRestricted.
  ///
  /// In en, this message translates to:
  /// **'One of the accounts is frozen or restricted.'**
  String get failureRestricted;

  /// No description provided for @failureNotActive.
  ///
  /// In en, this message translates to:
  /// **'One of the accounts is not active.'**
  String get failureNotActive;

  /// No description provided for @failureLimit.
  ///
  /// In en, this message translates to:
  /// **'A limit on the account was exceeded.'**
  String get failureLimit;

  /// No description provided for @failurePolicy.
  ///
  /// In en, this message translates to:
  /// **'The account\'s product rules do not allow it.'**
  String get failurePolicy;

  /// No description provided for @failureDaily.
  ///
  /// In en, this message translates to:
  /// **'The daily transfer limit was reached.'**
  String get failureDaily;

  /// No description provided for @failureCharges.
  ///
  /// In en, this message translates to:
  /// **'The charges changed after the quote. Get a new quote.'**
  String get failureCharges;

  /// No description provided for @failureQuoteOutdated.
  ///
  /// In en, this message translates to:
  /// **'The quote did not state its charges. Get a new quote.'**
  String get failureQuoteOutdated;

  /// No description provided for @rejectionApprovalExpired.
  ///
  /// In en, this message translates to:
  /// **'The approval request expired.'**
  String get rejectionApprovalExpired;

  /// No description provided for @rejectionApprovalCancelled.
  ///
  /// In en, this message translates to:
  /// **'The approval request was cancelled.'**
  String get rejectionApprovalCancelled;

  /// No description provided for @flowQuoteMismatch.
  ///
  /// In en, this message translates to:
  /// **'The SACCO\'s answer did not match the transfer you asked for, so nothing was signed. Please try again.'**
  String get flowQuoteMismatch;

  /// No description provided for @flowCredentialRejected.
  ///
  /// In en, this message translates to:
  /// **'The confirmation was not accepted. Check your mobile credential and try again. Nothing has moved.'**
  String get flowCredentialRejected;

  /// No description provided for @flowExpired.
  ///
  /// In en, this message translates to:
  /// **'This quote has expired. Nothing has moved. Get a new quote to continue.'**
  String get flowExpired;

  /// No description provided for @flowSignFailed.
  ///
  /// In en, this message translates to:
  /// **'This phone could not sign with its key. Nothing has moved.'**
  String get flowSignFailed;

  /// No description provided for @flowUnknownOutcome.
  ///
  /// In en, this message translates to:
  /// **'We could not confirm what happened to this transfer. Nothing will be sent again until its status is known. Check the status below.'**
  String get flowUnknownOutcome;

  /// No description provided for @flowStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'The status could not be read right now. Try again in a moment. Do not start the transfer again until you have seen its status.'**
  String get flowStatusFailed;

  /// No description provided for @flowSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session ended before the outcome was known. Sign in and open Transfer history to see what happened. Do not repeat the transfer until you have checked.'**
  String get flowSessionEnded;

  /// No description provided for @flowNotSubmitted.
  ///
  /// In en, this message translates to:
  /// **'This transfer was not submitted and no money moved. You can confirm it again while the quote is valid.'**
  String get flowNotSubmitted;

  /// No description provided for @unknownOutcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'We are not sure this transfer went through'**
  String get unknownOutcomeTitle;

  /// No description provided for @memberStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get memberStatusActive;

  /// No description provided for @memberStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get memberStatusSuspended;

  /// No description provided for @memberStatusExited.
  ///
  /// In en, this message translates to:
  /// **'Exited'**
  String get memberStatusExited;

  /// No description provided for @memberStatusDeceased.
  ///
  /// In en, this message translates to:
  /// **'Deceased'**
  String get memberStatusDeceased;

  /// No description provided for @memberStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get memberStatusPending;

  /// No description provided for @memberStatusDormant.
  ///
  /// In en, this message translates to:
  /// **'Dormant'**
  String get memberStatusDormant;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['am', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'am':
      return AppLocalizationsAm();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
