import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:driver_app/global/global.dart';
import 'package:driver_app/methods/common_method.dart';
import 'package:driver_app/methods/image_picker_service.dart';
import 'package:driver_app/models/vehicle_type_option.dart';
import 'package:driver_app/providers/auth_provider.dart';
import 'package:driver_app/services/api_service.dart';
import 'package:http/http.dart' as http;

class RegistrationProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  bool _isLoading = false;
  bool _isFetchLoading = false;
  XFile? _profilePhoto;
  bool _isPhotoAdded = false;
  bool _isFormValidBasic = false;
  bool _isFormValidCninc = false;
  XFile? _cnicFrontImage;
  XFile? _cnicBackImage;
  XFile? _cnicWithSelfieImage;
  bool _isFormValidDrivingLicense = false;
  XFile? _drivingLicenseFrontImage;
  XFile? _drivingLicenseBackImage;
  String? _selectedVehicle;
  String? _selectedVehicleTypeCode;
  List<VehicleTypeOption> _vehicleTypes = const [
    VehicleTypeOption(
      code: 'car',
      name: 'Car',
      isActive: true,
      isSupported: false,
    ),
    VehicleTypeOption(
      code: 'bike',
      name: 'Bike',
      isActive: true,
      isSupported: false,
    ),
    VehicleTypeOption(
      code: 'bajaj',
      name: 'Bajaj',
      isActive: true,
      isSupported: true,
    ),
  ];
  String? _vehicleTypesLoadError;
  bool _isVehicleBasicFormValid = false;
  final RegExp licenseRegExp = RegExp(r'^[A-Z]{2}-\d{2}-\d{4}$');
  XFile? _vehicleImage;
  bool _isVehiclePhotoAdded = false;
  XFile? _vehicleRegistrationFrontImage;
  XFile? _vehicleRegistrationBackImage;
  bool _isDataFetched = false;
  bool get isDataFetched => _isDataFetched;
  double _driverEarnings = 0.0;
  get driverEarnings => _driverEarnings;

  // TextEditingControllers
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController dobController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController cnicController = TextEditingController();
  final TextEditingController drivingLicenseController =
      TextEditingController();

  final TextEditingController brandController = TextEditingController();
  final TextEditingController colorController = TextEditingController();
  final TextEditingController numberPlateController = TextEditingController();
  final TextEditingController productionYearController =
      TextEditingController();

  // Getters
  XFile? get profilePhoto => _profilePhoto;
  bool get isPhotoAdded => _isPhotoAdded;
  bool get isFormValidBasic => _isFormValidBasic;
  bool get isLoading => _isLoading;
  bool get isFetchLoading => _isFetchLoading;
  XFile? get cnincFrontImage => _cnicFrontImage;
  XFile? get cnincBackImage => _cnicBackImage;
  bool get isFormValidCninc => _isFormValidCninc;
  bool get isFormValidDrivingLicnese => _isFormValidDrivingLicense;
  XFile? get cnicWithSelfieImage => _cnicWithSelfieImage;
  XFile? get drivingLicenseFrontImage => _drivingLicenseFrontImage;
  XFile? get drivingLicenseBackImage => _drivingLicenseBackImage;
  bool get isVehicleBasicFormValid => _isVehicleBasicFormValid;
  String? get selectedVehicle => _selectedVehicle;
  String? get selectedVehicleTypeCode => _selectedVehicleTypeCode;
  List<VehicleTypeOption> get vehicleTypes =>
      _vehicleTypes.where((type) => type.isActive).toList(growable: false);
  String? get vehicleTypesLoadError => _vehicleTypesLoadError;
  XFile? get vehicleImage => _vehicleImage;
  bool get isVehiclePhotoAdded => _isVehiclePhotoAdded;
  XFile? get vehicleRegistrationFrontImage => _vehicleRegistrationFrontImage;
  XFile? get vehicleRegistrationBackImage => _vehicleRegistrationBackImage;
  Timer? _debounce;

  CommonMethods commonMethods = CommonMethods();

  void startLoading() {
    _isLoading = true;
    notifyListeners();
  }

  void stopLoading() {
    _isLoading = false;
    notifyListeners();
  }

  void startFetchLoading() {
    _isFetchLoading = true;
    notifyListeners();
  }

  void stopFetchLoading() {
    _isFetchLoading = false;
    notifyListeners();
  }

  void initFields(AuthenticationProvider authProvider) {
    final user = authProvider.firebaseAuth.currentUser;
    emailController.text = user?.email ?? '';
    phoneController.text = authProvider.phoneNumber ?? user?.phoneNumber ?? '';
    checkBasicFormValidity();
  }

  void checkBasicFormValidity() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _isFormValidBasic = firstNameController.text.isNotEmpty &&
          lastNameController.text.isNotEmpty &&
          emailController.text.isNotEmpty &&
          phoneController.text.isNotEmpty &&
          addressController.text.isNotEmpty &&
          dobController.text.isNotEmpty &&
          _profilePhoto != null;
      notifyListeners();
    });
  }

  void checkCNICFormValidity() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _isFormValidCninc = _cnicFrontImage != null &&
          _cnicBackImage != null &&
          cnicController.text.trim().isNotEmpty &&
          cnicController.text.trim().length >= 4;
      notifyListeners();
    });
  }

  // Check if the form is valid
  void checkDrivingLicenseFormValidity() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _isFormValidDrivingLicense = _drivingLicenseFrontImage != null &&
          _drivingLicenseBackImage != null &&
          drivingLicenseController.text.isNotEmpty &&
          licenseRegExp.hasMatch(drivingLicenseController.text);
      notifyListeners();
    });
  }

  void checkVehicleBasicFormValidity() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _isVehicleBasicFormValid = _selectedVehicleTypeCode != null &&
          brandController.text.isNotEmpty &&
          colorController.text.isNotEmpty &&
          numberPlateController.text.isNotEmpty &&
          productionYearController.text.isNotEmpty;
      notifyListeners();
    });
  }

  bool setSelectedVehicle(String vehicle) {
    String? code;
    if (vehicle == 'Auto' || vehicle == 'Bajaj') {
      code = 'bajaj';
    } else {
      for (final type in _vehicleTypes) {
        if (type.code == vehicle || type.name == vehicle) {
          code = type.code;
          break;
        }
      }
    }
    VehicleTypeOption? selectedType;
    for (final type in _vehicleTypes) {
      if (type.code == code) {
        selectedType = type;
        break;
      }
    }
    if (selectedType == null || !selectedType.isSupported) {
      return false;
    }
    _selectedVehicleTypeCode = selectedType.code;
    _selectedVehicle = selectedType.code == 'bajaj' ? 'Auto' : selectedType.name;
    checkVehicleBasicFormValidity();
    notifyListeners();
    return true;
  }

  Future<void> loadVehicleTypes() async {
    try {
      final options = await ApiService.getVehicleTypes();
      if (options.isEmpty) {
        throw StateError('The vehicle catalog is empty.');
      }
      _vehicleTypes = options;
      _vehicleTypesLoadError = null;
    } catch (error) {
      _vehicleTypesLoadError =
          'Could not refresh vehicle options; using the saved catalog.';
      debugPrint('Could not load vehicle catalog from Django: $error');
    }
    notifyListeners();
  }

  // Dispose controllers
  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    dobController.dispose();
    cnicController.dispose();
    emailController.dispose();
    phoneController.dispose();
    drivingLicenseController.dispose();
    brandController.dispose();
    colorController.dispose();
    numberPlateController.dispose();
    productionYearController.dispose();
    super.dispose();
  }

  Future<void> pickProfileImageFromGallary() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      _profilePhoto = image;
      _isPhotoAdded = true;
      checkBasicFormValidity();
      notifyListeners();
    }
  }

  Future<void> pickVehicleImageFromCamera() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.camera);

    if (image != null) {
      _vehicleImage = image;
      _isVehiclePhotoAdded = true;
      notifyListeners();
    }
  }

  Future<void> pickAndCropCnincImage(bool isFrontImage) async {
    final ImagePickerService imagePickerService = ImagePickerService();

    final pickedFile = await imagePickerService.pickCropImage(
      cropAspectRatio: const CropAspectRatio(ratioX: 16, ratioY: 9),
      imageSource: ImageSource.camera,
    );

    if (pickedFile != null) {
      if (isFrontImage) {
        _cnicFrontImage = pickedFile;
      } else {
        _cnicBackImage = pickedFile;
      }
      checkCNICFormValidity();
    }
  }

  Future<void> pickAndCropVehicleRegistrationImages(bool isFrontImage) async {
    final ImagePickerService imagePickerService = ImagePickerService();

    final pickedFile = await imagePickerService.pickCropImage(
      cropAspectRatio: const CropAspectRatio(ratioX: 16, ratioY: 12),
      imageSource: ImageSource.camera,
    );

    if (pickedFile != null) {
      if (isFrontImage) {
        _vehicleRegistrationFrontImage = pickedFile;
      } else {
        _vehicleRegistrationBackImage = pickedFile;
      }
    }
    notifyListeners();
  }

  Future<void> pickAndCropDrivingLicenseImage(bool isFrontImage) async {
    final ImagePickerService imagePickerService = ImagePickerService();

    final pickedFile = await imagePickerService.pickCropImage(
      cropAspectRatio: const CropAspectRatio(ratioX: 16, ratioY: 9),
      imageSource: ImageSource.camera,
    );

    if (pickedFile != null) {
      if (isFrontImage) {
        _drivingLicenseFrontImage = pickedFile;
      } else {
        _drivingLicenseBackImage = pickedFile;
      }
      checkDrivingLicenseFormValidity();
    }
  }

  Future<void> pickCnincImageWithSelfie() async {
    final ImagePickerService imagePickerService = ImagePickerService();

    final pickedFile = await imagePickerService.pickCropImage(
      cropAspectRatio: const CropAspectRatio(ratioX: 20, ratioY: 20),
      imageSource: ImageSource.camera,
    );

    if (pickedFile != null) {
      _cnicWithSelfieImage = pickedFile;
    }
    checkCNICFormValidity();
  }

  Future<String> uploadImageToFirebaseStorage(XFile? photo, String path) async {
    if (photo == null) {
      throw StateError("No image selected");
    }
    final imageIDName = DateTime.now().millisecondsSinceEpoch.toString();
    final file = File(photo.path);
    final reference = _storage
        .ref()
        .child(_auth.currentUser!.uid)
        .child(path)
        .child(imageIDName);
    final uploadTask = reference.putFile(file);
    final snapshot = await uploadTask.whenComplete(() => {});
    final downloadUrl = await snapshot.ref.getDownloadURL();
    return downloadUrl;
  }

  Future<bool> saveUserData(BuildContext context) async {
    if (!isFormValidBasic ||
        !isFormValidCninc ||
        !isFormValidDrivingLicnese ||
        !isVehicleBasicFormValid ||
        _cnicWithSelfieImage == null ||
        _vehicleImage == null ||
        _vehicleRegistrationFrontImage == null ||
        _vehicleRegistrationBackImage == null) {
      commonMethods.displaySnackBar("Fill all the details!", context);
      return false;
    }
    if (_selectedVehicleTypeCode != 'bajaj') {
      commonMethods.displaySnackBar(
        'Future work - only Bajaj registration is available now.',
        context,
      );
      return false;
    }
    try {
      startLoading();
      final profilePictureUrl =
          await uploadImageToFirebaseStorage(_profilePhoto, "ProfilePicture");

      final frontCnincImageUrl =
          await uploadImageToFirebaseStorage(_cnicFrontImage, "Cninc");
      final backCnincImageUrl =
          await uploadImageToFirebaseStorage(_cnicBackImage, "Cninc");
      final faceWithCnincImageUrl = await uploadImageToFirebaseStorage(
          _cnicWithSelfieImage, "SelfieWithCninc");
      final drivingLicenseFrontImageUrl = await uploadImageToFirebaseStorage(
          _drivingLicenseFrontImage, "DrivingLicenseImages");
      final drivingLicenseBackImageUrl = await uploadImageToFirebaseStorage(
          _drivingLicenseBackImage, "DrivingLicenseImages");
      final vehicleImageUrl =
          await uploadImageToFirebaseStorage(_vehicleImage, "VehicleImage");
      final vehicleRegistrationFrontImageUrl =
          await uploadImageToFirebaseStorage(
              _vehicleRegistrationFrontImage, "VehicleRegistrationImages");
      final vehicleRegistrationBackImageUrl =
          await uploadImageToFirebaseStorage(
              _vehicleRegistrationBackImage, "VehicleRegistrationImages");

      final productionYear = int.tryParse(
        productionYearController.text.trim(),
      );
      if (productionYear == null) {
        throw const FormatException('Enter a valid vehicle production year.');
      }
      final dateOfBirth = _dateOfBirthIso(dobController.text);
      if (dateOfBirth == null) {
        throw const FormatException('Enter a valid date of birth.');
      }

      final profileResult = await ApiService.updateDriverProfile(
        fullName: '${firstNameController.text.trim()} ${lastNameController.text.trim()}',
        email: emailController.text.trim(),
        licenseNumber: drivingLicenseController.text.trim(),
        kebeleIdNumber: cnicController.text.trim(),
        vehicleType: _selectedVehicleTypeCode,
        vehiclePlate: numberPlateController.text.trim(),
        vehicleModel: brandController.text.trim(),
        vehicleColor: colorController.text.trim(),
        vehicleProductionYear: productionYear,
        address: addressController.text.trim(),
        dateOfBirth: dateOfBirth,
        profilePhotoUrl: profilePictureUrl,
        vehiclePhotoUrl: vehicleImageUrl,
      );
      _ensureApiSuccess(profileResult, 'Could not save your driver profile.');

      await _saveDocumentUrl('kebele_id', 'front', frontCnincImageUrl);
      await _saveDocumentUrl('kebele_id', 'back', backCnincImageUrl);
      await _saveDocumentUrl('selfie', 'selfie', faceWithCnincImageUrl);
      await _saveDocumentUrl(
        'driving_license',
        'front',
        drivingLicenseFrontImageUrl,
      );
      await _saveDocumentUrl(
        'driving_license',
        'back',
        drivingLicenseBackImageUrl,
      );
      await _saveDocumentUrl(
        'vehicle_libre',
        'front',
        vehicleRegistrationFrontImageUrl,
      );
      await _saveDocumentUrl(
        'vehicle_libre',
        'back',
        vehicleRegistrationBackImageUrl,
      );
      return true;
    } catch (error, stackTrace) {
      debugPrint("An error occurred while saving user data: $error");
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } finally {
      stopLoading();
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
    final date = DateTime(year, month, day);
    if (date.day != day || date.month != month || date.year != year) return null;
    return '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }

  Future<void> _saveDocumentUrl(
    String documentType,
    String label,
    String url,
  ) async {
    final result = await ApiService.saveDriverDocumentUrl(
      documentType: documentType,
      documentUrl: url,
      label: label,
    );
    _ensureApiSuccess(result, 'Could not save driver documents.');
  }

  Future<void> fetchUserData() async {
    if (_isDataFetched) {
      return;
    }
    try {
      startFetchLoading();
      final data = await ApiService.getProfile();
      final profile = data['driver_profile'];
      if (profile is! Map<String, dynamic>) {
        throw StateError('Driver profile is unavailable from Django.');
      }
      final nameParts = (profile['full_name']?.toString() ?? '').split(' ');
      firstNameController.text = nameParts.firstOrNull ?? '';
      lastNameController.text =
          nameParts.length > 1 ? nameParts.skip(1).join(' ') : '';
      phoneController.text = profile['phone_number']?.toString() ?? '';
      addressController.text = profile['address']?.toString() ?? '';
      emailController.text = data['email']?.toString() ?? '';
      cnicController.text = profile['kebele_id_number']?.toString() ?? '';
      drivingLicenseController.text =
          profile['license_number']?.toString() ?? '';
      final birthDate = DateTime.tryParse(
        profile['date_of_birth']?.toString() ?? '',
      );
      if (birthDate != null) {
        dobController.text =
            '${birthDate.day}/${birthDate.month}/${birthDate.year}';
      }
      final vehicleType = profile['vehicle_type'];
      _selectedVehicleTypeCode =
          vehicleType is Map ? vehicleType['code']?.toString() : null;
      _selectedVehicle = _selectedVehicleTypeCode == 'bajaj' ? 'Auto' : '';
      brandController.text = profile['bajaj_model']?.toString() ?? '';
      colorController.text = profile['vehicle_color']?.toString() ?? '';
      numberPlateController.text = profile['vehicle_plate']?.toString() ?? '';
      productionYearController.text =
          profile['vehicle_production_year']?.toString() ?? '';

      final documents = profile['documents'] is List
          ? (profile['documents'] as List).whereType<Map<String, dynamic>>()
          : const <Map<String, dynamic>>[];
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

      Future<XFile?> downloadIfPresent(String url) =>
          url.isEmpty ? Future.value(null) : _fetchImageFromUrl(url);
      _profilePhoto = await downloadIfPresent(
        profile['profile_photo_url']?.toString() ?? '',
      );
      _cnicFrontImage = await downloadIfPresent(
        documentUrl('kebele_id', 'front'),
      );
      _cnicBackImage = await downloadIfPresent(
        documentUrl('kebele_id', 'back'),
      );
      _cnicWithSelfieImage = await downloadIfPresent(
        documentUrl('selfie', 'selfie'),
      );
      _drivingLicenseFrontImage = await downloadIfPresent(
        documentUrl('driving_license', 'front'),
      );
      _drivingLicenseBackImage = await downloadIfPresent(
        documentUrl('driving_license', 'back'),
      );
      _vehicleImage = await downloadIfPresent(
        profile['vehicle_photo_url']?.toString() ?? '',
      );
      _vehicleRegistrationFrontImage = await downloadIfPresent(
        documentUrl('vehicle_libre', 'front'),
      );
      _vehicleRegistrationBackImage = await downloadIfPresent(
        documentUrl('vehicle_libre', 'back'),
      );
      _isDataFetched = true;
      checkBasicFormValidity();
      checkCNICFormValidity();
      checkDrivingLicenseFormValidity();
      checkVehicleBasicFormValidity();
      stopFetchLoading();
      notifyListeners();
    } catch (e) {
      debugPrint('Could not load driver profile from Django: $e');
      stopFetchLoading();
    }
  }

  Future<XFile?> _fetchImageFromUrl(String url) async {
    try {
      // Fetch the image from the URL
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        // Get the temporary directory to store the downloaded image
        final directory = await getTemporaryDirectory();
        final filePath =
            '${directory.path}/${DateTime.now().millisecondsSinceEpoch}.jpg';

        // Write the image to the file
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);

        // Return the XFile
        return XFile(file.path);
      } else {
        debugPrint('Failed to download image: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('Error downloading profile image: $e');
      return null;
    }
  }

  Future<void> fetchDriverEarnings() async {
    try {
      final result = await ApiService.getEarnings();
      _ensureApiSuccess(result, 'Could not load driver earnings.');
      final allTime = result['data']?['all_time'];
      final balance = allTime is Map
          ? double.tryParse(allTime['wallet_balance_etb'].toString()) ?? 0.0
          : 0.0;
      _driverEarnings = double.parse(balance.toStringAsFixed(2));
      notifyListeners();
    } catch (e) {
      debugPrint("Error fetching driver's earnings from Django: $e");
    }
  }

  Future<void> retrieveCurrentDriverInfo() async {
    try {
      final data = await ApiService.getProfile();
      final profile = data['driver_profile'];
      if (profile is! Map<String, dynamic>) {
        throw StateError('Driver profile is unavailable.');
      }
      final nameParts = (profile['full_name']?.toString() ?? '').split(' ');
      driverName = nameParts.firstOrNull ?? '';
      driverSecondName = nameParts.length > 1 ? nameParts.skip(1).join(' ') : '';
      driverPhone = profile['phone_number']?.toString() ?? '';
      driverEmail = data['email']?.toString() ?? '';
      address = profile['address']?.toString() ?? '';
      ratting = profile['average_rating']?.toString() ?? '';
      driverPhoto = profile['profile_photo_url']?.toString() ?? '';
      carModel = profile['bajaj_model']?.toString() ?? '';
      carColor = profile['vehicle_color']?.toString() ?? '';
      carNumber = profile['vehicle_plate']?.toString() ?? '';
      notifyListeners();
    } catch (e) {
      debugPrint("Could not retrieve driver profile from Django: $e");
    }
  }

  Future<void> updateBasicDriverInfo(BuildContext context) async {
    try {
      startLoading();
      final photoUrl = _profilePhoto == null
          ? null
          : await uploadImageToFirebaseStorage(
              _profilePhoto,
              'ProfilePicture',
            );
      final result = await ApiService.updateDriverProfile(
        fullName:
            '${firstNameController.text.trim()} ${lastNameController.text.trim()}',
        email: emailController.text.trim(),
        address: addressController.text.trim(),
        dateOfBirth: _dateOfBirthIso(dobController.text),
        profilePhotoUrl: photoUrl,
      );
      _ensureApiSuccess(result, 'Could not update your driver profile.');
    } catch (error) {
      if (context.mounted) {
        commonMethods.displaySnackBar(error.toString(), context);
      }
    } finally {
      stopLoading();
    }
  }

  Future<void> updateCnincInfo(BuildContext context) async {
    try {
      startLoading();
      final frontCnincImageUrl =
          await uploadImageToFirebaseStorage(_cnicFrontImage, "Cninc");
      final backCnincImageUrl =
          await uploadImageToFirebaseStorage(_cnicBackImage, "Cninc");
      final result = await ApiService.updateDriverProfile(
        kebeleIdNumber: cnicController.text.trim(),
      );
      _ensureApiSuccess(result, 'Could not update your Kebele ID.');
      await _saveDocumentUrl('kebele_id', 'front', frontCnincImageUrl);
      await _saveDocumentUrl('kebele_id', 'back', backCnincImageUrl);
    } catch (error) {
      if (context.mounted) {
        commonMethods.displaySnackBar(error.toString(), context);
      }
    } finally {
      stopLoading();
    }
  }

  Future<void> updateSelfieWithCnincInfo(BuildContext context) async {
    try {
      startLoading();
      final faceWithCnincImageUrl = await uploadImageToFirebaseStorage(
          _cnicWithSelfieImage, "SelfieWithCninc");
      await _saveDocumentUrl('selfie', 'selfie', faceWithCnincImageUrl);
    } catch (error) {
      if (context.mounted) {
        commonMethods.displaySnackBar(error.toString(), context);
      }
    } finally {
      stopLoading();
    }
  }

  Future<void> updatedriverLicenseInfo(BuildContext context) async {
    try {
      startLoading();
      final drivingLicenseFrontImageUrl = await uploadImageToFirebaseStorage(
          _drivingLicenseFrontImage, "DrivingLicenseImages");
      final drivingLicenseBackImageUrl = await uploadImageToFirebaseStorage(
          _drivingLicenseBackImage, "DrivingLicenseImages");
      final result = await ApiService.updateDriverProfile(
        licenseNumber: drivingLicenseController.text.trim(),
      );
      _ensureApiSuccess(result, 'Could not update your driving licence.');
      await _saveDocumentUrl(
        'driving_license',
        'front',
        drivingLicenseFrontImageUrl,
      );
      await _saveDocumentUrl(
        'driving_license',
        'back',
        drivingLicenseBackImageUrl,
      );
    } catch (error) {
      if (context.mounted) {
        commonMethods.displaySnackBar(error.toString(), context);
      }
    } finally {
      stopLoading();
    }
  }

  Future<void> updateVehicleBasicInfo(BuildContext context) async {
    try {
      startLoading();
      final productionYear =
          int.tryParse(productionYearController.text.trim());
      if (productionYear == null) {
        throw const FormatException('Enter a valid vehicle production year.');
      }
      final result = await ApiService.updateDriverProfile(
        vehicleType: _selectedVehicleTypeCode,
        vehicleModel: brandController.text.trim(),
        vehicleColor: colorController.text.trim(),
        vehicleProductionYear: productionYear,
        vehiclePlate: numberPlateController.text.trim(),
      );
      _ensureApiSuccess(result, 'Could not update your vehicle details.');
    } catch (error) {
      if (context.mounted) {
        commonMethods.displaySnackBar(error.toString(), context);
      }
    } finally {
      stopLoading();
    }
  }

  Future<void> updateVehicleImage(BuildContext context) async {
    try {
      startLoading();
      final vehicleImageUrl =
          await uploadImageToFirebaseStorage(_vehicleImage, "VehicleImage");
      final result = await ApiService.updateDriverProfile(
        vehiclePhotoUrl: vehicleImageUrl,
      );
      _ensureApiSuccess(result, 'Could not update the vehicle photo.');
    } catch (error) {
      if (context.mounted) {
        commonMethods.displaySnackBar(error.toString(), context);
      }
    } finally {
      stopLoading();
    }
  }

  Future<void> updateVehicleRegistraionImages(BuildContext context) async {
    try {
      startLoading();
      final vehicleRegistrationFrontImageUrl =
          await uploadImageToFirebaseStorage(
              _vehicleRegistrationFrontImage, "VehicleRegistrationImages");
      final vehicleRegistrationBackImageUrl =
          await uploadImageToFirebaseStorage(
              _vehicleRegistrationBackImage, "VehicleRegistrationImages");
      await _saveDocumentUrl(
        'vehicle_libre',
        'front',
        vehicleRegistrationFrontImageUrl,
      );
      await _saveDocumentUrl(
        'vehicle_libre',
        'back',
        vehicleRegistrationBackImageUrl,
      );
    } catch (error) {
      if (context.mounted) {
        commonMethods.displaySnackBar(error.toString(), context);
      }
    } finally {
      stopLoading();
    }
  }
}
