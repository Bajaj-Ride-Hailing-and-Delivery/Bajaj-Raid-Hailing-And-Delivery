import 'dart:convert';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_geofire/flutter_geofire.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:driver_app/const.dart';
import '../global/global.dart';
import '../models/direction_details.dart';

class CommonMethods {
  Future<void> checkConnectivity(BuildContext context) async {
    var connectionResults = await Connectivity().checkConnectivity();
    print("Connectivity result: $connectionResults"); // Add this line

    if (connectionResults != ConnectivityResult.wifi &&
        connectionResults != ConnectivityResult.mobile) {
      if (!context.mounted) return;
      displaySnackBar(
          "Your internet is not working. Check your connection. Try again.",
          context);
    } else {
      print("Internet is working"); // Add this line
    }
  }

  void displaySnackBar(String message, BuildContext context) {
    var snackBar = SnackBar(content: Text(message));
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  void turnOffLocationUpdatesForHomePage() {
    if (positionStreamHomePage != null) {
      positionStreamHomePage!.pause();
    } else {
      // Handle the case where the stream is null (optional)
      print("positionStreamHomePage is null, cannot pause.");
    }
  }

  void turnOnLocationUpdatesForHomePage() {
    // Check if positionStreamHomePage is not null before resuming
    if (positionStreamHomePage != null) {
      positionStreamHomePage!.resume();
    } else {
      // Handle the case where the stream is null (optional)
      print("positionStreamHomePage is null, cannot resume.");
    }

    // Check if driverCurrentPosition is not null before updating Geofire
    if (driverCurrentPosition != null) {
      Geofire.setLocation(
        FirebaseAuth.instance.currentUser!.uid,
        driverCurrentPosition!.latitude,
        driverCurrentPosition!.longitude,
      );
    } else {
      // Handle the case where driverCurrentPosition is null (optional)
      print("driverCurrentPosition is null, cannot update Geofire.");
    }
  }

  static sendRequestToAPI(String apiUrl) async {
    http.Response responseFromAPI = await http.get(Uri.parse(apiUrl));

    try {
      if (responseFromAPI.statusCode == 200) {
        String dataFromApi = responseFromAPI.body;
        var dataDecoded = jsonDecode(dataFromApi);
        return dataDecoded;
      } else {
        return "error";
      }
    } catch (errorMsg) {
      return "error";
    }
  }

  ///Directions API
  static Future<DirectionDetails?> getDirectionDetailsFromAPI(
      LatLng source, LatLng destination) async {
    // Tier 1: Try Google Directions API if key is present
    if (googleMapKey.isNotEmpty) {
      try {
        String urlDirectionsAPI =
            "https://maps.googleapis.com/maps/api/directions/json?destination=${destination.latitude},${destination.longitude}&origin=${source.latitude},${source.longitude}&mode=driving&key=$googleMapKey";
        var responseFromDirectionsAPI = await sendRequestToAPI(urlDirectionsAPI);
        if (responseFromDirectionsAPI != "error" &&
            responseFromDirectionsAPI["routes"] != null &&
            (responseFromDirectionsAPI["routes"] as List).isNotEmpty) {
          DirectionDetails detailsModel = DirectionDetails();
          detailsModel.distanceTextString =
              responseFromDirectionsAPI["routes"][0]["legs"][0]["distance"]["text"];
          detailsModel.distanceValueDigits =
              responseFromDirectionsAPI["routes"][0]["legs"][0]["distance"]["value"];
          detailsModel.durationTextString =
              responseFromDirectionsAPI["routes"][0]["legs"][0]["duration"]["text"];
          detailsModel.durationValueDigits =
              responseFromDirectionsAPI["routes"][0]["legs"][0]["duration"]["value"];
          detailsModel.encodedPoints =
              responseFromDirectionsAPI["routes"][0]["overview_polyline"]["points"];
          return detailsModel;
        }
      } catch (e) {
        // Fall through to OSRM
      }
    }

    // Tier 2: Try OpenStreetMap OSRM (Free, no API key needed, real road geometry)
    try {
      String osrmUrl =
          "https://router.project-osrm.org/route/v1/driving/${source.longitude},${source.latitude};${destination.longitude},${destination.latitude}?overview=full";
      var osrmResponse = await sendRequestToAPI(osrmUrl);
      if (osrmResponse != "error" &&
          osrmResponse["code"] == "Ok" &&
          osrmResponse["routes"] != null &&
          (osrmResponse["routes"] as List).isNotEmpty) {
        var route = osrmResponse["routes"][0];
        double distanceMeters = (route["distance"] as num).toDouble();
        double durationSeconds = (route["duration"] as num).toDouble();
        String polylineGeometry = route["geometry"] ?? "";

        DirectionDetails detailsModel = DirectionDetails();
        detailsModel.distanceValueDigits = distanceMeters.round();
        detailsModel.distanceTextString = distanceMeters >= 1000
            ? "${(distanceMeters / 1000).toStringAsFixed(1)} km"
            : "${distanceMeters.round()} m";
        detailsModel.durationValueDigits = durationSeconds.round();
        detailsModel.durationTextString =
            "${(durationSeconds / 60).round().clamp(1, 180)} mins";
        detailsModel.encodedPoints = polylineGeometry;
        return detailsModel;
      }
    } catch (e) {
      // Fall through to Tier 3
    }

    // Tier 3: Resilient Offline Local Engine (Haversine Distance + Direct Line Polyline)
    return _generateOfflineDirectionDetails(source, destination);
  }

  static DirectionDetails _generateOfflineDirectionDetails(
      LatLng source, LatLng destination) {
    const double earthRadius = 6371000; // meters
    double dLat = _degToRad(destination.latitude - source.latitude);
    double dLon = _degToRad(destination.longitude - source.longitude);
    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(source.latitude)) *
            cos(_degToRad(destination.latitude)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    double straightDistance = earthRadius * c;

    // Road winding factor for Debre Markos (30% street curve)
    double roadDistance = straightDistance * 1.30;
    if (roadDistance < 300) roadDistance = 300;

    // Average Bajaj speed 25 km/h (6.94 m/s)
    double durationSeconds = (roadDistance / 6.94) + 60;

    DirectionDetails details = DirectionDetails();
    details.distanceValueDigits = roadDistance.round();
    details.distanceTextString = roadDistance >= 1000
        ? "${(roadDistance / 1000).toStringAsFixed(1)} km"
        : "${roadDistance.round()} m";
    details.durationValueDigits = durationSeconds.round();
    details.durationTextString =
        "${(durationSeconds / 60).round().clamp(1, 180)} mins";
    details.encodedPoints = _encodePolyline([source, destination]);
    return details;
  }

  static String _encodePolyline(List<LatLng> points) {
    StringBuffer result = StringBuffer();
    int lastLat = 0;
    int lastLng = 0;

    for (final point in points) {
      int lat = (point.latitude * 1e5).round();
      int lng = (point.longitude * 1e5).round();
      _encodeValue(lat - lastLat, result);
      _encodeValue(lng - lastLng, result);
      lastLat = lat;
      lastLng = lng;
    }
    return result.toString();
  }

  static void _encodeValue(int value, StringBuffer result) {
    int v = value < 0 ? ~(value << 1) : (value << 1);
    while (v >= 0x20) {
      result.writeCharCode((0x20 | (v & 0x1f)) + 63);
      v >>= 5;
    }
    result.writeCharCode(v + 63);
  }

  static double _degToRad(double deg) => deg * (pi / 180.0);

  calculateFareAmountInETB(DirectionDetails directionDetails,
      {double surgeMultiplier = 1.0}) {
    // Debre Markos Meter Taxi & Bajaj Tariff Structure (ETB)
    double distancePerKmAmountETB = 15.0; // 15 ETB per km
    double durationPerMinuteAmountETB = 1.0; // 1 ETB per minute
    double baseFareAmountETB = 25.0; // 25 ETB base pickup fare
    double bookingFeeETB = 5.0; // 5 ETB platform service fee
    double minimumFareETB = 30.0; // 30 ETB minimum fare

    // Calculate fare based on distance and time
    double totalDistanceTravelledFareAmountETB =
        (directionDetails.distanceValueDigits! / 1000) * distancePerKmAmountETB;
    double totalDurationSpendFareAmountETB =
        (directionDetails.durationValueDigits! / 60) *
            durationPerMinuteAmountETB;

    // Total fare before applying surge
    double totalFareBeforeSurgeETB = baseFareAmountETB +
        totalDistanceTravelledFareAmountETB +
        totalDurationSpendFareAmountETB +
        bookingFeeETB;

    // Apply surge pricing
    double overAllTotalFareAmountETB =
        totalFareBeforeSurgeETB * surgeMultiplier;

    // Apply minimum fare
    if (overAllTotalFareAmountETB < minimumFareETB) {
      overAllTotalFareAmountETB = minimumFareETB;
    }

    return overAllTotalFareAmountETB.toStringAsFixed(2);
  }

  // Alias for backward compatibility
  calculateFareAmountInPKR(DirectionDetails directionDetails,
      {double surgeMultiplier = 1.0}) {
    return calculateFareAmountInETB(directionDetails,
        surgeMultiplier: surgeMultiplier);
  }
}
