import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/trips_provider.dart';
import '../../services/api_service.dart';

class TripsHistoryPage extends StatefulWidget {
  @override
  _TripsHistoryPageState createState() => _TripsHistoryPageState();
}

class _TripsHistoryPageState extends State<TripsHistoryPage> {
  Future<void> _reportLostItem(Map<String, dynamic> trip) async {
    final strings = AppLocalizations.of(context)!;
    final descriptionController = TextEditingController();
    var category = 'other';
    final report = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(strings.reportLostItem),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.lostItemPrivacyNote),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: category,
                decoration: InputDecoration(labelText: strings.itemCategory),
                items: [
                  DropdownMenuItem(value: 'phone', child: Text(strings.phoneItem)),
                  DropdownMenuItem(value: 'bag', child: Text(strings.bagItem)),
                  DropdownMenuItem(
                    value: 'document',
                    child: Text(strings.documentItem),
                  ),
                  DropdownMenuItem(value: 'other', child: Text(strings.otherItem)),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => category = value);
                },
              ),
              TextField(
                controller: descriptionController,
                maxLength: 500,
                maxLines: 3,
                decoration: InputDecoration(labelText: strings.itemDescription),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.cancelAction),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'category': category,
                'description': descriptionController.text.trim(),
              }),
              child: Text(strings.confirm),
            ),
          ],
        ),
      ),
    );
    if (report == null || !mounted) {
      descriptionController.dispose();
      return;
    }

    try {
      final result = await ApiService.createLostAndFoundReport(
        tripId: trip['id'].toString(),
        category: report['category']!,
        description: report['description']!,
      );
      final data = result['data'];
      if (result['statusCode'] != 201) {
        final message = data is Map ? data['error']?.toString() : null;
        throw StateError(message ?? 'lost_found_report_failed');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.lostItemSubmitted)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      descriptionController.dispose();
    }
  }

  @override
  void initState() {
    super.initState();
    Provider.of<TripProvider>(context, listen: false).getCompletedTrips();
  }

  @override
  Widget build(BuildContext context) {
    final tripProvider = Provider.of<TripProvider>(context);
    final strings = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.myCompletedTrips),
      ),
      body: tripProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : tripProvider.errorMessage != null
              ? Center(child: Text(tripProvider.errorMessage!))
              : tripProvider.completedTrips.isEmpty
                  ? Center(
                      child: Text(
                        strings.noTripRecords,
                        style: TextStyle(color: Colors.black),
                      ),
                    )
                  : ListView.builder(
                      itemCount: tripProvider.completedTrips.length,
                      itemBuilder: (context, index) {
                        var trip = tripProvider.completedTrips[index];
                        return Card(
                          margin: const EdgeInsets.all(10),
                          color: Colors.white,
                          elevation: 6,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Image.asset(
                                      'assets/images/initial.png',
                                      height: 16,
                                      width: 16,
                                    ),
                                    const SizedBox(width: 18),
                                    Expanded(
                                      child: Text(
                                        trip["pickup_landmark_name"]
                                                ?.toString() ??
                                            strings.pickup,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      "ETB ${trip["fare_amount_etb"] ?? 0}",
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Image.asset(
                                      'assets/images/final.png',
                                      height: 16,
                                      width: 16,
                                    ),
                                    const SizedBox(width: 18),
                                    Expanded(
                                      child: Text(
                                        trip["dropoff_landmark_name"]
                                                ?.toString() ??
                                            strings.destination,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: () => _reportLostItem(
                                      Map<String, dynamic>.from(trip),
                                    ),
                                    icon: const Icon(Icons.inventory_2_outlined),
                                    label: Text(strings.reportLostItem),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
