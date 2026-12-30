import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:driver_app/providers/registration_provider.dart';

import '../../l10n/app_localizations.dart';
import 'registration_form_theme.dart';

class SelfieScreen extends StatefulWidget {
  const SelfieScreen({super.key});

  @override
  State<SelfieScreen> createState() => _SelfieScreenState();
}

class _SelfieScreenState extends State<SelfieScreen> {
  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Consumer<RegistrationProvider>(
      builder: (context, registrationProvider, child) => Scaffold(
        appBar: AppBar(
          title: Text(strings.selfieWithIdTitle),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildImagePicker(
                      context,
                      strings.selfieWithIdTitle,
                      registrationProvider.cnicWithSelfieImage,
                      registrationProvider.pickCnincImageWithSelfie,
                      strings.selfieWithIdInstructions),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: MediaQuery.of(context).size.width * 0.9,
                    height: MediaQuery.of(context).size.height * 0.09,
                    child: ElevatedButton(
                      onPressed:
                          registrationProvider.cnicWithSelfieImage != null
                              ? () async {
                                  try {
                                    //await registrationProvider.saveUserData();
                                    Navigator.pop(context, true);
                                  } catch (e) {
                                    print("Error while saving data: $e");
                                  } finally {}
                                }
                              : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            registrationProvider.cnicWithSelfieImage != null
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
    );
  }

  Widget _buildImagePicker(BuildContext context, String label, XFile? imageFile,
      VoidCallback onPressed, String description) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(15),
        color: Colors.white,
        boxShadow: const [
          BoxShadow(
              color: Colors.black12, offset: Offset(0, 2), blurRadius: 6.0),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(label),
          ),
          const SizedBox(height: 16),
          imageFile != null
              ? Image.file(File(imageFile.path), height: 200)
              : Image.asset('assets/auth/selfie-with-id.png', height: 200),
          const SizedBox(height: 16),
          Container(
            width: 200,
            height: 40,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black54),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.camera_alt, color: Colors.black87),
              label: Text(
                AppLocalizations.of(context)!.addPhoto,
                style: const TextStyle(color: Colors.black87),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30.0),
            child: Text(
              description,
              textAlign: TextAlign.justify,
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
