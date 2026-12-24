import 'package:country_picker/country_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:driver_app/methods/common_method.dart';
import 'package:driver_app/pages/dashboard.dart';
import 'package:driver_app/pages/driverRegistration/driver_registration.dart';
import 'package:driver_app/widgets/blocked_screen.dart';
import 'package:driver_app/widgets/loading_dialog.dart';

import '../../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController phoneController = TextEditingController();

  Country selectedCountry = Country(
    phoneCode: '251',
    countryCode: 'ET',
    e164Sc: 0,
    geographic: true,
    level: 1,
    name: 'Ethiopia',
    example: '911234567',
    displayName: 'Ethiopia',
    displayNameNoCountryCode: 'ET',
    e164Key: '',
  );

  @override
  void dispose() {
    phoneController.dispose();
    super.dispose();
  }

  CommonMethods commonMethods = CommonMethods();

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthenticationProvider>(context);
    return SafeArea(
      child: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Enter Your Mobile Number",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(
                  height: 8,
                ),
                TextFormField(
                  controller: phoneController,
                  maxLength: 13,
                  textInputAction: TextInputAction.done,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  onChanged: (value) {
                    setState(() {});
                  },
                  decoration: InputDecoration(
                    fillColor: Colors.grey,
                    counterText: '',
                    hintText: '0911000000',
                    hintStyle: const TextStyle(
                      color: Colors.grey,
                      fontSize: 18,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
                      //borderSide: BorderSide(color: Colors.black),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
                      //borderSide: BorderSide(color: Colors.black),
                    ),
                    prefixIcon: Container(
                      padding: const EdgeInsets.fromLTRB(8.0, 12.0, 8.0, 12.0),
                      child: InkWell(
                        onTap: () {
                          showCountryPicker(
                            context: context,
                            countryListTheme: const CountryListThemeData(
                                borderRadius: BorderRadius.zero,
                                bottomSheetHeight: 400),
                            onSelect: (value) {
                              setState(() {
                                selectedCountry = value;
                              });
                            },
                          );
                        },
                        child: Text(
                          ' +${selectedCountry.phoneCode}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    suffixIcon: phoneController.text.trim().length >= 9
                        ? Container(
                            height: 20,
                            width: 20,
                            margin: const EdgeInsets.all(10.0),
                            decoration: const BoxDecoration(
                                shape: BoxShape.circle, color: Colors.black),
                            child: const Icon(
                              Icons.done,
                              size: 20,
                              color: Colors.white,
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(
                  height: 15,
                ),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.9,
                  height: MediaQuery.of(context).size.height * 0.07,
                  child: ElevatedButton(
                    onPressed:
                        sendPhoneNumber, // Correctly call the sendPhoneNumber function
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: authProvider.isLoading
                        ? const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          )
                        : const Text(
                            "Continue",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ),
                const SizedBox(
                  height: 15,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Divider(
                        indent: 0,
                        color: Colors.grey.shade400,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Text(
                        "Or",
                        style: TextStyle(
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: Colors.grey.shade400,
                        endIndent: 0,
                      ),
                    )
                  ],
                ),
                const SizedBox(
                  height: 15,
                ),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.9,
                  height: MediaQuery.of(context).size.height * 0.07,
                  child: ElevatedButton(
                    onPressed: authProvider.isLoading
                        ? null
                        : () async {
                            if (!authProvider.isLoading) {
                              await authProvider.signInWithGoogle(
                                context,
                                () async {
                                  bool userExists =
                                      await authProvider.checkUserExistById();
                                  bool userExistsInDatabase =
                                      await authProvider.checkUserExistByEmail(
                                    authProvider
                                        .firebaseAuth.currentUser!.email!
                                        .toString(),
                                  );
                                  print("User Exists: $userExists");
                                  print(
                                      "User Exist in datbase response $userExistsInDatabase");

                                  if (userExists) {
                                    if (userExistsInDatabase) {
                                      // Check if the driver is blocked
                                      bool isBlocked = await authProvider
                                          .checkIfDriverIsBlocked();

                                      if (isBlocked) {
                                        // Navigate to Block Screen if blocked
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(
                                              builder: (context) =>
                                                  const BlockedScreen()), // Replace with your actual Block Screen
                                        );
                                      } else {
                                        // Get user data from database if not blocked
                                        await authProvider
                                            .getUserDataFromFirebaseDatabase();

                                        // Check if driver's profile is complete
                                        bool isDriverComplete =
                                            await authProvider
                                                .checkDriverFieldsFilled();

                                        if (isDriverComplete) {
                                          navigate(isSingedIn: true);
                                        } else {
                                          navigate(isSingedIn: false);
                                          commonMethods.displaySnackBar(
                                              "Fill your missing information!",
                                              context);
                                        }
                                      }
                                    } else {
                                      // Navigate to user registration if user doesn't exist in database
                                      navigate(isSingedIn: false);
                                    }
                                  } else {
                                    // Navigate to user information screen if user doesn't exist
                                    navigate(isSingedIn: false);
                                  }
                                },
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade400,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: authProvider.isGoogleSigInLoading
                        ? const Center(
                            child: CircularProgressIndicator(
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.black),
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.airplanemode_active,
                                color: Colors.black,
                              ),
                              const SizedBox(width: 5),
                              const Text(
                                "Continue with Google",
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(
                  height: 15,
                ),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.9,
                  height: MediaQuery.of(context).size.height * 0.07,
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade400,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    label: const Text(
                      "Continue with Apple",
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 14,
                      ),
                    ),
                    icon: const Icon(
                      Icons.apple,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 15,
                ),
                Container(
                  width: MediaQuery.of(context).size.width * 0.9,
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade700, width: 1.5),
                  ),
                  child: TextButton.icon(
                    onPressed: () => startDemoSession(),
                    icon: const Icon(Icons.flash_on, color: Colors.deepOrange),
                    label: const Text(
                      "⚡ Quick Demo Login / ፈጣን ሙከራ (1-Tap)",
                      style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(
                  height: 15,
                ),
                const Text(
                  "By proceeding, you consent to get calls, WhatsApp or SMS messages, including by automated means, from Debre Markos Smart Meter Taxi to the number provided.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void sendPhoneNumber() {
    final authRepo =
        Provider.of<AuthenticationProvider>(context, listen: false);
    String phoneNumber = phoneController.text.trim();

    // Remove any spaces or dashes
    phoneNumber = phoneNumber.replaceAll(RegExp(r'[\s\-]'), '');

    // Strip leading 0 if present (e.g. 0911000000 -> 911000000)
    if (phoneNumber.startsWith('0')) {
      phoneNumber = phoneNumber.substring(1);
    }

    // Validate Ethiopian format (9 or 7 followed by 8 digits, total 9 digits) or general international
    bool isValid = false;
    if (selectedCountry.phoneCode == '251') {
      isValid = RegExp(r'^[79][0-9]{8}$').hasMatch(phoneNumber);
    } else {
      isValid = RegExp(r'^[0-9]{7,14}$').hasMatch(phoneNumber);
    }

    if (!isValid) {
      commonMethods.displaySnackBar(
        "Please enter a valid Ethiopian mobile number (e.g. 0911000000 or 0711000000).",
        context,
      );
      return;
    }

    // Append country code
    String fullPhoneNumber = '+${selectedCountry.phoneCode}$phoneNumber';

    // Proceed with phone number authentication
    authRepo.signInWithPhone(
      context: context,
      phoneNumber: fullPhoneNumber,
    );
  }

  void startDemoSession() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const LoadingDialog(messageText: "Starting Demo Driver Session..."),
    );
    try {
      UserCredential cred;
      try {
        cred = await FirebaseAuth.instance.signInAnonymously();
      } catch (_) {
        try {
          cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: "demo.driver@debremarkos.com",
            password: "password123456",
          );
        } catch (_) {
          cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: "demo.driver@debremarkos.com",
            password: "password123456",
          );
        }
      }

      DatabaseReference driverRef =
          FirebaseDatabase.instance.ref().child("drivers").child(cred.user!.uid);
      await driverRef.update({
        "id": cred.user!.uid,
        "name": "Demo Driver (አሽከርካሪ)",
        "firstName": "Demo",
        "secondName": "Driver",
        "phone": "+251911000000",
        "email": "demo.driver@debremarkos.com",
        "blockStatus": "no",
        "address": "Debre Markos, Menelik Square",
        "earnings": "0",
        "driverRattings": "5",
        "vehicleInfo": {
          "brand": "Bajaj RE / ባጃጅ",
          "color": "Blue",
          "productionYear": "2024",
          "type": "Bajaj",
          "registrationPlateNumber": "3-AA-12345",
        },
        "car_details": {
          "car_color": "Blue",
          "car_model": "Bajaj RE / ባጃጅ",
          "car_number": "3-AA-12345",
          "type": "Bajaj"
        }
      });

      if (!mounted) return;
      Navigator.pop(context);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const Dashboard()),
        (route) => false,
      );
    } catch (err) {
      if (!mounted) return;
      Navigator.pop(context);
      commonMethods.displaySnackBar("Demo error: ${err.toString()}", context);
    }
  }

  void navigate({required bool isSingedIn}) {
    if (isSingedIn) {
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const Dashboard()),
          (route) => false);
    } else {
      Navigator.push(context,
          MaterialPageRoute(builder: (context) => DriverRegistration()));
    }
  }
}
