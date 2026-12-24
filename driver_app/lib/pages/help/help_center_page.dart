import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpCenterPage extends StatelessWidget {
  const HelpCenterPage({super.key});

  void _callNumber(String phone) async {
    final uri = Uri.parse("tel:$phone");
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Help & Support / የእርዳታ ማዕከል',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Emergency Contacts Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.indigo.shade700, Colors.indigo.shade900],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.headset_mic, color: Colors.white, size: 28),
                    SizedBox(width: 10),
                    Text(
                      'Municipal Support Line',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Debre Markos City Bajaj & Taxi Transport Authority Hotline:',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => _callNumber("+251587711234"),
                      icon: const Icon(Icons.phone, size: 18),
                      label: const Text('Call Dispatch'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white70),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => _callNumber("991"),
                      icon: const Icon(Icons.security, size: 18),
                      label: const Text('Police (991)'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // FAQ Section
          const Text(
            'Frequently Asked Questions / ተደጋግመው የሚጠየቁ ጥያቄዎች',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 10),

          _buildFaqItem(
            'How do I receive ride bookings? (ጉዞ እንዴት እቀበላለሁ?)',
            '1. Tap "GO ONLINE NOW" at the top of the map.\n'
            '2. Keep your phone sound on. When a passenger books, an alert sound will play and the pickup landmark (e.g. Shewa Ber Market) will appear.\n'
            '3. Tap "ACCEPT" within 20 seconds to confirm the trip.',
          ),
          _buildFaqItem(
            'How is the Bajaj fare calculated? (የባጃጅ ክፍያ ስሌት)',
            'Debre Markos Municipal Standard Tariff:\n'
            '• Base pickup fare: 25.00 ETB\n'
            '• Distance rate: 15.00 ETB per kilometer\n'
            '• Duration rate: 1.00 ETB per minute\n'
            '• Minimum fare: 30.00 ETB\n'
            'The passenger may also submit an upfront bid (+/- 20%) which appears on your screen.',
          ),
          _buildFaqItem(
            'How do package delivery trips work? (የዕቃ ማድረስ አገልግሎት)',
            'For package delivery, the passenger gives the recipient a secret 4-digit Delivery PIN. When you arrive at the recipient location, request the 4-digit PIN and enter it into the app before tapping "CONFIRM HANDOVER".',
          ),
          _buildFaqItem(
            'How are earnings and payment settled? (ክፍያ አሰባሰብ)',
            'Passengers settle payment either in Cash (ጥሬ ገንዘብ) or via Telebirr (ቴሌብር). Once payment is received, tap "CONFIRM PAYMENT RECEIVED" to record your earnings in ETB.',
          ),
          _buildFaqItem(
            'Office Location (የማህበሩ ቢሮ)',
            'East Gojjam Transport Office, Shewa Ber Market Terminal, Kebele 02, Debre Markos, Ethiopia.',
          ),
        ],
      ),
    );
  }

  Widget _buildFaqItem(String title, String content) {
    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ExpansionTile(
        title: Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              content,
              style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
