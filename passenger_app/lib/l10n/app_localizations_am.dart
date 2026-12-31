// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

  @override
  String get appTitle => 'ደብረ ማርቆስ ባጃጅ';

  @override
  String get whereToGo => 'ወዴት መሄድ ይፈልጋሉ?';

  @override
  String get requestRide => 'ጉዞ ይጠይቁ';

  @override
  String get requestDelivery => 'እቃ ማድረሻ ይጠይቁ';

  @override
  String get fare => 'ክፍያ';

  @override
  String get distance => 'ርቀት';

  @override
  String get duration => 'ጊዜ';

  @override
  String get cancel => 'ይቅር';

  @override
  String get fareAdjustmentTitle => 'የጉዞ ክፍያ ማስተካከያ';

  @override
  String get fareAdjustmentReason =>
      'በእውነተኛው የጉዞ ርቀት ወይም ጊዜ ከግምቱ ከ15% በላይ ልዩነት ታይቷል።';

  @override
  String get originalFareLabel => 'የመጀመሪያ ክፍያ';

  @override
  String get proposedFareLabel => 'የቀረበ ክፍያ';

  @override
  String get differenceLabel => 'ልዩነት';

  @override
  String get decideLater => 'በኋላ ይወስኑ';

  @override
  String get keepOriginalFare => 'የመጀመሪያውን ክፍያ ይጠብቁ';

  @override
  String get acceptAdjustment => 'ማስተካከያውን ተቀበል';

  @override
  String get walletCreditLabel => 'ከቦርሳ የተቀነሰ ክሬዲት';

  @override
  String get amountDueLabel => 'ከክሬዲት ቅናሽ በኋላ የሚከፈል';

  @override
  String get manualDigitalPaymentNotice =>
      'ይህ መተግበሪያ የቴሌብር ወይም CBE ብር ክፍያን አያስኬድም። በቀጥታ ለሹፌሩ ይክፈሉ፤ ዝውውሩን ከጨረሱ በኋላ ብቻ ያረጋግጡ።';

  @override
  String get cashPaymentInstruction =>
      'የሚታየውን ገንዘብ ለሹፌሩ ይስጡ። ሹፌሩ ከተቀበለው በኋላ ብቻ ያረጋግጡ።';

  @override
  String get digitalPaymentInstruction =>
      'ይህ መተግበሪያ ዲጂታል ክፍያን አያስኬድም። የሚታየውን ገንዘብ በቀጥታ ለሹፌሩ ያስተላልፉ፤ ዝውውሩን ከጨረሱ በኋላ ብቻ ያረጋግጡ።';

  @override
  String get confirmCashReceived => 'ጥሬ ገንዘቡን ለሹፌሩ ሰጥቻለሁ';

  @override
  String get confirmTransferCompleted => 'ዝውውሩን ጨርሻለሁ';

  @override
  String get unsupportedPaymentMethod =>
      'ይህ የክፍያ ዘዴ አይገኝም። ከመቀጠልዎ በፊት ድጋፍን ያነጋግሩ።';

  @override
  String get tripPaymentTitle => 'የጉዞ ክፍያ';

  @override
  String get tripChatTitle => 'የጉዞ ውይይት';
  @override
  String get retry => 'እንደገና ይሞክሩ';
  @override
  String get noMessages => 'እስካሁን መልዕክት የለም።';
  @override
  String get tripParticipant => 'የጉዞ ተሳታፊ';
  @override
  String get quickReplyHere => 'እዚህ ነኝ';
  @override
  String get quickReplyFiveMinutes => 'በ5 ደቂቃ ውስጥ እደርሳለሁ';
  @override
  String get messageHint => 'መልዕክት';
  @override
  String get couldNotSendMessage => 'ይህን መልዕክት መላክ አልተቻለም።';
  @override
  String get tripHistoryTitle => 'የጉዞዎቼ ታሪክ';
  @override
  String get clearFilters => 'ማጣሪያዎችን አጽዳ';
  @override
  String get filters => 'ማጣሪያዎች';
  @override
  String get anyDate => 'ማንኛውም ቀን';
  @override
  String get dateRange => 'የቀን ክልል';
  @override
  String get clearDateRange => 'የቀን ክልሉን አጽዳ';
  @override
  String get allTrips => 'ሁሉም ጉዞዎች';
  @override
  String get rides => 'የተሳፋሪ ጉዞዎች';
  @override
  String get deliveries => 'የማድረሻ ጉዞዎች';
  @override
  String get allStatuses => 'ሁሉም ሁኔታዎች';
  @override
  String get completed => 'ተጠናቋል';
  @override
  String get cancelled => 'ተሰርዟል';
  @override
  String get allPayments => 'ሁሉም ክፍያዎች';
  @override
  String get cash => 'ጥሬ ገንዘብ';
  @override
  String get anyDriverRating => 'ማንኛውም የሹፌር ደረጃ';
  @override
  String get fourPlusStars => '4 ኮከብ እና ከዚያ በላይ';
  @override
  String get threePlusStars => '3 ኮከብ እና ከዚያ በላይ';
  @override
  String get twoPlusStars => '2 ኮከብ እና ከዚያ በላይ';
  @override
  String get noTripsMatchFilters => 'ከተመረጡት ማጣሪያዎች ጋር የሚዛመድ ጉዞ የለም።';
  @override
  String get pickup => 'መነሻ';
  @override
  String get dropoff => 'መድረሻ';
  @override
  String get tripType => 'የጉዞ አይነት';
  @override
  String get paymentMethod => 'የክፍያ ዘዴ';
  @override
  String get walletCredit => 'የቦርሳ ክሬዲት';
  @override
  String get status => 'ሁኔታ';
  @override
  String get date => 'ቀን';
  @override
  String get retryLoad => 'የጉዞ ታሪክን መጫን አልተቻለም።';
  @override
  String get invalidTripHistory => 'የጉዞ ታሪኩ ምላሽ ትክክል አይደለም።';
  @override
  String get from => 'ከ';
  @override
  String get to => 'ወደ';
  @override
  String get whereTo => 'ወዴት መሄድ ይፈልጋሉ?';
  @override
  String get selectDestination => 'መድረሻ ይምረጡ';
  @override
  String get deliveryPin => 'የማድረሻ ማረጋገጫ ፒን';
  @override
  String get recipientPhoneHint => 'የተቀባይ ስልክ';
  @override
  String get itemNoteHint => 'የዕቃ ማስታወሻ';
  @override
  String get totalDistance => 'ጠቅላላ ርቀት';
  @override
  String get estimatedTime => 'የተገመተ ጊዜ';
  @override
  String get fareFee => 'የጉዞ ክፍያ';
  @override
  String get paymentMethodLabel => 'የክፍያ ዘዴ';
  @override
  String get bookForNow => 'አሁን ይያዙ';
  @override
  String get scheduledFor => 'የተያዘው';
  @override
  String get schedule => 'ጊዜ ይያዙ';
  @override
  String get reportLostItem => 'የጠፋ እቃ ሪፖርት ያድርጉ';
  @override
  String get itemCategory => 'የእቃው አይነት';
  @override
  String get itemDescription => 'እቃውን ይግለጹ';
  @override
  String get lostItemSubmitted => 'ሪፖርቱ ለድጋፍ ተልኳል';
  @override
  String get phoneItem => 'ስልክ';
  @override
  String get bagItem => 'ቦርሳ';
  @override
  String get documentItem => 'ሰነድ';
  @override
  String get otherItem => 'ሌላ';
  @override
  String get lostItemPrivacyNote =>
      'ድጋፍ ቡድኑ ግንኙነቱን ያስተባብራል። ስልክ ቁጥር ወይም የግል የመገናኛ መረጃ አያካትቱ።';
  @override
  String get change => 'ቀይር';
  @override
  String get findDriver => 'ሹፌር ፈልግ';
  @override
  String get searchingDrivers => 'በአቅራቢያ ያሉ ሹፌሮችን በመፈለግ ላይ...';
  @override
  String get locationUnavailable => 'አካባቢው አልተገኘም';
  @override
  String get fetchingLocation => 'የአሁኑን አካባቢ በመፈለግ ላይ...';
  @override
  String get chooseFuturePickup => 'ወደፊት የሚሆን የመነሻ ሰዓት ይምረጡ።';
  @override
  String get favoriteLocations => 'ተወዳጅ አካባቢዎች';
  @override
  String get noFavorites => 'እስካሁን ተወዳጅ አካባቢ አልተቀመጠም።';
  @override
  String get saveFavorite => 'ተወዳጅ አካባቢ ያስቀምጡ';
  @override
  String get nickname => 'ቅጽል ስም';
  @override
  String get nicknameExamples => 'ቤት፣ ስራ፣ ትምህርት ቤት';
  @override
  String get save => 'አስቀምጥ';
  @override
  String get removeFavorite => 'ተወዳጁን አስወግድ';
  @override
  String get saveDestination => 'የአሁኑን መድረሻ አስቀምጥ';
  @override
  String get selectDestinationFirst => 'ከማስቀመጥዎ በፊት መድረሻ ይምረጡ።';
  @override
  String get enterNickname => 'ለዚህ አካባቢ ቅጽል ስም ያስገቡ።';
  @override
  String get couldNotLoadFavorites => 'ተወዳጅ አካባቢዎችን መጫን አልተቻለም።';
  @override
  String get invalidFavoritesResponse => 'የተወዳጅ አካባቢዎች ምላሽ ትክክል አይደለም።';
  @override
  String get couldNotSaveLocation => 'ይህን አካባቢ ማስቀመጥ አልተቻለም።';
  @override
  String get couldNotRemoveLocation => 'ይህን አካባቢ ማስወገድ አልተቻለም።';
  @override
  String get savedLocation => 'የተቀመጠ አካባቢ';
  @override
  String get referFriend => 'ጓደኛ ይጋብዙ';
  @override
  String get inviteFriends => 'ጓደኞችዎን አገልግሎቱን እንዲሞክሩ ይጋብዙ።';
  @override
  String get yourReferralCode => 'የእርስዎ ሪፈራል ኮድ';
  @override
  String get copyReferralCode => 'ሪፈራል ኮዱን ቅዳ';
  @override
  String get referralCodeCopied => 'ሪፈራል ኮዱ ተቀድቷል።';
  @override
  String get successfulReferrals => 'የተሳኩ ግብዣዎች';
  @override
  String get walletBalance => 'የቦርሳ ቀሪ ሂሳብ';
  @override
  String get referralWalletInfo =>
      'የሪፈራል ክሬዲት ለወደፊት የጉዞ ክፍያዎች በራስ-ሰር ይቀነሳል። እንደ ጥሬ ገንዘብ ማውጣት አይቻልም።';
  @override
  String get referralRewardsEarned => 'የተገኙ የሪፈራል ሽልማቶች';
  @override
  String get recentWalletActivity => 'የቅርብ ጊዜ የቦርሳ እንቅስቃሴ';
  @override
  String get walletCreditEntry => 'የቦርሳ ክሬዲት';
  @override
  String get referralCodePrompt => 'የሪፈራል ኮድ አለዎት?';
  @override
  String get promoCodeHint => 'የቅናሽ ኮድ (አማራጭ)';
  @override
  String get promoDiscountApplied => 'የቅናሽ ኮድ ቅናሽ ተተግብሯል';
  @override
  String get loyaltyRewards => 'የተሳፋሪ ታማኝነት ሽልማት';
  @override
  String get loyaltyEarnedThisMonth => 'በዚህ ወር የተገኘ';
  @override
  String get loyaltyProgramDisabled => 'የታማኝነት ሽልማቶች አሁን አልተነቃቁም።';
  @override
  String get couldNotLoadLoyalty => 'የታማኝነት ሽልማት ዝርዝሮችን መጫን አልተቻለም።';
  @override
  String get applyCode => 'ኮዱን ተግብር';
  @override
  String get referralCodeApplied => 'የሪፈራል ኮዱ ተተግብሯል።';
  @override
  String get couldNotLoadReferral => 'የሪፈራል ዝርዝሮችን መጫን አልተቻለም።';
  @override
  String get couldNotApplyReferral => 'ይህን የሪፈራል ኮድ መተግበር አልተቻለም።';
  @override
  String get telebirr => 'ቴሌብር';
  @override
  String get cbeBirr => 'CBE ብር';
  @override
  String get nearestToMe => 'በአቅራቢያዬ';
  @override
  String get bajajStands => 'የባጃጅ ተራዎች';
  @override
  String get allPlaces => 'ሁሉም ቦታዎች';
  @override
  String get healthPlaces => 'ጤና ተቋማት';
  @override
  String get marketsHotels => 'ገበያዎችና ሆቴሎች';
  @override
  String get residentialAreas => 'የመኖሪያ አካባቢዎች';
  @override
  String get schoolsUniversity => 'ትምህርት ቤቶችና ዩኒቨርሲቲ';
  @override
  String get religiousPlaces => 'ቤተ ክርስቲያናትና መስጊዶች';
  @override
  String get governmentOffices => 'የመንግስት ቢሮዎች';
  @override
  String get monuments => 'ሐውልቶች';
  @override
  String get away => 'ርቀት';
  @override
  String get setDropoffLocation => 'የመድረሻ ቦታ ይምረጡ';
  @override
  String get pickupAddress => 'የመነሻ አድራሻ';
  @override
  String get destinationAddress => 'የመድረሻ አድራሻ';
  @override
  String get setBidAmount => 'የጨረታ መጠን ያስገቡ';
  @override
  String get bidMustBetween => 'ጨረታው በዚህ ክልል መሆን አለበት';
  @override
  String get setBid => 'ጨረታ አስገባ';
  @override
  String get bidLabel => 'ጨረታ';
  @override
  String get ok => 'እሺ';
  @override
  String get choosePickupAndDestination => 'መጀመሪያ የመነሻና መድረሻ ቦታ ይምረጡ።';
  @override
  String get tripCancelled => 'ጉዞው ተሰርዟል።';
  @override
  String get fareAdjustmentIncomplete => 'የክፍያ ማስተካከያ ዝርዝሮች ያልተሟሉ ናቸው።';
  @override
  String get fareAdjustmentCouldNotBeSaved => 'የክፍያ ማስተካከያውን ማስቀመጥ አልተቻለም።';
  @override
  String get updatedFareNotReturned => 'የተዘመነው ክፍያ አልተመለሰም።';
  @override
  String get couldNotConfirmFareAdjustment => 'የክፍያ ማስተካከያውን ማረጋገጥ አልተቻለም፦';
  @override
  String get close => 'ዝጋ';
  @override
  String get language => 'ቋንቋ';
  @override
  String get account => 'መለያ';
  @override
  String get history => 'የጉዞ ታሪክ';
  @override
  String get emergencySos => 'የአደጋ ጊዜ ጥሪ';
  @override
  String get emergencyServicesAvailable =>
      'የደብረ ማርቆስ የአደጋ ጊዜ አገልግሎቶች 24/7 ይገኛሉ፦';
  @override
  String get cityPolice => 'የከተማ ፖሊስ';
  @override
  String get hospitalAmbulance => 'የሪፈራል ሆስፒታል አምቡላንስ';
  @override
  String get fireDisaster => 'የእሳትና አደጋ ምላሽ';
  @override
  String get trafficDepartment => 'የትራፊክ መምሪያ';
  @override
  String get call => 'ይደውሉ';
  @override
  String get bajajTariffs => 'የባጃጅ ታሪፍ መረጃ';
  @override
  String get baseFare => 'መነሻ ዋጋ';
  @override
  String get distanceRate => 'የርቀት ዋጋ';
  @override
  String get timeRate => 'የጊዜ ዋጋ';
  @override
  String get minimumFare => 'ዝቅተኛ ክፍያ';
  @override
  String get acceptedPaymentMethods => 'ክፍያ፦ ጥሬ ገንዘብ ወይም ቴሌብር';
  @override
  String get cannotInitiateCall => 'ወደዚህ ቁጥር መደወል አልተቻለም፦';
  @override
  String get dialerError => 'የስልክ መተግበሪያውን መክፈት አልተቻለም፦';
  @override
  String get about => 'ስለ መተግበሪያው';
  @override
  String get logout => 'ውጣ';
  @override
  String get logoutConfirm => 'ከመለያዎ መውጣት ይፈልጋሉ?';
  @override
  String get developedBy => 'በዚህ የተዘጋጀ';
  @override
  String get appDevelopedBy => 'ይህን መተግበሪያ GulzarSoft አዘጋጅቶታል።';
  @override
  String get contactAdminForReports =>
      'በአገልግሎቱ ላይ ለሚኖር ችግር በ gulzarsoft@gmail.com ያነጋግሩ።';
  @override
  String get profileTitle => 'የእኔ መገለጫ';
  @override
  String get shortNumber => 'አጭር ቁጥር';
  @override
  String get landlineNumber => 'የቢሮ ስልክ';
  @override
  String get ambulanceNumber => 'አምቡላንስ';
  @override
  String get officeNumber => 'ቢሮ';
  @override
  String get emergencyNumber => 'የአደጋ ጊዜ';
  @override
  String get myLocationTitle => 'የእኔ አካባቢ';
  @override
  String get tripRequestFailed => 'የጉዞ ጥያቄውን መፍጠር አልተቻለም።';
  @override
  String get recipientPinLabel => 'የተቀባይ ፒን';
  @override
  String get driverArriving => 'ሹፌሩ እየደረሰ ነው';
  @override
  String get driverOnTheWay => 'ሹፌሩ በመንገድ ላይ ነው';
  @override
  String get driverHasArrived => 'ሹፌሩ ደርሷል';
  @override
  String get tripInProgress => 'ጉዞው በሂደት ላይ ነው';
  @override
  String get driverIsComing => 'ሹፌሩ እየመጣ ነው';
  @override
  String get dropOffLocationStatus => 'የመድረሻ ቦታ';
  @override
  String get selectDestinationPrompt => 'እባክዎ የመድረሻ ቦታ ይምረጡ';
  @override
  String get gettingDirections => 'አቅጣጫ በማግኘት ላይ...';
  @override
  String get gettingPlaceDetails => 'የቦታ ዝርዝሮችን በማግኘት ላይ...';
  @override
  String get cancelTripFailed => 'ጉዞውን መሰረዝ አልተቻለም።';
  @override
  String get paymentConfirmationFailed => 'ክፍያውን ማረጋገጥ አልተቻለም።';
  @override
  String get defaultDestinationName => 'የደብረ ማርቆስ መድረሻ';
  @override
  String get defaultLocationName => 'ደብረ ማርቆስ፣ ኢትዮጵያ';
  @override
  String get chatLabel => 'ውይይት';
  @override
  String get blockedAccountMessage =>
      'በአስተዳዳሪው መለያዎ ታግዷል።\nለተጨማሪ መረጃ gulzarsoft@gmail.com ያነጋግሩ።';
  @override
  String get okAction => 'እሺ';
  @override
  String get verificationTitle => 'ማረጋገጫ';
  @override
  String get enterOtpCode => 'ወደ ስልክዎ የተላከውን የኦቲፒ ኮድ ያስገቡ';
  @override
  String get didNotReceiveCode => 'ምንም ኮድ አልደረሰዎትም?';
  @override
  String get resendCode => 'እንደገና ላክ';
  @override
  String get fillMissingInfo => 'የተቀረውን መረጃ ይሙሉ!';
  @override
  String get continueWithGoogle => 'በGoogle ይቀጥሉ';
  @override
  String get continueWithApple => 'በApple ይቀጥሉ';
  @override
  String get messagingConsent =>
      'ከዚህ በኋላ በደብረ ማርቆስ ስማርት ሜትር ታክሲ የሚላኩ ስልክ፣ ዋትስአፕ ወይም ኤስኤምኤስ መልእክቶች ለመቀበል ፈቃድ ይሰጣሉ።';
  @override
  String get enterMobileNumber => 'የሞባይል ስልክ ቁጥርዎን ያስገቡ';
  @override
  String get orSeparator => 'ወይም';
  @override
  String get continueAction => 'ቀጥል';
  @override
  String get appleSignInUnavailable => 'Apple መግቢያ በiOS መሳሪያዎች ላይ ብቻ ይገኛል።';
  @override
  String get profileSetup => 'የመገለጫ ማዋቀር';
  @override
  String get enterFullName => 'ሙሉ ስምዎን ያስገቡ';
  @override
  String get enterEmailAddress => 'ኢሜይል አድራሻዎን ያስገቡ';
  @override
  String get enterPhoneNumber => 'ስልክ ቁጥርዎን ያስገቡ';

  @override
  String get carpoolOptInTitle => 'ጉዞዬን እጋራ';

  @override
  String get carpoolOptInDescription =>
      'የሌላ ተሳፋሪ መነሻና መድረሻ በ1 ኪ.ሜ ውስጥ እና የመነሻ ጊዜው በ15 ደቂቃ ውስጥ ከሆነ ይገናኛሉ። ክፍያዎ አይቀንስም።';

  @override
  String get carpoolProposalTitle => 'ይህን ጉዞ ማጋራት ይፈልጋሉ?';

  @override
  String get carpoolProposalMessage =>
      'የሌላ ተሳፋሪ መነሻና መድረሻ በአቅራቢያ ነው። ሁለቱም ተሳፋሪዎች መስማማት አለባቸው፤ ክፍያዎ አይቀንስም።';

  @override
  String get carpoolAccept => 'የጋራ ጉዞን ተቀበል';

  @override
  String get carpoolDecline => 'በብቻዬ እቀጥል';

  @override
  String get carpoolWaitingConsent => 'ሌላው ተሳፋሪ ጉዞውን እስኪያጋራ በመጠባበቅ ላይ።';

  @override
  String get carpoolSearchingDriver =>
      'ሁለቱም ተሳፋሪዎች ተስማምተዋል። ለጋራ ጉዞዎ ሹፌር በመፈለግ ላይ ነን።';
}
