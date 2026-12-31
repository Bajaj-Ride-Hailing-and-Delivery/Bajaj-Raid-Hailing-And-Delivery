import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:driver_app/models/driver.dart';
import 'package:driver_app/pages/auth/register_screen.dart';
import '../methods/common_method.dart';
import '../models/vehicleInfo.dart';
import '../pages/auth/otp_screen.dart';
import '../services/api_service.dart';

class AuthenticationProvider extends ChangeNotifier {
  CommonMethods commonMethods = CommonMethods();
  bool _isLoading = false;
  bool _isSuccessful = false;
  bool _isGoogleSignedIn = false;
  bool _isGoogleSignInLoading = false;
  String? _uid;
  String? _phoneNumber;
  Future<bool>? _backendSessionFuture;
  String? _backendSessionError;

  Driver? _driverModel;

  Driver get driverModel => _driverModel!;

  String? get uid => _uid;
  String? get phoneNumber => _phoneNumber;
  bool get isSuccessful => _isSuccessful;
  bool get isLoading => _isLoading;
  bool get isGoogleSignedIn => _isGoogleSignedIn;
  bool get isGoogleSigInLoading => _isGoogleSignInLoading;
  String? get backendSessionError => _backendSessionError;

  Future<bool> ensureBackendSession() {
    return _backendSessionFuture ??= _exchangeBackendSession();
  }

  Future<bool> retryBackendSession() {
    _backendSessionFuture = null;
    _backendSessionError = null;
    return ensureBackendSession();
  }

  Future<bool> _exchangeBackendSession() async {
    final result = await ApiService.exchangeFirebaseSession(role: 'driver');
    final successful = result['statusCode'] == 200;
    _backendSessionError = successful
        ? null
        : (result['data']?['error']?.toString() ?? 'Could not authenticate with the backend.');
    notifyListeners();
    return successful;
  }

  Future<bool> _requireBackendSession(BuildContext context) async {
    final successful = await ensureBackendSession();
    if (!successful) {
      commonMethods.displaySnackBar(
        _backendSessionError ?? 'Could not authenticate with the backend.',
        context,
      );
      _backendSessionFuture = null;
    }
    return successful;
  }

  final FirebaseAuth firebaseAuth = FirebaseAuth.instance;
  final GoogleSignIn googleSignIn = GoogleSignIn(); // Google Sign-In instance

  void startLoading() {
    _isLoading = true;
    notifyListeners();
  }

  void stopLoading() {
    _isLoading = false;
    notifyListeners();
  }

  void startGoogleLoading() {
    _isGoogleSignInLoading = true;
    notifyListeners();
  }

  void stopGoogleLoading() {
    _isGoogleSignInLoading = false;
    notifyListeners();
  }

  // Sign in user with phone
  void signInWithPhone({
    required BuildContext context,
    required String phoneNumber,
  }) async {
    startLoading(); // Start loading and notify listeners

    try {
      await firebaseAuth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Sign in the user automatically when the code is retrieved
          await firebaseAuth.signInWithCredential(credential);
          stopLoading(); // Stop loading and notify listeners
        },
        verificationFailed: (FirebaseAuthException e) {
          stopLoading(); // Stop loading if verification failed
          commonMethods.displaySnackBar(e.toString(), context);
        },
        codeSent: (String verificationId, int? resendToken) {
          stopLoading(); // Stop loading when the code is sent
          _phoneNumber = phoneNumber;
          notifyListeners();
          // Navigate to the OTP screen
          Future.delayed(const Duration(seconds: 1)).whenComplete(() {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OTPScreen(
                  verificationId: verificationId,
                ),
              ),
            );
          });
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          stopLoading(); // Stop loading when code auto-retrieval times out
        },
      );
    } on FirebaseException catch (e) {
      stopLoading(); // Stop loading on Firebase exception
      commonMethods.displaySnackBar(e.toString(), context);
    }
  }

  void verifyOTP({
    required BuildContext context,
    required String verificationId,
    required String smsCode,
    required FutureOr<void> Function() onSuccess,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      PhoneAuthCredential phoneAuthCredential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      User? user =
          (await firebaseAuth.signInWithCredential(phoneAuthCredential)).user;

      if (user != null) {
        _uid = user.uid;
        notifyListeners();
        if (!await _requireBackendSession(context)) {
          _isLoading = false;
          notifyListeners();
          return;
        }
        await onSuccess();
      }

      _isLoading = false;
      _isSuccessful = true;
      notifyListeners();
    } on FirebaseException catch (e) {
      _isLoading = false;
      notifyListeners();
      commonMethods.displaySnackBar(e.toString(), context);
    } catch (error) {
      _isLoading = false;
      notifyListeners();
      if (context.mounted) {
        commonMethods.displaySnackBar(error.toString(), context);
      }
    }
  }

// Method to register a new user
  void saveDriverProfile({
    required BuildContext context,
    required Driver driverModel,
    required VoidCallback onSuccess,
  }) async {
    startLoading();
    try {
      final profileResult = await ApiService.updateDriverProfile(
        fullName: '${driverModel.firstName} ${driverModel.secondName}'.trim(),
        email: driverModel.email,
        licenseNumber: driverModel.drivingLicenseNumber,
        kebeleIdNumber: driverModel.cnicNumber,
        vehiclePlate: driverModel.vehicleInfo.registrationPlateNumber,
        vehicleModel: driverModel.vehicleInfo.brand,
        vehicleType: driverModel.vehicleInfo.type == 'Auto' ||
                driverModel.vehicleInfo.type == 'Bajaj'
            ? 'bajaj'
            : driverModel.vehicleInfo.type.toLowerCase(),
        vehicleColor: driverModel.vehicleInfo.color,
        vehicleProductionYear:
            int.tryParse(driverModel.vehicleInfo.productionYear),
        address: driverModel.address,
        dateOfBirth: _dateOfBirthIso(driverModel.dob),
        profilePhotoUrl: driverModel.profilePicture,
        vehiclePhotoUrl: driverModel.vehicleInfo.vehiclePicture,
      );
      _ensureApiSuccess(profileResult, 'Could not save your driver details.');
      final documents = <(String, String, String)>[
        ('kebele_id', 'front', driverModel.cnicFrontImage),
        ('kebele_id', 'back', driverModel.cnicBackImage),
        ('selfie', 'selfie', driverModel.driverFaceWithCnic),
        ('driving_license', 'front', driverModel.drivingLicenseFrontImage),
        ('driving_license', 'back', driverModel.drivingLicenseBackImage),
        (
          'vehicle_libre',
          'front',
          driverModel.vehicleInfo.registrationCertificateFrontImage,
        ),
        (
          'vehicle_libre',
          'back',
          driverModel.vehicleInfo.registrationCertificateBackImage,
        ),
      ];
      for (final (type, label, url) in documents) {
        if (url.isEmpty) continue;
        final result = await ApiService.saveDriverDocumentUrl(
          documentType: type,
          documentUrl: url,
          label: label,
        );
        _ensureApiSuccess(result, 'Could not save driver documents.');
      }
      onSuccess();
    } catch (error) {
      if (context.mounted) {
        commonMethods.displaySnackBar(error.toString(), context);
      }
    } finally {
      stopLoading();
    }
  }

  Future<bool> checkUserExistByEmail(String email) async {
    final profile = await ApiService.getProfile();
    return profile['email']?.toString().toLowerCase() ==
        email.trim().toLowerCase();
  }

  Future<bool> checkUserExistById() async {
    final profile = await ApiService.getProfile();
    return profile['role'] == 'driver' &&
        profile['driver_profile'] is Map<String, dynamic>;
  }

  Future<void> loadDriverProfile() async {
    try {
      final userData = await ApiService.getProfile();
      final profile = userData['driver_profile'];
      if (profile is Map<String, dynamic>) {
        final documents = profile['documents'] is List
            ? (profile['documents'] as List)
                .whereType<Map<String, dynamic>>()
                .toList()
            : <Map<String, dynamic>>[];
        String documentUrl(String type, String label) {
          for (final document in documents) {
            if (document['doc_type'] == type &&
                document['document_label'] == label) {
              return (document['document_url'] ??
                      document['document_file'] ??
                      '')
                  .toString();
            }
          }
          return '';
        }
        final fullName = profile['full_name']?.toString() ?? '';
        final nameParts = fullName.split(' ');
        final vehicleType = profile['vehicle_type'];
        final driverData = <String, dynamic>{
          'id': profile['id']?.toString() ?? '',
          'firstName': nameParts.first,
          'secondName': nameParts.skip(1).join(' '),
          'phoneNumber': profile['phone_number']?.toString() ?? '',
          'address': profile['address']?.toString() ?? '',
          'profilePicture': profile['profile_photo_url']?.toString() ?? '',
          'dob': profile['date_of_birth']?.toString() ?? '',
          'email': userData['email']?.toString() ?? '',
          'cnicNumber': profile['kebele_id_number']?.toString() ?? '',
          'cnicFrontImage': documentUrl('kebele_id', 'front'),
          'cnicBackImage': documentUrl('kebele_id', 'back'),
          'driverFaceWithCnic': documentUrl('selfie', 'selfie'),
          'drivingLicenseNumber': profile['license_number']?.toString() ?? '',
          'drivingLicenseFrontImage':
              documentUrl('driving_license', 'front'),
          'drivingLicenseBackImage':
              documentUrl('driving_license', 'back'),
          'blockStatus': profile['status'] == 'suspended' ? 'yes' : 'no',
          'deviceToken': '',
          'driverRattings': profile['average_rating']?.toString() ?? '0',
          'earnings': '0',
          'vehicleInfo': {
            'brand': profile['bajaj_model']?.toString() ?? '',
            'color': profile['vehicle_color']?.toString() ?? '',
            'productionYear':
                profile['vehicle_production_year']?.toString() ?? '',
            'vehiclePicture': profile['vehicle_photo_url']?.toString() ?? '',
            'type': vehicleType is Map
                ? vehicleType['name']?.toString() ?? ''
                : '',
            'registrationPlateNumber':
                profile['vehicle_plate']?.toString() ?? '',
            'registrationCertificateFrontImage':
                documentUrl('vehicle_libre', 'front'),
            'registrationCertificateBackImage':
                documentUrl('vehicle_libre', 'back'),
          },
        };

        // Retrieve individual values from the map and create the Driver object
        _driverModel = Driver(
          id: driverData["id"] ?? '',
          firstName: driverData["firstName"] ?? '',
          secondName: driverData["secondName"] ?? '',
          phoneNumber: driverData["phoneNumber"] ?? '',
          address: driverData["address"] ?? '',
          profilePicture: driverData["profilePicture"] ?? '',
          dob: driverData["dob"] ?? '',
          email: driverData["email"] ?? '',
          cnicNumber: driverData["cnicNumber"] ?? '',
          cnicFrontImage: driverData["cnicFrontImage"] ?? '',
          cnicBackImage: driverData["cnicBackImage"] ?? '',
          driverFaceWithCnic: driverData["driverFaceWithCnic"] ?? '',
          drivingLicenseNumber: driverData["drivingLicenseNumber"] ?? '',
          drivingLicenseFrontImage:
              driverData["drivingLicenseFrontImage"] ?? '',
          drivingLicenseBackImage: driverData["drivingLicenseBackImage"] ?? '',
          blockStatus: driverData["blockStatus"] ?? '',
          deviceToken: driverData["deviceToken"] ?? '',
          driverRattings: driverData["driverRattings"] ?? '',
          earnings: driverData["earnings"] ?? '',
          vehicleInfo: VehicleInfo(
            brand: (driverData["vehicleInfo"] is Map ? driverData["vehicleInfo"]["brand"] : null) ??
                (driverData["car_details"] is Map ? driverData["car_details"]["car_model"] : null) ??
                'Bajaj',
            color: (driverData["vehicleInfo"] is Map ? driverData["vehicleInfo"]["color"] : null) ??
                (driverData["car_details"] is Map ? driverData["car_details"]["car_color"] : null) ??
                'Blue',
            productionYear: (driverData["vehicleInfo"] is Map ? driverData["vehicleInfo"]["productionYear"] : null) ??
                '2024',
            vehiclePicture: (driverData["vehicleInfo"] is Map ? driverData["vehicleInfo"]["vehiclePicture"] : null) ??
                '',
            type: (driverData["vehicleInfo"] is Map ? driverData["vehicleInfo"]["type"] : null) ??
                (driverData["car_details"] is Map ? driverData["car_details"]["type"] : null) ??
                'Bajaj',
            registrationPlateNumber: (driverData["vehicleInfo"] is Map ? driverData["vehicleInfo"]["registrationPlateNumber"] : null) ??
                (driverData["car_details"] is Map ? driverData["car_details"]["car_number"] : null) ??
                '3-AA-12345',
            registrationCertificateFrontImage: (driverData["vehicleInfo"] is Map
                    ? driverData["vehicleInfo"]["registrationCertificateFrontImage"]
                    : null) ??
                '',
            registrationCertificateBackImage: (driverData["vehicleInfo"] is Map
                    ? driverData["vehicleInfo"]["registrationCertificateBackImage"]
                    : null) ??
                '',
          ),
        );

        // Print or use the driver model as needed
        _uid = firebaseAuth.currentUser?.uid;
        notifyListeners(); // Notify listeners to update the UI
      } else {
        throw StateError('Driver profile is not available.');
      }
    } catch (e) {
      debugPrint('Could not load driver profile from Django: $e');
    }
  }

  Future<bool> checkDriverFieldsFilled() async {
    try {
      final data = await ApiService.getProfile();
      final profile = data['driver_profile'];
      if (profile is! Map<String, dynamic>) return false;
      final documents = profile['documents'] is List
          ? (profile['documents'] as List)
              .whereType<Map<String, dynamic>>()
              .toList()
          : <Map<String, dynamic>>[];
      bool hasDocument(String type, String label) => documents.any(
            (document) =>
                document['doc_type'] == type &&
                document['document_label'] == label &&
                ((document['document_url'] ?? document['document_file'])
                        ?.toString()
                        .isNotEmpty ??
                    false),
          );
      final vehicleType = profile['vehicle_type'];
      return (profile['full_name']?.toString().trim().isNotEmpty ?? false) &&
          (data['email']?.toString().trim().isNotEmpty ?? false) &&
          (profile['phone_number']?.toString().trim().isNotEmpty ?? false) &&
          (profile['license_number']?.toString().trim().isNotEmpty ?? false) &&
          (profile['kebele_id_number']?.toString().trim().isNotEmpty ?? false) &&
          (profile['address']?.toString().trim().isNotEmpty ?? false) &&
          (profile['date_of_birth']?.toString().isNotEmpty ?? false) &&
          (profile['profile_photo_url']?.toString().isNotEmpty ?? false) &&
          (profile['vehicle_plate']?.toString().isNotEmpty ?? false) &&
          (profile['bajaj_model']?.toString().isNotEmpty ?? false) &&
          (profile['vehicle_color']?.toString().isNotEmpty ?? false) &&
          profile['vehicle_production_year'] != null &&
          (profile['vehicle_photo_url']?.toString().isNotEmpty ?? false) &&
          (vehicleType is Map && vehicleType['is_supported'] == true) &&
          hasDocument('kebele_id', 'front') &&
          hasDocument('kebele_id', 'back') &&
          hasDocument('selfie', 'selfie') &&
          hasDocument('driving_license', 'front') &&
          hasDocument('driving_license', 'back') &&
          hasDocument('vehicle_libre', 'front') &&
          hasDocument('vehicle_libre', 'back');
    } catch (e) {
      debugPrint('Could not validate driver profile with Django: $e');
      rethrow;
    }
  }

  void _ensureApiSuccess(Map<String, dynamic> result, String fallback) {
    if (result['statusCode'] == 200 || result['statusCode'] == 201) return;
    final data = result['data'];
    final message = data is Map ? data['error']?.toString() : null;
    throw StateError(message ?? fallback);
  }

  String? _dateOfBirthIso(String value) {
    final parts = value.trim().split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    final date = DateTime(
      year,
      month,
      day,
    );
    if (date.day != day || date.month != month || date.year != year) return null;
    return '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }

  // Google Sign-In method
  Future<void> signInWithGoogle(
    BuildContext context,
    FutureOr<void> Function() onSuccess,
  ) async {
    startGoogleLoading();
    try {
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        return; // User canceled the sign-in
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await firebaseAuth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        _uid = user.uid;
        _isGoogleSignedIn = true;
        notifyListeners();
        if (!await _requireBackendSession(context)) {
          return;
        }
        // Handle any post sign-in logic here (e.g., saving user data)
      }
      await onSuccess();
    } on FirebaseAuthException catch (e) {
      if (context.mounted) {
        commonMethods.displaySnackBar(
            e.message ?? "Failed to sign in with Google", context);
      }
    } catch (error, stackTrace) {
      debugPrint('Google sign-in failed: $error\n$stackTrace');
      if (context.mounted) {
        commonMethods.displaySnackBar(
          "Google sign-in could not be completed. Check the Google sign-in setup and try again.",
          context,
        );
      }
    } finally {
      stopGoogleLoading();
    }
  }

  Future<bool> checkIfDriverIsBlocked() async {
    try {
      final data = await ApiService.getProfile();
      final driverProfile = data['driver_profile'];
      if (driverProfile is! Map<String, dynamic>) {
        throw StateError('Driver profile is unavailable.');
      }
      final isBlocked = data['is_active'] == false ||
          data['is_temporarily_blocked'] == true ||
          driverProfile['status'] == 'suspended';
      if (!isBlocked) return false;

      await firebaseAuth.signOut();
      await googleSignIn.signOut();
      await ApiService.clearToken();
      _backendSessionFuture = null;
      _uid = null;
      _isGoogleSignedIn = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Could not verify driver account status: $e');
      rethrow;
    }
  }

  // Sign out method
  Future<void> signOut(BuildContext context) async {
    startLoading();
    try {
      await firebaseAuth.signOut();
      await googleSignIn.signOut();
      await ApiService.clearToken();
      _backendSessionFuture = null;
      _backendSessionError = null;

      _uid = null;
      _isGoogleSignedIn = false;
      notifyListeners();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (context) =>
                const RegisterScreen()), // Change to your login page
        (route) => false,
      );

      stopLoading();
    } on FirebaseAuthException catch (e) {
      stopLoading();
      commonMethods.displaySnackBar(e.message ?? "Failed to sign out", context);
    }
  }
}
