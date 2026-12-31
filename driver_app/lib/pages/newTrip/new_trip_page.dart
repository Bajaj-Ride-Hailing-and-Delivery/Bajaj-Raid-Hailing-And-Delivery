import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:driver_app/methods/common_method.dart';
import 'package:driver_app/methods/map_theme_methods.dart';
import 'package:driver_app/models/trip_details.dart';
import 'package:driver_app/l10n/app_localizations.dart';
import 'package:driver_app/pages/chat/trip_chat_page.dart';
import 'package:driver_app/services/api_service.dart';
import 'package:driver_app/services/landmark_service.dart';
import 'package:driver_app/widgets/loading_dialog.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../global/global.dart';
import '../../helpers/map_tile_provider.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:latlong2/latlong.dart' as osm;
import '../../widgets/debre_markos_map.dart';

class NewTripPage extends StatefulWidget {
  final TripDetails? newTripDetailsInfo;
  const NewTripPage({super.key, this.newTripDetailsInfo});

  @override
  State<NewTripPage> createState() => _NewTripPageState();
}

class _NewTripPageState extends State<NewTripPage> {
  Timer? _assignedTripTimer;
  bool _isRefreshingAssignedTrip = false;
  final Completer<GoogleMapController> googleMapCompleterController =
      Completer<GoogleMapController>();
  GoogleMapController? controllerGoogleMap;
  final fmap.MapController osmMapController = fmap.MapController();

  List<fmap.Polyline> _getOsmPolylines() {
    if (coordinatesPolylineLatLngList.isEmpty) return [];
    return [
      fmap.Polyline(
        points: coordinatesPolylineLatLngList
            .map((p) => osm.LatLng(p.latitude, p.longitude))
            .toList(),
        strokeWidth: 5.5,
        color: const Color(0xFF1E88E5),
      ),
    ];
  }

  List<fmap.Marker> _getOsmMarkers() {
    List<fmap.Marker> list = [];

    // Driver car marker
    if (driverCurrentPosition != null) {
      list.add(
        fmap.Marker(
          point: osm.LatLng(driverCurrentPosition!.latitude,
              driverCurrentPosition!.longitude),
          width: 44,
          height: 44,
          child: Image.asset("assets/images/tracking.png"),
        ),
      );
    }

    // Pickup marker
    if (widget.newTripDetailsInfo?.pickUpLatLng != null) {
      list.add(
        fmap.Marker(
          point: osm.LatLng(widget.newTripDetailsInfo!.pickUpLatLng!.latitude,
              widget.newTripDetailsInfo!.pickUpLatLng!.longitude),
          width: 38,
          height: 38,
          child: Image.asset("assets/images/initial.png"),
        ),
      );
    }

    // Dropoff marker
    if (widget.newTripDetailsInfo?.dropOffLatLng != null) {
      list.add(
        fmap.Marker(
          point: osm.LatLng(widget.newTripDetailsInfo!.dropOffLatLng!.latitude,
              widget.newTripDetailsInfo!.dropOffLatLng!.longitude),
          width: 38,
          height: 38,
          child: Image.asset("assets/images/final.png"),
        ),
      );
    }

    return list;
  }

  List<fmap.CircleMarker> _getOsmCircles() {
    List<fmap.CircleMarker> list = [];
    if (widget.newTripDetailsInfo?.pickUpLatLng != null) {
      list.add(
        fmap.CircleMarker(
          point: osm.LatLng(widget.newTripDetailsInfo!.pickUpLatLng!.latitude,
              widget.newTripDetailsInfo!.pickUpLatLng!.longitude),
          radius: 20,
          useRadiusInMeter: true,
          color: Colors.green.withOpacity(0.2),
          borderColor: Colors.green,
          borderStrokeWidth: 2,
        ),
      );
    }
    if (widget.newTripDetailsInfo?.dropOffLatLng != null) {
      list.add(
        fmap.CircleMarker(
          point: osm.LatLng(widget.newTripDetailsInfo!.dropOffLatLng!.latitude,
              widget.newTripDetailsInfo!.dropOffLatLng!.longitude),
          radius: 20,
          useRadiusInMeter: true,
          color: Colors.orange.withOpacity(0.2),
          borderColor: Colors.orange,
          borderStrokeWidth: 2,
        ),
      );
    }
    return list;
  }

  MapThemeMethods themeMethods = MapThemeMethods();
  double googleMapPaddingFromBottom = 0;
  List<LatLng> coordinatesPolylineLatLngList = [];
  Set<Marker> markersSet = Set<Marker>();
  Set<Circle> circlesSet = Set<Circle>();
  Set<Polyline> polyLinesSet = Set<Polyline>();
  BitmapDescriptor? carMarkerIcon;
  final DebreMarkosTileProvider _debreMarkosTileProvider =
      DebreMarkosTileProvider();
  MapType currentMapType =
      MapType.none; // Defaults to high-resolution Debre Markos street tiles
  bool directionRequested = false;
  String statusOfTrip = "accepted";
  String durationText = "";
  Color buttonColor = Colors.indigoAccent;
  bool _isSubmittingTripAction = false;
  double _actualDistanceMeters = 0;
  DateTime? _tripStartedAt;
  Position? _lastTripPosition;

  String _getResolvedAddress(String? rawAddress, LatLng? latLng) {
    if (latLng != null) {
      final match = LandmarkService()
          .findNearestLandmark(latLng.latitude, latLng.longitude);
      if (match != null) {
        if (rawAddress == null ||
            rawAddress == "Unknown" ||
            rawAddress.trim().isEmpty ||
            rawAddress.toLowerCase().contains("unnamed")) {
          return match.localizedDescription;
        }
        return "$rawAddress (${match.landmark.nameAm})";
      }
    }
    return rawAddress ?? AppLocalizations.of(context)!.defaultLocationName;
  }

  String distanceText = "";
  CommonMethods commonMethods = CommonMethods();

  makeMarker() {
    if (carMarkerIcon == null) {
      ImageConfiguration configuration =
          createLocalImageConfiguration(context, size: const Size(45, 45));

      BitmapDescriptor.fromAssetImage(
              configuration, "assets/images/tracking.png")
          .then((valueIcon) {
        if (mounted) {
          setState(() {
            carMarkerIcon = valueIcon;
          });
        }
      }).catchError((_) {});
    }
  }

  obtainDirectionAndDrawRoute(
      sourceLocationLatLng, destinationLocationLatLng) async {
    try {
      final strings = AppLocalizations.of(context)!;
      // Start by logging the method entry

      showDialog(
        barrierDismissible: false,
        context: context,
        builder: (BuildContext context) => LoadingDialog(
          messageText: strings.waitPlease,
        ),
      );

      var tripDetailsInfo = await CommonMethods.getDirectionDetailsFromAPI(
          sourceLocationLatLng, destinationLocationLatLng);

      Navigator.pop(context);

      if (tripDetailsInfo == null || tripDetailsInfo.encodedPoints == null) {
        return;
      }

      List<PointLatLng> latLngPoints = [];
      try {
        latLngPoints =
            PolylinePoints().decodePolyline(tripDetailsInfo.encodedPoints!);
      } catch (_) {}

      coordinatesPolylineLatLngList.clear();

      if (latLngPoints.length >= 2) {
        for (PointLatLng pointLatLng in latLngPoints) {
          coordinatesPolylineLatLngList
              .add(LatLng(pointLatLng.latitude, pointLatLng.longitude));
        }
      } else {
        coordinatesPolylineLatLngList.add(sourceLocationLatLng);
        coordinatesPolylineLatLngList.add(destinationLocationLatLng);
      }

      // Draw polyline
      polyLinesSet.clear();

      setState(() {
        polyLinesSet = {
          Polyline(
            polylineId: const PolylineId("routeCasingID"),
            color: const Color(0xFF0D47A1),
            points: List<LatLng>.from(coordinatesPolylineLatLngList),
            jointType: JointType.round,
            width: 10,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
            geodesic: true,
            zIndex: 1,
          ),
          Polyline(
            polylineId: const PolylineId("routeID"),
            color: const Color(0xFF1E88E5),
            points: List<LatLng>.from(coordinatesPolylineLatLngList),
            jointType: JointType.round,
            width: 6,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
            geodesic: true,
            zIndex: 2,
          ),
        };
      });

      // Fit the polyline on google map
      double minLat = min(
          sourceLocationLatLng.latitude, destinationLocationLatLng.latitude);
      double maxLat = max(
          sourceLocationLatLng.latitude, destinationLocationLatLng.latitude);
      double minLng = min(
          sourceLocationLatLng.longitude, destinationLocationLatLng.longitude);
      double maxLng = max(
          sourceLocationLatLng.longitude, destinationLocationLatLng.longitude);

      if ((maxLat - minLat) < 0.005) {
        minLat -= 0.003;
        maxLat += 0.003;
      }
      if ((maxLng - minLng) < 0.005) {
        minLng -= 0.003;
        maxLng += 0.003;
      }

      LatLngBounds boundsLatLng = LatLngBounds(
        southwest: LatLng(minLat, minLng),
        northeast: LatLng(maxLat, maxLng),
      );

      Future.delayed(const Duration(milliseconds: 350), () {
        try {
          controllerGoogleMap
              ?.animateCamera(CameraUpdate.newLatLngBounds(boundsLatLng, 80))
              .catchError((_) {});
        } catch (_) {
          try {
            controllerGoogleMap
                ?.animateCamera(CameraUpdate.newLatLngZoom(
                  LatLng(
                    (sourceLocationLatLng.latitude +
                            destinationLocationLatLng.latitude) /
                        2,
                    (sourceLocationLatLng.longitude +
                            destinationLocationLatLng.longitude) /
                        2,
                  ),
                  14.5,
                ))
                .catchError((_) {});
          } catch (_) {}
        }
      });

      try {
        if (coordinatesPolylineLatLngList.isNotEmpty) {
          final osmPoints = coordinatesPolylineLatLngList
              .map((p) => osm.LatLng(p.latitude, p.longitude))
              .toList();
          final bounds = fmap.LatLngBounds.fromPoints(osmPoints);
          osmMapController.fitCamera(
            fmap.CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.only(
                top: 80,
                bottom: 280,
                left: 50,
                right: 50,
              ),
            ),
          );
        }
      } catch (_) {}

      // Add marker
      Marker sourceMarker = Marker(
        markerId: const MarkerId('sourceID'),
        position: sourceLocationLatLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      );

      Marker destinationMarker = Marker(
        markerId: const MarkerId('destinationID'),
        position: destinationLocationLatLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      );

      setState(() {
        markersSet = {
          ...markersSet.where((m) =>
              m.markerId.value != 'sourceID' &&
              m.markerId.value != 'destinationID'),
          sourceMarker,
          destinationMarker,
        };
      });

      // Add circle
      Circle sourceCircle = Circle(
        circleId: const CircleId('sourceCircleID'),
        strokeColor: Colors.orange,
        strokeWidth: 4,
        radius: 14,
        center: sourceLocationLatLng,
        fillColor: Colors.green,
      );

      Circle destinationCircle = Circle(
        circleId: const CircleId('destinationCircleID'),
        strokeColor: Colors.green,
        strokeWidth: 4,
        radius: 14,
        center: destinationLocationLatLng,
        fillColor: Colors.orange,
      );

      setState(() {
        circlesSet = {
          ...circlesSet.where((c) =>
              c.circleId.value != 'sourceCircleID' &&
              c.circleId.value != 'destinationCircleID'),
          sourceCircle,
          destinationCircle,
        };
      });
    } catch (e, stackTrace) {
      // Catch and log any errors that occur
      print("Error in obtainDirectionAndDrawRoute: $e");
      print("StackTrace: $stackTrace");
    }
  }

  getLiveLocationUpdatesOfDriver() {
    final strings = AppLocalizations.of(context)!;
    positionStreamNewTripPage = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2,
      ),
    ).listen((Position positionDriver) {
      _trackActualTripDistance(positionDriver);
      driverCurrentPosition = positionDriver;

      LatLng driverCurrentPositionLatLng = LatLng(
          driverCurrentPosition!.latitude, driverCurrentPosition!.longitude);

      Marker carMarker = Marker(
        markerId: const MarkerId("carMarkerID"),
        position: driverCurrentPositionLatLng,
        icon: carMarkerIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
        rotation: positionDriver.heading,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        infoWindow: InfoWindow(title: strings.myLocation),
      );

      setState(() {
        CameraPosition cameraPosition =
            CameraPosition(target: driverCurrentPositionLatLng, zoom: 16);
        controllerGoogleMap
            ?.animateCamera(CameraUpdate.newCameraPosition(cameraPosition))
            .catchError((_) {});

        try {
          osmMapController.move(
            osm.LatLng(driverCurrentPosition!.latitude,
                driverCurrentPosition!.longitude),
            osmMapController.camera.zoom,
          );
        } catch (_) {}

        markersSet = {
          ...markersSet
              .where((element) => element.markerId.value != "carMarkerID"),
          carMarker,
        };
      });

      //update Trip Details Information
      updateTripDetailsInformation();

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final locationUpdate = <String, Object>{
          'latitude': driverCurrentPosition!.latitude,
          'longitude': driverCurrentPosition!.longitude,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        };
        final heading = driverCurrentPosition!.heading;
        if (heading >= 0 && heading <= 360) {
          locationUpdate['heading'] = heading;
        }
        FirebaseDatabase.instance
            .ref()
            .child('onlineDrivers')
            .child(uid)
            .update(locationUpdate)
            .catchError((Object error) {
          debugPrint('Could not publish driver location: $error');
        });
      }
      ApiService.sendHeartbeat(
        latitude: positionDriver.latitude,
        longitude: positionDriver.longitude,
        isOnline: true,
      ).then((result) {
        if (result['statusCode'] != 200) {
          debugPrint('Trip heartbeat failed: ${result['data']}');
        }
      }).catchError((Object error) {
        debugPrint('Trip heartbeat failed: $error');
      });
    });
  }

  void _trackActualTripDistance(Position position) {
    if (statusOfTrip != 'started' ||
        !position.accuracy.isFinite ||
        position.accuracy > 50) {
      return;
    }

    final previous = _lastTripPosition;
    _lastTripPosition = position;
    if (previous == null) return;

    final distanceMeters = Geolocator.distanceBetween(
      previous.latitude,
      previous.longitude,
      position.latitude,
      position.longitude,
    );
    final elapsedMilliseconds =
        position.timestamp.difference(previous.timestamp).inMilliseconds;
    if (!distanceMeters.isFinite ||
        distanceMeters <= 0 ||
        elapsedMilliseconds <= 0 ||
        distanceMeters / (elapsedMilliseconds / 1000) > 55) {
      return;
    }
    _actualDistanceMeters += distanceMeters;
  }

  Future<void> _submitActualFare() async {
    final strings = AppLocalizations.of(context)!;
    final tripId = widget.newTripDetailsInfo?.tripID;
    final startedAt = _tripStartedAt;
    final actualDistanceKm = _actualDistanceMeters / 1000;
    final actualDurationMinutes = startedAt == null
        ? 0.0
        : DateTime.now().difference(startedAt).inSeconds / 60;
    if (tripId == null || actualDistanceKm <= 0 || actualDurationMinutes <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.gpsMeasurementUnavailable),
          ),
        );
      }
      return;
    }

    final response = await ApiService.recalculateTripFare(
      tripId: tripId,
      actualDistanceKm: actualDistanceKm,
      actualDurationMinutes: actualDurationMinutes,
    );
    if (response['statusCode'] == 200) return;

    debugPrint(
      'Fare recalculation failed for trip $tripId: ${response['data']}',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings.fareRecalculationFailed} ${strings.bookedFareFallback}',
          ),
        ),
      );
    }
  }

  updateTripDetailsInformation() async {
    if (!directionRequested) {
      directionRequested = true;

      if (driverCurrentPosition == null) {
        return;
      }

      var driverLocationLatLng = LatLng(
          driverCurrentPosition!.latitude, driverCurrentPosition!.longitude);

      LatLng dropOffDestinationLocationLatLng;
      if (statusOfTrip == "accepted" || statusOfTrip == "arrived") {
        dropOffDestinationLocationLatLng =
            widget.newTripDetailsInfo!.pickUpLatLng!;
      } else {
        dropOffDestinationLocationLatLng =
            widget.newTripDetailsInfo!.dropOffLatLng!;
      }

      var directionDetailsInfo = await CommonMethods.getDirectionDetailsFromAPI(
          driverLocationLatLng, dropOffDestinationLocationLatLng);

      if (directionDetailsInfo != null) {
        directionRequested = false;

        setState(() {
          durationText = directionDetailsInfo.durationTextString!;
          distanceText = directionDetailsInfo.distanceTextString!;
        });
      }
    }
  }

  void _verifyDeliveryOtpAndEndTrip() {
    final strings = AppLocalizations.of(context)!;
    final otpInputController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.verified, color: Colors.amber, size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.deliveryPin,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                strings.deliveryPinPrompt,
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: otpInputController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 8,
                ),
                decoration: const InputDecoration(
                  counterText: "",
                  hintText: "••••",
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(strings.cancelAction,
                  style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
                foregroundColor: Colors.black,
              ),
              onPressed: _isSubmittingTripAction
                  ? null
                  : () async {
                      final entered = otpInputController.text.trim();
                      if (entered.length != 4 ||
                          int.tryParse(entered) == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: Colors.red,
                            content: Text(strings.fourDigitPinError),
                          ),
                        );
                        return;
                      }
                      await _submitActualFare();
                      setState(() => _isSubmittingTripAction = true);
                      final tripId = widget.newTripDetailsInfo?.tripID;
                      final result = tripId == null
                          ? {
                              'statusCode': 400,
                              'data': {'error': strings.tripIdMissingShort}
                            }
                          : await ApiService.verifyDeliveryOtp(tripId, entered);
                      if (!mounted) return;
                      setState(() => _isSubmittingTripAction = false);
                      if (result['statusCode'] == 200) {
                        Navigator.pop(ctx);
                        await positionStreamNewTripPage?.cancel();
                        if (mounted) Navigator.pop(context);
                      } else {
                        final data = result['data'];
                        final error = data is Map
                            ? data['error']?.toString() ??
                                strings.pinVerificationFailed
                            : strings.pinVerificationFailed;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: Colors.red,
                            content: Text(error),
                          ),
                        );
                      }
                    },
              child: Text(strings.confirmHandover),
            ),
          ],
        );
      },
    );
  }

  endTripNow() async {
    final strings = AppLocalizations.of(context)!;
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) => LoadingDialog(
        messageText: strings.waitPlease,
      ),
    );

    await _submitActualFare();
    final tripId = widget.newTripDetailsInfo?.tripID;
    final result = tripId == null
        ? {
            'statusCode': 400,
            'data': {'error': strings.tripIdMissingShort}
          }
        : await ApiService.updateTripStatus(tripId, 'completed');
    if (!mounted) return;
    Navigator.pop(context);
    if (result['statusCode'] != 200) {
      final data = result['data'];
      final error = data is Map
          ? data['error']?.toString() ?? strings.tripCouldNotComplete
          : strings.tripCouldNotComplete;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    await positionStreamNewTripPage?.cancel();
    if (mounted) Navigator.pop(context);
  }

  Future<bool> _updateTripStatus(String nextStatus) async {
    final strings = AppLocalizations.of(context)!;
    final tripId = widget.newTripDetailsInfo?.tripID;
    if (tripId == null) {
      commonMethods.displaySnackBar(strings.tripIdMissingShort, context);
      return false;
    }
    final result = await ApiService.updateTripStatus(tripId, nextStatus);
    if (result['statusCode'] == 200) {
      final response = result['data'];
      final updatedTrip = response is Map ? response['trip'] : null;
      if (updatedTrip is Map) {
        final refreshed = TripDetails.fromApi(
          Map<String, dynamic>.from(updatedTrip),
        );
        widget.newTripDetailsInfo?.carpoolPartnerTrip =
            refreshed.carpoolPartnerTrip;
      }
      return true;
    }

    final data = result['data'];
    final error = data is Map
        ? data['error']?.toString() ?? strings.tripStatusNotUpdated
        : strings.tripStatusNotUpdated;
    if (mounted) commonMethods.displaySnackBar(error, context);
    return false;
  }

  @override
  void initState() {
    super.initState();
    driverCurrentPosition ??= Position(
      latitude: 10.3357,
      longitude: 37.7285,
      timestamp: DateTime.now(),
      accuracy: 1.0,
      altitude: 0.0,
      altitudeAccuracy: 0.0,
      heading: 0.0,
      headingAccuracy: 0.0,
      speed: 0.0,
      speedAccuracy: 0.0,
    );
    _refreshAssignedTrip();
    _assignedTripTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _refreshAssignedTrip(),
    );
  }

  Future<void> _refreshAssignedTrip() async {
    final tripId = widget.newTripDetailsInfo?.tripID;
    if (tripId == null || _isRefreshingAssignedTrip) return;
    _isRefreshingAssignedTrip = true;
    try {
      final result = await ApiService.getTripDetailsResult(tripId);
      if (!mounted) return;
      if (result['statusCode'] == 403 &&
          widget.newTripDetailsInfo?.carpoolPartnerTrip != null) {
        _assignedTripTimer?.cancel();
        Navigator.of(context).pop();
        return;
      }
      final trip = result['data'];
      if (result['statusCode'] != 200 || trip is! Map<String, dynamic>) {
        if (result['statusCode'] != 500) {
          debugPrint('Assigned trip is no longer available: $result');
        }
        return;
      }
      if (trip['status'] == 'cancelled') {
        _assignedTripTimer?.cancel();
        Navigator.of(context).pop();
        return;
      }
      final refreshed = TripDetails.fromApi(trip);
      final previousPartner = widget.newTripDetailsInfo?.carpoolPartnerTrip;
      final nextPartner = refreshed.carpoolPartnerTrip;
      if (previousPartner?.toString() != nextPartner?.toString()) {
        setState(() {
          widget.newTripDetailsInfo?.carpoolPartnerTrip = nextPartner;
        });
      }
    } catch (error) {
      debugPrint('Assigned trip refresh failed: $error');
    } finally {
      _isRefreshingAssignedTrip = false;
    }
  }

  @override
  void dispose() {
    _assignedTripTimer?.cancel();
    positionStreamNewTripPage?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    makeMarker();
    return SafeArea(
      child: Scaffold(
        body: Stack(
          children: [
            /// OpenStreetMap view with Debre Markos street & satellite tiles
            DebreMarkosMapView(
              mapController: osmMapController,
              initialCenter: driverCurrentPosition != null
                  ? osm.LatLng(driverCurrentPosition!.latitude,
                      driverCurrentPosition!.longitude)
                  : (widget.newTripDetailsInfo?.pickUpLatLng != null
                      ? osm.LatLng(
                          widget.newTripDetailsInfo!.pickUpLatLng!.latitude,
                          widget.newTripDetailsInfo!.pickUpLatLng!.longitude)
                      : const osm.LatLng(10.3357, 37.7285)),
              initialZoom: 15.5,
              bottomPadding: googleMapPaddingFromBottom,
              polylines: _getOsmPolylines(),
              markers: _getOsmMarkers(),
              circles: _getOsmCircles(),
              myLocation: driverCurrentPosition != null
                  ? osm.LatLng(driverCurrentPosition!.latitude,
                      driverCurrentPosition!.longitude)
                  : null,
              onMapReady: () async {
                setState(() {
                  googleMapPaddingFromBottom = 262;
                });

                var driverCurrentLocationLatLng = LatLng(
                    driverCurrentPosition?.latitude ?? 10.3357,
                    driverCurrentPosition?.longitude ?? 37.7285);

                var userPickUpLocationLatLng =
                    widget.newTripDetailsInfo!.pickUpLatLng;

                LatLng targetNavigationDestination = userPickUpLocationLatLng!;
                if (widget.newTripDetailsInfo?.dropOffLatLng != null) {
                  double distToPickup = Geolocator.distanceBetween(
                    driverCurrentLocationLatLng.latitude,
                    driverCurrentLocationLatLng.longitude,
                    userPickUpLocationLatLng.latitude,
                    userPickUpLocationLatLng.longitude,
                  );
                  if (distToPickup < 40) {
                    targetNavigationDestination =
                        widget.newTripDetailsInfo!.dropOffLatLng!;
                  }
                }

                await obtainDirectionAndDrawRoute(
                    driverCurrentLocationLatLng, targetNavigationDestination);

                getLiveLocationUpdatesOfDriver();
              },
              onMyLocationTap: () {
                if (driverCurrentPosition != null) {
                  osmMapController.move(
                    osm.LatLng(driverCurrentPosition!.latitude,
                        driverCurrentPosition!.longitude),
                    16.0,
                  );
                }
              },
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(17),
                    topLeft: Radius.circular(17),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white12,
                      blurRadius: 17,
                      spreadRadius: 0.5,
                    )
                  ],
                ),
                height: (widget.newTripDetailsInfo?.serviceType == "delivery")
                    ? 335
                    : 285,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Text(
                          "$durationText - $distanceText",
                          style: const TextStyle(
                              color: Colors.green,
                              fontSize: 15,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(
                        height: 5,
                      ),
                      if (widget.newTripDetailsInfo?.serviceType == "delivery")
                        Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: Colors.orange.shade300, width: 0.8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.inventory_2,
                                  color: Colors.orange, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  "${strings.item}: ${widget.newTripDetailsInfo?.packageNote?.isNotEmpty == true ? widget.newTripDetailsInfo!.packageNote : strings.item}",
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (widget.newTripDetailsInfo?.recipientPhone !=
                                      null &&
                                  widget.newTripDetailsInfo!.recipientPhone!
                                      .isNotEmpty)
                                InkWell(
                                  onTap: () {
                                    launchUrl(Uri.parse(
                                        "tel://${widget.newTripDetailsInfo!.recipientPhone}"));
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.call,
                                            size: 14, color: Colors.white),
                                        const SizedBox(width: 4),
                                        Text(
                                          strings.recipient,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.white),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      if (widget.newTripDetailsInfo?.carpoolPartnerTrip != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.amber),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.carpoolSharedRide,
                                style: const TextStyle(
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (widget.newTripDetailsInfo!
                                      .carpoolPartnerTrip!['passenger_name'] !=
                                  null)
                                Text(
                                  '${strings.carpoolPartnerName}: ${widget.newTripDetailsInfo!.carpoolPartnerTrip!['passenger_name']}',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              Text(
                                '${strings.carpoolOtherPickup}: ${widget.newTripDetailsInfo!.carpoolPartnerTrip!['pickup_landmark_name'] ?? ''}',
                                style: const TextStyle(color: Colors.white),
                              ),
                              Text(
                                '${strings.carpoolOtherDropoff}: ${widget.newTripDetailsInfo!.carpoolPartnerTrip!['dropoff_landmark_name'] ?? ''}',
                                style: const TextStyle(color: Colors.white),
                              ),
                              if ((widget
                                          .newTripDetailsInfo!
                                          .carpoolPartnerTrip![
                                              'passenger_phone']
                                          ?.toString() ??
                                      '')
                                  .isNotEmpty)
                                TextButton.icon(
                                  onPressed: () => launchUrl(
                                    Uri.parse(
                                      'tel:${widget.newTripDetailsInfo!.carpoolPartnerTrip!['passenger_phone']}',
                                    ),
                                  ),
                                  icon: const Icon(Icons.call),
                                  label: Text(strings.callPassenger),
                                ),
                            ],
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            widget.newTripDetailsInfo!.userName ??
                                strings.tripParticipant,
                            style: const TextStyle(
                                color: Colors.green,
                                fontSize: 20,
                                fontWeight: FontWeight.bold),
                          ),
                          Row(
                            children: [
                              IconButton(
                                tooltip: strings.callPassenger,
                                onPressed: () {
                                  launchUrl(
                                    Uri.parse(
                                      "tel://${widget.newTripDetailsInfo!.userPhone}",
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.phone_android_outlined,
                                  color: Colors.white,
                                ),
                              ),
                              IconButton(
                                tooltip: strings.chatWithPassenger,
                                onPressed:
                                    widget.newTripDetailsInfo?.tripID == null
                                        ? null
                                        : () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => TripChatPage(
                                                  tripId: widget
                                                      .newTripDetailsInfo!
                                                      .tripID!,
                                                ),
                                              ),
                                            );
                                          },
                                icon: const Icon(
                                  Icons.chat_bubble_outline,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                      const SizedBox(
                        height: 15,
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Image.asset(
                              "assets/images/initial.png",
                              height: 16,
                              width: 16,
                            ),
                            Flexible(
                              child: Text(
                                _getResolvedAddress(
                                    widget.newTripDetailsInfo?.pickupAddress,
                                    widget.newTripDetailsInfo?.pickUpLatLng),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(
                        height: 15,
                      ),
                      Row(
                        children: [
                          Image.asset(
                            "assets/images/final.png",
                            height: 16,
                            width: 16,
                          ),
                          Expanded(
                            child: Text(
                              _getResolvedAddress(
                                  widget.newTripDetailsInfo?.dropOffAddress,
                                  widget.newTripDetailsInfo?.dropOffLatLng),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 15,
                      ),
                      Center(
                        child: ElevatedButton(
                          onPressed: _isSubmittingTripAction
                              ? null
                              : () async {
                                  if (statusOfTrip == 'started') {
                                    if (widget
                                            .newTripDetailsInfo?.serviceType ==
                                        'delivery') {
                                      _verifyDeliveryOtpAndEndTrip();
                                    } else {
                                      endTripNow();
                                    }
                                    return;
                                  }

                                  final nextStatus = statusOfTrip == 'accepted'
                                      ? 'arrived'
                                      : 'started';
                                  setState(
                                      () => _isSubmittingTripAction = true);
                                  final updated =
                                      await _updateTripStatus(nextStatus);
                                  if (!mounted) return;
                                  setState(
                                      () => _isSubmittingTripAction = false);
                                  if (!updated) return;

                                  setState(() {
                                    statusOfTrip = nextStatus;
                                    if (nextStatus == 'arrived') {
                                      buttonColor = Colors.green;
                                    } else {
                                      buttonColor = Colors.amber;
                                      _tripStartedAt = DateTime.now();
                                      _actualDistanceMeters = 0;
                                      final currentPosition =
                                          driverCurrentPosition;
                                      _lastTripPosition =
                                          currentPosition != null &&
                                                  currentPosition.accuracy <= 50
                                              ? currentPosition
                                              : null;
                                    }
                                  });
                                  if (nextStatus == 'arrived') {
                                    await obtainDirectionAndDrawRoute(
                                      widget.newTripDetailsInfo!.pickUpLatLng,
                                      widget.newTripDetailsInfo!.dropOffLatLng!,
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: buttonColor),
                          child: Text(
                            switch (statusOfTrip) {
                              'accepted' => strings.arrived,
                              'arrived' => strings.startTrip,
                              'started' => strings.endTrip,
                              _ => strings.arrived,
                            },
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
