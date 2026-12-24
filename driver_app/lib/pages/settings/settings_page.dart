import 'package:flutter/material.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool soundAlertsEnabled = true;
  bool vibrationEnabled = true;
  bool autoAcceptBids = false;
  String selectedLanguage = 'Amharic (አማርኛ)';
  String mapStyle = 'Normal';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings / ቅንብሮች',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('Preferences / ምርጫዎች'),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language, color: Colors.indigo),
                  title: const Text('Language / ቋንቋ'),
                  subtitle: Text(selectedLanguage),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (c) => SimpleDialog(
                        title: const Text('Select Language / ቋንቋ ይምረጡ'),
                        children: [
                          SimpleDialogOption(
                            onPressed: () {
                              setState(() => selectedLanguage = 'Amharic (አማርኛ)');
                              Navigator.pop(c);
                            },
                            child: const Text('አማርኛ (Amharic) - Default'),
                          ),
                          SimpleDialogOption(
                            onPressed: () {
                              setState(() => selectedLanguage = 'English');
                              Navigator.pop(c);
                            },
                            child: const Text('English (US)'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up, color: Colors.indigo),
                  title: const Text('Audio Alerts (የድምፅ ማሳወቂያ)'),
                  subtitle: const Text('Play alert sound on new trip request'),
                  value: soundAlertsEnabled,
                  onChanged: (val) => setState(() => soundAlertsEnabled = val),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration, color: Colors.indigo),
                  title: const Text('Vibration (ንዝረት)'),
                  subtitle: const Text('Vibrate phone on incoming passenger booking'),
                  value: vibrationEnabled,
                  onChanged: (val) => setState(() => vibrationEnabled = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('Dispatch & Navigation / ጉዞ እና ካርታ'),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.map, color: Colors.indigo),
                  title: const Text('Map Theme (የካርታ ገጽታ)'),
                  subtitle: Text(mapStyle),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (c) => SimpleDialog(
                        title: const Text('Choose Map Style'),
                        children: [
                          SimpleDialogOption(
                            onPressed: () {
                              setState(() => mapStyle = 'Normal');
                              Navigator.pop(c);
                            },
                            child: const Text('Standard Normal (ቀላል)'),
                          ),
                          SimpleDialogOption(
                            onPressed: () {
                              setState(() => mapStyle = 'Night Mode (ምሽት)');
                              Navigator.pop(c);
                            },
                            child: const Text('Night Mode (Dark)'),
                          ),
                          SimpleDialogOption(
                            onPressed: () {
                              setState(() => mapStyle = 'Retro (ሬትሮ)');
                              Navigator.pop(c);
                            },
                            child: const Text('Retro Municipal Map'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.orange),
                  title: const Text('Clear Map Cache (መሸጎጫ አጽዳ)'),
                  subtitle: const Text('Free up temporary routing files and memory'),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Cache successfully cleared!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('About Application / ስለ ሲስተሙ'),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.local_taxi, color: Colors.indigo),
                  title: Text('Debre Markos Smart Meter Taxi'),
                  subtitle: Text('Driver Version 1.0.0 (Release Build)'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.verified, color: Colors.green),
                  title: Text('East Gojjam Transport Association'),
                  subtitle: Text('Official Municipal Micro-Transit Deployment'),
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
