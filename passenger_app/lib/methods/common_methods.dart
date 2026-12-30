import 'dart:convert';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:passenger_app/appInfo/app_info.dart';
import 'package:passenger_app/global/global_var.dart';
import 'package:passenger_app/l10n/app_localizations.dart';
import 'package:passenger_app/models/address_models.dart';

import '../models/direction_details.dart';
import '../services/landmark_service.dart';

class CommonMethods {
  checkConnectivity(BuildContext context) async {
    var connectionResult = await Connectivity().checkConnectivity();

    if (connectionResult != ConnectivityResult.mobile &&
        connectionResult != ConnectivityResult.wifi) {
      if (!context.mounted) return;
      displaySnackBar(
          "Your Internet is not Available. Check your connection. Try Again.",
          context);
    }
  }

  displaySnackBar(String messageText, BuildContext context) {
    var snackBar = SnackBar(content: Text(messageText));
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  static sendRequestToAPI(String apiUrl) async {
    http.Response responseFromAPI = await http.get(Uri.parse(apiUrl));

    try {
      if (responseFromAPI.statusCode == 200) {
        String dataFromApi = responseFromAPI.body;
        var dataDecoded = jsonDecode(dataFromApi);
        return dataDecoded;
      } else {
        print('error');
        return "error";
      }
    } catch (errorMsg) {
      print(errorMsg);
      return "error";
    }
  }

  /// Reverse GeoCoding with Debre Markos Offline Landmark Auto-Snap
  static Future<String> convertGeoGraphicCoOrdinatesIntoHumanReadableAddress(
      Position position, BuildContext context) async {
    String humanReadableAddress = "";

    // 1. Resolve nearest Debre Markos landmark using local offline engine
    final landmarkMatch = LandmarkService().findNearestLandmark(
      position.latitude,
      position.longitude,
    );

    // 2. Attempt Google Geocoding (if connected)
    try {
      String apiGeoCodingUrl =
          "https://maps.googleapis.com/maps/api/geocode/json?latlng=${position.latitude},${position.longitude}&key=$googleMapKey";

      var responseFromAPI = await sendRequestToAPI(apiGeoCodingUrl);

      if (responseFromAPI != "error" &&
          responseFromAPI["results"] != null &&
          (responseFromAPI["results"] as List).isNotEmpty) {
        String fetched = responseFromAPI["results"][0]["formatted_address"] ?? "";
        if (!fetched.toLowerCase().contains("unnamed") && fetched.trim().isNotEmpty) {
          humanReadableAddress = fetched;
        }
      }
    } catch (e) {
      // Graceful fallback to offline landmark
    }

    // 3. Fallback or augment with local landmark name
    if (humanReadableAddress.isEmpty ||
        humanReadableAddress.toLowerCase().contains("unnamed")) {
      if (landmarkMatch != null) {
        humanReadableAddress = landmarkMatch.localizedDescription;
      } else {
        humanReadableAddress =
            AppLocalizations.of(context)!.defaultLocationName;
      }
    } else if (landmarkMatch != null && landmarkMatch.distanceMeters < 100) {
      humanReadableAddress = "${landmarkMatch.landmark.nameAm} ($humanReadableAddress)";
    }

    AddressModel model = AddressModel();
    model.humanReadableAddress = humanReadableAddress;
    model.placeName = humanReadableAddress;
    model.longitudePosition = position.longitude;
    model.latitudePosition = position.latitude;

    if (context.mounted) {
      Provider.of<AppInfoClass>(context, listen: false)
          .updatePickUpLocation(model);
    }

    return humanReadableAddress;
  }

  /// This method shortens the full address by extracting key parts.
  static String shortenAddress(String fullAddress) {
    // Split the address by commas
    List<String> parts = fullAddress.split(',');

    // Return a shorter version of the address: e.g., "Street Name, City"
    if (parts.length >= 2) {
      return "${parts[0].trim()}, ${parts[1].trim()}";
    }

    // If the address has fewer parts, return it as is
    return fullAddress;
  }

  static Future<DirectionDetails?> getDirectionDetailsFromAPI(
      LatLng source, LatLng destination) async {
    // Tier 1: Try Google Directions API if key is present
    if (googleMapKey.isNotEmpty) {
      try {
        String urlDirectionAPI =
            "https://maps.googleapis.com/maps/api/directions/json?destination=${destination.latitude},${destination.longitude}&origin=${source.latitude},${source.longitude}&mode=driving&key=$googleMapKey";
        var responseFromDirectionAPI = await sendRequestToAPI(urlDirectionAPI);
        if (responseFromDirectionAPI != "error" &&
            responseFromDirectionAPI["routes"] != null &&
            (responseFromDirectionAPI["routes"] as List).isNotEmpty) {
          DirectionDetails directionDetails = DirectionDetails();
          directionDetails.distanceTextString =
              responseFromDirectionAPI["routes"][0]["legs"][0]["distance"]["text"];
          directionDetails.distanceValueDigit =
              responseFromDirectionAPI["routes"][0]["legs"][0]["distance"]["value"];
          directionDetails.durationTextString =
              responseFromDirectionAPI["routes"][0]["legs"][0]["duration"]["text"];
          directionDetails.durationValueDigit =
              responseFromDirectionAPI["routes"][0]["legs"][0]["duration"]["value"];
          directionDetails.encodedPoints =
              responseFromDirectionAPI["routes"][0]["overview_polyline"]["points"];
          return directionDetails;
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

        DirectionDetails directionDetails = DirectionDetails();
        directionDetails.distanceValueDigit = distanceMeters.round();
        directionDetails.distanceTextString = distanceMeters >= 1000
            ? "${(distanceMeters / 1000).toStringAsFixed(1)} km"
            : "${distanceMeters.round()} m";
        directionDetails.durationValueDigit = durationSeconds.round();
        directionDetails.durationTextString =
            "${(durationSeconds / 60).round().clamp(1, 180)} mins";
        directionDetails.encodedPoints = polylineGeometry;
        return directionDetails;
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
    details.distanceValueDigit = roadDistance.round();
    details.distanceTextString = roadDistance >= 1000
        ? "${(roadDistance / 1000).toStringAsFixed(1)} km"
        : "${roadDistance.round()} m";
    details.durationValueDigit = durationSeconds.round();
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
        (directionDetails.distanceValueDigit! / 1000) * distancePerKmAmountETB;
    double totalDurationSpendFareAmountETB =
        (directionDetails.durationValueDigit! / 60) *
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

  // Utility function to format time from total minutes into "X hours Y mins"
  String formatTime(int totalMinutes) {
    int hours = totalMinutes ~/ 60; // Get the number of full hours
    int minutes = totalMinutes % 60; // Get the remaining minutes
    if (hours > 0) {
      return "$hours hours $minutes mins";
    } else {
      return "$minutes mins"; // If there are no hours, just show minutes
    }
  }
}
