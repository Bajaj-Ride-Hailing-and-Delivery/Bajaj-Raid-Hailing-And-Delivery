import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:passenger_app/models/landmark_model.dart';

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
      print("Error loading Debre Markos landmarks: $e");
    }
  }

  /// Search landmarks by query (matches English, Amharic, Kebeles, keywords)
  /// Optionally sorts results by distance from user if userLat/userLng are supplied
  List<Landmark> search(String query, {double? userLat, double? userLng}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty ||
        q == "near" ||
        q == "nearest" ||
        q == "nearby" ||
        q == "ቅርብ" ||
        q == "አቅራቢያ" ||
        q == "በአቅራቢያ") {
      if (userLat != null && userLng != null) {
        return getNearestLandmarks(userLat, userLng).map((m) => m.landmark).toList();
      }
      return getBajajTerminals();
    }

    final results = _allLandmarks.where((l) => l.matches(query)).toList();
    if (userLat != null && userLng != null && results.isNotEmpty) {
      results.sort((a, b) {
        double da = _haversineDistance(userLat, userLng, a.latitude, a.longitude);
        double db = _haversineDistance(userLat, userLng, b.latitude, b.longitude);
        return da.compareTo(db);
      });
    }
    return results;
  }

  /// Returns landmarks sorted by distance from the user (Nearest First)
  List<LandmarkMatch> getNearestLandmarks(double lat, double lng, {int limit = 15}) {
    if (_allLandmarks.isEmpty) return [];
    List<LandmarkMatch> matches = [];
    for (final l in _allLandmarks) {
      final d = _haversineDistance(lat, lng, l.latitude, l.longitude);
      matches.add(LandmarkMatch(landmark: l, distanceMeters: d));
    }
    matches.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return matches.take(limit).toList();
  }

  /// Finds the closest landmark to a given coordinate (Auto-Snap)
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

  /// Get all Bajaj terminals and transport departure points
  List<Landmark> getBajajTerminals() {
    return _allLandmarks.where((l) =>
      l.category == 'Transport' ||
      l.id.startsWith('DM-T') ||
      l.type.toLowerCase().contains('bajaj') ||
      l.name.toLowerCase().contains('bajaj') ||
      l.nameAm.contains('ባጃጅ')
    ).toList();
  }

  /// Get all Kebele administrative centroids
  List<Landmark> getKebeles() {
    return _allLandmarks.where((l) => l.id.startsWith('DM-K') || l.category == 'Administrative').toList();
  }

  /// Get all traditional neighborhoods (Sefers & Condominiums)
  List<Landmark> getNeighborhoods() {
    return _allLandmarks.where((l) =>
      l.category == 'Residential' ||
      l.id.startsWith('DM-N') ||
      l.name.toLowerCase().contains('sefer') ||
      l.nameAm.contains('ሰፈር')
    ).toList();
  }
}
