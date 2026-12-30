import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

String userName = '';
String userEmail = '';
const String googleMapKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');
// Debre Markos City Center (Menelik Square / Belay Zeleke Statue)
const CameraPosition googlePlexInitialPosition = CameraPosition(
  target: LatLng(10.3357, 37.7285),
  zoom: 15.0,
);

StreamSubscription<Position>? positionStreamHomePage;
StreamSubscription<Position>? positionStreamNewTripPage;

int driverTripRequestTimeout = 40;

final audioPlayer = AudioPlayer();

Position? driverCurrentPosition;

String driverName = "";
String driverPhone = "";
String driverPhoto = "";
String driverEmail = "";
String carModel = "";
String carColor = "";
String carNumber = "";
String driverSecondName = "";
String address = "";
String ratting = "";
String bidAmount = "";
String fareAmount = "";
