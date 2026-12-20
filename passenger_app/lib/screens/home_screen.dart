import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'landmark_search_screen.dart';
import 'trip_receipt_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  // Selected Landmark Data
  Map<String, dynamic> _pickupLandmark = {
    'name_en': 'Adebabay Central Bajaj Stand',
    'name_am': 'አደባባይ ባጃጅ ተራ',
    'latitude': 10.3357,
    'longitude': 37.7285,
  };

  Map<String, dynamic> _dropoffLandmark = {
    'name_en': 'Shewa Ber Market Bajaj Terminal',
    'name_am': 'ሸዋ በር ገበያ ባጃጅ ማስነሻ',
    'latitude': 10.3420,
    'longitude': 37.7310,
  };

  bool _isDelivery = false;
  final _recipientNameController = TextEditingController();
  final _recipientPhoneController = TextEditingController();

  Map<String, dynamic>? _fareEstimate;
  bool _isLoading = false;
  List<dynamic> _tripHistory = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() async {
    final history = await ApiService.getTripHistory();
    setState(() => _tripHistory = history);
  }

  void _findNearestLandmark(bool isPickup) async {
    setState(() => _isLoading = true);
    final nearest = await ApiService.getNearestLandmarks(10.3357, 37.7285);
    setState(() => _isLoading = false);
    if (nearest.isNotEmpty) {
      setState(() {
        if (isPickup) {
          _pickupLandmark = nearest[0];
        } else {
          _dropoffLandmark = nearest[0];
        }
        _fareEstimate = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Auto-selected nearest landmark: ${nearest[0]['name_en']}')),
      );
    }
  }

  void _selectLandmark(bool isPickup) async {
    final selected = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LandmarkSearchScreen(
          title: isPickup ? 'Select Pickup Landmark' : 'Select Dropoff Landmark',
        ),
      ),
    );

    if (selected != null) {
      setState(() {
        if (isPickup) {
          _pickupLandmark = selected;
        } else {
          _dropoffLandmark = selected;
        }
        _fareEstimate = null; // Reset estimate on landmark change
      });
    }
  }

  void _calculateFare() async {
    setState(() => _isLoading = true);
    final result = await ApiService.estimateFare(
      pickupLat: _pickupLandmark['latitude'],
      pickupLng: _pickupLandmark['longitude'],
      dropoffLat: _dropoffLandmark['latitude'],
      dropoffLng: _dropoffLandmark['longitude'],
      isDelivery: _isDelivery,
    );
    setState(() {
      _fareEstimate = result;
      _isLoading = false;
    });
  }

  void _bookTrip() async {
    setState(() => _isLoading = true);
    final result = await ApiService.requestTrip(
      tripType: _isDelivery ? 'delivery' : 'ride',
      pickupLandmark: _pickupLandmark['name_en'],
      dropoffLandmark: _dropoffLandmark['name_en'],
      pickupLat: _pickupLandmark['latitude'],
      pickupLng: _pickupLandmark['longitude'],
      dropoffLat: _dropoffLandmark['latitude'],
      dropoffLng: _dropoffLandmark['longitude'],
      recipientName: _isDelivery ? _recipientNameController.text : null,
      recipientPhone: _isDelivery ? _recipientPhoneController.text : null,
    );
    setState(() => _isLoading = false);

    if (result['statusCode'] == 201) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trip Requested Successfully! Waiting for driver...'),
          backgroundColor: Colors.green,
        ),
      );
      _loadHistory();
      setState(() => _currentIndex = 1); // Switch to history tab
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['data']['error'] ?? 'Booking failed'), backgroundColor: Colors.red),
      );
    }
  }

  void _showRatingDialog(String tripId) {
    int score = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rate Your Bajaj Driver'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButton<int>(
              value: score,
              items: [5, 4, 3, 2, 1].map((s) => DropdownMenuItem(value: s, child: Text('$s Stars'))).toList(),
              onChanged: (v) => setState(() => score = v ?? 5),
            ),
            TextField(
              controller: commentController,
              decoration: const InputDecoration(labelText: 'Comment (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await ApiService.submitRating(tripId, score, commentController.text);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rating Submitted!')));
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      // Tab 0: Book Ride / Delivery
      SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Book Smart Bajaj', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SwitchListTile(
              activeColor: Colors.amber,
              title: const Text('Parcel Delivery Mode', style: TextStyle(fontWeight: FontWeight.bold)),
              value: _isDelivery,
              onChanged: (val) => setState(() {
                _isDelivery = val;
                _fareEstimate = null;
              }),
            ),
            const SizedBox(height: 12),

            // Pickup Selector with Nearest Auto-Finder
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _selectLandmark(true),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.my_location, color: Colors.green),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Pickup Landmark', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                Text(
                                  '${_pickupLandmark['name_en']} (${_pickupLandmark['name_am']})',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.gps_fixed, color: Colors.amber),
                  tooltip: 'Auto-find nearest landmark',
                  onPressed: () => _findNearestLandmark(true),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Dropoff Selector
            InkWell(
              onTap: () => _selectLandmark(false),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.red),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Dropoff Landmark', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          Text(
                            '${_dropoffLandmark['name_en']} (${_dropoffLandmark['name_am']})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 16),
                  ],
                ),
              ),
            ),

            if (_isDelivery) ...[
              const SizedBox(height: 16),
              TextField(controller: _recipientNameController, decoration: const InputDecoration(labelText: 'Recipient Name', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _recipientPhoneController, decoration: const InputDecoration(labelText: 'Recipient Phone', border: OutlineInputBorder())),
            ],

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                onPressed: _isLoading ? null : _calculateFare,
                icon: const Icon(Icons.route),
                label: const Text('Calculate Route & ETB Fare', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),

            if (_fareEstimate != null) ...[
              const SizedBox(height: 20),
              Card(
                color: Colors.amber.shade50,
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Route Distance: ${_fareEstimate!['distance_km']} KM', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('Est. Travel Time: ${_fareEstimate!['duration_minutes']} mins'),
                      Text('Routing Pathfinder: ${_fareEstimate!['routing_method']}'),
                      if (_fareEstimate!['surge_multiplier'] != null && _fareEstimate!['surge_multiplier'] > 1.0)
                        Text('Peak-Hour Surge: ${_fareEstimate!['surge_multiplier']}x', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                      const Divider(),
                      Text('Calculated ETB Fare: ETB ${_fareEstimate!['fare_etb']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.amber),
                  onPressed: _isLoading ? null : _bookTrip,
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Confirm Booking', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ]
          ],
        ),
      ),

      // Tab 1: Trip History & Receipts
      RefreshIndicator(
        onRefresh: () async => _loadHistory(),
        child: ListView.builder(
          itemCount: _tripHistory.length,
          itemBuilder: (context, index) {
            final trip = _tripHistory[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: trip['trip_type'] == 'delivery' ? Colors.amber : Colors.green,
                  child: Icon(trip['trip_type'] == 'delivery' ? Icons.local_shipping : Icons.directions_car, color: Colors.black),
                ),
                title: Text('${trip['trip_type'].toUpperCase()} - ${trip['status'].toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${trip['pickup_landmark_name']}\n➔ ${trip['dropoff_landmark_name']}\nFare: ETB ${trip['fare_amount_etb']}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (trip['status'] == 'completed')
                      IconButton(
                        icon: const Icon(Icons.star_border, color: Colors.amber),
                        onPressed: () => _showRatingDialog(trip['id']),
                      ),
                    IconButton(
                      icon: const Icon(Icons.receipt, color: Colors.amber),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => TripReceiptScreen(tripId: trip['id'])),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Bajaj Passenger'), backgroundColor: Colors.amber, foregroundColor: Colors.black),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (idx) => setState(() => _currentIndex = idx),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Book Trip'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History & Receipts'),
        ],
      ),
    );
  }
}
