import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:driver_app/providers/registration_provider.dart';

import '../../../l10n/app_localizations.dart';
import '../registration_form_theme.dart';

class VehicleBasicInfoScreen extends StatefulWidget {
  const VehicleBasicInfoScreen({super.key});

  @override
  State<VehicleBasicInfoScreen> createState() => _VehicleBasicInfoScreenState();
}

class _VehicleBasicInfoScreenState extends State<VehicleBasicInfoScreen> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Consumer<RegistrationProvider>(
      builder: (context, registrationProvider, child) => Scaffold(
        appBar: AppBar(
          title: Text(strings.vehicleInfoTitle),
          centerTitle: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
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
                  registrationProvider.checkVehicleBasicFormValidity();
                }, // Check form validity on changes
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black12),
                        borderRadius: BorderRadius.circular(15),
                        color: Colors.white,
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            offset: Offset(0, 2),
                            blurRadius: 6.0,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          CheckboxListTile(
                            title: Row(
                              children: [
                                Image.asset(
                                  "assets/vehicles/home_car.png",
                                  height: 50,
                                  width: 100,
                                ),
                                const SizedBox(width: 10),
                                Text(strings.carVehicle),
                              ],
                            ),
                            value:
                                registrationProvider.selectedVehicle == "Car",
                            onChanged: (bool? value) {
                              if (value == true) {
                                registrationProvider.setSelectedVehicle("Car");
                              }
                            },
                          ),
                          const SizedBox(height: 5),
                          CheckboxListTile(
                            title: Row(
                              children: [
                                Image.asset(
                                  "assets/vehicles/bike.png",
                                  height: 50,
                                  width: 100,
                                ),
                                const SizedBox(width: 10),
                                Text(strings.bikeVehicle),
                              ],
                            ),
                            value:
                                registrationProvider.selectedVehicle == "Bike",
                            onChanged: (bool? value) {
                              if (value == true) {
                                registrationProvider.setSelectedVehicle("Bike");
                              }
                            },
                          ),
                          const SizedBox(height: 5),
                          CheckboxListTile(
                            title: Row(
                              children: [
                                Image.asset(
                                  "assets/vehicles/auto.png",
                                  height: 50,
                                  width: 100,
                                ),
                                const SizedBox(width: 10),
                                Text(strings.autoVehicle),
                              ],
                            ),
                            value:
                                registrationProvider.selectedVehicle == "Auto",
                            onChanged: (bool? value) {
                              if (value == true) {
                                registrationProvider.setSelectedVehicle("Auto");
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black12),
                        borderRadius: BorderRadius.circular(15),
                        color: Colors.white,
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            offset: Offset(0, 2),
                            blurRadius: 6.0,
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: registrationProvider.brandController,
                            decoration: InputDecoration(
                              labelText: strings.brandField,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12)),
                              ),
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 10),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return strings.brandRequired;
                              }
                              return null;
                            },
                            onChanged: (_) => registrationProvider
                                .checkVehicleBasicFormValidity(),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: registrationProvider.colorController,
                            decoration: InputDecoration(
                              labelText: strings.colorField,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12)),
                              ),
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 10),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return strings.colorRequired;
                              }
                              return null;
                            },
                            onChanged: (_) => registrationProvider
                                .checkVehicleBasicFormValidity(),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller:
                                registrationProvider.productionYearController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: strings.productionYearField,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12)),
                              ),
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 10),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return strings.productionYearRequired;
                              }
                              return null;
                            },
                            onChanged: (_) => registrationProvider
                                .checkVehicleBasicFormValidity(),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller:
                                registrationProvider.numberPlateController,
                            decoration: InputDecoration(
                              labelText: strings.numberPlateField,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12)),
                              ),
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 10),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return strings.numberPlateRequired;
                              }
                              return null;
                            },
                            onChanged: (_) => registrationProvider
                                .checkVehicleBasicFormValidity(),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    SizedBox(
                      width: MediaQuery.of(context).size.width * 0.9,
                      height: MediaQuery.of(context).size.height * 0.09,
                      child: ElevatedButton(
                        onPressed: registrationProvider.isVehicleBasicFormValid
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
                          backgroundColor:
                              registrationProvider.isVehicleBasicFormValid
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
