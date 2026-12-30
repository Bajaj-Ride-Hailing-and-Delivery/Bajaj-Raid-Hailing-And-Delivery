import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

String userName = "";
String userPhone = "";
String userEmail = "";
String userID = FirebaseAuth.instance.currentUser?.uid ?? "";

const String googleMapKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

// Django REST API base URL
const String djangoApiBaseUrl =
    "https://bajaj-raid-hailing-and-delivery.onrender.com/api";

// Debre Markos City Center (Piassa / Belay Zeleke statue)
const CameraPosition googlePlexInitialPosition = CameraPosition(
  target: LatLng(10.3357, 37.7285),
  zoom: 14.5,
);
