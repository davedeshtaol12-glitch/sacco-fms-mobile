// Generates lib/l10n/app_en.arb from this table. Edit the table, run `node tool/gen_arb.js`, then `flutter gen-l10n`.
// A message with arguments lists them as [name, type] in the order they appear in the text and in calls.
const fs = require("fs");
const S = (name) => [name, "String"], N = (name) => [name, "int"];
const m = {
  navHome: "Home", navSavings: "Savings", navLoans: "Loans", navShares: "Shares", navProfile: "Profile",
  loading: "Loading", loadingDashboard: "Loading your accounts", staleNotice: "Showing the last information loaded. Pull down to refresh when you are online.",
  greeting: ["Hello, {name}", S("name")], memberNumberLine: ["Member {number}", S("number")],
  totalSavings: "Total savings", loansOutstanding: "Loans outstanding", shareCapital: "Share capital", accountsCount: ["{n, plural, =0{No accounts} =1{1 account} other{{n} accounts}}", N("n")],
  overdueBanner: ["You have {amount} overdue on your loans. Tap to review.", S("amount")], dashboardEmptyTitle: "Nothing to show yet", dashboardEmptyMessage: "Your savings, loans and shares will appear here once your SACCO has recorded them.",
  whereYourMoneyIs: "Where your money is", quickLinks: "Quick links", statements: "Statements", statement: "Statement", recentTransactions: "Recent transactions", seeAll: "See all", noTransactionsYet: "No transactions yet.", asOf: ["As of {date}", S("date")],
  notifications: "Notifications", notificationsUnread: ["Notifications, {n} unread", N("n")], noNotificationsTitle: "No notifications", noNotificationsMessage: "Messages from your SACCO will appear here.", markAllRead: "Mark all as read", read: "Read", unread: "Unread", notificationNoSubject: "Message from your SACCO",
  account: "Account", balance: "Balance", availableBalance: "Available", onHold: "On hold", transactions: "Transactions", noAccountsTitle: "No savings accounts", noAccountsMessage: "You have no savings accounts with your SACCO yet.",
  statusActive: "Active", statusFrozen: "Frozen", statusClosed: "Closed",
  filterAll: "All", moneyIn: "Money in", moneyOut: "Money out", last30Days: "Last 30 days", last90Days: "Last 90 days", thisYear: "This year", allTime: "All time", loadMore: "Load more",
  noTransactionsInPeriod: "No transactions in this period.", noTransactionsForFilter: "No transactions match this filter in the rows loaded. Load more or change the filter.", balanceAfter: ["Balance {amount}", S("amount")], balanceTrendLabel: ["Balance trend over the last {n} transactions", N("n")],
  openingBalance: "Opening balance", closingBalance: "Closing balance", totalIn: "Total in", totalOut: "Total out", transactionsInPeriod: ["{n, plural, =1{1 transaction in this period} other{{n} transactions in this period}}", N("n")],
  kindDeposit: "Deposit", kindWithdrawal: "Withdrawal", kindInterest: "Interest", kindFee: "Fee", kindTransferIn: "Transfer in", kindTransferOut: "Transfer out", kindLoanDisbursement: "Loan disbursement", kindLoanRepayment: "Loan repayment", kindShareBuy: "Share purchase", kindDividend: "Dividend", kindReversal: "Reversal", kindAdjustment: "Adjustment",
  loan: "Loan", activeLoans: "Active loans", completedLoans: "Completed loans", noLoansTitle: "No loans", noLoansMessage: "You have no loans with your SACCO.", loanActive: "Active", loanClosed: "Completed", loanWrittenOff: "Written off", inArrears: "In arrears",
  outstandingPrincipal: "Outstanding principal", loanPrincipal: "Loan amount", nextDue: ["Next payment on {date}: {amount}", S("date"), S("amount")], overdueLine: ["Overdue {amount} · {days} days late", S("amount"), N("days")], payableNow: ["Payable now: {amount}", S("amount")],
  loanTerms: ["Disbursed {from} · matures {to} · {n} installments", S("from"), S("to"), N("n")], arrears: "Arrears", arrearsSummary: ["{days} days past due · {n} installments overdue", N("days"), N("n")], overduePrincipal: "Overdue principal", overdueInterest: "Overdue interest", penalties: "Penalties", totalOverdue: "Total overdue",
  schedule: "Schedule", repayments: "Repayments", noSchedule: "No schedule available.", installmentLine: ["Installment {number} · due {date}", N("number"), S("date")], installmentDetail: ["Principal due {pd}, interest due {id}. Paid so far: {pp} principal, {ip} interest.", S("pd"), S("id"), S("pp"), S("ip")],
  overdueChip: "Overdue", installmentPaid: "Paid", installmentPartial: "Part paid", installmentUpcoming: "Upcoming", installmentWaived: "Waived", installmentSuperseded: "Replaced",
  noRepaymentsTitle: "No repayments yet", noRepaymentsMessage: "Payments you make on this loan will be listed here.", repaymentSplit: ["Principal {p}, interest {i}", S("p"), S("i")], reversed: "Reversed", outstandingLine: ["Outstanding {amount}", S("amount")],
  noSharesTitle: "No shares", noSharesMessage: "You have no share account with your SACCO yet.", subscribedCapital: "Subscribed capital", sharesHeld: "Shares held", nominalPerShare: ["Nominal value {amount} per share", S("amount")],
  dividends: "Dividends", dividend: "Dividend", patronageRefund: "Patronage refund", noDividends: "No dividends have been declared for you yet.", dividendFigures: ["Declared {a} · paid {s} · outstanding {o}", S("a"), S("s"), S("o")], dividendHeld: "On hold",
  shareTransactions: "Share transactions", noShareTxnTitle: "No share transactions", noShareTxnMessage: "Subscriptions and other share movements will be listed here.", sharesCount: ["{n, plural, =1{1 share} other{{n} shares}}", N("n")], sharesAfterLine: ["{n} shares held after", N("n")], sharesHeldLine: ["{n} shares worth {value}", N("n"), S("value")],
  shareSubscribe: "Subscription", sharePurchase: "Purchase", shareTransferOut: "Transfer out", shareTransferIn: "Transfer in", shareRedeem: "Redemption", shareCancel: "Cancellation",
  branch: "Branch", memberSince: "Member since", nationalId: "National ID", membershipStatus: "Membership status", contactDetails: "Contact details", fieldPhone: "Phone", fieldEmail: "E-mail", fieldAddress: "Address", notProvided: "Not provided",
  requestChange: "Request change", requestChangeTitle: ["Request a change of {label}", S("label")], requestChangeHint: "Your SACCO reviews every change. Your details are not changed until it approves.", newValue: ["New {label}", S("label")], reasonOptional: "Reason (optional)", sendRequest: "Send request", requestSent: "Your request was sent to your SACCO.",
  valueRequired: "Enter a value", emailInvalid: "Enter a valid e-mail address", phoneInvalid: "Enter a valid phone number", pendingRequests: "Requests waiting for your SACCO", waitingForSacco: "Waiting for your SACCO to review", withdraw: "Withdraw",
  requestPending: "Pending", requestApproved: "Approved", requestRejected: "Rejected", requestCancelled: "Withdrawn", linkedAccounts: "Linked accounts", noLinkedAccounts: "No accounts are linked to the app yet.",
  security: "Security", myDevices: "My devices", myDevicesHint: "See, remove or report a lost phone", changeCredential: "Change credential", signOut: "Sign out", signOutEverywhere: "Sign out everywhere", signOutEverywhereHint: "Ends every session on every phone", signOutEverywhereQuestion: "Sign out everywhere?", signOutEverywhereBody: "Every phone signed in to your account will be signed out.", cancel: "Cancel",
};
const arb = { "@@locale": "en" };
for (const [k, v] of Object.entries(m)) {
  if (typeof v === "string") { arb[k] = v; continue; }
  const [text, ...args] = v; arb[k] = text; arb["@" + k] = { placeholders: Object.fromEntries(args.map(([n, t]) => [n, { type: t }])) };
}
fs.mkdirSync("lib/l10n", { recursive: true });
fs.writeFileSync("lib/l10n/app_en.arb", JSON.stringify(arb, null, 2) + "\n");
console.log(Object.keys(m).length + " messages");
