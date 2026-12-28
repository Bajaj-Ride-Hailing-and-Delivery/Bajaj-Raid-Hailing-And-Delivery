import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:driver_app/methods/common_method.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/registration_provider.dart';

class CnincUpdateScreen extends StatefulWidget {
  const CnincUpdateScreen({super.key});

  @override
  State<CnincUpdateScreen> createState() => _CnincUpdateScreenState();
}
CommonMethods commonMethods = CommonMethods();
final _formKey = GlobalKey<FormState>();

class _CnincUpdateScreenState extends State<CnincUpdateScreen> {
  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Consumer<RegistrationProvider>(
      builder: (context, registrationProvider, child) => Scaffold(
        appBar: AppBar(
          title: Text(strings.kebeleIdTitle),
          centerTitle: true,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                strings.closeAction,
                style: const TextStyle(color: Colors.black),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Kebele ID Front Side Upload
                  _buildImagePickerFront(
                      context,
                      strings.kebeleIdFront,
                      registrationProvider.cnincFrontImage,
                      () => registrationProvider.pickAndCropCnincImage(true)),
                  const SizedBox(height: 16),

                  // Kebele ID Back Side Upload
                  _buildImagePickerBack(
                      context,
                      strings.kebeleIdBack,
                      registrationProvider.cnincBackImage,
                      () => registrationProvider.pickAndCropCnincImage(false)),
                  const SizedBox(height: 16),

                  // Kebele ID Number TextField
                  Container(
                    padding: const EdgeInsets.all(16),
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
                    child: TextFormField(
                      controller: registrationProvider.cnicController,
                      decoration: InputDecoration(
                          labelText: strings.kebeleIdNumber,
                          hintText: strings.kebeleIdExample,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                              borderSide: BorderSide())),
                      keyboardType: TextInputType.text,
                      maxLength: 25,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return strings.idNumberRequired;
                        }
                        if (value.trim().length < 4) {
                          return strings.validIdNumber;
                        }
                        return null;
                      },
                      onChanged: (value) =>
                          registrationProvider.checkCNICFormValidity(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Submit button
                  SizedBox(
                    width: MediaQuery.of(context).size.width * 0.9,
                    height: MediaQuery.of(context).size.height * 0.07,
                    child: ElevatedButton(
                      onPressed: registrationProvider.isFormValidCninc &&
                              registrationProvider.isLoading == false
                          ? () async {
                              if (_formKey.currentState?.validate() == true) {
                                try {
                                  await registrationProvider
                                      .updateCnincInfo(context);
                                                                    commonMethods.displaySnackBar(
                                                                        strings.dataUpdated, context);
                                } catch (e) {
                                  print("Error while saving data: $e");
                                } finally {}
                              }
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: registrationProvider.isFormValidCninc
                            ? Colors.green
                            : Colors.grey,
                      ),
                      child: registrationProvider.isLoading
                          ? const CircularProgressIndicator(
                              color: Colors.black,
                            )
                          : Text(
                              strings.updateAction,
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
}

Widget _buildImagePickerFront(BuildContext context, String label,
    XFile? imageFile, VoidCallback onPressed) {
  final strings = AppLocalizations.of(context)!;
  return Container(
    decoration: BoxDecoration(
      border: Border.all(color: Colors.black12),
      borderRadius: BorderRadius.circular(15),
      color: Colors.white,
      boxShadow: const [
        BoxShadow(color: Colors.black12, offset: Offset(0, 2), blurRadius: 6.0),
      ],
    ),
    child: Column(
      children: [
        const SizedBox(
          height: 16,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(label),
        ),
        const SizedBox(height: 16),
        imageFile != null
            ? Image.file(File(imageFile.path), height: 150)
            : Image.asset('assets/auth/cnic-front.png', height: 150),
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
            icon: const Icon(
              Icons.camera_alt,
              color: Colors.black87,
            ),
            label: Text(
              strings.addPhoto,
              style: const TextStyle(color: Colors.black87),
            ),
          ),
        ),
        const SizedBox(
          height: 16,
        ),
      ],
    ),
  );
}

Widget _buildImagePickerBack(BuildContext context, String label,
    XFile? imageFile, VoidCallback onPressed) {
  final strings = AppLocalizations.of(context)!;
  return Container(
    decoration: BoxDecoration(
      border: Border.all(color: Colors.black12),
      borderRadius: BorderRadius.circular(15),
      color: Colors.white,
      boxShadow: const [
        BoxShadow(color: Colors.black12, offset: Offset(0, 2), blurRadius: 6.0),
      ],
    ),
    child: Column(
      children: [
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(label),
        ),
        imageFile != null
            ? Image.file(File(imageFile.path), height: 150)
            : Image.asset('assets/auth/cnic-back.png', height: 150),
        const SizedBox(height: 16),
        Container(
          width: 200,
          height: 40,
          decoration: BoxDecoration(
              border: Border.all(color: Colors.black54),
              borderRadius: BorderRadius.circular(12)),
          child: TextButton.icon(
            onPressed: onPressed,
            icon: const Icon(
              Icons.camera_alt,
              color: Colors.black87,
            ),
            label: Text(
              strings.addPhoto,
              style: const TextStyle(color: Colors.black87),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    ),
  );
}
