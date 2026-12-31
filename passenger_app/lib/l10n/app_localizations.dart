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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Debre Markos Bajaj'**
  String get appTitle;

  /// No description provided for @whereToGo.
  ///
  /// In en, this message translates to:
  /// **'Where do you want to go?'**
  String get whereToGo;

  /// No description provided for @requestRide.
  ///
  /// In en, this message translates to:
  /// **'Request Ride'**
  String get requestRide;

  /// No description provided for @requestDelivery.
  ///
  /// In en, this message translates to:
  /// **'Request Delivery'**
  String get requestDelivery;

  /// No description provided for @fare.
  ///
  /// In en, this message translates to:
  /// **'Fare'**
  String get fare;

  /// No description provided for @distance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get distance;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @fareAdjustmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Fare adjustment'**
  String get fareAdjustmentTitle;

  /// No description provided for @fareAdjustmentReason.
  ///
  /// In en, this message translates to:
  /// **'Actual trip distance and duration differed by more than 15%.'**
  String get fareAdjustmentReason;

  /// No description provided for @originalFareLabel.
  ///
  /// In en, this message translates to:
  /// **'Original fare'**
  String get originalFareLabel;

  /// No description provided for @proposedFareLabel.
  ///
  /// In en, this message translates to:
  /// **'Proposed fare'**
  String get proposedFareLabel;

  /// No description provided for @differenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get differenceLabel;

  /// No description provided for @decideLater.
  ///
  /// In en, this message translates to:
  /// **'Decide later'**
  String get decideLater;

  /// No description provided for @keepOriginalFare.
  ///
  /// In en, this message translates to:
  /// **'Keep original fare'**
  String get keepOriginalFare;

  /// No description provided for @acceptAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Accept adjustment'**
  String get acceptAdjustment;

  /// No description provided for @walletCreditLabel.
  ///
  /// In en, this message translates to:
  /// **'Wallet credit applied'**
  String get walletCreditLabel;

  /// No description provided for @amountDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount due after wallet credit'**
  String get amountDueLabel;

  /// No description provided for @manualDigitalPaymentNotice.
  ///
  /// In en, this message translates to:
  /// **'This app does not process Telebirr or CBE Birr payments. Pay the driver directly, then confirm only after completing the transfer.'**
  String get manualDigitalPaymentNotice;

  /// No description provided for @cashPaymentInstruction.
  ///
  /// In en, this message translates to:
  /// **'Give the cash amount shown to the driver. Confirm only after the driver receives it.'**
  String get cashPaymentInstruction;

  /// No description provided for @digitalPaymentInstruction.
  ///
  /// In en, this message translates to:
  /// **'This app does not process digital payments. Transfer the amount shown directly to the driver, then confirm only after completing the transfer.'**
  String get digitalPaymentInstruction;

  /// No description provided for @confirmCashReceived.
  ///
  /// In en, this message translates to:
  /// **'I gave the cash to the driver'**
  String get confirmCashReceived;

  /// No description provided for @confirmTransferCompleted.
  ///
  /// In en, this message translates to:
  /// **'I completed the transfer'**
  String get confirmTransferCompleted;

  /// No description provided for @unsupportedPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'This payment method is not available. Contact support before proceeding.'**
  String get unsupportedPaymentMethod;

  /// No description provided for @tripPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip payment'**
  String get tripPaymentTitle;

  String get tripChatTitle;
  String get retry;
  String get noMessages;
  String get tripParticipant;
  String get quickReplyHere;
  String get quickReplyFiveMinutes;
  String get messageHint;
  String get couldNotSendMessage;
  String get tripHistoryTitle;
  String get clearFilters;
  String get filters;
  String get anyDate;
  String get dateRange;
  String get clearDateRange;
  String get allTrips;
  String get rides;
  String get deliveries;
  String get allStatuses;
  String get completed;
  String get cancelled;
  String get allPayments;
  String get cash;
  String get anyDriverRating;
  String get fourPlusStars;
  String get threePlusStars;
  String get twoPlusStars;
  String get noTripsMatchFilters;
  String get pickup;
  String get dropoff;
  String get tripType;
  String get paymentMethod;
  String get walletCredit;
  String get status;
  String get date;
  String get retryLoad;
  String get invalidTripHistory;
  String get from;
  String get to;
  String get whereTo;
  String get selectDestination;
  String get deliveryPin;
  String get recipientPhoneHint;
  String get itemNoteHint;
  String get totalDistance;
  String get estimatedTime;
  String get fareFee;
  String get paymentMethodLabel;
  String get bookForNow;
  String get scheduledFor;
  String get schedule;
  String get reportLostItem;
  String get itemCategory;
  String get itemDescription;
  String get lostItemSubmitted;
  String get phoneItem;
  String get bagItem;
  String get documentItem;
  String get otherItem;
  String get lostItemPrivacyNote;
  String get change;
  String get findDriver;
  String get searchingDrivers;
  String get locationUnavailable;
  String get fetchingLocation;
  String get chooseFuturePickup;
  String get favoriteLocations;
  String get noFavorites;
  String get saveFavorite;
  String get nickname;
  String get nicknameExamples;
  String get save;
  String get removeFavorite;
  String get saveDestination;
  String get selectDestinationFirst;
  String get enterNickname;
  String get couldNotLoadFavorites;
  String get invalidFavoritesResponse;
  String get couldNotSaveLocation;
  String get couldNotRemoveLocation;
  String get savedLocation;
  String get referFriend;
  String get inviteFriends;
  String get yourReferralCode;
  String get copyReferralCode;
  String get referralCodeCopied;
  String get successfulReferrals;
  String get walletBalance;
  String get referralWalletInfo;
  String get referralRewardsEarned;
  String get recentWalletActivity;
  String get walletCreditEntry;
  String get referralCodePrompt;
  String get promoCodeHint;
  String get promoDiscountApplied;
  String get loyaltyRewards;
  String get loyaltyEarnedThisMonth;
  String get loyaltyProgramDisabled;
  String get couldNotLoadLoyalty;
  String get applyCode;
  String get referralCodeApplied;
  String get couldNotLoadReferral;
  String get couldNotApplyReferral;
  String get telebirr;
  String get cbeBirr;
  String get nearestToMe;
  String get bajajStands;
  String get allPlaces;
  String get healthPlaces;
  String get marketsHotels;
  String get residentialAreas;
  String get schoolsUniversity;
  String get religiousPlaces;
  String get governmentOffices;
  String get monuments;
  String get away;
  String get setDropoffLocation;
  String get pickupAddress;
  String get destinationAddress;
  String get setBidAmount;
  String get bidMustBetween;
  String get setBid;
  String get bidLabel;
  String get ok;
  String get choosePickupAndDestination;
  String get tripCancelled;
  String get fareAdjustmentIncomplete;
  String get fareAdjustmentCouldNotBeSaved;
  String get updatedFareNotReturned;
  String get couldNotConfirmFareAdjustment;
  String get close;
  String get language;
  String get account;
  String get history;
  String get emergencySos;
  String get emergencyServicesAvailable;
  String get cityPolice;
  String get hospitalAmbulance;
  String get fireDisaster;
  String get trafficDepartment;
  String get call;
  String get bajajTariffs;
  String get baseFare;
  String get distanceRate;
  String get timeRate;
  String get minimumFare;
  String get acceptedPaymentMethods;
  String get cannotInitiateCall;
  String get dialerError;
  String get about;
  String get logout;
  String get logoutConfirm;
  String get developedBy;
  String get appDevelopedBy;
  String get contactAdminForReports;
  String get profileTitle;
  String get shortNumber;
  String get landlineNumber;
  String get ambulanceNumber;
  String get officeNumber;
  String get emergencyNumber;
  String get myLocationTitle;
  String get tripRequestFailed;
  String get recipientPinLabel;
  String get driverArriving;
  String get driverOnTheWay;
  String get driverHasArrived;
  String get tripInProgress;
  String get driverIsComing;
  String get dropOffLocationStatus;
  String get selectDestinationPrompt;
  String get gettingDirections;
  String get gettingPlaceDetails;
  String get cancelTripFailed;
  String get paymentConfirmationFailed;
  String get defaultDestinationName;
  String get defaultLocationName;
  String get chatLabel;
  String get blockedAccountMessage;
  String get okAction;
  String get verificationTitle;
  String get enterOtpCode;
  String get didNotReceiveCode;
  String get resendCode;
  String get fillMissingInfo;
  String get continueWithGoogle;
  String get continueWithApple;
  String get messagingConsent;
  String get enterMobileNumber;
  String get orSeparator;
  String get continueAction;
  String get appleSignInUnavailable;
  String get profileSetup;
  String get enterFullName;
  String get enterEmailAddress;
  String get enterPhoneNumber;
  String get carpoolOptInTitle;
  String get carpoolOptInDescription;
  String get carpoolProposalTitle;
  String get carpoolProposalMessage;
  String get carpoolAccept;
  String get carpoolDecline;
  String get carpoolWaitingConsent;
  String get carpoolSearchingDriver;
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
      'that was used.');
}
