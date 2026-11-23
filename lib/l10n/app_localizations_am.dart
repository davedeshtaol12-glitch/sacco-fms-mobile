// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

  @override
  String get navHome => 'ቤት';

  @override
  String get navSavings => 'ቁጠባ';

  @override
  String get navLoans => 'ብድር';

  @override
  String get navShares => 'አክሲዮን';

  @override
  String get navProfile => 'መገለጫ';

  @override
  String get loading => 'በመጫን ላይ';

  @override
  String get loadingDashboard => 'ሒሳቦችዎን በመጫን ላይ';

  @override
  String get staleNotice =>
      'የተጫነውን የመጨረሻ መረጃ እያሳየን ነው። መስመር ላይ ሲሆኑ ወደ ታች ጎትተው ያድሱ።';

  @override
  String greeting(String name) {
    return 'ሰላም፣ $name';
  }

  @override
  String memberNumberLine(String number) {
    return 'አባል $number';
  }

  @override
  String get totalSavings => 'ጠቅላላ ቁጠባ';

  @override
  String get loansOutstanding => 'ያልተመለሰ ብድር';

  @override
  String get shareCapital => 'የአክሲዮን ካፒታል';

  @override
  String accountsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ሒሳቦች',
      one: '1 ሒሳብ',
      zero: 'ምንም ሒሳብ የለም',
    );
    return '$_temp0';
  }

  @override
  String overdueBanner(String amount) {
    return 'በብድርዎ ላይ $amount ጊዜው ያለፈበት አለ። ለማየት ይንኩ።';
  }

  @override
  String get dashboardEmptyTitle => 'እስካሁን የሚታይ ነገር የለም';

  @override
  String get dashboardEmptyMessage =>
      'ማኅበርዎ ሲመዘግብ ቁጠባዎ፣ ብድሮችዎና አክሲዮኖችዎ እዚህ ይታያሉ።';

  @override
  String get whereYourMoneyIs => 'ገንዘብዎ የት እንዳለ';

  @override
  String get quickLinks => 'ፈጣን አገናኞች';

  @override
  String get statements => 'መግለጫዎች';

  @override
  String get statement => 'መግለጫ';

  @override
  String get recentTransactions => 'የቅርብ ጊዜ እንቅስቃሴዎች';

  @override
  String get seeAll => 'ሁሉንም አሳይ';

  @override
  String get noTransactionsYet => 'እስካሁን ምንም እንቅስቃሴ የለም።';

  @override
  String asOf(String date) {
    return 'እስከ $date';
  }

  @override
  String get notifications => 'ማሳወቂያዎች';

  @override
  String notificationsUnread(int n) {
    return 'ማሳወቂያዎች፣ $n ያልተነበቡ';
  }

  @override
  String get noNotificationsTitle => 'ምንም ማሳወቂያ የለም';

  @override
  String get noNotificationsMessage => 'ከማኅበርዎ የሚመጡ መልዕክቶች እዚህ ይታያሉ።';

  @override
  String get markAllRead => 'ሁሉንም እንደተነበበ ምልክት አድርግ';

  @override
  String get read => 'የተነበበ';

  @override
  String get unread => 'ያልተነበበ';

  @override
  String get notificationNoSubject => 'ከማኅበርዎ የመጣ መልዕክት';

  @override
  String get account => 'ሒሳብ';

  @override
  String get balance => 'ቀሪ ሒሳብ';

  @override
  String get availableBalance => 'ሊወጣ የሚችል';

  @override
  String get onHold => 'የታገደ';

  @override
  String get transactions => 'እንቅስቃሴዎች';

  @override
  String get noAccountsTitle => 'የቁጠባ ሒሳብ የለም';

  @override
  String get noAccountsMessage => 'በማኅበርዎ እስካሁን የቁጠባ ሒሳብ የለዎትም።';

  @override
  String get statusActive => 'ንቁ';

  @override
  String get statusFrozen => 'የታገደ';

  @override
  String get statusClosed => 'የተዘጋ';

  @override
  String get filterAll => 'ሁሉም';

  @override
  String get moneyIn => 'ገቢ';

  @override
  String get moneyOut => 'ወጪ';

  @override
  String get last30Days => 'ያለፉት 30 ቀናት';

  @override
  String get last90Days => 'ያለፉት 90 ቀናት';

  @override
  String get thisYear => 'ይህ ዓመት';

  @override
  String get allTime => 'ሁሉም ጊዜ';

  @override
  String get loadMore => 'ተጨማሪ ጫን';

  @override
  String get noTransactionsInPeriod => 'በዚህ ጊዜ ውስጥ ምንም እንቅስቃሴ የለም።';

  @override
  String get noTransactionsForFilter =>
      'በተጫኑት ረድፎች ውስጥ ከዚህ ማጣሪያ ጋር የሚዛመድ እንቅስቃሴ የለም። ተጨማሪ ይጫኑ ወይም ማጣሪያውን ይቀይሩ።';

  @override
  String balanceAfter(String amount) {
    return 'ቀሪ ሒሳብ $amount';
  }

  @override
  String balanceTrendLabel(int n) {
    return 'ባለፉት $n እንቅስቃሴዎች የቀሪ ሒሳብ አዝማሚያ';
  }

  @override
  String get openingBalance => 'የመጀመሪያ ቀሪ ሒሳብ';

  @override
  String get closingBalance => 'የመጨረሻ ቀሪ ሒሳብ';

  @override
  String get totalIn => 'ጠቅላላ ገቢ';

  @override
  String get totalOut => 'ጠቅላላ ወጪ';

  @override
  String transactionsInPeriod(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'በዚህ ጊዜ $n እንቅስቃሴዎች',
      one: 'በዚህ ጊዜ 1 እንቅስቃሴ',
    );
    return '$_temp0';
  }

  @override
  String get kindDeposit => 'ተቀማጭ';

  @override
  String get kindWithdrawal => 'ወጪ ገንዘብ';

  @override
  String get kindInterest => 'ወለድ';

  @override
  String get kindFee => 'ክፍያ';

  @override
  String get kindTransferIn => 'የገባ ዝውውር';

  @override
  String get kindTransferOut => 'የወጣ ዝውውር';

  @override
  String get kindLoanDisbursement => 'የብድር ክፍያ ለአባል';

  @override
  String get kindLoanRepayment => 'የብድር ተመላሽ';

  @override
  String get kindShareBuy => 'የአክሲዮን ግዢ';

  @override
  String get kindDividend => 'ትርፍ ድርሻ';

  @override
  String get kindReversal => 'የተሻረ';

  @override
  String get kindAdjustment => 'ማስተካከያ';

  @override
  String get loan => 'ብድር';

  @override
  String get activeLoans => 'ንቁ ብድሮች';

  @override
  String get completedLoans => 'የተጠናቀቁ ብድሮች';

  @override
  String get noLoansTitle => 'ብድር የለም';

  @override
  String get noLoansMessage => 'በማኅበርዎ ምንም ብድር የለዎትም።';

  @override
  String get loanActive => 'ንቁ';

  @override
  String get loanClosed => 'የተጠናቀቀ';

  @override
  String get loanWrittenOff => 'የተሰረዘ';

  @override
  String get inArrears => 'ጊዜው ያለፈበት';

  @override
  String get outstandingPrincipal => 'ያልተመለሰ ዋና ገንዘብ';

  @override
  String get loanPrincipal => 'የብድር መጠን';

  @override
  String nextDue(String date, String amount) {
    return 'ቀጣይ ክፍያ በ$date፦ $amount';
  }

  @override
  String overdueLine(String amount, int days) {
    return 'ጊዜው ያለፈበት $amount · $days ቀን ዘግይቷል';
  }

  @override
  String payableNow(String amount) {
    return 'አሁን የሚከፈል፦ $amount';
  }

  @override
  String loanTerms(String from, String to, int n) {
    return 'የተሰጠው $from · የሚያልቀው $to · $n ክፍያዎች';
  }

  @override
  String get arrears => 'ውዝፍ';

  @override
  String arrearsSummary(int days, int n) {
    return '$days ቀን ያለፈ · $n ክፍያዎች ዘግይተዋል';
  }

  @override
  String get overduePrincipal => 'ጊዜው ያለፈበት ዋና ገንዘብ';

  @override
  String get overdueInterest => 'ጊዜው ያለፈበት ወለድ';

  @override
  String get penalties => 'ቅጣቶች';

  @override
  String get totalOverdue => 'ጠቅላላ ጊዜው ያለፈበት';

  @override
  String get schedule => 'የክፍያ መርሐ ግብር';

  @override
  String get repayments => 'ተመላሾች';

  @override
  String get noSchedule => 'የክፍያ መርሐ ግብር የለም።';

  @override
  String installmentLine(int number, String date) {
    return 'ክፍያ $number · የሚከፈለው $date';
  }

  @override
  String installmentDetail(String pd, String id, String pp, String ip) {
    return 'የሚከፈል ዋና ገንዘብ $pd፣ ወለድ $id። እስካሁን የተከፈለ፦ ዋና ገንዘብ $pp፣ ወለድ $ip።';
  }

  @override
  String get overdueChip => 'ጊዜው ያለፈበት';

  @override
  String get installmentPaid => 'ተከፍሏል';

  @override
  String get installmentPartial => 'በከፊል ተከፍሏል';

  @override
  String get installmentUpcoming => 'የሚመጣ';

  @override
  String get installmentWaived => 'ተሰርዟል';

  @override
  String get installmentSuperseded => 'ተተክቷል';

  @override
  String get noRepaymentsTitle => 'እስካሁን ተመላሽ የለም';

  @override
  String get noRepaymentsMessage => 'በዚህ ብድር ላይ የሚከፍሏቸው ክፍያዎች እዚህ ይዘረዘራሉ።';

  @override
  String repaymentSplit(String p, String i) {
    return 'ዋና ገንዘብ $p፣ ወለድ $i';
  }

  @override
  String get reversed => 'የተሻረ';

  @override
  String outstandingLine(String amount) {
    return 'ያልተመለሰ $amount';
  }

  @override
  String get noSharesTitle => 'አክሲዮን የለም';

  @override
  String get noSharesMessage => 'በማኅበርዎ እስካሁን የአክሲዮን ሒሳብ የለዎትም።';

  @override
  String get subscribedCapital => 'የተመዘገበ ካፒታል';

  @override
  String get sharesHeld => 'ያሉዎት አክሲዮኖች';

  @override
  String nominalPerShare(String amount) {
    return 'የአንድ አክሲዮን ዋጋ $amount';
  }

  @override
  String get dividends => 'ትርፍ ድርሻዎች';

  @override
  String get dividend => 'ትርፍ ድርሻ';

  @override
  String get patronageRefund => 'የአገልግሎት ተጠቃሚ ተመላሽ';

  @override
  String get noDividends => 'እስካሁን ለእርስዎ የታወጀ ትርፍ ድርሻ የለም።';

  @override
  String dividendFigures(String a, String s, String o) {
    return 'የታወጀ $a · የተከፈለ $s · ያልተከፈለ $o';
  }

  @override
  String get dividendHeld => 'የታገደ';

  @override
  String get shareTransactions => 'የአክሲዮን እንቅስቃሴዎች';

  @override
  String get noShareTxnTitle => 'የአክሲዮን እንቅስቃሴ የለም';

  @override
  String get noShareTxnMessage => 'ምዝገባዎችና ሌሎች የአክሲዮን እንቅስቃሴዎች እዚህ ይዘረዘራሉ።';

  @override
  String sharesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n አክሲዮኖች',
      one: '1 አክሲዮን',
    );
    return '$_temp0';
  }

  @override
  String sharesAfterLine(int n) {
    return 'ከዚህ በኋላ $n አክሲዮኖች';
  }

  @override
  String sharesHeldLine(int n, String value) {
    return '$n አክሲዮኖች፣ ዋጋቸው $value';
  }

  @override
  String get shareSubscribe => 'ምዝገባ';

  @override
  String get sharePurchase => 'ግዢ';

  @override
  String get shareTransferOut => 'የወጣ ዝውውር';

  @override
  String get shareTransferIn => 'የገባ ዝውውር';

  @override
  String get shareRedeem => 'ማስመለስ';

  @override
  String get shareCancel => 'መሰረዝ';

  @override
  String get branch => 'ቅርንጫፍ';

  @override
  String get memberSince => 'አባል የሆኑበት';

  @override
  String get nationalId => 'ብሔራዊ መታወቂያ';

  @override
  String get membershipStatus => 'የአባልነት ሁኔታ';

  @override
  String get contactDetails => 'የመገናኛ መረጃ';

  @override
  String get fieldPhone => 'ስልክ';

  @override
  String get fieldEmail => 'ኢሜይል';

  @override
  String get fieldAddress => 'አድራሻ';

  @override
  String get notProvided => 'አልተሰጠም';

  @override
  String get requestChange => 'ለውጥ ጠይቅ';

  @override
  String requestChangeTitle(String label) {
    return '$label ለመቀየር ጥያቄ ያቅርቡ';
  }

  @override
  String get requestChangeHint =>
      'ማኅበርዎ እያንዳንዱን ለውጥ ይመረምራል። እስኪያጸድቅ ድረስ መረጃዎ አይቀየርም።';

  @override
  String newValue(String label) {
    return 'አዲስ $label';
  }

  @override
  String get reasonOptional => 'ምክንያት (አማራጭ)';

  @override
  String get sendRequest => 'ጥያቄ ላክ';

  @override
  String get requestSent => 'ጥያቄዎ ወደ ማኅበርዎ ተልኳል።';

  @override
  String get valueRequired => 'እሴት ያስገቡ';

  @override
  String get emailInvalid => 'ትክክለኛ ኢሜይል አድራሻ ያስገቡ';

  @override
  String get phoneInvalid => 'ትክክለኛ ስልክ ቁጥር ያስገቡ';

  @override
  String get pendingRequests => 'ማኅበርዎን የሚጠብቁ ጥያቄዎች';

  @override
  String get waitingForSacco => 'ማኅበርዎ እስኪመረምር በመጠባበቅ ላይ';

  @override
  String get withdraw => 'ጥያቄውን መልስ';

  @override
  String get requestPending => 'በመጠባበቅ ላይ';

  @override
  String get requestApproved => 'ጸድቋል';

  @override
  String get requestRejected => 'ተቀባይነት አላገኘም';

  @override
  String get requestCancelled => 'ተመልሷል';

  @override
  String get linkedAccounts => 'የተገናኙ ሒሳቦች';

  @override
  String get noLinkedAccounts => 'እስካሁን ምንም ሒሳብ ከመተግበሪያው ጋር አልተገናኘም።';

  @override
  String get lockTitle => 'ተቆልፏል';

  @override
  String get lockMessage =>
      'ለደኅንነትዎ ሲባል መተግበሪያው ለተወሰነ ጊዜ ስራ ፈትቶ ስለነበር ተቆልፏል። በስልክዎ የጣት አሻራ፣ የፊት ማወቂያ ወይም የማያ ገጽ መቆለፊያ ይክፈቱት።';

  @override
  String get unlock => 'ክፈት';

  @override
  String get unlockReason => 'የባንክ መተግበሪያዎን ይክፈቱ';

  @override
  String get unlockFailed => 'ስልኩ መተግበሪያውን አልከፈተም። እንደገና ይሞክሩ።';

  @override
  String get lockUnavailable =>
      'በዚህ ስልክ ላይ የማያ ገጽ መቆለፊያ ወይም ባዮሜትሪክ ስላልተዘጋጀ መተግበሪያውን መክፈት አይችልም። ወጥተው እንደገና ይግቡ።';

  @override
  String get keyProtection => 'የስልክ ቁልፍ ጥበቃ';

  @override
  String get keyLevelSoftware => 'የሶፍትዌር ቁልፍ';

  @override
  String get keyLevelTee => 'በሃርድዌር የተጠበቀ ቁልፍ (ደኅንነቱ የተጠበቀ ሃርድዌር)';

  @override
  String get keyLevelStrongbox => 'በሃርድዌር የተጠበቀ ቁልፍ (StrongBox)';

  @override
  String get keyLevelEnclave => 'በሃርድዌር የተጠበቀ ቁልፍ (Secure Enclave)';

  @override
  String get keyProtectionSoftwareWarning =>
      'የዚህ ስልክ ቁልፍ በሶፍትዌር ውስጥ ተይዟል። ሒሳቦችዎን ማየት ይችላሉ፣ ነገር ግን ከዚህ ስልክ ገንዘብ ማዛወር አይፈቀድም።';

  @override
  String get keyProtectionHardwareOk =>
      'ማኅበርዎ የዚህ ስልክ ቁልፍ በደኅንነቱ በተጠበቀ ሃርድዌር እንደተጠበቀ አረጋግጧል።';

  @override
  String get keyProtectionNotVerified =>
      'ይህ ስልክ በሃርድዌር የተጠበቀ ቁልፍ እንዳለው ይገልጻል፣ ነገር ግን ማኅበርዎ አላረጋገጠውም፤ ስለዚህ ከዚህ ስልክ ገንዘብ ማዛወር አይፈቀድም። ለማረጋገጥ ይህን ስልክ ከመሣሪያዎችዎ አስወግደው እንደገና ይመዝግቡ።';

  @override
  String get keyAssertedNote => 'በመተግበሪያው የተገለጸ ነው፤ በማኅበርዎ አልተረጋገጠም።';

  @override
  String get upgradeKey => 'ይህን ስልክ በደኅንነቱ በተጠበቀ ሃርድዌር ይጠብቁ';

  @override
  String get upgradeKeyTitle => 'በሃርድዌር ወደተጠበቀ ቁልፍ ይሸጋገሩ';

  @override
  String get upgradeKeyBody =>
      'ማኅበርዎ በመዝገብ ላይ ወዳለው ስልክ ቁጥር የአንድ ጊዜ ኮድ ይልካል። ከዚያም ይህ ስልክ ከደኅንነቱ ከተጠበቀው ሃርድዌር ፈጽሞ የማይወጣ ቁልፍ ያገኛል፤ የቀድሞው የሶፍትዌር ቁልፍም ይወገዳል።';

  @override
  String get upgradeUnavailable =>
      'ይህ ስልክ ቁልፎችን በደኅንነቱ በተጠበቀ ሃርድዌር መጠበቅ አይችልም።';

  @override
  String get upgradeStart => 'ኮድ ላክ';

  @override
  String get upgradeFinish => 'ጨርስ';

  @override
  String get upgradeDone => 'ይህ ስልክ አሁን በሃርድዌር የተጠበቀ ቁልፍ ይጠቀማል።';

  @override
  String get upgradeCredential => 'ሚስጥራዊ ቁጥር ወይም የይለፍ ቃል';

  @override
  String get upgradeCode => 'የአንድ ጊዜ ኮድ';

  @override
  String get upgradeNotNeeded => 'ይህ ስልክ አስቀድሞ በሃርድዌር የተጠበቀ ቁልፍ ይጠቀማል።';

  @override
  String get upgradeWorking => 'በመስራት ላይ';

  @override
  String get security => 'ደኅንነት';

  @override
  String get myDevices => 'መሣሪያዎቼ';

  @override
  String get myDevicesHint => 'የጠፋ ስልክን ይመልከቱ፣ ያስወግዱ ወይም ሪፖርት ያድርጉ';

  @override
  String get changeCredential => 'ሚስጥራዊ ቁጥር ቀይር';

  @override
  String get signOut => 'ውጣ';

  @override
  String get signOutEverywhere => 'ከሁሉም ቦታ ውጣ';

  @override
  String get signOutEverywhereHint => 'በሁሉም ስልኮች ላይ ያሉ ክፍለ ጊዜዎችን ያበቃል';

  @override
  String get signOutEverywhereQuestion => 'ከሁሉም ቦታ ይውጡ?';

  @override
  String get signOutEverywhereBody => 'ወደ ሒሳብዎ የገቡ ሁሉም ስልኮች ይወጣሉ።';

  @override
  String get cancel => 'ተወው';

  @override
  String get tryAgain => 'እንደገና ይሞክሩ';

  @override
  String get errorGeneric => 'የሆነ ችግር ተፈጥሯል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get noConnectionLabel => 'ግንኙነት የለም';

  @override
  String get errorLabel => 'ስህተት';

  @override
  String get loadingStarting => 'በመጀመር ላይ';

  @override
  String showField(String label) {
    return '$label አሳይ';
  }

  @override
  String hideField(String label) {
    return '$label ደብቅ';
  }

  @override
  String get failNetwork =>
      'ከማኅበርዎ ጋር ግንኙነት የለም። የኢንተርኔት ግንኙነትዎን ይፈትሹና እንደገና ይሞክሩ።';

  @override
  String get failTls => 'ከማኅበርዎ ጋር ደኅንነቱ የተጠበቀ ግንኙነት መፍጠር አልተቻለም።';

  @override
  String get failUnauthenticated => 'የማይሰራ የመግቢያ መረጃ';

  @override
  String get failForbidden => 'ይህ አይፈቀድም።';

  @override
  String get failNotFound => 'አልተገኘም።';

  @override
  String get failValidation => 'ያስገቡትን እባክዎ ይፈትሹ።';

  @override
  String get failConflict => 'ይህ አስቀድሞ ከተመዘገበ መረጃ ጋር ይጋጫል።';

  @override
  String get failRateLimited => 'ብዙ ጊዜ ሞክረዋል። እባክዎ ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get failUnavailable => 'የሞባይል ባንኪንግ አገልግሎት ከማኅበርዎ በአሁኑ ጊዜ አይገኝም።';

  @override
  String get failGone => 'ይህ ጊዜው አልፎበታል።';

  @override
  String get failServer => 'በማኅበርዎ በኩል የሆነ ችግር ተፈጥሯል። እባክዎ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get failSessionExpired => 'ክፍለ ጊዜዎ አብቅቷል። እባክዎ እንደገና ይግቡ።';

  @override
  String get srvKeyNotAttested =>
      'የዚህ ስልክ ቁልፍ በማኅበርዎ አልተረጋገጠም፤ ስለዚህ ከዚህ ገንዘብ ማዛወር አይቻልም። የሒሳብ እይታዎች አሁንም ይሰራሉ።';

  @override
  String get srvKeyNotHardware =>
      'የዚህ ስልክ ቁልፍ በደኅንነቱ በተጠበቀ ሃርድዌር አልተጠበቀም፤ ስለዚህ ከዚህ ገንዘብ ማዛወር አይቻልም። የሒሳብ እይታዎች አሁንም ይሰራሉ።';

  @override
  String get srvAttestationExpired =>
      'የዚህ ስልክ የሃርድዌር ማረጋገጫ ጊዜው አልፏል። ይህን ስልክ እንደገና ይመዝግቡ። የሒሳብ እይታዎች አሁንም ይሰራሉ።';

  @override
  String get srvAttestationRevoked =>
      'የዚህ ስልክ ማረጋገጫ ተሽሯል። ይህን ስልክ እንደገና ይመዝግቡ ወይም ሌላ ስልክ ይጠቀሙ። የሒሳብ እይታዎች አሁንም ይሰራሉ።';

  @override
  String get srvAttestationRejected =>
      'ማኅበርዎ የዚህን ስልክ የሃርድዌር ማረጋገጫ አልተቀበለም፤ ስለዚህ ከዚህ ገንዘብ ማዛወር አይቻልም። የሒሳብ እይታዎች አሁንም ይሰራሉ።';

  @override
  String get srvAttestationApp =>
      'ይህ ስልክ ማኅበርዎ ከአሁን በኋላ ለማይቀበለው መተግበሪያ ተረጋግጦ ነበር። አሁን ባለው መተግበሪያ እንደገና ይመዝግቡ።';

  @override
  String get srvIos => 'ከአይፎን ገንዘብ ማዛወር ገና አይገኝም። የሒሳብ እይታዎች አሁንም ይሰራሉ።';

  @override
  String get srvChargesChanged =>
      'የዚህ ዝውውር ክፍያዎች ዋጋው ከተሰጠ በኋላ ተቀይረዋል፤ ስለዚህ ምንም አልተደረገም። አዲስ ዋጋ ይጠይቁ።';

  @override
  String get srvQuoteOutdated =>
      'ይህ ዋጋ ክፍያዎቹን አልገለጸም፤ ስለዚህ ማረጋገጥ አይቻልም። አዲስ ዋጋ ይጠይቁ።';

  @override
  String get srvStepUp => 'የመሣሪያ ማረጋገጫው አልተቀበለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get srvInsufficient => 'መጠኑ ከክፍያዎች ጋር ሒሳቡ ከሚችለው በላይ ነው።';

  @override
  String get srvDailyLimit => 'ይህ ዝውውር ከዕለታዊ የዝውውር ገደብዎ በላይ ነው።';

  @override
  String get srvTransfersOff => 'ዝውውር አልነቃም።';

  @override
  String get welcomeTagline => 'የአባላት ባንኪንግ';

  @override
  String get signIn => 'ግባ';

  @override
  String get enrolAsMember => 'እንደ አባል ተመዝገብ';

  @override
  String get useThisPhoneExisting => 'ይህን ስልክ ለነባር ሒሳቤ ልጠቀም';

  @override
  String get forgotOrLost => 'ሚስጥራዊ ቁጥሬን ረስቻለሁ ወይም ስልኬ ጠፍቷል';

  @override
  String needHelp(String contacts) {
    return 'እርዳታ ይፈልጋሉ? $contacts';
  }

  @override
  String get noteDeviceRemoved =>
      'ይህ ስልክ ከሒሳብዎ ተወግዷል። የአባል ቁጥርዎንና ስልክዎን በመጠቀም እንደገና ይመዝገቡ፣ ወይም ሒሳብዎን ያስመልሱ።';

  @override
  String get noteLoggedOut => 'ወጥተዋል።';

  @override
  String get memberNumber => 'የአባል ቁጥር';

  @override
  String get enterMemberNumber => 'የአባል ቁጥርዎን ያስገቡ';

  @override
  String get credentialPinPassword => 'ሚስጥራዊ ቁጥር (ፒን ወይም የይለፍ ቃል)';

  @override
  String get enterCredential => 'ሚስጥራዊ ቁጥርዎን ያስገቡ';

  @override
  String get forgotCredential => 'ሚስጥራዊ ቁጥሬን ረስቻለሁ';

  @override
  String get newPhone => 'ይህ አዲስ ስልክ ነው';

  @override
  String get signInRefused =>
      'የአባል ቁጥሩ ወይም ሚስጥራዊ ቁጥሩ ትክክል አይደለም። ብዙ ጊዜ ከተሳሳቱ መግቢያው ለተወሰነ ጊዜ ይቆለፋል።';

  @override
  String get flowRecoveryTitle => 'ሒሳቤን አስመልስ';

  @override
  String get flowNewDeviceTitle => 'ይህን ስልክ ተጠቀም';

  @override
  String get otpIntroCredential =>
      'የአባል ቁጥርዎንና ሚስጥራዊ ቁጥርዎን ያስገቡ። ማኅበርዎ በመዝገብ ላይ ወዳለው ስልክ ቁጥር የአንድ ጊዜ ኮድ እንልካለን።';

  @override
  String get otpIntroPhone =>
      'የአባል ቁጥርዎንና ማኅበርዎ በመዝገብ ላይ ያለውን ስልክ ቁጥር ያስገቡ። ወደዚያ ስልክ የአንድ ጊዜ ኮድ እንልካለን።';

  @override
  String get phoneNumber => 'ስልክ ቁጥር';

  @override
  String get devOtpBanner =>
      'የልማት ጭነት፦ የአንድ ጊዜ ኮዶች በኤስኤምኤስ አይላኩም። ለሞካሪዎች በማኅበሩ ኤፒአይ የልማት የመልዕክት ሳጥን ውስጥ ይጻፋሉ።';

  @override
  String get sendCode => 'ኮድ ላክ';

  @override
  String get enterCodeTitle => 'ኮዱን ያስገቡ';

  @override
  String get otpSentInfo =>
      'ማኅበርዎ በመዝገብ ላይ ወዳለው ስልክ ቁጥር ባለ 6 አሃዝ ኮድ ልከናል። አንድ ጊዜ ብቻ ይሰራል፤ በቅርቡም ጊዜው ያልፋል።';

  @override
  String get verify => 'አረጋግጥ';

  @override
  String get sendNewCode => 'አዲስ ኮድ ላክ';

  @override
  String get codeInvalid => 'ባለ 6 አሃዝ ኮዱን ያስገቡ';

  @override
  String get oneTimeCode => 'የአንድ ጊዜ ኮድ';

  @override
  String credMinLength(int n) {
    return 'ቢያንስ $n ቁምፊዎች ይጠቀሙ (ማኅበርዎ ተጨማሪ ሊጠይቅ ይችላል)';
  }

  @override
  String get credMaxLength => 'ቢበዛ 64 ቁምፊዎች ይጠቀሙ';

  @override
  String get setNewCredential => 'አዲስ ሚስጥራዊ ቁጥር ያዘጋጁ';

  @override
  String get chooseCredential => 'ሚስጥራዊ ቁጥርዎን ይምረጡ';

  @override
  String get credentialAdvice =>
      'ሚስጥራዊ ቁጥርዎ በዚህ ስልክ ለመግባት የሚጠቀሙበት ፒን ወይም የይለፍ ቃል ነው። ስልክ ቁጥርዎን፣ የአባል ቁጥርዎን ወይም እንደ 12345678 ያለ ቀላል ቅደም ተከተል አይጠቀሙ።';

  @override
  String get newCredential => 'አዲስ ሚስጥራዊ ቁጥር';

  @override
  String get credentialLabel => 'ሚስጥራዊ ቁጥር';

  @override
  String get repeatCredential => 'ሚስጥራዊ ቁጥሩን ይድገሙ';

  @override
  String get entriesDontMatch => 'ሁለቱ ግቤቶች አይመሳሰሉም';

  @override
  String get resetAndAddPhone => 'ዳግም አስጀምርና ይህን ስልክ ጨምር';

  @override
  String get finishEnrolment => 'ምዝገባውን ጨርስ';

  @override
  String get semWaitingApproval => 'ማረጋገጫን በመጠባበቅ ላይ';

  @override
  String get semDone => 'ተጠናቋል';

  @override
  String get doneWaitingTitle => 'ማኅበርዎን በመጠባበቅ ላይ';

  @override
  String get doneSetUpTitle => 'ሁሉም ተዘጋጅቷል';

  @override
  String get doneWaitingBody => 'ከመግባትዎ በፊት ማኅበርዎ ይህን ስልክ ማጽደቅ አለበት።';

  @override
  String get doneSetUpBody => 'አሁን በአባል ቁጥርዎና በሚስጥራዊ ቁጥርዎ መግባት ይችላሉ።';

  @override
  String get back => 'ተመለስ';

  @override
  String reportLostTitle(String name) {
    return '$name መጥፋቱን ሪፖርት ያድርጉ?';
  }

  @override
  String removeDeviceTitle(String name) {
    return '$name ይወገድ?';
  }

  @override
  String get thisPhoneLower => 'ይህ ስልክ';

  @override
  String get reportLostBody =>
      'ስልኩና ሁሉም ክፍለ ጊዜዎቹ ወዲያውኑ ይቋረጣሉ። ሚስጥራዊ ቁጥርዎንም እንዲቀይሩ እንመክራለን።';

  @override
  String get removeDeviceBody => 'ስልኩ ወደ ሒሳብዎ መግባት አይችልም።';

  @override
  String get enrolAgainNote => ' ይህን ስልክ ለመጠቀም እንደገና መመዝገብ ይኖርብዎታል።';

  @override
  String get reportLostAction => 'መጥፋቱን ሪፖርት አድርግ';

  @override
  String get removeAction => 'አስወግድ';

  @override
  String reportedLostSnack(int n) {
    return 'መጥፋቱ ሪፖርት ተደርጓል። $n ክፍለ ጊዜ(ዎች) ተቋርጠዋል።';
  }

  @override
  String get changeCredentialPrecaution => ' ለጥንቃቄ ሚስጥራዊ ቁጥርዎን ይቀይሩ።';

  @override
  String get loadingDevices => 'መሣሪያዎችን በመጫን ላይ';

  @override
  String get thisPhoneChip => 'ይህ ስልክ';

  @override
  String deviceAdded(String date) {
    return 'የተጨመረው $date';
  }

  @override
  String deviceLastUsed(String date) {
    return 'መጨረሻ የተጠቀሙት $date';
  }

  @override
  String deviceKey(String fingerprint) {
    return 'ቁልፍ $fingerprint';
  }

  @override
  String deviceKeyProtection(String level) {
    return 'የቁልፍ ጥበቃ፦ $level';
  }

  @override
  String get keyProtSoftwareNoTransfers => 'ሶፍትዌር (ገንዘብ ማዛወር አይፈቀድም)';

  @override
  String get levelSecureHardware => 'ደኅንነቱ የተጠበቀ ሃርድዌር';

  @override
  String get levelStrongBox => 'StrongBox';

  @override
  String get levelEnclave => 'Secure Enclave';

  @override
  String keyProtVerified(String level) {
    return '$level፣ በማኅበርዎ የተረጋገጠ';
  }

  @override
  String keyProtClaimed(String level) {
    return '$level፣ ያልተረጋገጠ';
  }

  @override
  String get credentialChangedDone => 'ሚስጥራዊ ቁጥርዎ ተቀይሯል። ሌሎች ስልኮች ወጥተዋል።';

  @override
  String get currentCredentialWrong => 'አሁን ያለዎት ሚስጥራዊ ቁጥር ትክክል አይደለም።';

  @override
  String get currentCredential => 'አሁን ያለ ሚስጥራዊ ቁጥር';

  @override
  String get enterCurrentCredential => 'አሁን ያለዎትን ሚስጥራዊ ቁጥር ያስገቡ';

  @override
  String get repeatNewCredential => 'አዲሱን ሚስጥራዊ ቁጥር ይድገሙ';

  @override
  String get language => 'ቋንቋ';

  @override
  String get languageHint => 'የመተግበሪያውን ቋንቋ ይምረጡ';

  @override
  String get languageSystem => 'የስልኩ ቋንቋ';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageAmharic => 'አማርኛ';

  @override
  String get transferTitle => 'በራሴ ሒሳቦች መካከል ዝውውር';

  @override
  String get transferHistory => 'የዝውውር ታሪክ';

  @override
  String get fromAccount => 'ከሒሳብ';

  @override
  String get toAccount => 'ወደ ሒሳብ';

  @override
  String get amountEtb => 'መጠን (ብር)';

  @override
  String get referenceOptional => 'ማጣቀሻ (አማራጭ)';

  @override
  String get reviewTransfer => 'ዝውውሩን ገምግም';

  @override
  String get confirmTransfer => 'ዝውውሩን አረጋግጥ';

  @override
  String get changeDetails => 'ዝርዝሩን ቀይር';

  @override
  String get getNewQuote => 'አዲስ ዋጋ ጠይቅ';

  @override
  String get mobileCredential => 'የሞባይል ሚስጥራዊ ቁጥርዎ';

  @override
  String get checkStatus => 'ሁኔታውን ተመልከት';

  @override
  String get refresh => 'አድስ';

  @override
  String get done => 'ተጠናቋል';

  @override
  String get newTransferAgain => 'ሌላ ዝውውር አድርግ';

  @override
  String get viewReceipt => 'ደረሰኙን ተመልከት';

  @override
  String get transfersUnavailableTitle => 'ዝውውር አይገኝም';

  @override
  String get transfersUnavailableMessage => 'ማኅበርዎ ከመተግበሪያው ዝውውር አላነቃም።';

  @override
  String get phoneBlockedTitle => 'ከዚህ ስልክ ዝውውር አይገኝም';

  @override
  String get phoneBlockedDefault =>
      'ማኅበርዎ የዚህን ስልክ ቁልፍ አላረጋገጠም። የሒሳብ እይታዎች አሁንም ይሰራሉ።';

  @override
  String get noEligibleAccounts =>
      'ይህን ዝውውር የሚፈቅዱ ቢያንስ ሁለት ንቁ የቁጠባ ሒሳቦች ያስፈልጉዎታል።';

  @override
  String get nothingMovedYet =>
      'እስካሁን ምንም ገንዘብ አልተንቀሳቀሰም። ገንዘብ የሚንቀሳቀሰው ካረጋገጡ በኋላ ብቻ ነው።';

  @override
  String get dailyLimitLabel => 'ዕለታዊ የዝውውር ገደብ';

  @override
  String get usedTodayLabel => 'ዛሬ የተጠቀሙት';

  @override
  String get remainingTodayLabel => 'ዛሬ የቀረ';

  @override
  String get noDailyLimit => 'ማኅበርዎ ዕለታዊ የዝውውር ገደብ አላስቀመጠም።';

  @override
  String get availableLabel => 'ሊወጣ የሚችል';

  @override
  String get validUntil => 'የሚያገለግለው እስከ';

  @override
  String get expiredWord => 'ጊዜው አልፏል';

  @override
  String secondsLeft(int n) {
    return '$n ሰከንድ';
  }

  @override
  String get receiptNumberLabel => 'የደረሰኝ ቁጥር';

  @override
  String get referenceLabel => 'ማጣቀሻ';

  @override
  String get balanceAfterTransfer => 'ከዝውውሩ በኋላ ቀሪ ሒሳብ';

  @override
  String get totalDebitedLabel => 'ጠቅላላ የተቀነሰ';

  @override
  String get feeLabel => 'የአገልግሎት ክፍያ';

  @override
  String get amountWord => 'መጠን';

  @override
  String get startedLabel => 'የተጀመረው';

  @override
  String get confirmedLabel => 'የተረጋገጠው';

  @override
  String get postedLabel => 'የተመዘገበው';

  @override
  String get receiptHeading => 'ደረሰኝ';

  @override
  String get transferWord => 'ዝውውር';

  @override
  String get emptyHistoryTitle => 'እስካሁን ዝውውር የለም';

  @override
  String get emptyHistoryMessage =>
      'በራስዎ ሒሳቦች መካከል የሚያደርጓቸው ዝውውሮች፣ ማረጋገጫ የሚጠባበቁትንም ጨምሮ፣ እዚህ ይታያሉ።';

  @override
  String get reviewHeading => 'ዝውውርዎን ይመልከቱ';

  @override
  String get reviewFinalDebit => 'ከሒሳብዎ የሚቀነሰው ጠቅላላ';

  @override
  String get reviewCredited => 'መድረሻው የሚቀበለው መጠን';

  @override
  String get feeNone => 'ለዚህ ዝውውር ክፍያ የለም';

  @override
  String feeBreakdownWaived(String code) {
    return '$code (ተሰርዟል)';
  }

  @override
  String get continueToConfirm => 'ወደ ማረጋገጫ ቀጥል';

  @override
  String get reviewFirstHint =>
      'የሚቀነሰውን ጠቅላላ ይመልከቱ። ሚስጥራዊ ቁጥርዎን በሚቀጥለው ደረጃ ያስገባሉ።';

  @override
  String get quoteChargesNote =>
      'ክፍያው ማኅበርዎ አሁን በክፍያ ሠንጠረዡ መሠረት የሚያስከፍለው ነው። ከማረጋገጥዎ በፊት ከተቀየረ ዝውውሩ ውድቅ ይሆናል፤ አዲስ ዋጋም ያገኛሉ።';

  @override
  String get quoteExpiredBanner => 'የዚህ ዋጋ ጊዜ አልፏል። ምንም ገንዘብ አልተንቀሳቀሰም።';

  @override
  String get phaseStepUp => 'የዚህን ስልክ ቁልፍ በመፈተሽ ላይ…';

  @override
  String get phaseSigning => 'በዚህ ስልክ ቁልፍ በመፈረም ላይ…';

  @override
  String get phaseSubmitting => 'ወደ ማኅበርዎ በመላክ ላይ…';

  @override
  String get phaseWait => 'እባክዎ ይጠብቁ…';

  @override
  String get problemNoSource => 'ገንዘብ የሚወሰድበትን ሒሳብ ይምረጡ።';

  @override
  String get problemNoDestination => 'ገንዘብ የሚላክበትን ሒሳብ ይምረጡ።';

  @override
  String get problemSameAccount => 'ሁለት የተለያዩ ሒሳቦችን ይምረጡ።';

  @override
  String get problemBadAmount => 'ቢበዛ ሁለት የአስርዮሽ ቦታ ያለው መጠን ያስገቡ፣ ለምሳሌ 250.00።';

  @override
  String get problemZeroAmount => 'መጠኑ ከዜሮ በላይ መሆን አለበት።';

  @override
  String get problemSourceNotAllowed => 'ከዚህ ሒሳብ ገንዘብ መውሰድ አይቻልም።';

  @override
  String get problemDestinationNotAllowed => 'ወደዚህ ሒሳብ ገንዘብ መላክ አይቻልም።';

  @override
  String get problemInsufficient => 'መጠኑ ከሒሳቡ ሊወጣ ከሚችለው ቀሪ ሒሳብ በላይ ነው።';

  @override
  String get problemOverDailyLimit => 'መጠኑ ከቀረዎት ዕለታዊ የዝውውር ገደብ በላይ ነው።';

  @override
  String get problemReferenceTooLong => 'ማጣቀሻው ቢበዛ 140 ቁምፊዎች ሊኖሩት ይችላል።';

  @override
  String get statusPosted => 'ዝውውሩ ተጠናቋል';

  @override
  String get statusPendingApproval => 'ማረጋገጫን በመጠባበቅ ላይ';

  @override
  String get statusSubmitted => 'በመስራት ላይ ነው';

  @override
  String get statusFailed => 'ዝውውሩ አልተጠናቀቀም';

  @override
  String get statusRejected => 'ዝውውሩ ውድቅ ተደርጓል';

  @override
  String get statusExpired => 'የዝውውሩ ጊዜ አልፏል';

  @override
  String get statusReversed => 'ዝውውሩ ተሽሯል';

  @override
  String get statusQuoted => 'ገና አልተረጋገጠም';

  @override
  String get statusUnknown => 'ሁኔታው አይታወቅም';

  @override
  String get bodyPosted => 'ማኅበርዎ ይህንን ዝውውር መዝግቦታል።';

  @override
  String get bodyPendingApproval =>
      'ማኅበርዎ መጀመሪያ ይህን ዝውውር ማጽደቅ አለበት። እስካሁን ምንም ገንዘብ አልተንቀሳቀሰም።';

  @override
  String get bodySubmitted =>
      'ማኅበርዎ ዝውውሩን ተቀብሎ በመስራት ላይ ነው። እስካሁን እንደተመዘገበ አልተረጋገጠም።';

  @override
  String get bodyFailed => 'ማኅበርዎ ይህንን ዝውውር ማጠናቀቅ አልቻለም። ምንም ገንዘብ አልተንቀሳቀሰም።';

  @override
  String get bodyRejected => 'ማኅበርዎ ይህንን ዝውውር አላጸደቀም። ምንም ገንዘብ አልተንቀሳቀሰም።';

  @override
  String get bodyExpired => 'ዝውውሩ በጊዜው አልተረጋገጠም ወይም ተሰርዟል። ምንም ገንዘብ አልተንቀሳቀሰም።';

  @override
  String get bodyReversed => 'ይህ ዝውውር ተመዝግቦ ነበር፤ በኋላ በማኅበርዎ ተሽሯል።';

  @override
  String get bodyQuoted => 'ይህ ዝውውር አልተረጋገጠም። ምንም ገንዘብ አልተንቀሳቀሰም።';

  @override
  String get bodyUnknown =>
      'ይህ ሁኔታ መተግበሪያው የሚያውቀው አይደለም። እንዳልተጠናቀቀ ቆጥረው ማኅበርዎን ይጠይቁ።';

  @override
  String get failureInsufficient => 'ሊወጣ የሚችለው ቀሪ ሒሳብ በቂ አልነበረም።';

  @override
  String get failureRestricted => 'ከሒሳቦቹ አንዱ የታገደ ወይም የተገደበ ነው።';

  @override
  String get failureNotActive => 'ከሒሳቦቹ አንዱ ንቁ አይደለም።';

  @override
  String get failureLimit => 'በሒሳቡ ላይ ያለ ገደብ አልፏል።';

  @override
  String get failurePolicy => 'የሒሳቡ የምርት ደንቦች አይፈቅዱም።';

  @override
  String get failureDaily => 'ዕለታዊ የዝውውር ገደቡ ደርሷል።';

  @override
  String get failureCharges => 'ክፍያዎቹ ዋጋው ከተሰጠ በኋላ ተቀይረዋል። አዲስ ዋጋ ይጠይቁ።';

  @override
  String get failureQuoteOutdated => 'ዋጋው ክፍያዎቹን አልገለጸም። አዲስ ዋጋ ይጠይቁ።';

  @override
  String get rejectionApprovalExpired => 'የማረጋገጫ ጥያቄው ጊዜው አልፎበታል።';

  @override
  String get rejectionApprovalCancelled => 'የማረጋገጫ ጥያቄው ተሰርዟል።';

  @override
  String get flowQuoteMismatch =>
      'የማኅበሩ ምላሽ ከጠየቁት ዝውውር ጋር አልተመሳሰለም፤ ስለዚህ ምንም አልተፈረመም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get flowCredentialRejected =>
      'ማረጋገጫው አልተቀበለም። የሞባይል ሚስጥራዊ ቁጥርዎን ይፈትሹና እንደገና ይሞክሩ። ምንም ገንዘብ አልተንቀሳቀሰም።';

  @override
  String get flowExpired =>
      'የዚህ ዋጋ ጊዜ አልፏል። ምንም ገንዘብ አልተንቀሳቀሰም። ለመቀጠል አዲስ ዋጋ ይጠይቁ።';

  @override
  String get flowSignFailed => 'ይህ ስልክ በቁልፉ መፈረም አልቻለም። ምንም ገንዘብ አልተንቀሳቀሰም።';

  @override
  String get flowUnknownOutcome =>
      'በዚህ ዝውውር ላይ ምን እንደተፈጠረ ማረጋገጥ አልቻልንም። ሁኔታው እስኪታወቅ ድረስ ምንም እንደገና አይላክም። ከታች ሁኔታውን ይመልከቱ።';

  @override
  String get flowStatusFailed =>
      'ሁኔታው አሁን ማንበብ አልተቻለም። ትንሽ ቆይተው እንደገና ይሞክሩ። ሁኔታውን እስኪያዩ ድረስ ዝውውሩን እንደገና አይጀምሩ።';

  @override
  String get flowSessionEnded =>
      'ውጤቱ ሳይታወቅ ክፍለ ጊዜዎ አብቅቷል። ገብተው የዝውውር ታሪክን ይክፈቱና ምን እንደተፈጠረ ይመልከቱ። እስኪያረጋግጡ ድረስ ዝውውሩን አይድገሙ።';

  @override
  String get flowNotSubmitted =>
      'ይህ ዝውውር አልተላከም፤ ምንም ገንዘብ አልተንቀሳቀሰም። ዋጋው እስካለ ድረስ እንደገና ማረጋገጥ ይችላሉ።';

  @override
  String get unknownOutcomeTitle => 'ይህ ዝውውር መሳካቱን እርግጠኛ አይደለንም';

  @override
  String get memberStatusActive => 'ንቁ';

  @override
  String get memberStatusSuspended => 'የታገደ';

  @override
  String get memberStatusExited => 'የወጡ';

  @override
  String get memberStatusDeceased => 'ሕይወታቸው ያለፈ';

  @override
  String get memberStatusPending => 'በመጠባበቅ ላይ';

  @override
  String get memberStatusDormant => 'እንቅስቃሴ የሌለው';
}
