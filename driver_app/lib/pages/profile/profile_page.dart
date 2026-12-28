import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:driver_app/pages/profileUpdation/driver_main_info.dart';
import 'package:driver_app/pages/settings/settings_page.dart';
import 'package:driver_app/pages/help/help_center_page.dart';
import 'package:driver_app/pages/maintenance/maintenance_tracker_page.dart';
import 'package:driver_app/providers/auth_provider.dart';
import 'package:driver_app/providers/registration_provider.dart';

import '../../global/global.dart';
import '../../l10n/app_localizations.dart';
import '../../services/language_settings.dart';
import '../../widgets/ratting_stars.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    Provider.of<RegistrationProvider>(context, listen: false)
        .retrieveCurrentDriverInfo();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthenticationProvider>(context);
    final strings = AppLocalizations.of(context)!;

    return SafeArea(
      child: Scaffold(
        body: ListView(
          children: [
            //image
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 40, bottom: 20),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  width: MediaQuery.of(context).size.width * 0.9,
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
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Stack(
                        children: [
                          Container(
                            width: 100.0,
                            height: 70.0,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                            child: driverPhoto.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: driverPhoto,
                                    imageBuilder: (context, imageProvider) =>
                                        Container(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        image: DecorationImage(
                                          image: imageProvider,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    placeholder: (context, url) =>
                                        const CircularProgressIndicator(),
                                    errorWidget: (context, url, error) =>
                                        const Icon(Icons.person, size: 40),
                                  )
                                : const CircleAvatar(
                                    backgroundColor: Colors.indigo,
                                    child: Icon(Icons.person,
                                        color: Colors.white, size: 36),
                                  ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.fromLTRB(0, 0, 0, 4),
                                child: Text(
                                  "$driverName $driverSecondName",
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                              Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.phone,
                                    size: 12.0,
                                  ),
                                  Flexible(
                                    child: Container(
                                      padding:
                                          const EdgeInsets.fromLTRB(8, 4, 4, 4),
                                      child: Text(
                                        driverPhone,
                                        style: const TextStyle(
                                          fontSize: 12,
                                        ),
                                        overflow: TextOverflow.visible,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (driverEmail.isNotEmpty)
                                Row(
                                  children: <Widget>[
                                    const Icon(
                                      Icons.email,
                                      size: 12.0,
                                    ),
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(
                                            8, 4, 4, 4),
                                        child: Text(
                                          driverEmail,
                                          style: const TextStyle(fontSize: 12),
                                          overflow: TextOverflow
                                              .visible, // Allow text to wrap
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              if (address.isNotEmpty)
                                Row(
                                  children: <Widget>[
                                    const Icon(
                                      Icons.location_city,
                                      size: 12.0,
                                    ),
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(
                                            8, 4, 4, 4),
                                        child: Text(
                                          address,
                                          style: const TextStyle(fontSize: 12),
                                          overflow: TextOverflow
                                              .visible, // Allow text to wrap
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(
                                height: 5,
                              ),
                              RatingStars(ratting: ratting),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(10),
              width: MediaQuery.of(context).size.width * 0.9,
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
              child: ListTile(
                leading: const Icon(Icons.language),
                title: Text(strings.selectLanguage),
                subtitle: Text(
                  LanguageSettings.selectedLocale.languageCode == 'am'
                      ? strings.amharicDefault
                      : strings.englishUS,
                ),
                onTap: () => LanguageSettings.showPicker(context),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(10),
              width: MediaQuery.of(context).size.width * 0.9,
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
              child: InkWell(
                onTap: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => DriverMainInfo()));
                },
                child: ListTile(
                  leading: const Icon(Icons.verified_user),
                  title: Text(
                    strings.yourProfile,
                  ),
                  trailing: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            Container(
              padding: const EdgeInsets.all(10),
              width: MediaQuery.of(context).size.width * 0.9,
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
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const MaintenanceTrackerPage(),
                    ),
                  );
                },
                child: ListTile(
                  leading: const Icon(Icons.build_outlined),
                  title: Text(strings.vehicleMaintenance),
                  trailing: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            Container(
              padding: const EdgeInsets.all(10),
              width: MediaQuery.of(context).size.width * 0.9,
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
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingsPage(),
                    ),
                  );
                },
                child: ListTile(
                  leading: const Icon(Icons.settings),
                  title: Text(strings.settings),
                  trailing: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            Container(
              padding: const EdgeInsets.all(10),
              width: MediaQuery.of(context).size.width * 0.9,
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
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const HelpCenterPage(),
                    ),
                  );
                },
                child: ListTile(
                  leading: const Icon(Icons.help_center),
                  title: Text(strings.helpCenter),
                  trailing: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
            backgroundColor: Colors.red,
            onPressed: () async {
              await authProvider.signOut(context);
            },
            label: Text(
              strings.logout,
              style: const TextStyle(color: Colors.white),
            )),
      ),
    );
  }
}
