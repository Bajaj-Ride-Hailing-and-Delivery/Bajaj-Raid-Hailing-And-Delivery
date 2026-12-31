import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/api_service.dart';

class TripsHistoryPage extends StatefulWidget {
  const TripsHistoryPage({super.key});

  @override
  State<TripsHistoryPage> createState() => _TripsHistoryPageState();
}

class _TripsHistoryPageState extends State<TripsHistoryPage> {
  late Future<List<Map<String, dynamic>>> _tripsFuture;
  DateTimeRange? _dateRange;
  String? _tripType;
  String? _paymentMethod;
  String? _status = 'completed';
  double? _minimumDriverRating;

  @override
  void initState() {
    super.initState();
    _tripsFuture = _loadTrips();
  }

  Future<List<Map<String, dynamic>>> _loadTrips() async {
    final response = await ApiService.getFilteredTripHistory(
      startDate: _dateRange?.start.toIso8601String().split('T').first,
      endDate: _dateRange?.end.toIso8601String().split('T').first,
      tripType: _tripType,
      paymentMethod: _paymentMethod,
      status: _status,
      minDriverRating: _minimumDriverRating,
    );
    final data = response['data'];
    if (response['statusCode'] != 200) {
      final message = data is Map ? data['error']?.toString() : null;
      throw StateError(message ?? 'trip_history_load_failed');
    }
    if (data is! Map || data['trips'] is! List) {
      throw StateError('trip_history_response_invalid');
    }
    return (data['trips'] as List).whereType<Map<String, dynamic>>().toList();
  }

  void _refreshTrips(VoidCallback updateFilters) {
    setState(() {
      updateFilters();
      _tripsFuture = _loadTrips();
    });
  }

  Future<void> _chooseDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: _dateRange,
    );
    if (range == null || !mounted) return;
    _refreshTrips(() => _dateRange = range);
  }

  void _clearFilters() {
    _refreshTrips(() {
      _dateRange = null;
      _tripType = null;
      _paymentMethod = null;
      _status = null;
      _minimumDriverRating = null;
    });
  }

  String _dateLabel(AppLocalizations strings) {
    if (_dateRange == null) return strings.anyDate;
    final localizations = MaterialLocalizations.of(context);
    final start = localizations.formatMediumDate(_dateRange!.start);
    final end = localizations.formatMediumDate(_dateRange!.end);
    return '$start – $end';
  }

  String _localizedStatus(Object? status, AppLocalizations strings) {
    switch (status?.toString()) {
      case 'completed':
        return strings.completed;
      case 'cancelled':
        return strings.cancelled;
      default:
        return status?.toString() ?? strings.allStatuses;
    }
  }

  String _localizedPaymentMethod(String method, AppLocalizations strings) {
    switch (method) {
      case 'cash':
        return strings.cash;
      case 'cbe_birr':
        return strings.cbeBirr;
      case 'telebirr':
        return strings.telebirr;
      default:
        return method;
    }
  }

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
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'category': category,
                'description': descriptionController.text.trim(),
              }),
              child: const Text('Send'),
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

  Widget _filterDropdown({
    required String value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: const InputDecoration(
        isDense: true,
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
      items: items,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          strings.tripHistoryTitle,
          style: TextStyle(color: Colors.black),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.black),
        ),
        actions: [
          TextButton(
            onPressed: _clearFilters,
            child: Text(strings.clearFilters),
          ),
        ],
      ),
      body: Column(
        children: [
          ExpansionTile(
            title: Text(strings.filters),
            subtitle: Text(_dateLabel(strings)),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _chooseDateRange,
                      icon: const Icon(Icons.date_range),
                      label: Text(strings.dateRange),
                    ),
                  ),
                  if (_dateRange != null)
                    IconButton(
                      tooltip: strings.clearDateRange,
                      onPressed: () => _refreshTrips(() => _dateRange = null),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _filterDropdown(
                      value: _tripType ?? 'all',
                      items: [
                        DropdownMenuItem(
                            value: 'all', child: Text(strings.allTrips)),
                        DropdownMenuItem(
                            value: 'ride', child: Text(strings.rides)),
                        DropdownMenuItem(
                          value: 'delivery',
                          child: Text(strings.deliveries),
                        ),
                      ],
                      onChanged: (value) => _refreshTrips(
                        () => _tripType = value == 'all' ? null : value,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _filterDropdown(
                      value: _status ?? 'all',
                      items: [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(strings.allStatuses),
                        ),
                        DropdownMenuItem(
                          value: 'completed',
                          child: Text(strings.completed),
                        ),
                        DropdownMenuItem(
                          value: 'cancelled',
                          child: Text(strings.cancelled),
                        ),
                      ],
                      onChanged: (value) => _refreshTrips(
                        () => _status = value == 'all' ? null : value,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _filterDropdown(
                      value: _paymentMethod ?? 'all',
                      items: [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(strings.allPayments),
                        ),
                        DropdownMenuItem(
                            value: 'cash', child: Text(strings.cash)),
                        DropdownMenuItem(
                          value: 'telebirr',
                          child: Text(strings.telebirr),
                        ),
                        DropdownMenuItem(
                          value: 'cbe_birr',
                          child: Text(strings.cbeBirr),
                        ),
                      ],
                      onChanged: (value) => _refreshTrips(
                        () => _paymentMethod = value == 'all' ? null : value,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _filterDropdown(
                      value: _minimumDriverRating?.toString() ?? 'all',
                      items: [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(strings.anyDriverRating),
                        ),
                        DropdownMenuItem(
                            value: '4', child: Text(strings.fourPlusStars)),
                        DropdownMenuItem(
                            value: '3', child: Text(strings.threePlusStars)),
                        DropdownMenuItem(
                            value: '2', child: Text(strings.twoPlusStars)),
                      ],
                      onChanged: (value) => _refreshTrips(
                        () => _minimumDriverRating =
                            value == null || value == 'all'
                                ? null
                                : double.parse(value),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _tripsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  final error = snapshot.error.toString();
                  final message = error.contains('trip_history_response_invalid')
                      ? strings.invalidTripHistory
                      : error.contains('trip_history_load_failed')
                          ? strings.retryLoad
                          : error;
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(message),
                    ),
                  );
                }
                final trips = snapshot.data ?? [];
                if (trips.isEmpty) {
                  return Center(
                    child: Text(strings.noTripsMatchFilters),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: trips.length,
                  itemBuilder: (context, index) {
                    final trip = trips[index];
                    final fare = trip['fare_amount_etb'] ?? 0;
                    final payable = trip['passenger_payable_etb'] ?? fare;
                    final walletCredit = trip['wallet_credit_applied_etb'] ?? 0;
                    final paymentMethod =
                        trip['payment_method']?.toString() ?? 'cash';
                    final createdAt = DateTime.tryParse(
                      trip['created_at']?.toString() ?? '',
                    );
                    return Card(
                      color: Colors.white,
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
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
                                    trip['pickup_landmark_name']?.toString() ??
                                        strings.pickup,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 18),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text('ETB $payable'),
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
                                    trip['dropoff_landmark_name']?.toString() ??
                                        strings.dropoff,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 18),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${trip['trip_type'] == 'delivery' ? strings.deliveries : strings.rides} · '
                              '${_localizedStatus(trip['status'], strings)} · '
                              '${_localizedPaymentMethod(paymentMethod, strings)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (createdAt != null)
                              Text(
                                '${strings.date}: ${MaterialLocalizations.of(context).formatMediumDate(createdAt)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (walletCredit != 0)
                              Text(
                                '${strings.fare} ETB $fare · ${strings.walletCredit} ETB $walletCredit',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (trip['status'] == 'completed' ||
                                trip['status'] == 'cancelled')
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => _reportLostItem(trip),
                                  icon: const Icon(Icons.inventory_2_outlined),
                                  label: Text(strings.reportLostItem),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
