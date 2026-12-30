import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:driver_app/providers/auth_provider.dart';
import 'package:driver_app/providers/registration_provider.dart';
import '../../l10n/app_localizations.dart';
import 'registration_form_theme.dart';

class BasicInfoScreen extends StatefulWidget {
  const BasicInfoScreen({super.key});

  @override
  _BasicInfoScreenState createState() => _BasicInfoScreenState();
}

class _BasicInfoScreenState extends State<BasicInfoScreen> {
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final authProvider =
        Provider.of<AuthenticationProvider>(context, listen: false);
    final registrationProvider =
        Provider.of<RegistrationProvider>(context, listen: false);
    registrationProvider.initFields(authProvider);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Consumer<RegistrationProvider>(
      builder: (context, registrationProvider, child) => Scaffold(
        appBar: AppBar(
          title: Text(
            strings.basicInfoTitle,
            style: const TextStyle(color: Color(0xFFFFB300)),
          ),
          centerTitle: true,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                strings.closeAction,
                style: const TextStyle(color: Color(0xFFFFB300)),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Theme(
            data: registrationFormTheme(context),
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                onChanged: () {
                  registrationProvider.checkBasicFormValidity();
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Image upload section
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black12),
                        borderRadius: BorderRadius.circular(15),
                        color: Colors.white,
                        boxShadow: const [
                          BoxShadow(
                              color: Colors.black12,
                              offset: Offset(0, 2),
                              blurRadius: 6.0),
                        ],
                      ),
                      width: double.infinity,
                      child: Column(
                        children: [
                          const SizedBox(height: 16),
                          CircleAvatar(
                            radius: 60,
                            backgroundImage: registrationProvider
                                        .profilePhoto !=
                                    null
                                ? FileImage(File(
                                    registrationProvider.profilePhoto!.path))
                                : const AssetImage('assets/auth/user.jpg')
                                    as ImageProvider,
                            backgroundColor: Colors.black,
                          ),
                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.black54),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: TextButton.icon(
                              onPressed: () {
                                registrationProvider
                                    .pickProfileImageFromGallary();
                              },
                              label: Text(
                                strings.addProfilePhoto,
                                style: const TextStyle(color: Colors.black87),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black12),
                        borderRadius: BorderRadius.circular(15),
                        color: Colors.white,
                        boxShadow: const [
                          BoxShadow(
                              color: Colors.black12,
                              offset: Offset(0, 2),
                              blurRadius: 6.0),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextFormField(
                              controller:
                                  registrationProvider.firstNameController,
                              decoration: InputDecoration(
                                labelText: strings.firstNameField,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(15)),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return strings.firstNameRequired;
                                }
                                return null;
                              },
                              onChanged: (_) =>
                                  registrationProvider.checkBasicFormValidity(),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller:
                                  registrationProvider.lastNameController,
                              decoration: InputDecoration(
                                labelText: strings.lastNameField,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(15)),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return strings.lastNameRequired;
                                }
                                return null;
                              },
                              onChanged: (_) =>
                                  registrationProvider.checkBasicFormValidity(),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: registrationProvider.emailController,
                              decoration: InputDecoration(
                                labelText: strings.emailField,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(15)),
                                ),
                              ),
                              validator: (value) {
                                if (value == null ||
                                    value.isEmpty ||
                                    !value.contains('@gmail.com')) {
                                  return strings.validEmailRequired;
                                }
                                return null;
                              },
                              onChanged: (_) =>
                                  registrationProvider.checkBasicFormValidity(),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller:
                                  registrationProvider.addressController,
                              decoration: InputDecoration(
                                labelText: strings.addressField,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(15)),
                                ),
                              ),
                              validator: (value) {
                                if (value == null ||
                                    value.isEmpty ||
                                    value.length < 10) {
                                  return strings.validAddressRequired;
                                }
                                return null;
                              },
                              onChanged: (_) =>
                                  registrationProvider.checkBasicFormValidity(),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: registrationProvider.phoneController,
                              decoration: InputDecoration(
                                labelText: strings.phoneNumberField,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(15)),
                                ),
                              ),
                              validator: (value) {
                                if (value == null ||
                                    value.isEmpty ||
                                    value.length < 13) {
                                  return strings.phoneNumberInvalid;
                                }
                                return null;
                              },
                              onChanged: (_) =>
                                  registrationProvider.checkBasicFormValidity(),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: registrationProvider.dobController,
                              decoration: InputDecoration(
                                labelText: strings.dateOfBirthField,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(15)),
                                ),
                              ),
                              onTap: () async {
                                DateTime? pickedDate = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime.now(),
                                  firstDate: DateTime(1900),
                                  lastDate: DateTime.now(),
                                );
                                if (pickedDate != null) {
                                  registrationProvider.dobController.text =
                                      "${pickedDate.day}/${pickedDate.month}/${pickedDate.year}";
                                  registrationProvider.checkBasicFormValidity();
                                }
                              },
                              readOnly: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: MediaQuery.of(context).size.width * 0.9,
                      height: MediaQuery.of(context).size.height * 0.09,
                      child: ElevatedButton(
                        onPressed: registrationProvider.isFormValidBasic
                            ? () async {
                                if (_formKey.currentState?.validate() == true) {
                                  try {
                                    //await registrationProvider.saveUserData();
                                    Navigator.pop(context, true);
                                  } catch (e) {
                                    print("Error while saving data: $e");
                                  } finally {}
                                }
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: registrationProvider.isFormValidBasic
                              ? Colors.green
                              : Colors.grey,
                        ),
                        child: Text(
                          strings.done,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
