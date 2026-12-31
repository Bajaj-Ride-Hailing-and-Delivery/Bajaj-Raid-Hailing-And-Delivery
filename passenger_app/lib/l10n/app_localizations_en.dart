// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Debre Markos Bajaj';

  @override
  String get whereToGo => 'Where do you want to go?';

  @override
  String get requestRide => 'Request Ride';

  @override
  String get requestDelivery => 'Request Delivery';

  @override
  String get fare => 'Fare';

  @override
  String get distance => 'Distance';

  @override
  String get duration => 'Duration';

  @override
  String get cancel => 'Cancel';

  @override
  String get fareAdjustmentTitle => 'Fare adjustment';

  @override
  String get fareAdjustmentReason =>
      'Actual trip distance and duration differed by more than 15%.';

  @override
  String get originalFareLabel => 'Original fare';

  @override
  String get proposedFareLabel => 'Proposed fare';

  @override
  String get differenceLabel => 'Difference';

  @override
  String get decideLater => 'Decide later';

  @override
  String get keepOriginalFare => 'Keep original fare';

  @override
  String get acceptAdjustment => 'Accept adjustment';

  @override
  String get walletCreditLabel => 'Wallet credit applied';

  @override
  String get amountDueLabel => 'Amount due after wallet credit';

  @override
  String get manualDigitalPaymentNotice =>
      'This app does not process Telebirr or CBE Birr payments. Pay the driver directly, then confirm only after completing the transfer.';

  @override
  String get cashPaymentInstruction =>
      'Give the cash amount shown to the driver. Confirm only after the driver receives it.';

  @override
  String get digitalPaymentInstruction =>
      'This app does not process digital payments. Transfer the amount shown directly to the driver, then confirm only after completing the transfer.';

  @override
  String get confirmCashReceived => 'I gave the cash to the driver';

  @override
  String get confirmTransferCompleted => 'I completed the transfer';

  @override
  String get unsupportedPaymentMethod =>
      'This payment method is not available. Contact support before proceeding.';

  @override
  String get tripPaymentTitle => 'Trip payment';

  @override
  String get tripChatTitle => 'Trip chat';
  @override
  String get retry => 'Retry';
  @override
  String get noMessages => 'No messages yet.';
  @override
  String get tripParticipant => 'Trip participant';
  @override
  String get quickReplyHere => 'I am here';
  @override
  String get quickReplyFiveMinutes => '5 minutes away';
  @override
  String get messageHint => 'Message';
  @override
  String get couldNotSendMessage => 'Could not send this message.';
  @override
  String get tripHistoryTitle => 'My trips history';
  @override
  String get clearFilters => 'Clear filters';
  @override
  String get filters => 'Filters';
  @override
  String get anyDate => 'Any date';
  @override
  String get dateRange => 'Date range';
  @override
  String get clearDateRange => 'Clear date range';
  @override
  String get allTrips => 'All trips';
  @override
  String get rides => 'Rides';
  @override
  String get deliveries => 'Deliveries';
  @override
  String get allStatuses => 'All statuses';
  @override
  String get completed => 'Completed';
  @override
  String get cancelled => 'Cancelled';
  @override
  String get allPayments => 'All payments';
  @override
  String get cash => 'Cash';
  @override
  String get anyDriverRating => 'Any driver rating';
  @override
  String get fourPlusStars => '4+ stars';
  @override
  String get threePlusStars => '3+ stars';
  @override
  String get twoPlusStars => '2+ stars';
  @override
  String get noTripsMatchFilters => 'No trips match the selected filters.';
  @override
  String get pickup => 'Pickup';
  @override
  String get dropoff => 'Drop-off';
  @override
  String get tripType => 'Trip type';
  @override
  String get paymentMethod => 'Payment method';
  @override
  String get walletCredit => 'Wallet credit';
  @override
  String get status => 'Status';
  @override
  String get date => 'Date';
  @override
  String get retryLoad => 'Could not load trip history.';
  @override
  String get invalidTripHistory => 'The trip history response was invalid.';
  @override
  String get from => 'From';
  @override
  String get to => 'To';
  @override
  String get whereTo => 'Where would you like to go?';
  @override
  String get selectDestination => 'Select destination';
  @override
  String get deliveryPin => 'Delivery handover PIN';
  @override
  String get recipientPhoneHint => 'Recipient phone';
  @override
  String get itemNoteHint => 'Item note';
  @override
  String get totalDistance => 'Total distance';
  @override
  String get estimatedTime => 'Estimated time';
  @override
  String get fareFee => 'Fare';
  @override
  String get paymentMethodLabel => 'Payment method';
  @override
  String get bookForNow => 'Book for now';
  @override
  String get scheduledFor => 'Scheduled';
  @override
  String get schedule => 'Schedule';
  @override
  String get reportLostItem => 'Report a lost item';
  @override
  String get itemCategory => 'Item category';
  @override
  String get itemDescription => 'Describe the item';
  @override
  String get lostItemSubmitted => 'Report sent to support';
  @override
  String get phoneItem => 'Phone';
  @override
  String get bagItem => 'Bag';
  @override
  String get documentItem => 'Document';
  @override
  String get otherItem => 'Other';
  @override
  String get lostItemPrivacyNote =>
      'Support will help coordinate. Do not include phone numbers or private contact details.';
  @override
  String get change => 'Change';
  @override
  String get findDriver => 'Find driver';
  @override
  String get searchingDrivers => 'Searching for nearby drivers...';
  @override
  String get locationUnavailable => 'Location not available';
  @override
  String get fetchingLocation => 'Fetching your current location...';
  @override
  String get chooseFuturePickup => 'Choose a future pickup time.';
  @override
  String get favoriteLocations => 'Favorite locations';
  @override
  String get noFavorites => 'No favorite locations saved yet.';
  @override
  String get saveFavorite => 'Save favorite location';
  @override
  String get nickname => 'Nickname';
  @override
  String get nicknameExamples => 'Home, Work, School';
  @override
  String get save => 'Save';
  @override
  String get removeFavorite => 'Remove favorite';
  @override
  String get saveDestination => 'Save current destination';
  @override
  String get selectDestinationFirst => 'Select a destination before saving it.';
  @override
  String get enterNickname => 'Enter a nickname for this location.';
  @override
  String get couldNotLoadFavorites => 'Could not load favorite locations.';
  @override
  String get invalidFavoritesResponse =>
      'The favorite locations response was invalid.';
  @override
  String get couldNotSaveLocation => 'Could not save this location.';
  @override
  String get couldNotRemoveLocation => 'Could not remove this location.';
  @override
  String get savedLocation => 'Saved location';
  @override
  String get referFriend => 'Refer a friend';
  @override
  String get inviteFriends => 'Invite friends to try the service.';
  @override
  String get yourReferralCode => 'Your referral code';
  @override
  String get copyReferralCode => 'Copy referral code';
  @override
  String get referralCodeCopied => 'Referral code copied.';
  @override
  String get successfulReferrals => 'Successful referrals';
  @override
  String get walletBalance => 'Wallet balance';
  @override
  String get referralWalletInfo =>
      'Referral credit is automatically applied to future trip fares. It cannot be withdrawn as cash.';
  @override
  String get referralRewardsEarned => 'Referral rewards earned';
  @override
  String get recentWalletActivity => 'Recent wallet activity';
  @override
  String get walletCreditEntry => 'Wallet credit';
  @override
  String get referralCodePrompt => 'Have a referral code?';
  @override
  String get promoCodeHint => 'Promo code (optional)';
  @override
  String get promoDiscountApplied => 'Promo discount applied';
  @override
  String get loyaltyRewards => 'Passenger loyalty';
  @override
  String get loyaltyEarnedThisMonth => 'Earned this month';
  @override
  String get loyaltyProgramDisabled =>
      'Loyalty rewards are not currently active.';
  @override
  String get couldNotLoadLoyalty => 'Could not load loyalty reward details.';
  @override
  String get applyCode => 'Apply code';
  @override
  String get referralCodeApplied => 'Referral code applied.';
  @override
  String get couldNotLoadReferral => 'Could not load referral details.';
  @override
  String get couldNotApplyReferral => 'Could not apply this referral code.';
  @override
  String get telebirr => 'Telebirr';
  @override
  String get cbeBirr => 'CBE Birr';
  @override
  String get nearestToMe => 'Nearest to me';
  @override
  String get bajajStands => 'Bajaj stands';
  @override
  String get allPlaces => 'All places';
  @override
  String get healthPlaces => 'Health';
  @override
  String get marketsHotels => 'Markets and hotels';
  @override
  String get residentialAreas => 'Residential areas';
  @override
  String get schoolsUniversity => 'Schools and university';
  @override
  String get religiousPlaces => 'Churches and mosques';
  @override
  String get governmentOffices => 'Government offices';
  @override
  String get monuments => 'Monuments';
  @override
  String get away => 'away';
  @override
  String get setDropoffLocation => 'Set drop-off location';
  @override
  String get pickupAddress => 'Pickup address';
  @override
  String get destinationAddress => 'Destination address';
  @override
  String get setBidAmount => 'Set bid amount';
  @override
  String get bidMustBetween => 'Bid must be between';
  @override
  String get setBid => 'Set bid';
  @override
  String get bidLabel => 'Bid';
  @override
  String get ok => 'OK';
  @override
  String get choosePickupAndDestination =>
      'Choose a pickup and destination first.';
  @override
  String get tripCancelled => 'The trip was cancelled.';
  @override
  String get fareAdjustmentIncomplete =>
      'Fare adjustment details are incomplete.';
  @override
  String get fareAdjustmentCouldNotBeSaved =>
      'Fare adjustment could not be saved.';
  @override
  String get updatedFareNotReturned => 'The updated fare was not returned.';
  @override
  String get couldNotConfirmFareAdjustment =>
      'Could not confirm fare adjustment:';
  @override
  String get close => 'Close';
  @override
  String get language => 'Language';
  @override
  String get account => 'Account';
  @override
  String get history => 'Trip history';
  @override
  String get emergencySos => 'Emergency SOS';
  @override
  String get emergencyServicesAvailable =>
      'Debre Markos emergency services are available 24/7:';
  @override
  String get cityPolice => 'City police';
  @override
  String get hospitalAmbulance => 'Referral hospital ambulance';
  @override
  String get fireDisaster => 'Fire and disaster response';
  @override
  String get trafficDepartment => 'Traffic department';
  @override
  String get call => 'Call';
  @override
  String get bajajTariffs => 'Bajaj fare information';
  @override
  String get baseFare => 'Base fare';
  @override
  String get distanceRate => 'Distance rate';
  @override
  String get timeRate => 'Time rate';
  @override
  String get minimumFare => 'Minimum fare';
  @override
  String get acceptedPaymentMethods => 'Payment: cash or Telebirr';
  @override
  String get cannotInitiateCall => 'Cannot start a call to';
  @override
  String get dialerError => 'Could not open the phone app:';
  @override
  String get about => 'About';
  @override
  String get logout => 'Log out';
  @override
  String get logoutConfirm => 'Are you sure you want to log out?';
  @override
  String get developedBy => 'Developed by';
  @override
  String get appDevelopedBy => 'This app is developed by GulzarSoft.';
  @override
  String get contactAdminForReports =>
      'For misuse reports, contact the administrator at gulzarsoft@gmail.com.';
  @override
  String get profileTitle => 'My profile';
  @override
  String get shortNumber => 'Short number';
  @override
  String get landlineNumber => 'Landline';
  @override
  String get ambulanceNumber => 'Ambulance';
  @override
  String get officeNumber => 'Office';
  @override
  String get emergencyNumber => 'Emergency';
  @override
  String get myLocationTitle => 'My location';
  @override
  String get tripRequestFailed => 'Could not create trip request.';
  @override
  String get recipientPinLabel => 'Recipient PIN';
  @override
  String get driverArriving => 'Driver is arriving';
  @override
  String get driverOnTheWay => 'Driver is on the way';
  @override
  String get driverHasArrived => 'Driver has arrived';
  @override
  String get tripInProgress => 'Trip in progress';
  @override
  String get driverIsComing => 'Driver is coming';
  @override
  String get dropOffLocationStatus => 'Drop-off location';
  @override
  String get selectDestinationPrompt => 'Please select a destination place';
  @override
  String get gettingDirections => 'Getting direction...';
  @override
  String get gettingPlaceDetails => 'Getting details...';
  @override
  String get cancelTripFailed => 'Unable to cancel the trip.';
  @override
  String get paymentConfirmationFailed => 'Payment confirmation failed.';
  @override
  String get defaultDestinationName => 'Debre Markos destination';
  @override
  String get defaultLocationName => 'Debre Markos, Ethiopia';
  @override
  String get chatLabel => 'Chat';
  @override
  String get blockedAccountMessage =>
      'You are currently blocked by the administrator.\nPlease contact gulzarsoft@gmail.com for more information.';
  @override
  String get okAction => 'OK';
  @override
  String get verificationTitle => 'Verification';
  @override
  String get enterOtpCode => 'Enter the OTP code sent to your phone number';
  @override
  String get didNotReceiveCode => "Didn't receive any code?";
  @override
  String get resendCode => 'Resend';
  @override
  String get fillMissingInfo => 'Fill your missing information!';
  @override
  String get continueWithGoogle => 'Continue with Google';
  @override
  String get continueWithApple => 'Continue with Apple';
  @override
  String get messagingConsent =>
      'By proceeding, you consent to receive calls, WhatsApp or SMS messages, including automated messages, from Debre Markos Smart Meter Taxi.';
  @override
  String get enterMobileNumber => 'Enter your mobile number';
  @override
  String get orSeparator => 'Or';
  @override
  String get continueAction => 'Continue';
  @override
  String get appleSignInUnavailable =>
      'Apple Sign-In is only available on iOS devices.';
  @override
  String get profileSetup => 'Profile setup';
  @override
  String get enterFullName => 'Enter your full name';
  @override
  String get enterEmailAddress => 'Enter your email address';
  @override
  String get enterPhoneNumber => 'Enter your phone number';

  @override
  String get carpoolOptInTitle => 'Share my ride';

  @override
  String get carpoolOptInDescription =>
      'Match with one other rider when both stops are within 1 km and pickup times are within 15 minutes. Your fare stays the same.';

  @override
  String get carpoolProposalTitle => 'Share this ride?';

  @override
  String get carpoolProposalMessage =>
      "Another passenger's pickup and drop-off are nearby. Both riders must agree; your fare will not be discounted.";

  @override
  String get carpoolAccept => 'Join shared ride';

  @override
  String get carpoolDecline => 'Continue solo';

  @override
  String get carpoolWaitingConsent =>
      'Waiting for the other passenger to agree to share.';

  @override
  String get carpoolSearchingDriver =>
      'Both passengers agreed. Finding a driver for your shared ride.';
}
