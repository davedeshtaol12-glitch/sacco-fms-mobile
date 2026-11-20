import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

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
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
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
