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

  /// No description provided for @tripChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip chat'**
  String get tripChatTitle;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @noMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet.'**
  String get noMessages;

  /// No description provided for @tripParticipant.
  ///
  /// In en, this message translates to:
  /// **'Trip participant'**
  String get tripParticipant;

  /// No description provided for @quickReplyHere.
  ///
  /// In en, this message translates to:
  /// **'I am here'**
  String get quickReplyHere;

  /// No description provided for @quickReplyFiveMinutes.
  ///
  /// In en, this message translates to:
  /// **'5 minutes away'**
  String get quickReplyFiveMinutes;

  /// No description provided for @messageHint.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageHint;

  /// No description provided for @couldNotSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Could not send this message.'**
  String get couldNotSendMessage;

  /// No description provided for @vehicleMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Vehicle maintenance'**
  String get vehicleMaintenance;

  /// No description provided for @maintenanceIntro.
  ///
  /// In en, this message translates to:
  /// **'Keep vehicle records current. Oil-change reminders are sent after 90 days; follow your vehicle manual for the correct service interval. Inspection and insurance reminders are sent 7 days before expiry.'**
  String get maintenanceIntro;

  /// No description provided for @notRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get notRecorded;

  /// No description provided for @lastOilChange.
  ///
  /// In en, this message translates to:
  /// **'Last oil change'**
  String get lastOilChange;

  /// No description provided for @inspectionExpiry.
  ///
  /// In en, this message translates to:
  /// **'Vehicle inspection expiry'**
  String get inspectionExpiry;

  /// No description provided for @insuranceRenewal.
  ///
  /// In en, this message translates to:
  /// **'Insurance renewal date'**
  String get insuranceRenewal;

  /// No description provided for @reminderBeforeExpiry.
  ///
  /// In en, this message translates to:
  /// **'Reminder: 7 days before expiry'**
  String get reminderBeforeExpiry;

  /// No description provided for @reminderBeforeRenewal.
  ///
  /// In en, this message translates to:
  /// **'Reminder: 7 days before renewal'**
  String get reminderBeforeRenewal;

  /// No description provided for @couldNotLoadMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Could not load your driver maintenance details.'**
  String get couldNotLoadMaintenance;

  /// No description provided for @couldNotSaveDate.
  ///
  /// In en, this message translates to:
  /// **'Could not save the date.'**
  String get couldNotSaveDate;

  /// No description provided for @maintenanceDateUpdated.
  ///
  /// In en, this message translates to:
  /// **'Maintenance date updated.'**
  String get maintenanceDateUpdated;

  /// No description provided for @goOnlineNow.
  ///
  /// In en, this message translates to:
  /// **'GO ONLINE NOW'**
  String get goOnlineNow;

  /// No description provided for @goOfflineNow.
  ///
  /// In en, this message translates to:
  /// **'GO OFFLINE NOW'**
  String get goOfflineNow;

  /// No description provided for @goOnlineDescription.
  ///
  /// In en, this message translates to:
  /// **'You are about to go online and become available to receive trip requests.'**
  String get goOnlineDescription;

  /// No description provided for @goOfflineDescription.
  ///
  /// In en, this message translates to:
  /// **'You are about to go offline and stop receiving new trip requests.'**
  String get goOfflineDescription;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'BACK'**
  String get back;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'CONFIRM'**
  String get confirm;

  /// No description provided for @couldNotUpdateDriverStatus.
  ///
  /// In en, this message translates to:
  /// **'Could not update driver status.'**
  String get couldNotUpdateDriverStatus;

  /// No description provided for @onlineStatus.
  ///
  /// In en, this message translates to:
  /// **'Taxi online'**
  String get onlineStatus;

  /// No description provided for @offlineStatus.
  ///
  /// In en, this message translates to:
  /// **'Taxi offline'**
  String get offlineStatus;

  /// No description provided for @myTaxi.
  ///
  /// In en, this message translates to:
  /// **'My taxi'**
  String get myTaxi;

  /// No description provided for @arrived.
  ///
  /// In en, this message translates to:
  /// **'ARRIVED'**
  String get arrived;

  /// No description provided for @startTrip.
  ///
  /// In en, this message translates to:
  /// **'START TRIP'**
  String get startTrip;

  /// No description provided for @endTrip.
  ///
  /// In en, this message translates to:
  /// **'END TRIP'**
  String get endTrip;

  /// No description provided for @recenterGps.
  ///
  /// In en, this message translates to:
  /// **'Re-center GPS'**
  String get recenterGps;

  /// No description provided for @homeTab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTab;

  /// No description provided for @tripsTab.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get tripsTab;

  /// No description provided for @profileTab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTab;

  /// No description provided for @myCompletedTrips.
  ///
  /// In en, this message translates to:
  /// **'My completed trips'**
  String get myCompletedTrips;

  /// No description provided for @noTripRecords.
  ///
  /// In en, this message translates to:
  /// **'No trip records found.'**
  String get noTripRecords;

  /// No description provided for @pickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickup;

  /// No description provided for @destination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destination;

  /// No description provided for @couldNotLoadEarnings.
  ///
  /// In en, this message translates to:
  /// **'Could not load earnings.'**
  String get couldNotLoadEarnings;

  /// No description provided for @earningsRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Earnings request failed.'**
  String get earningsRequestFailed;

  /// No description provided for @earningsResponseInvalid.
  ///
  /// In en, this message translates to:
  /// **'The earnings response is invalid.'**
  String get earningsResponseInvalid;

  /// No description provided for @earningsResponseIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The earnings response is incomplete.'**
  String get earningsResponseIncomplete;

  /// No description provided for @tripsLabel.
  ///
  /// In en, this message translates to:
  /// **'trips'**
  String get tripsLabel;

  /// No description provided for @walletBalance.
  ///
  /// In en, this message translates to:
  /// **'Wallet balance'**
  String get walletBalance;

  /// No description provided for @lifetimeEarnings.
  ///
  /// In en, this message translates to:
  /// **'Lifetime earnings'**
  String get lifetimeEarnings;

  /// No description provided for @completedTrips.
  ///
  /// In en, this message translates to:
  /// **'Completed trips'**
  String get completedTrips;

  /// No description provided for @averageFare.
  ///
  /// In en, this message translates to:
  /// **'Average fare'**
  String get averageFare;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @lastSevenDays.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get lastSevenDays;

  /// No description provided for @lastThirtyDays.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get lastThirtyDays;

  /// No description provided for @earningsByPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Earnings by payment method'**
  String get earningsByPaymentMethod;

  /// No description provided for @peakHourEarnings.
  ///
  /// In en, this message translates to:
  /// **'Peak-hour earnings'**
  String get peakHourEarnings;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @dispatchNavigation.
  ///
  /// In en, this message translates to:
  /// **'Dispatch and navigation'**
  String get dispatchNavigation;

  /// No description provided for @aboutApplication.
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get aboutApplication;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select language'**
  String get selectLanguage;

  /// No description provided for @amharicDefault.
  ///
  /// In en, this message translates to:
  /// **'Amharic (default)'**
  String get amharicDefault;

  /// No description provided for @englishUS.
  ///
  /// In en, this message translates to:
  /// **'English (US)'**
  String get englishUS;

  /// No description provided for @audioAlerts.
  ///
  /// In en, this message translates to:
  /// **'Audio alerts'**
  String get audioAlerts;

  /// No description provided for @playAlertSound.
  ///
  /// In en, this message translates to:
  /// **'Play a sound for new trip requests'**
  String get playAlertSound;

  /// No description provided for @vibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get vibration;

  /// No description provided for @vibrateIncomingBooking.
  ///
  /// In en, this message translates to:
  /// **'Vibrate for incoming trip requests'**
  String get vibrateIncomingBooking;

  /// No description provided for @mapTheme.
  ///
  /// In en, this message translates to:
  /// **'Map theme'**
  String get mapTheme;

  /// No description provided for @chooseMapStyle.
  ///
  /// In en, this message translates to:
  /// **'Choose map style'**
  String get chooseMapStyle;

  /// No description provided for @standardMap.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get standardMap;

  /// No description provided for @nightMode.
  ///
  /// In en, this message translates to:
  /// **'Night mode'**
  String get nightMode;

  /// No description provided for @retroMap.
  ///
  /// In en, this message translates to:
  /// **'Retro municipal map'**
  String get retroMap;

  /// No description provided for @clearMapCache.
  ///
  /// In en, this message translates to:
  /// **'Clear map cache'**
  String get clearMapCache;

  /// No description provided for @clearMapCacheInfo.
  ///
  /// In en, this message translates to:
  /// **'Free temporary routing files and memory'**
  String get clearMapCacheInfo;

  /// No description provided for @cacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Map cache cleared.'**
  String get cacheCleared;

  /// No description provided for @driverVersion.
  ///
  /// In en, this message translates to:
  /// **'Driver app version 1.0.0'**
  String get driverVersion;

  /// No description provided for @officialMunicipalDeployment.
  ///
  /// In en, this message translates to:
  /// **'Official municipal transit service'**
  String get officialMunicipalDeployment;

  /// No description provided for @eastGojjamAssociation.
  ///
  /// In en, this message translates to:
  /// **'East Gojjam Transport Association'**
  String get eastGojjamAssociation;

  /// No description provided for @yourProfile.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get yourProfile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @helpCenter.
  ///
  /// In en, this message translates to:
  /// **'Help center'**
  String get helpCenter;

  /// No description provided for @deliveryPinPrompt.
  ///
  /// In en, this message translates to:
  /// **'Please ask the recipient for their 4-digit security PIN before completing handover:'**
  String get deliveryPinPrompt;

  /// No description provided for @fourDigitPinError.
  ///
  /// In en, this message translates to:
  /// **'Enter the recipient\'s four-digit PIN.'**
  String get fourDigitPinError;

  /// No description provided for @pinVerificationFailed.
  ///
  /// In en, this message translates to:
  /// **'PIN verification failed.'**
  String get pinVerificationFailed;

  /// No description provided for @confirmHandover.
  ///
  /// In en, this message translates to:
  /// **'CONFIRM HANDOVER'**
  String get confirmHandover;

  /// No description provided for @waitPlease.
  ///
  /// In en, this message translates to:
  /// **'Please wait...'**
  String get waitPlease;

  /// No description provided for @tripCouldNotComplete.
  ///
  /// In en, this message translates to:
  /// **'Trip could not be completed.'**
  String get tripCouldNotComplete;

  /// No description provided for @callPassenger.
  ///
  /// In en, this message translates to:
  /// **'Call passenger'**
  String get callPassenger;

  /// No description provided for @chatWithPassenger.
  ///
  /// In en, this message translates to:
  /// **'Chat with passenger'**
  String get chatWithPassenger;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @tripStatusNotUpdated.
  ///
  /// In en, this message translates to:
  /// **'Trip status could not be updated.'**
  String get tripStatusNotUpdated;

  /// No description provided for @tripIdMissingShort.
  ///
  /// In en, this message translates to:
  /// **'Trip ID is missing.'**
  String get tripIdMissingShort;

  /// No description provided for @deliveryPin.
  ///
  /// In en, this message translates to:
  /// **'Delivery handover PIN'**
  String get deliveryPin;

  /// No description provided for @helpAndSupport.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get helpAndSupport;

  /// No description provided for @municipalSupportLine.
  ///
  /// In en, this message translates to:
  /// **'Municipal support line'**
  String get municipalSupportLine;

  /// No description provided for @authorityHotline.
  ///
  /// In en, this message translates to:
  /// **'Debre Markos City Bajaj and Taxi Transport Authority hotline:'**
  String get authorityHotline;

  /// No description provided for @callDispatch.
  ///
  /// In en, this message translates to:
  /// **'Call dispatch'**
  String get callDispatch;

  /// No description provided for @policeCall.
  ///
  /// In en, this message translates to:
  /// **'Police (991)'**
  String get policeCall;

  /// No description provided for @frequentlyAskedQuestions.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions'**
  String get frequentlyAskedQuestions;

  /// No description provided for @receiveBookingsQuestion.
  ///
  /// In en, this message translates to:
  /// **'How do I receive ride bookings?'**
  String get receiveBookingsQuestion;

  /// No description provided for @receiveBookingsAnswer.
  ///
  /// In en, this message translates to:
  /// **'1. Tap “GO ONLINE NOW” at the top of the map.\n2. Keep your phone sound on. An alert will play when a passenger books, and the pickup landmark will appear.\n3. Tap “ACCEPT” within 20 seconds to confirm the trip.'**
  String get receiveBookingsAnswer;

  /// No description provided for @fareCalculationQuestion.
  ///
  /// In en, this message translates to:
  /// **'How is the Bajaj fare calculated?'**
  String get fareCalculationQuestion;

  /// No description provided for @fareCalculationAnswer.
  ///
  /// In en, this message translates to:
  /// **'Debre Markos municipal standard tariff:\n• Base pickup fare: 25.00 ETB\n• Distance rate: 15.00 ETB per kilometer\n• Duration rate: 1.00 ETB per minute\n• Minimum fare: 30.00 ETB\nPassengers may submit an upfront bid within the allowed range; it appears on your screen.'**
  String get fareCalculationAnswer;

  /// No description provided for @deliveryTripsQuestion.
  ///
  /// In en, this message translates to:
  /// **'How do package delivery trips work?'**
  String get deliveryTripsQuestion;

  /// No description provided for @deliveryTripsAnswer.
  ///
  /// In en, this message translates to:
  /// **'The passenger gives the recipient a secret 4-digit Delivery PIN. At the recipient’s location, ask for the PIN and enter it in the app before confirming handover.'**
  String get deliveryTripsAnswer;

  /// No description provided for @paymentSettlementQuestion.
  ///
  /// In en, this message translates to:
  /// **'How are earnings and payments recorded?'**
  String get paymentSettlementQuestion;

  /// No description provided for @paymentSettlementAnswer.
  ///
  /// In en, this message translates to:
  /// **'Passengers pay the driver directly in cash or by Telebirr/CBE Birr outside the app. After receiving payment, confirm it in the app to record the trip payment. The app does not verify external transfers.'**
  String get paymentSettlementAnswer;

  /// No description provided for @officeLocationQuestion.
  ///
  /// In en, this message translates to:
  /// **'Office location'**
  String get officeLocationQuestion;

  /// No description provided for @officeLocationAnswer.
  ///
  /// In en, this message translates to:
  /// **'East Gojjam Transport Office, Shewa Ber Market Terminal, Kebele 02, Debre Markos, Ethiopia.'**
  String get officeLocationAnswer;

  /// No description provided for @basicInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Basic information'**
  String get basicInfoTitle;

  /// No description provided for @yourBasicInfo.
  ///
  /// In en, this message translates to:
  /// **'Your basic information'**
  String get yourBasicInfo;

  /// No description provided for @closeAction.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeAction;

  /// No description provided for @addProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a profile photo'**
  String get addProfilePhoto;

  /// No description provided for @firstNameField.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstNameField;

  /// No description provided for @lastNameField.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get lastNameField;

  /// No description provided for @emailField.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailField;

  /// No description provided for @addressField.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressField;

  /// No description provided for @phoneNumberField.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumberField;

  /// No description provided for @dateOfBirthField.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get dateOfBirthField;

  /// No description provided for @firstNameRequired.
  ///
  /// In en, this message translates to:
  /// **'First name is required.'**
  String get firstNameRequired;

  /// No description provided for @lastNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Last name is required.'**
  String get lastNameRequired;

  /// No description provided for @validEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get validEmailRequired;

  /// No description provided for @validAddressRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid address.'**
  String get validAddressRequired;

  /// No description provided for @phoneNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Phone number is not valid.'**
  String get phoneNumberInvalid;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @kebeleIdTitle.
  ///
  /// In en, this message translates to:
  /// **'Kebele or national ID'**
  String get kebeleIdTitle;

  /// No description provided for @kebeleIdFront.
  ///
  /// In en, this message translates to:
  /// **'Kebele / National ID (front side)'**
  String get kebeleIdFront;

  /// No description provided for @kebeleIdBack.
  ///
  /// In en, this message translates to:
  /// **'Kebele / National ID (back side)'**
  String get kebeleIdBack;

  /// No description provided for @kebeleIdNumber.
  ///
  /// In en, this message translates to:
  /// **'Kebele ID / National ID number'**
  String get kebeleIdNumber;

  /// No description provided for @kebeleIdExample.
  ///
  /// In en, this message translates to:
  /// **'Example: DM-0492 or 12345678'**
  String get kebeleIdExample;

  /// No description provided for @idNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'ID number is required.'**
  String get idNumberRequired;

  /// No description provided for @validIdNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid ID number with at least 4 characters.'**
  String get validIdNumber;

  /// No description provided for @drivingLicenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Driving license'**
  String get drivingLicenseTitle;

  /// No description provided for @licenseFrontLabel.
  ///
  /// In en, this message translates to:
  /// **'License (front side; capture, then crop)'**
  String get licenseFrontLabel;

  /// No description provided for @licenseBackLabel.
  ///
  /// In en, this message translates to:
  /// **'License (back side; capture, then crop)'**
  String get licenseBackLabel;

  /// No description provided for @licenseNumberField.
  ///
  /// In en, this message translates to:
  /// **'License number'**
  String get licenseNumberField;

  /// No description provided for @licenseFormatExample.
  ///
  /// In en, this message translates to:
  /// **'Format: ST-24-7174'**
  String get licenseFormatExample;

  /// No description provided for @licenseNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'License number is required.'**
  String get licenseNumberRequired;

  /// No description provided for @licenseNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid license number in the required format.'**
  String get licenseNumberInvalid;

  /// No description provided for @vehicleInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle information'**
  String get vehicleInfoTitle;

  /// No description provided for @carVehicle.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get carVehicle;

  /// No description provided for @bikeVehicle.
  ///
  /// In en, this message translates to:
  /// **'Motorcycle'**
  String get bikeVehicle;

  /// No description provided for @autoVehicle.
  ///
  /// In en, this message translates to:
  /// **'Auto rickshaw'**
  String get autoVehicle;

  /// No description provided for @futureVehicleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Future work - this vehicle type is not available now. Choose Bajaj.'**
  String get futureVehicleUnavailable;

  /// No description provided for @brandField.
  ///
  /// In en, this message translates to:
  /// **'Brand name'**
  String get brandField;

  /// No description provided for @colorField.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get colorField;

  /// No description provided for @productionYearField.
  ///
  /// In en, this message translates to:
  /// **'Production year'**
  String get productionYearField;

  /// No description provided for @numberPlateField.
  ///
  /// In en, this message translates to:
  /// **'Number plate'**
  String get numberPlateField;

  /// No description provided for @brandRequired.
  ///
  /// In en, this message translates to:
  /// **'Brand name is required.'**
  String get brandRequired;

  /// No description provided for @colorRequired.
  ///
  /// In en, this message translates to:
  /// **'Color is required.'**
  String get colorRequired;

  /// No description provided for @productionYearRequired.
  ///
  /// In en, this message translates to:
  /// **'Production year is required.'**
  String get productionYearRequired;

  /// No description provided for @numberPlateRequired.
  ///
  /// In en, this message translates to:
  /// **'Number plate is required.'**
  String get numberPlateRequired;

  /// No description provided for @selfieWithIdTitle.
  ///
  /// In en, this message translates to:
  /// **'Selfie with Kebele ID'**
  String get selfieWithIdTitle;

  /// No description provided for @selfieWithIdInstructions.
  ///
  /// In en, this message translates to:
  /// **'Take a clear photo while holding your Kebele ID.'**
  String get selfieWithIdInstructions;

  /// No description provided for @enterKebeleDetails.
  ///
  /// In en, this message translates to:
  /// **'Enter Kebele / National ID details and photos'**
  String get enterKebeleDetails;

  /// No description provided for @takeSelfieWithId.
  ///
  /// In en, this message translates to:
  /// **'Take a photo holding your Kebele ID'**
  String get takeSelfieWithId;

  /// No description provided for @drivingLicenseInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Driving license information'**
  String get drivingLicenseInfoTitle;

  /// No description provided for @enterDrivingLicenseDetails.
  ///
  /// In en, this message translates to:
  /// **'Enter your driving license number and photos'**
  String get enterDrivingLicenseDetails;

  /// No description provided for @enterVehicleDetails.
  ///
  /// In en, this message translates to:
  /// **'Enter vehicle details and photos'**
  String get enterVehicleDetails;

  /// No description provided for @accountCreated.
  ///
  /// In en, this message translates to:
  /// **'Your account was created successfully.'**
  String get accountCreated;

  /// No description provided for @registrationTerms.
  ///
  /// In en, this message translates to:
  /// **'By submitting, you agree to the Terms and Conditions and Privacy Policy.'**
  String get registrationTerms;

  /// No description provided for @profileUpdating.
  ///
  /// In en, this message translates to:
  /// **'Profile update'**
  String get profileUpdating;

  /// No description provided for @waitFetchingRecord.
  ///
  /// In en, this message translates to:
  /// **'Loading your information...'**
  String get waitFetchingRecord;

  /// No description provided for @registrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Driver registration'**
  String get registrationTitle;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get addPhoto;

  /// No description provided for @vehiclePictureTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle picture'**
  String get vehiclePictureTitle;

  /// No description provided for @vehiclePictureInstructions.
  ///
  /// In en, this message translates to:
  /// **'Add a clear photo of your vehicle.'**
  String get vehiclePictureInstructions;

  /// No description provided for @registrationCertificateTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle registration certificate'**
  String get registrationCertificateTitle;

  /// No description provided for @uploadRegistrationCertificate.
  ///
  /// In en, this message translates to:
  /// **'Upload photos of the vehicle registration certificate'**
  String get uploadRegistrationCertificate;

  /// No description provided for @vehicleCertificateFront.
  ///
  /// In en, this message translates to:
  /// **'Vehicle certificate (front side)'**
  String get vehicleCertificateFront;

  /// No description provided for @vehicleCertificateBack.
  ///
  /// In en, this message translates to:
  /// **'Vehicle certificate (back side)'**
  String get vehicleCertificateBack;

  /// No description provided for @dataUpdated.
  ///
  /// In en, this message translates to:
  /// **'Your information was updated.'**
  String get dataUpdated;

  /// No description provided for @updateAction.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateAction;

  /// No description provided for @blockedAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'You are currently blocked by the administrator.\nPlease contact gulzarsoft@gmail.com for more information.'**
  String get blockedAccountMessage;

  /// No description provided for @okAction.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get okAction;

  /// No description provided for @verificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get verificationTitle;

  /// No description provided for @enterOtpCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the OTP code sent to your phone number'**
  String get enterOtpCode;

  /// No description provided for @didNotReceiveCode.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive any code?'**
  String get didNotReceiveCode;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get resendCode;

  /// No description provided for @fillMissingInfo.
  ///
  /// In en, this message translates to:
  /// **'Fill your missing information!'**
  String get fillMissingInfo;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// No description provided for @messagingConsent.
  ///
  /// In en, this message translates to:
  /// **'By proceeding, you consent to receive calls, WhatsApp or SMS messages, including automated messages, from Debre Markos Smart Meter Taxi.'**
  String get messagingConsent;

  /// No description provided for @bookedFareFallback.
  ///
  /// In en, this message translates to:
  /// **'The booked fare will be used unless the server has already stored a proposal.'**
  String get bookedFareFallback;

  /// No description provided for @gpsMeasurementUnavailable.
  ///
  /// In en, this message translates to:
  /// **'GPS measurements were unavailable; the booked fare will remain unchanged.'**
  String get gpsMeasurementUnavailable;

  /// No description provided for @fareRecalculationFailed.
  ///
  /// In en, this message translates to:
  /// **'Fare recalculation failed.'**
  String get fareRecalculationFailed;

  /// No description provided for @enterMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number'**
  String get enterMobileNumber;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @passwordField.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordField;

  /// No description provided for @vehicleModelField.
  ///
  /// In en, this message translates to:
  /// **'Vehicle model'**
  String get vehicleModelField;

  /// No description provided for @vehicleColorField.
  ///
  /// In en, this message translates to:
  /// **'Vehicle color'**
  String get vehicleColorField;

  /// No description provided for @vehicleNumberField.
  ///
  /// In en, this message translates to:
  /// **'Vehicle plate number'**
  String get vehicleNumberField;

  /// No description provided for @chooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get chooseImage;

  /// No description provided for @signUpAction.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get signUpAction;

  /// No description provided for @loginAction.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginAction;

  /// No description provided for @loginAsDriver.
  ///
  /// In en, this message translates to:
  /// **'Log in as a driver'**
  String get loginAsDriver;

  /// No description provided for @registerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Register here'**
  String get registerPrompt;

  /// No description provided for @alreadyHaveAccountLogin.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in here'**
  String get alreadyHaveAccountLogin;

  /// No description provided for @chooseImageFirst.
  ///
  /// In en, this message translates to:
  /// **'Please choose an image first.'**
  String get chooseImageFirst;

  /// No description provided for @nameMinimumLength.
  ///
  /// In en, this message translates to:
  /// **'Name must be at least 4 characters.'**
  String get nameMinimumLength;

  /// No description provided for @phoneMinimumLength.
  ///
  /// In en, this message translates to:
  /// **'Phone number must be at least 8 characters.'**
  String get phoneMinimumLength;

  /// No description provided for @passwordMinimumLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get passwordMinimumLength;

  /// No description provided for @vehicleModelRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your vehicle model.'**
  String get vehicleModelRequired;

  /// No description provided for @vehicleColorRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your vehicle color.'**
  String get vehicleColorRequired;

  /// No description provided for @vehicleNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your vehicle plate number.'**
  String get vehicleNumberRequired;

  /// No description provided for @allowingLogin.
  ///
  /// In en, this message translates to:
  /// **'Signing in...'**
  String get allowingLogin;

  /// No description provided for @registeringAccount.
  ///
  /// In en, this message translates to:
  /// **'Creating your account...'**
  String get registeringAccount;

  /// No description provided for @driverRecordMissing.
  ///
  /// In en, this message translates to:
  /// **'Driver record was not found.'**
  String get driverRecordMissing;

  /// No description provided for @defaultLocationName.
  ///
  /// In en, this message translates to:
  /// **'Debre Markos'**
  String get defaultLocationName;

  /// No description provided for @carpoolSharedRide.
  ///
  /// In en, this message translates to:
  /// **'Shared ride'**
  String get carpoolSharedRide;

  /// No description provided for @carpoolOtherPickup.
  ///
  /// In en, this message translates to:
  /// **'Second passenger pickup'**
  String get carpoolOtherPickup;

  /// No description provided for @carpoolOtherDropoff.
  ///
  /// In en, this message translates to:
  /// **'Second passenger drop-off'**
  String get carpoolOtherDropoff;

  /// No description provided for @carpoolPartnerName.
  ///
  /// In en, this message translates to:
  /// **'Second passenger'**
  String get carpoolPartnerName;

  /// No description provided for @reportLostItem.
  ///
  /// In en, this message translates to:
  /// **'Report a lost item'**
  String get reportLostItem;

  /// No description provided for @itemCategory.
  ///
  /// In en, this message translates to:
  /// **'Item category'**
  String get itemCategory;

  /// No description provided for @itemDescription.
  ///
  /// In en, this message translates to:
  /// **'Describe the item'**
  String get itemDescription;

  /// No description provided for @lostItemSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Report sent to support'**
  String get lostItemSubmitted;

  /// No description provided for @phoneItem.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneItem;

  /// No description provided for @bagItem.
  ///
  /// In en, this message translates to:
  /// **'Bag'**
  String get bagItem;

  /// No description provided for @documentItem.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get documentItem;

  /// No description provided for @otherItem.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get otherItem;

  /// No description provided for @lostItemPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Support will help coordinate. Do not include phone numbers or private contact details.'**
  String get lostItemPrivacyNote;

  /// No description provided for @myLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get myLocation;

  /// No description provided for @weeklyIncentive.
  ///
  /// In en, this message translates to:
  /// **'Weekly trip incentive'**
  String get weeklyIncentive;

  /// No description provided for @weeklyIncentiveNotActive.
  ///
  /// In en, this message translates to:
  /// **'No weekly incentive is active.'**
  String get weeklyIncentiveNotActive;

  /// No description provided for @weeklyIncentiveEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get weeklyIncentiveEarned;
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
