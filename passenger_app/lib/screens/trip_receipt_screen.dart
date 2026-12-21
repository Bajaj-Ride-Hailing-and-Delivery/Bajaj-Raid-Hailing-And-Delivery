import 'package:flutter/material.dart';
import '../services/api_service.dart';

class TripReceiptScreen extends StatefulWidget {
  final String tripId;
  const TripReceiptScreen({super.key, required this.tripId});

  @override
  State<TripReceiptScreen> createState() => _TripReceiptScreenState();
}

class _TripReceiptScreenState extends State<TripReceiptScreen> {
  Map<String, dynamic>? _receipt;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReceipt();
  }

  void _loadReceipt() async {
    final data = await ApiService.getTripReceipt(widget.tripId);
    setState(() {
      _receipt = data;
      _isLoading = false;
    });
  }

  void _triggerSos() async {
    final result = await ApiService.triggerSos(widget.tripId, 10.3357, 37.7285);
    if (result['statusCode'] == 201) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🚨 EMERGENCY SOS ALERT DISPATCHED TO MUNICIPAL POLICE!'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Digital Trip Receipt'),
        backgroundColor: Colors.amber,
        foregroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.warning, color: Colors.red),
            onPressed: _triggerSos,
            tooltip: 'Trigger Emergency SOS',
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.amber))
          : _receipt == null || _receipt!['itemized_fare_breakdown'] == null
              ? const Center(child: Text('Receipt not found.'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Column(
                              children: [
                                const Icon(Icons.receipt_long, size: 48, color: Colors.amber),
                                const SizedBox(height: 8),
                                Text(
                                  _receipt!['receipt_header'] ?? 'SMART BAJAJ RECEIPT',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(_receipt!['date_time'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              ],
                            ),
                          ),
                          const Divider(height: 32),
                          _buildRow('Passenger', _receipt!['passenger_name']),
                          _buildRow('Driver', _receipt!['driver_name']),
                          _buildRow('Vehicle Plate', _receipt!['vehicle_plate']),
                          _buildRow('Pickup', _receipt!['pickup_landmark']),
                          _buildRow('Dropoff', _receipt!['dropoff_landmark']),
                          _buildRow('Distance', '${_receipt!['distance_km']} KM'),
                          const Divider(height: 32),
                          const Text('Itemized Fare Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 12),
                          _buildRow('Base Fare', 'ETB ${_receipt!['itemized_fare_breakdown']['base_fare_etb']}'),
                          _buildRow('Distance Cost', 'ETB ${_receipt!['itemized_fare_breakdown']['distance_cost_etb']}'),
                          _buildRow('Road Surcharge', 'ETB ${_receipt!['itemized_fare_breakdown']['road_condition_surcharge_etb']}'),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('TOTAL ETB PAID', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              Text(
                                'ETB ${_receipt!['itemized_fare_breakdown']['total_calculated_fare_etb']}',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }

  Widget _buildRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          Text(value ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}
