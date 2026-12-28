import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/language_settings.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool soundAlertsEnabled = true;
  bool vibrationEnabled = true;
  bool autoAcceptBids = false;
  String mapStyle = 'Normal';

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          strings.settingsTitle,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader(strings.preferences),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language, color: Colors.indigo),
                  title: Text(strings.selectLanguage),
                  subtitle: Text(
                    LanguageSettings.selectedLocale.languageCode == 'am'
                        ? strings.amharicDefault
                        : strings.englishUS,
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => LanguageSettings.showPicker(context),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up, color: Colors.indigo),
                  title: Text(strings.audioAlerts),
                  subtitle: Text(strings.playAlertSound),
                  value: soundAlertsEnabled,
                  onChanged: (val) => setState(() => soundAlertsEnabled = val),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration, color: Colors.indigo),
                  title: Text(strings.vibration),
                  subtitle: Text(strings.vibrateIncomingBooking),
                  value: vibrationEnabled,
                  onChanged: (val) => setState(() => vibrationEnabled = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader(strings.dispatchNavigation),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.map, color: Colors.indigo),
                  title: Text(strings.mapTheme),
                  subtitle: Text(
                    mapStyle == 'Normal'
                        ? strings.standardMap
                        : mapStyle == 'Night Mode (ምሽት)'
                            ? strings.nightMode
                            : strings.retroMap,
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (c) => SimpleDialog(
                        title: Text(strings.chooseMapStyle),
                        children: [
                          SimpleDialogOption(
                            onPressed: () {
                              setState(() => mapStyle = 'Normal');
                              Navigator.pop(c);
                            },
                            child: Text(strings.standardMap),
                          ),
                          SimpleDialogOption(
                            onPressed: () {
                              setState(() => mapStyle = 'Night Mode (ምሽት)');
                              Navigator.pop(c);
                            },
                            child: Text(strings.nightMode),
                          ),
                          SimpleDialogOption(
                            onPressed: () {
                              setState(() => mapStyle = 'Retro (ሬትሮ)');
                              Navigator.pop(c);
                            },
                            child: Text(strings.retroMap),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.orange),
                  title: Text(strings.clearMapCache),
                  subtitle: Text(strings.clearMapCacheInfo),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(strings.cacheCleared),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader(strings.aboutApplication),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.local_taxi, color: Colors.indigo),
                  title: const Text('Debre Markos Smart Meter Taxi'),
                  subtitle: Text(strings.driverVersion),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.verified, color: Colors.green),
                  title: Text(strings.eastGojjamAssociation),
                  subtitle: Text(strings.officialMunicipalDeployment),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.black54,
        ),
      ),
    );
  }
}
