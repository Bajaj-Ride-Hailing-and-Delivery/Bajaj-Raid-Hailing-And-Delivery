import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:passenger_app/appInfo/auth_provider.dart';
import 'package:passenger_app/global/global_var.dart';
import 'package:passenger_app/pages/about_page.dart';
import 'package:passenger_app/pages/profile_page.dart';
import 'package:passenger_app/pages/trips_history_page.dart';
import 'package:passenger_app/widgets/sign_out_dialog.dart';

class CustomDrawer extends StatelessWidget {
  final String userName;
  final AuthenticationProvider authProvider;

  const CustomDrawer({
    super.key,
    required this.userName,
    required this.authProvider,
  });

  void _callNumber(BuildContext context, String phone) async {
    final uri = Uri.parse('tel:$phone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Cannot initiate call to $phone')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error launching dialer: $e')),
        );
      }
    }
  }

  void _showEmergencyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.emergency, color: Colors.red, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Emergency SOS\nየአደጋ ጊዜ ጥሪ',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Debre Markos emergency services available 24/7:',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              _buildSosContactTile(
                ctx,
                icon: Icons.local_police,
                title: 'City Police (ፖሊስ)',
                phone: '991',
                subText: 'Short: 991 | Landline: 058-771-1288',
              ),
              const Divider(),
              _buildSosContactTile(
                ctx,
                icon: Icons.local_hospital,
                title: 'Referral Hospital Ambulance (አምቡላንስ)',
                phone: '907',
                subText: 'Ambulance: 907 | Office: 058-771-1622',
              ),
              const Divider(),
              _buildSosContactTile(
                ctx,
                icon: Icons.fire_truck,
                title: 'Fire & Disaster (እሳት አደጋ)',
                phone: '939',
                subText: 'Emergency: 939',
              ),
              const Divider(),
              _buildSosContactTile(
                ctx,
                icon: Icons.traffic,
                title: 'Traffic Department (የትራፊክ ፖሊስ)',
                phone: '0587712020',
                subText: 'Office: 058-771-2020',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('CLOSE (ዝጋ)'),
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
        label: const Text('Call', style: TextStyle(fontSize: 12)),
        onPressed: () => _callNumber(context, phone),
      ),
    );
  }

  void _showTariffDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.local_taxi, color: Colors.amber, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Debre Markos Bajaj Tariffs\nየባጃጅ ታሪፍ መረጃ',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTariffRow('መነሻ ዋጋ (Base Fare):', '25 ETB'),
              _buildTariffRow('በኪሎሜትር (Distance):', '15 ETB / km'),
              _buildTariffRow('በደቂቃ (Time Fee):', '1 ETB / min'),
              _buildTariffRow('ዝቅተኛ ክፍያ (Minimum Fare):', '30 ETB'),
              const Divider(height: 24),
              const Row(
                children: [
                  Icon(Icons.payment, size: 18, color: Colors.green),
                  SizedBox(width: 8),
                  Text(
                    'ክፍያ: በጥሬ ገንዘብ ወይም በቴሌብር (Telebirr)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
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
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.black87)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            accountName: Text(userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            accountEmail: Text(userEmail, style: const TextStyle(color: Colors.white70)),
          ),

          ListTile(
            leading: const Icon(Icons.account_box, color: Colors.black),
            title: const Text("Account (መለያ)", style: TextStyle(color: Colors.black)),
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
            title: const Text("History (የጉዞ ታሪክ)", style: TextStyle(color: Colors.black)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TripsHistoryPage()),
              );
            },
          ),

          // Debre Markos Emergency SOS Tile
          ListTile(
            leading: const Icon(Icons.emergency, color: Colors.red),
            title: const Text(
              "Emergency SOS (የአደጋ ጊዜ ጥሪ)",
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
            title: const Text(
              "Bajaj Tariffs (የታሪፍ ዝርዝር)",
              style: TextStyle(color: Colors.black),
            ),
            onTap: () {
              Navigator.pop(context);
              _showTariffDialog(context);
            },
          ),

          ListTile(
            leading: const Icon(Icons.info, color: Colors.black),
            title: const Text("About (ስለ ሲስተሙ)", style: TextStyle(color: Colors.black)),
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
            title: const Text("Logout (ውጣ)", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return SignOutDialog(
                    title: 'Logout',
                    description: 'Are you sure you want to logout?',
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
