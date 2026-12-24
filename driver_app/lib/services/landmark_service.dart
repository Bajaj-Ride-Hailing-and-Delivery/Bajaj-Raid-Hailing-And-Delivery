import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:driver_app/models/landmark_model.dart';

class LandmarkService {
  static final LandmarkService _instance = LandmarkService._internal();
  factory LandmarkService() => _instance;
  LandmarkService._internal();

  List<Landmark> _allLandmarks = [];
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  List<Landmark> get allLandmarks => _allLandmarks;

  /// Loads the Debre Markos verified landmarks from assets
  Future<void> loadLandmarks() async {
    if (_isLoaded && _allLandmarks.isNotEmpty) return;
    try {
      final String jsonString = await rootBundle.loadString('assets/data/debre_markos_landmarks.json');
      final List<dynamic> jsonList = json.decode(jsonString);
      _allLandmarks = jsonList.map((j) => Landmark.fromJson(j)).toList();
      _isLoaded = true;
    } catch (e) {
      // ignore: avoid_print
      print("Error loading Debre Markos landmarks in driver app: $e");
    }
  }

  /// Finds the closest landmark to a given coordinate (Driver Landmark Resolver)
  LandmarkMatch? findNearestLandmark(double lat, double lng) {
    if (_allLandmarks.isEmpty) return null;
    Landmark? nearest;
    double minDistance = double.infinity;

    for (final l in _allLandmarks) {
      final d = _haversineDistance(lat, lng, l.latitude, l.longitude);
      if (d < minDistance) {
        minDistance = d;
        nearest = l;
      }
    }

    if (nearest != null) {
      return LandmarkMatch(landmark: nearest, distanceMeters: minDistance);
    }
    return null;
  }

  double _haversineDistance(double lat1, double lon1, double lat2, double lon2) {
    const double R = 6371000; // Earth radius in meters
    final dLat = (lat2 - lat1) * (pi / 180.0);
    final dLon = (lon2 - lon1) * (pi / 180.0);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (pi / 180.0)) * cos(lat2 * (pi / 180.0)) *
        sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }
}
