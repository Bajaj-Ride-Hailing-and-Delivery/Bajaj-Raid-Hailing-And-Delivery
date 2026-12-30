import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:passenger_app/appInfo/auth_provider.dart';
import 'package:passenger_app/global/global_var.dart';
import 'package:passenger_app/l10n/app_localizations.dart';
import 'package:passenger_app/pages/about_page.dart';
import 'package:passenger_app/pages/profile_page.dart';
import 'package:passenger_app/pages/referral_page.dart';
import 'package:passenger_app/pages/trips_history_page.dart';
import 'package:passenger_app/widgets/sign_out_dialog.dart';
import 'package:passenger_app/services/language_settings.dart';

class CustomDrawer extends StatelessWidget {
  final String userName;
  final AuthenticationProvider authProvider;

  const CustomDrawer({
    super.key,
    required this.userName,
    required this.authProvider,
  });

  void _callNumber(BuildContext context, String phone) async {
    final strings = AppLocalizations.of(context)!;
    final uri = Uri.parse('tel:$phone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${strings.cannotInitiateCall} $phone')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${strings.dialerError} $e')),
        );
      }
    }
  }

  void _showEmergencyDialog(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.emergency, color: Colors.red, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  strings.emergencySos,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                strings.emergencyServicesAvailable,
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              _buildSosContactTile(
                ctx,
                icon: Icons.local_police,
                title: strings.cityPolice,
                phone: '991',
                subText:
                    '${strings.shortNumber}: 991 | ${strings.landlineNumber}: 058-771-1288',
              ),
              const Divider(),
              _buildSosContactTile(
                ctx,
                icon: Icons.local_hospital,
                title: strings.hospitalAmbulance,
                phone: '907',
                subText:
                    '${strings.ambulanceNumber}: 907 | ${strings.officeNumber}: 058-771-1622',
              ),
              const Divider(),
              _buildSosContactTile(
                ctx,
                icon: Icons.fire_truck,
                title: strings.fireDisaster,
                phone: '939',
                subText: '${strings.emergencyNumber}: 939',
              ),
              const Divider(),
              _buildSosContactTile(
                ctx,
                icon: Icons.traffic,
                title: strings.trafficDepartment,
                phone: '0587712020',
                subText: '${strings.officeNumber}: 058-771-2020',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(strings.close),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSosContactTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String phone,
    required String subText,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: Colors.red.shade50,
        child: Icon(icon, color: Colors.red.shade700),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      ),
      subtitle: Text(
        subText,
        style: const TextStyle(fontSize: 12),
      ),
      trailing: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        icon: const Icon(Icons.call, size: 16),
        label: Text(
          AppLocalizations.of(context)!.call,
          style: const TextStyle(fontSize: 12),
        ),
        onPressed: () => _callNumber(context, phone),
      ),
    );
  }

  void _showTariffDialog(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.local_taxi, color: Colors.amber, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  strings.bajajTariffs,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTariffRow(strings.baseFare, '25 ETB'),
              _buildTariffRow(strings.distanceRate, '15 ETB / km'),
              _buildTariffRow(strings.timeRate, '1 ETB / min'),
              _buildTariffRow(strings.minimumFare, '30 ETB'),
              const Divider(height: 24),
              Row(
                children: [
                  Icon(Icons.payment, size: 18, color: Colors.green),
                  SizedBox(width: 8),
                  Text(
                    strings.acceptedPaymentMethods,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                strings.ok,
                style: const TextStyle(color: Color(0xFF8A5A00)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTariffRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 13, color: Colors.black87)),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.green)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Drawer(
      backgroundColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: Colors.grey.shade900),
            currentAccountPicture: const CircleAvatar(
              backgroundImage: AssetImage("assets/images/avatarman.png"),
            ),
            accountName: Text(userName,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            accountEmail:
                Text(userEmail, style: const TextStyle(color: Colors.white70)),
          ),

          ListTile(
            leading: const Icon(Icons.language, color: Colors.black),
            title: Text(
              strings.language,
              style: TextStyle(color: Colors.black),
            ),
            subtitle: Text(
              LanguageSettings.selectedLocale.languageCode == 'am'
                  ? 'አማርኛ'
                  : 'English',
              style: const TextStyle(color: Colors.black54),
            ),
            onTap: () => LanguageSettings.showPicker(context),
          ),

          ListTile(
            leading: const Icon(Icons.account_box, color: Colors.black),
            title: Text(strings.account, style: TextStyle(color: Colors.black)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            },
          ),

          ListTile(
            leading: const Icon(Icons.history, color: Colors.black),
            title: Text(strings.history, style: TextStyle(color: Colors.black)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const TripsHistoryPage()),
              );
            },
          ),

          ListTile(
            leading: const Icon(Icons.card_giftcard, color: Colors.black),
            title: Text(
              strings.referFriend,
              style: TextStyle(color: Colors.black),
            ),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ReferralPage(),
                ),
              );
            },
          ),

          // Debre Markos Emergency SOS Tile
          ListTile(
            leading: const Icon(Icons.emergency, color: Colors.red),
            title: Text(
              strings.emergencySos,
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            onTap: () {
              Navigator.pop(context);
              _showEmergencyDialog(context);
            },
          ),

          // Debre Markos Bajaj Tariff Tile
          ListTile(
            leading: const Icon(Icons.monetization_on, color: Colors.green),
            title: Text(
              strings.bajajTariffs,
              style: TextStyle(color: Colors.black),
            ),
            onTap: () {
              Navigator.pop(context);
              _showTariffDialog(context);
            },
          ),

          ListTile(
            leading: const Icon(Icons.info, color: Colors.black),
            title: Text(strings.about, style: TextStyle(color: Colors.black)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AboutPage()),
              );
            },
          ),

          const Divider(),

          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title:
                Text(strings.logout, style: const TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return SignOutDialog(
                    title: strings.logout,
                    description: strings.logoutConfirm,
                    onSignOut: () async {
                      await authProvider.signOut(context);
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
