import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_geofire/flutter_geofire.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:driver_app/global/global.dart';
import 'package:driver_app/providers/registration_provider.dart';
import 'package:driver_app/models/trip_details.dart';
import 'package:driver_app/l10n/app_localizations.dart';
import 'package:driver_app/widgets/notification_dialog.dart';

import '../../methods/map_theme_methods.dart';
import '../newTrip/new_trip_page.dart';
import '../../pushNotifications/push_notification.dart';
import '../../helpers/map_tile_provider.dart';
import '../../services/api_service.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:latlong2/latlong.dart' as osm;
import '../../widgets/debre_markos_map.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Completer<GoogleMapController> googleMapCompleterController =
      Completer<GoogleMapController>();
  GoogleMapController? controllerGoogleMap;
  Position? currentPositionOfDriver;
  Timer? _heartbeatTimer;
  Timer? _tripFeedTimer;
  bool _isCheckingTripFeed = false;
  bool _isShowingTripRequest = false;
  final Map<String, DateTime> _recentTripPrompts = {};
  final fmap.MapController osmMapController = fmap.MapController();

  List<fmap.Marker> _getOsmMarkers() {
    List<fmap.Marker> list = [];
    if (currentPositionOfDriver != null) {
      list.add(
        fmap.Marker(
          point: osm.LatLng(currentPositionOfDriver!.latitude,
              currentPositionOfDriver!.longitude),
          width: 44,
          height: 44,
          child: Image.asset("assets/images/tracking.png"),
        ),
      );
    }
    return list;
  }

  List<fmap.CircleMarker> _getOsmCircles() {
    if (currentPositionOfDriver == null) return [];
    return [
      fmap.CircleMarker(
        point: osm.LatLng(currentPositionOfDriver!.latitude,
            currentPositionOfDriver!.longitude),
        radius: 35,
        useRadiusInMeter: true,
        color: Colors.blueAccent.withOpacity(0.18),
        borderColor: Colors.blueAccent,
        borderStrokeWidth: 1.5,
      ),
    ];
  }

  Color colorToShow = Colors.green;
  String titleToShow = "GO ONLINE NOW";
  bool isDriverAvailable = false;
  MapThemeMethods themeMethods = MapThemeMethods();
  Set<Marker> markersSet = <Marker>{};
  Set<Circle> circlesSet = <Circle>{};
  final DebreMarkosTileProvider _debreMarkosTileProvider =
      DebreMarkosTileProvider();
  BitmapDescriptor? driverCarIcon;
  MapType currentMapType =
      MapType.none; // Defaults to high-resolution Debre Markos street tiles

  makeDriverLocationIcon() {
    if (driverCarIcon == null) {
      ImageConfiguration configuration =
          createLocalImageConfiguration(context, size: const Size(45, 45));
      BitmapDescriptor.fromAssetImage(
              configuration, "assets/images/tracking.png")
          .then((iconImage) {
        if (mounted) {
          setState(() {
            driverCarIcon = iconImage;
          });
          if (currentPositionOfDriver != null) {
            _updateDriverLocationMarker(
              LatLng(currentPositionOfDriver!.latitude,
                  currentPositionOfDriver!.longitude),
              currentPositionOfDriver!.heading,
            );
          }
        }
      }).catchError((_) {});
    }
  }

  void _updateDriverLocationMarker(LatLng latLng, double heading) {
    Marker driverMarker = Marker(
      markerId: const MarkerId("driverCarMarker"),
      position: latLng,
      rotation: heading,
      flat: true,
      anchor: const Offset(0.5, 0.5),
      icon: driverCarIcon ??
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      infoWindow: InfoWindow(
        title: "የእኔ ታክሲ / My Taxi",
        snippet: isDriverAvailable
            ? "Online • ዝግጁ (Debre Markos)"
            : "Offline • አልበራም (Debre Markos)",
      ),
    );

    Circle driverLocationCircle = Circle(
      circleId: const CircleId("driverLocationCircle"),
      center: latLng,
      radius: 50,
      strokeWidth: 2,
      strokeColor: Colors.blueAccent,
      fillColor: Colors.blueAccent.withOpacity(0.2),
    );

    if (mounted) {
      setState(() {
        markersSet = {
          ...markersSet.where((m) => m.markerId.value != "driverCarMarker"),
          driverMarker,
        };
        circlesSet = {
          ...circlesSet
              .where((c) => c.circleId.value != "driverLocationCircle"),
          driverLocationCircle,
        };
      });
    }
  }

  getCurrentLiveLocationOfDriver() async {
    try {
      Position positionOfUser = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.bestForNavigation,
          timeLimit: const Duration(seconds: 5));
      currentPositionOfDriver = positionOfUser;
    } catch (_) {
      try {
        currentPositionOfDriver = await Geolocator.getLastKnownPosition();
      } catch (_) {}
    }

    if (currentPositionOfDriver == null) {
      currentPositionOfDriver = Position(
        longitude: 37.7285,
        latitude: 10.3357,
        timestamp: DateTime.now(),
        accuracy: 10,
        altitude: 2400,
        altitudeAccuracy: 10,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
    }
    driverCurrentPosition = currentPositionOfDriver;

    LatLng positionOfUserInLatLng = LatLng(
        currentPositionOfDriver!.latitude, currentPositionOfDriver!.longitude);

    _updateDriverLocationMarker(
        positionOfUserInLatLng, currentPositionOfDriver!.heading);

    CameraPosition cameraPosition =
        CameraPosition(target: positionOfUserInLatLng, zoom: 15.5);
    try {
      controllerGoogleMap
          ?.animateCamera(CameraUpdate.newCameraPosition(cameraPosition))
          .catchError((_) {});
    } catch (_) {}

    try {
      osmMapController.move(
        osm.LatLng(currentPositionOfDriver!.latitude,
            currentPositionOfDriver!.longitude),
        15.5,
      );
    } catch (_) {}
  }

  _loadDriverStatus() async {
    // Fresh app startup defaults to OFFLINE so driver can cleanly toggle online
    setState(() {
      isDriverAvailable = false;
      colorToShow = Colors.green;
      titleToShow = "GO ONLINE NOW";
    });
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDriverAvailable', false);
    } catch (_) {}

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        Geofire.removeLocation(user.uid);
        FirebaseDatabase.instance
            .ref()
            .child("onlineDrivers")
            .child(user.uid)
            .remove();
        FirebaseDatabase.instance
            .ref()
            .child("drivers")
            .child(user.uid)
            .child("status")
            .set("offline");
      } catch (_) {}
    }
  }

  _saveDriverStatus(bool status) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDriverAvailable', status);
    } catch (_) {}
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      final position = currentPositionOfDriver;
      if (position == null || !isDriverAvailable) return;
      ApiService.sendHeartbeat(
        latitude: position.latitude,
        longitude: position.longitude,
        isOnline: true,
      ).then((result) {
        if (result['statusCode'] != 200) {
          debugPrint('Driver heartbeat failed: ${result['data']}');
        }
      }).catchError((Object error) {
        debugPrint('Driver heartbeat failed: $error');
      });
    });
  }

  goOnlineNow() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (currentPositionOfDriver == null) {
      currentPositionOfDriver = Position(
        longitude: 37.7285,
        latitude: 10.3357,
        timestamp: DateTime.now(),
        accuracy: 10,
        altitude: 2400,
        altitudeAccuracy: 10,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
    }
    driverCurrentPosition = currentPositionOfDriver;

    //all drivers who are Available for new trip requests
    // Store driver location directly without GeoFire to avoid crashes
    try {
      FirebaseDatabase.instance
          .ref()
          .child("onlineDrivers")
          .child(user.uid)
          .set({
        "latitude": currentPositionOfDriver!.latitude,
        "longitude": currentPositionOfDriver!.longitude,
        "timestamp": DateTime.now().millisecondsSinceEpoch,
      });

      // Set driver status to online
      FirebaseDatabase.instance
          .ref()
          .child("drivers")
          .child(user.uid)
          .child("status")
          .set("online");
    } catch (e) {
      print('Error setting driver location: $e');
    }

    _tripFeedTimer?.cancel();
    _checkAvailableTrips();
    _tripFeedTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkAvailableTrips(),
    );
  }

  Future<void> _checkAvailableTrips() async {
    if (!isDriverAvailable || _isCheckingTripFeed || _isShowingTripRequest) {
      return;
    }
    _isCheckingTripFeed = true;
    try {
      final now = DateTime.now();
      _recentTripPrompts.removeWhere(
        (_, shownAt) => now.difference(shownAt) >= const Duration(seconds: 30),
      );
      final result = await ApiService.getAvailableTrips();
      final data = result['data'];
      if (result['statusCode'] != 200 || data is! List || data.isEmpty) {
        if (result['statusCode'] != 200) {
          debugPrint('Available trip feed failed: $data');
        }
        return;
      }
      Map<String, dynamic>? tripData;
      TripDetails? trip;
      String? tripId;
      for (final item in data) {
        if (item is! Map<String, dynamic>) continue;
        final candidate = TripDetails.fromApi(item);
        final candidateId = candidate.tripID;
        if (candidateId == null ||
            _recentTripPrompts.containsKey(candidateId)) {
          continue;
        }
        tripData = item;
        trip = candidate;
        tripId = candidateId;
        break;
      }
      final selectedTripData = tripData;
      final selectedTrip = trip;
      final selectedTripId = tripId;
      if (selectedTripData == null ||
          selectedTrip == null ||
          selectedTripId == null ||
          !mounted) {
        return;
      }
      if (!NotificationDialog.claimTripRequest(selectedTripId)) return;

      _isShowingTripRequest = true;
      try {
        final accepted = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => NotificationDialog(
            tripDetailsInfo: selectedTrip,
            fareAmount: (selectedTripData['fare_estimate_etb'] ?? 0).toString(),
            bidAmount: selectedTripData['bid_amount_etb']?.toString(),
          ),
        );
        _recentTripPrompts[selectedTripId] = DateTime.now();
        if (accepted == true && mounted) {
          positionStreamHomePage?.pause();
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => NewTripPage(newTripDetailsInfo: selectedTrip),
            ),
          );
          if (mounted && isDriverAvailable) {
            positionStreamHomePage?.resume();
          }
        }
      } finally {
        NotificationDialog.releaseTripRequest(selectedTripId);
      }
    } catch (error) {
      debugPrint('Available trip dispatch failed: $error');
    } finally {
      _isCheckingTripFeed = false;
      _isShowingTripRequest = false;
    }
  }

  setAndGetLocationUpdates() {
    positionStreamHomePage = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2,
      ),
    ).listen((Position position) {
      currentPositionOfDriver = position;

      if (isDriverAvailable == true &&
          FirebaseAuth.instance.currentUser != null) {
        String uid = FirebaseAuth.instance.currentUser!.uid;
        try {
          FirebaseDatabase.instance
              .ref()
              .child("onlineDrivers")
              .child(uid)
              .update({
            "latitude": currentPositionOfDriver!.latitude,
            "longitude": currentPositionOfDriver!.longitude,
            "timestamp": DateTime.now().millisecondsSinceEpoch,
          });
        } catch (e) {
          print('Error updating driver location: $e');
        }
      }

      LatLng positionLatLng = LatLng(position.latitude, position.longitude);
      _updateDriverLocationMarker(positionLatLng, position.heading);
      try {
        controllerGoogleMap
            ?.animateCamera(CameraUpdate.newLatLng(positionLatLng))
            .catchError((_) {});
      } catch (_) {}

      try {
        osmMapController.move(
          osm.LatLng(position.latitude, position.longitude),
          osmMapController.camera.zoom,
        );
      } catch (_) {}
    });
  }

  goOfflineNow() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _tripFeedTimer?.cancel();
    _tripFeedTimer = null;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        FirebaseDatabase.instance
            .ref()
            .child("onlineDrivers")
            .child(user.uid)
            .remove();
        FirebaseDatabase.instance
            .ref()
            .child("drivers")
            .child(user.uid)
            .child("status")
            .set("offline");
      } catch (e) {
        debugPrint("Firebase offline update error: $e");
      }
    }

    // Cancel GPS position updates stream
    try {
      positionStreamHomePage?.cancel();
    } catch (e) {
      debugPrint("positionStreamHomePage cancel error: $e");
    }
    positionStreamHomePage = null;
  }

  initializePushNotificationSystem() {
    PushNotificationSystem notificationSystem = PushNotificationSystem();
    notificationSystem.generateDeviceRegistrationToken();
    notificationSystem.startListeningForNewNotification();
  }

  @override
  void initState() {
    super.initState();
    _loadDriverStatus();
    initializePushNotificationSystem();
    Provider.of<RegistrationProvider>(context, listen: false)
        .retrieveCurrentDriverInfo();
    makeDriverLocationIcon();
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _tripFeedTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return SafeArea(
      child: Scaffold(
        body: Stack(
          children: [
            /// OpenStreetMap view with Debre Markos street & satellite tiles
            DebreMarkosMapView(
              mapController: osmMapController,
              initialCenter: currentPositionOfDriver != null
                  ? osm.LatLng(currentPositionOfDriver!.latitude,
                      currentPositionOfDriver!.longitude)
                  : const osm.LatLng(10.3357, 37.7285),
              initialZoom: 15.5,
              myLocation: currentPositionOfDriver != null
                  ? osm.LatLng(currentPositionOfDriver!.latitude,
                      currentPositionOfDriver!.longitude)
                  : null,
              markers: _getOsmMarkers(),
              circles: _getOsmCircles(),
              onMapReady: () {
                getCurrentLiveLocationOfDriver();
              },
              onMyLocationTap: () {
                if (currentPositionOfDriver != null) {
                  osmMapController.move(
                    osm.LatLng(currentPositionOfDriver!.latitude,
                        currentPositionOfDriver!.longitude),
                    16.0,
                  );
                }
              },
            ),

            ///go online offline button
            Positioned(
              top: 40,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      showModalBottomSheet(
                          context: context,
                          isDismissible: false,
                          builder: (BuildContext context) {
                            return Container(
                              decoration: const BoxDecoration(
                                color: Colors.black87,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey,
                                    blurRadius: 5.0,
                                    spreadRadius: 0.5,
                                    offset: Offset(
                                      0.7,
                                      0.7,
                                    ),
                                  ),
                                ],
                              ),
                              height: 221,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 18),
                                child: Column(
                                  children: [
                                    const SizedBox(
                                      height: 11,
                                    ),
                                    Text(
                                      (!isDriverAvailable)
                                          ? strings.goOnlineNow
                                          : strings.goOfflineNow,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 21,
                                    ),
                                    Text(
                                      (!isDriverAvailable)
                                          ? strings.goOnlineDescription
                                          : strings.goOfflineDescription,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 25,
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () {
                                              Navigator.pop(context);
                                            },
                                            child: Text(
                                              strings.back,
                                              style: const TextStyle(
                                                  color: Colors.black),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(
                                          width: 16,
                                        ),
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () async {
                                              final nextOnlineStatus =
                                                  !isDriverAvailable;
                                              final apiResult = await ApiService
                                                  .toggleOnlineStatus(
                                                nextOnlineStatus,
                                              );
                                              if (apiResult['statusCode'] !=
                                                  200) {
                                                if (mounted) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        apiResult['data']
                                                                ?['error'] ??
                                                            strings
                                                                .couldNotUpdateDriverStatus,
                                                      ),
                                                    ),
                                                  );
                                                }
                                                return;
                                              }

                                              if (!isDriverAvailable) {
                                                //go online
                                                goOnlineNow();

                                                //get driver location updates
                                                setAndGetLocationUpdates();

                                                Navigator.pop(context);

                                                setState(() {
                                                  colorToShow = Colors.pink;
                                                  titleToShow =
                                                      "GO OFFLINE NOW";
                                                  isDriverAvailable = true;
                                                });
                                                _saveDriverStatus(true);
                                                _startHeartbeat();
                                              } else {
                                                //go offline
                                                goOfflineNow();

                                                Navigator.pop(context);

                                                setState(() {
                                                  colorToShow = Colors.green;
                                                  titleToShow = "GO ONLINE NOW";
                                                  isDriverAvailable = false;
                                                });
                                                _saveDriverStatus(false);
                                              }
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: (titleToShow ==
                                                      "GO ONLINE NOW")
                                                  ? Colors.green
                                                  : Colors.pink,
                                            ),
                                            child: Text(
                                              strings.confirm,
                                              style: const TextStyle(
                                                  color: Colors.white),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorToShow,
                    ),
                    child: Text(
                      isDriverAvailable
                          ? strings.goOfflineNow
                          : strings.goOnlineNow,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),

            /// Driver Live GPS Location Indicator Badge
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xEE1A1A1A),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDriverAvailable
                            ? Colors.green.withOpacity(0.2)
                            : Colors.amber.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isDriverAvailable
                            ? Icons.local_taxi
                            : Icons.location_pin,
                        color: isDriverAvailable
                            ? Colors.greenAccent
                            : Colors.amberAccent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isDriverAvailable
                                ? "🚕 ${strings.onlineStatus}"
                                : "🛑 ${strings.offlineStatus}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            currentPositionOfDriver != null
                                ? "ደብረ ማርቆስ • ${currentPositionOfDriver!.latitude.toStringAsFixed(4)}, ${currentPositionOfDriver!.longitude.toStringAsFixed(4)}"
                                : "ደብረ ማርቆስ",
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.my_location,
                          color: Colors.blueAccent),
                      tooltip: strings.recenterGps,
                      onPressed: () {
                        getCurrentLiveLocationOfDriver();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
