import 'package:flutter/material.dart';

import '../services/api_service.dart';

class TripProvider with ChangeNotifier {
  String currentDriverTotalTripsCompleted = '0';
  bool isLoading = true;
  String? errorMessage;
  List<Map<String, dynamic>> completedTrips = [];

  Future<void> _loadCompletedTrips() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final trips = await ApiService.getTripHistory();
      completedTrips = trips
          .whereType<Map<String, dynamic>>()
          .where((trip) => trip['status'] == 'completed')
          .toList();
      currentDriverTotalTripsCompleted = completedTrips.length.toString();
    } catch (error) {
      debugPrint('Error loading trip history from Django: $error');
      errorMessage =
          'Could not load trip history. Check your connection and try again.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> getCurrentDriverTotalNumberOfTripsCompleted() =>
      _loadCompletedTrips();

  Future<void> getCompletedTrips() => _loadCompletedTrips();
}
