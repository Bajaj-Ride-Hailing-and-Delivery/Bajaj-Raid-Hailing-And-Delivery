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
  /// **'Debre Markos Driver'**
  String get appTitle;

  /// No description provided for @goOnline.
  ///
  /// In en, this message translates to:
  /// **'Go Online'**
  String get goOnline;

  /// No description provided for @goOffline.
  ///
  /// In en, this message translates to:
  /// **'Go Offline'**
  String get goOffline;

  /// No description provided for @acceptTrip.
  ///
  /// In en, this message translates to:
  /// **'Accept Trip'**
  String get acceptTrip;

  /// No description provided for @earnings.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get earnings;

  /// No description provided for @tripHistory.
  ///
  /// In en, this message translates to:
  /// **'Trip History'**
  String get tripHistory;

  /// No description provided for @pleaseWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait...'**
  String get pleaseWait;

  /// No description provided for @deliveryRequest.
  ///
  /// In en, this message translates to:
  /// **'DELIVERY REQUEST'**
  String get deliveryRequest;

  /// No description provided for @passengerRide.
  ///
  /// In en, this message translates to:
  /// **'PASSENGER RIDE'**
  String get passengerRide;

  /// No description provided for @item.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get item;

  /// No description provided for @recipient.
  ///
  /// In en, this message translates to:
  /// **'Recipient'**
  String get recipient;

  /// No description provided for @estimatedFare.
  ///
  /// In en, this message translates to:
  /// **'Estimated fare'**
  String get estimatedFare;

  /// No description provided for @bidAmount.
  ///
  /// In en, this message translates to:
  /// **'Bid amount'**
  String get bidAmount;

  /// No description provided for @noBid.
  ///
  /// In en, this message translates to:
  /// **'No bid'**
  String get noBid;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get paymentMethod;

  /// No description provided for @cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// No description provided for @telebirr.
  ///
  /// In en, this message translates to:
  /// **'Telebirr'**
  String get telebirr;

  /// No description provided for @cbeBirr.
  ///
  /// In en, this message translates to:
  /// **'CBE Birr'**
  String get cbeBirr;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'DECLINE'**
  String get decline;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'ACCEPT'**
  String get accept;

  /// No description provided for @tripUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Trip is no longer available.'**
  String get tripUnavailable;

  /// No description provided for @tripIdMissing.
  ///
  /// In en, this message translates to:
  /// **'This request has no trip ID and cannot be accepted.'**
  String get tripIdMissing;
  String get tripChatTitle;
  String get retry;
  String get noMessages;
  String get tripParticipant;
  String get quickReplyHere;
  String get quickReplyFiveMinutes;
  String get messageHint;
  String get couldNotSendMessage;
  String get vehicleMaintenance;
  String get maintenanceIntro;
  String get notRecorded;
  String get lastOilChange;
  String get inspectionExpiry;
  String get insuranceRenewal;
  String get reminderBeforeExpiry;
  String get reminderBeforeRenewal;
  String get couldNotLoadMaintenance;
  String get couldNotSaveDate;
  String get maintenanceDateUpdated;
  String get goOnlineNow;
  String get goOfflineNow;
  String get goOnlineDescription;
  String get goOfflineDescription;
  String get back;
  String get confirm;
  String get couldNotUpdateDriverStatus;
  String get onlineStatus;
  String get offlineStatus;
  String get myTaxi;
  String get arrived;
  String get startTrip;
  String get endTrip;
  String get recenterGps;
  String get homeTab;
  String get tripsTab;
  String get profileTab;
  String get myCompletedTrips;
  String get reportLostItem;
  String get itemCategory;
  String get itemDescription;
  String get lostItemSubmitted;
  String get phoneItem;
  String get bagItem;
  String get documentItem;
  String get otherItem;
  String get lostItemPrivacyNote;
  String get noTripRecords;
  String get pickup;
  String get destination;
  String get couldNotLoadEarnings;
  String get earningsRequestFailed;
  String get earningsResponseInvalid;
  String get earningsResponseIncomplete;
  String get tripsLabel;
  String get walletBalance;
  String get lifetimeEarnings;
  String get completedTrips;
  String get averageFare;
  String get today;
  String get lastSevenDays;
  String get lastThirtyDays;
  String get earningsByPaymentMethod;
  String get peakHourEarnings;
  String get weeklyIncentive;
  String get weeklyIncentiveNotActive;
  String get weeklyIncentiveEarned;
  String get settingsTitle;
  String get preferences;
  String get dispatchNavigation;
  String get aboutApplication;
  String get selectLanguage;
  String get amharicDefault;
  String get englishUS;
  String get audioAlerts;
  String get playAlertSound;
  String get vibration;
  String get vibrateIncomingBooking;
  String get mapTheme;
  String get chooseMapStyle;
  String get standardMap;
  String get nightMode;
  String get retroMap;
  String get clearMapCache;
  String get clearMapCacheInfo;
  String get cacheCleared;
  String get driverVersion;
  String get officialMunicipalDeployment;
  String get eastGojjamAssociation;
  String get yourProfile;
  String get settings;
  String get helpCenter;
  String get deliveryPinPrompt;
  String get fourDigitPinError;
  String get pinVerificationFailed;
  String get confirmHandover;
  String get waitPlease;
  String get tripCouldNotComplete;
  String get callPassenger;
  String get chatWithPassenger;
  String get logout;
  String get cancelAction;
  String get tripStatusNotUpdated;
  String get tripIdMissingShort;
  String get deliveryPin;
  String get helpAndSupport;
  String get municipalSupportLine;
  String get authorityHotline;
  String get callDispatch;
  String get policeCall;
  String get frequentlyAskedQuestions;
  String get receiveBookingsQuestion;
  String get receiveBookingsAnswer;
  String get fareCalculationQuestion;
  String get fareCalculationAnswer;
  String get deliveryTripsQuestion;
  String get deliveryTripsAnswer;
  String get paymentSettlementQuestion;
  String get paymentSettlementAnswer;
  String get officeLocationQuestion;
  String get officeLocationAnswer;
  String get basicInfoTitle;
  String get yourBasicInfo;
  String get closeAction;
  String get addProfilePhoto;
  String get firstNameField;
  String get lastNameField;
  String get emailField;
  String get addressField;
  String get phoneNumberField;
  String get dateOfBirthField;
  String get firstNameRequired;
  String get lastNameRequired;
  String get validEmailRequired;
  String get validAddressRequired;
  String get phoneNumberInvalid;
  String get done;
  String get kebeleIdTitle;
  String get kebeleIdFront;
  String get kebeleIdBack;
  String get kebeleIdNumber;
  String get kebeleIdExample;
  String get idNumberRequired;
  String get validIdNumber;
  String get drivingLicenseTitle;
  String get licenseFrontLabel;
  String get licenseBackLabel;
  String get licenseNumberField;
  String get licenseFormatExample;
  String get licenseNumberRequired;
  String get licenseNumberInvalid;
  String get vehicleInfoTitle;
  String get carVehicle;
  String get bikeVehicle;
  String get autoVehicle;
  String get brandField;
  String get colorField;
  String get productionYearField;
  String get numberPlateField;
  String get brandRequired;
  String get colorRequired;
  String get productionYearRequired;
  String get numberPlateRequired;
  String get selfieWithIdTitle;
  String get selfieWithIdInstructions;
  String get enterKebeleDetails;
  String get takeSelfieWithId;
  String get drivingLicenseInfoTitle;
  String get enterDrivingLicenseDetails;
  String get enterVehicleDetails;
  String get accountCreated;
  String get registrationTerms;
  String get profileUpdating;
  String get waitFetchingRecord;
  String get registrationTitle;
  String get addPhoto;
  String get vehiclePictureTitle;
  String get vehiclePictureInstructions;
  String get registrationCertificateTitle;
  String get uploadRegistrationCertificate;
  String get vehicleCertificateFront;
  String get vehicleCertificateBack;
  String get dataUpdated;
  String get updateAction;
  String get myLocation;
  String get gpsMeasurementUnavailable;
  String get fareRecalculationFailed;
  String get bookedFareFallback;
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
  String get continueAction;
  String get passwordField;
  String get vehicleModelField;
  String get vehicleColorField;
  String get vehicleNumberField;
  String get chooseImage;
  String get signUpAction;
  String get loginAction;
  String get loginAsDriver;
  String get registerPrompt;
  String get alreadyHaveAccountLogin;
  String get chooseImageFirst;
  String get nameMinimumLength;
  String get phoneMinimumLength;
  String get passwordMinimumLength;
  String get vehicleModelRequired;
  String get vehicleColorRequired;
  String get vehicleNumberRequired;
  String get allowingLogin;
  String get registeringAccount;
  String get driverRecordMissing;
  String get defaultLocationName;
  String get carpoolSharedRide;
  String get carpoolOtherPickup;
  String get carpoolOtherDropoff;
  String get carpoolPartnerName;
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
