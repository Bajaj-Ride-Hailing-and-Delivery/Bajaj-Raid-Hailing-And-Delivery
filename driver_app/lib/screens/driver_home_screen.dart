import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  int _currentIndex = 0;
  List<dynamic> _availableTrips = [];
  List<dynamic> _driverHistory = [];
  bool _isOnline = false;
  bool _isLoading = false;

  final _otpController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() async {
    final available = await ApiService.getAvailableTrips();
    final history = await ApiService.getDriverHistory();
    setState(() {
      _availableTrips = available;
      _driverHistory = history;
    });
  }

  void _toggleOnline(bool value) async {
    setState(() => _isOnline = value);
    await ApiService.updateLocation(10.3357, 37.7285, value);
    if (value) _loadData();
  }

  void _acceptTrip(String tripId) async {
    setState(() => _isLoading = true);
    final result = await ApiService.acceptTrip(tripId);
    setState(() => _isLoading = false);

    if (result['statusCode'] == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trip Accepted Successfully!'), backgroundColor: Colors.green),
      );
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['data']['error'] ?? 'Failed to accept trip'), backgroundColor: Colors.red),
      );
    }
  }

  void _updateStatus(String tripId, String status) async {
    setState(() => _isLoading = true);
    final result = await ApiService.updateTripStatus(tripId, status);
    setState(() => _isLoading = false);

    if (result['statusCode'] == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Trip status updated to $status!'), backgroundColor: Colors.green),
      );
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['data']['error'] ?? 'Failed to update status'), backgroundColor: Colors.red),
      );
    }
  }

  void _verifyOtp(String tripId) async {
    final code = _otpController.text.trim();
    if (code.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a 4-digit PIN.')));
      return;
    }

    setState(() => _isLoading = true);
    final result = await ApiService.verifyDeliveryOtp(tripId, code);
    setState(() => _isLoading = false);

    if (result['statusCode'] == 200 && result['data']['verified'] == true) {
      _otpController.clear();
      Navigator.pop(context); // Close dialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivery Verified & Completed! ETB Fare Collected.'), backgroundColor: Colors.green),
      );
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['data']['error'] ?? 'Invalid PIN code'), backgroundColor: Colors.red),
      );
    }
  }

  void _showOtpDialog(String tripId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter 4-Digit Recipient PIN'),
        content: TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(labelText: 'Recipient PIN OTP', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
            onPressed: () => _verifyOtp(tripId),
            child: const Text('Verify Delivery'),
          ),
        ],
      ),
    );
  }

  void _triggerSos(String tripId) async {
    final result = await ApiService.triggerSos(tripId, 10.3357, 37.7285);
    if (result['statusCode'] == 201) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🚨 SOS EMERGENCY DISPATCHED TO MUNICIPAL POLICE!'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      // Tab 0: Open Available Trips Feed
      Column(
        children: [
          SwitchListTile(
            title: Text(_isOnline ? 'Online (Receiving Trips)' : 'Offline (Standby)'),
            value: _isOnline,
            onChanged: _toggleOnline,
            activeColor: Colors.green,
          ),
          const Divider(height: 1),
          Expanded(
            child: !_isOnline
                ? const Center(child: Text('You are currently Offline. Turn Online to receive trips.'))
                : RefreshIndicator(
                    onRefresh: () async => _loadData(),
                    child: _availableTrips.isEmpty
                        ? const Center(child: Text('No requested trips currently in Debre Markos.'))
                        : ListView.builder(
                            itemCount: _availableTrips.length,
                            itemBuilder: (context, index) {
                              final trip = _availableTrips[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '${trip['trip_type'].toUpperCase()} REQUEST',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                          Text('ETB ${trip['fare_amount_etb']}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 18)),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text('Pickup: ${trip['pickup_landmark_name']}'),
                                      Text('Dropoff: ${trip['dropoff_landmark_name']}'),
                                      Text('Distance: ${trip['distance_km']} km'),
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 48,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                                          onPressed: _isLoading ? null : () => _acceptTrip(trip['id']),
                                          child: const Text('Accept Trip Request', style: TextStyle(fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),

      // Tab 1: Assigned Active & Completed Trips
      RefreshIndicator(
        onRefresh: () async => _loadData(),
        child: ListView.builder(
          itemCount: _driverHistory.length,
          itemBuilder: (context, index) {
            final trip = _driverHistory[index];
            final status = trip['status'];
            final isDelivery = trip['trip_type'] == 'delivery';

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${trip['trip_type'].toUpperCase()} - ${status.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.warning, color: Colors.red),
                          onPressed: () => _triggerSos(trip['id']),
                          tooltip: 'Trigger Emergency SOS',
                        ),
                      ],
                    ),
                    Text('${trip['pickup_landmark_name']} ➔ ${trip['dropoff_landmark_name']}'),
                    Text('Fare: ETB ${trip['fare_amount_etb']}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),

                    // Action buttons based on status
                    if (status == 'accepted')
                      ElevatedButton(
                        onPressed: () => _updateStatus(trip['id'], 'arrived'),
                        child: const Text('Mark Arrived at Pickup'),
                      )
                    else if (status == 'arrived')
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                        onPressed: () => _updateStatus(trip['id'], 'started'),
                        child: const Text('Start Trip'),
                      )
                    else if (status == 'started')
                      isDelivery
                          ? ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                              onPressed: () => _showOtpDialog(trip['id']),
                              icon: const Icon(Icons.lock_open),
                              label: const Text('Verify Delivery 4-Digit PIN OTP'),
                            )
                          : ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.amber),
                              onPressed: () => _updateStatus(trip['id'], 'completed'),
                              icon: const Icon(Icons.check_circle),
                              label: const Text('Complete Trip & Collect Cash'),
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
      appBar: AppBar(title: const Text('Smart Bajaj Driver Console'), backgroundColor: Colors.amber, foregroundColor: Colors.black),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (idx) => setState(() => _currentIndex = idx),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.list), label: 'Open Feed'),
          BottomNavigationBarItem(icon: Icon(Icons.navigation), label: 'Active Trips'),
        ],
      ),
    );
  }
}
