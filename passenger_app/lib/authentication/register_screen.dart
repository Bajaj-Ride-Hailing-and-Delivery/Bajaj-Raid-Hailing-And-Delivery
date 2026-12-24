import 'package:country_picker/country_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:passenger_app/appInfo/auth_provider.dart';
import 'package:passenger_app/authentication/user_information_screen.dart';
import 'package:passenger_app/methods/common_methods.dart';
import 'package:passenger_app/pages/blocked_screen.dart';
import 'package:passenger_app/pages/home_page.dart';
import 'package:passenger_app/widgets/loading_dialog.dart';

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
                const SizedBox(height: 8),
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
                    hintStyle: const TextStyle(color: Colors.grey, fontSize: 18),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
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
                            child: const Icon(Icons.done,
                                size: 20, color: Colors.white),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.9,
                  height: MediaQuery.of(context).size.height * 0.07,
                  child: ElevatedButton(
                    onPressed: sendPhoneNumber,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: authProvider.isLoading
                        ? const CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white)
                        : const Text("Continue",
                            style:
                                TextStyle(color: Colors.white, fontSize: 14)),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                        child: Divider(
                            indent: 0, color: Colors.grey.shade400)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Text("Or",
                          style: TextStyle(color: Colors.grey.shade400)),
                    ),
                    Expanded(
                        child: Divider(
                            color: Colors.grey.shade400, endIndent: 0)),
                  ],
                ),
                const SizedBox(height: 15),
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
                                  bool userExits =
                                      await authProvider.checkUserExistById();
                                  bool userExistInDatabase =
                                      await authProvider.checkUserExistByEmail(
                                          authProvider.firebaseAuth
                                              .currentUser!.email!
                                              .toString());
                                  if (userExits) {
                                    if (userExistInDatabase) {
                                      bool isBlocked = await authProvider
                                          .checkIfUserIsBlocked();
                                      if (isBlocked) {
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(
                                              builder: (context) =>
                                                  const BlockedScreen()),
                                        );
                                      } else {
                                        await authProvider
                                            .getUserDataFromFirebaseDatabase();
                                        navigate(isSingedIn: true);
                                      }
                                    }
                                  } else {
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
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.black),
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.airplanemode_active,
                                  color: Colors.black),
                              SizedBox(width: 5),
                              Text("Continue with Google",
                                  style: TextStyle(
                                      color: Colors.black, fontSize: 14)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.9,
                  height: MediaQuery.of(context).size.height * 0.07,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      commonMethods.displaySnackBar(
                        "Apple Sign-In is only available on iOS devices.",
                        context,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade400,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5)),
                    ),
                    label: const Text("Continue with Apple",
                        style: TextStyle(color: Colors.black, fontSize: 14)),
                    icon: const Icon(Icons.apple, color: Colors.black),
                  ),
                ),
                const SizedBox(height: 15),
                Container(
                  width: MediaQuery.of(context).size.width * 0.9,
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: Colors.amber.shade700, width: 1.5),
                  ),
                  child: TextButton.icon(
                    onPressed: () => startDemoSession(),
                    icon: const Icon(Icons.flash_on, color: Colors.deepOrange),
                    label: const Text(
                      "⚡ Quick Demo Login / ፈጣን ሙከራ (1-Tap)",
                      style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  "By proceeding, you consent to get calls, WhatsApp or SMS messages, including by automated means, from Debre Markos Smart Meter Taxi to the number provided.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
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
    String phoneNumber =
        phoneController.text.trim().replaceAll(RegExp(r'[\s\-]'), '');

    if (phoneNumber.startsWith('0')) {
      phoneNumber = phoneNumber.substring(1);
    }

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

    String fullPhoneNumber = '+${selectedCountry.phoneCode}$phoneNumber';
    authRepo.signInWithPhone(context: context, phoneNumber: fullPhoneNumber);
  }

  void startDemoSession() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => LoadingDialog(messageText: "Starting Demo Session..."),
    );
    try {
      UserCredential cred;
      try {
        cred = await FirebaseAuth.instance.signInAnonymously();
      } catch (_) {
        try {
          cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: "demo.passenger@debremarkos.com",
            password: "password123456",
          );
        } catch (_) {
          cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: "demo.passenger@debremarkos.com",
            password: "password123456",
          );
        }
      }

      DatabaseReference userRef = FirebaseDatabase.instance
          .ref()
          .child("users")
          .child(cred.user!.uid);
      await userRef.update({
        "id": cred.user!.uid,
        "name": "Demo Passenger (ተሳፋሪ)",
        "phone": "+251911000000",
        "email": "demo.passenger@debremarkos.com",
        "blockStatus": "no",
      });

      if (!mounted) return;
      Navigator.pop(context);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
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
          MaterialPageRoute(builder: (context) => const HomePage()),
          (route) => false);
    } else {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => const UserInformationScreen()));
    }
  }
}
