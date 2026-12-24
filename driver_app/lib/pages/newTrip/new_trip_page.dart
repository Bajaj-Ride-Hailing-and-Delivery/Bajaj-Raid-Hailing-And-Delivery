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
import 'package:driver_app/services/landmark_service.dart';
import 'package:driver_app/widgets/loading_dialog.dart';
import 'package:driver_app/widgets/payment_dialog.dart';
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
          point: osm.LatLng(
              widget.newTripDetailsInfo!.pickUpLatLng!.latitude,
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
          point: osm.LatLng(
              widget.newTripDetailsInfo!.dropOffLatLng!.latitude,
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
          point: osm.LatLng(
              widget.newTripDetailsInfo!.pickUpLatLng!.latitude,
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
          point: osm.LatLng(
              widget.newTripDetailsInfo!.dropOffLatLng!.latitude,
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
  PolylinePoints polylinePoints = PolylinePoints();
  Set<Marker> markersSet = Set<Marker>();
  Set<Circle> circlesSet = Set<Circle>();
  Set<Polyline> polyLinesSet = Set<Polyline>();
  BitmapDescriptor? carMarkerIcon;
  final DebreMarkosTileProvider _debreMarkosTileProvider = DebreMarkosTileProvider();
  MapType currentMapType = MapType.none; // Defaults to high-resolution Debre Markos street tiles
  bool directionRequested = false;
  String statusOfTrip = "accepted";
  String durationText = "";
  String buttonTitleText = "ARRIVED";
  Color buttonColor = Colors.indigoAccent;

  String _getResolvedAddress(String? rawAddress, LatLng? latLng) {
    if (latLng != null) {
      final match = LandmarkService().findNearestLandmark(latLng.latitude, latLng.longitude);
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
    return rawAddress ?? "Debre Markos";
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
      // Start by logging the method entry

      showDialog(
        barrierDismissible: false,
        context: context,
        builder: (BuildContext context) => const LoadingDialog(
          messageText: 'Please wait...',
        ),
      );

      var tripDetailsInfo = await CommonMethods.getDirectionDetailsFromAPI(
          sourceLocationLatLng, destinationLocationLatLng);

      Navigator.pop(context);

      if (tripDetailsInfo == null || tripDetailsInfo.encodedPoints == null) {
        return;
      }

      PolylinePoints pointsPolyline = PolylinePoints();
      List<PointLatLng> latLngPoints = [];
      try {
        latLngPoints =
            pointsPolyline.decodePolyline(tripDetailsInfo.encodedPoints!);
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
      double minLat = min(sourceLocationLatLng.latitude, destinationLocationLatLng.latitude);
      double maxLat = max(sourceLocationLatLng.latitude, destinationLocationLatLng.latitude);
      double minLng = min(sourceLocationLatLng.longitude, destinationLocationLatLng.longitude);
      double maxLng = max(sourceLocationLatLng.longitude, destinationLocationLatLng.longitude);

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
    LatLng lastPositionLatLng = const LatLng(0, 0);

    positionStreamNewTripPage = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2,
      ),
    ).listen((Position positionDriver) {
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
        infoWindow: const InfoWindow(title: "My Location"),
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

      lastPositionLatLng = driverCurrentPositionLatLng;

      //update Trip Details Information
      updateTripDetailsInformation();

      //update driver location to tripRequest
      Map updatedLocationOfDriver = {
        "latitude": driverCurrentPosition!.latitude,
        "longitude": driverCurrentPosition!.longitude,
        "heading": driverCurrentPosition!.heading,
      };
      FirebaseDatabase.instance
          .ref()
          .child("tripRequest")
          .child(widget.newTripDetailsInfo!.tripID!)
          .child("driverLocation")
          .set(updatedLocationOfDriver);
    });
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
      if (statusOfTrip == "accepted") {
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
    final expectedOtp = widget.newTripDetailsInfo?.deliveryOtp;
    if (expectedOtp == null || expectedOtp.trim().isEmpty) {
      endTripNow();
      return;
    }

    final otpInputController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.verified, color: Colors.amber, size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Delivery Handshake PIN\nየተቀባይ ማረጋገጫ ኮድ',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Please ask the package recipient for their 4-digit security PIN before completing handover:',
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
              child: const Text('CANCEL (ሰርዝ)',
                  style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                final entered = otpInputController.text.trim();
                if (entered == expectedOtp) {
                  Navigator.pop(ctx);
                  endTripNow();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: Colors.red,
                      content: Text(
                          'Invalid Security PIN! Please confirm with the recipient.'),
                    ),
                  );
                }
              },
              child: const Text('CONFIRM HANDOVER (አረጋግጥ)'),
            ),
          ],
        );
      },
    );
  }

  endTripNow() async {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) => const LoadingDialog(
        messageText: 'Please wait...',
      ),
    );

    var driverCurrentLocationLatLng = LatLng(
        driverCurrentPosition?.latitude ?? 10.3357,
        driverCurrentPosition?.longitude ?? 37.7285);
    var directionDetailsEndTripInfo =
        await CommonMethods.getDirectionDetailsFromAPI(
            widget.newTripDetailsInfo!.pickUpLatLng!,
            driverCurrentLocationLatLng);
    Navigator.pop(context);
    // String fareamount =
    //     (commonMethods.calculateFareAmountInPKR(directionDetailsEndTripInfo!))
    //         .toString();
    String finalFareAmount = "0";
    // Placeholder for actual fare calculation
    if (bidAmount != "null") {
      finalFareAmount = bidAmount.toString();
    } else {
      finalFareAmount = fareAmount.toString();
    }

    FirebaseDatabase.instance
        .ref()
        .child("tripRequest")
        .child(widget.newTripDetailsInfo!.tripID!)
        .child("fareAmount")
        .set(finalFareAmount);

    FirebaseDatabase.instance
        .ref()
        .child("tripRequest")
        .child(widget.newTripDetailsInfo!.tripID!)
        .child("status")
        .set("ended");

    positionStreamNewTripPage!.cancel();

    displayLoadingDialog(finalFareAmount);

    saveFareAmountToDriverTotalEearning(finalFareAmount);
  }

  displayLoadingDialog(faremmount) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => PaymentDialog(fareAmount: faremmount),
    );
  }

  saveFareAmountToDriverTotalEearning(String fareAmount) async {
    DatabaseReference driverEarningRef = FirebaseDatabase.instance
        .ref()
        .child("drivers")
        .child(FirebaseAuth.instance.currentUser!.uid)
        .child("earnings");
    await driverEarningRef.once().then((snap) {
      if (snap.snapshot.value != null) {
        double previousTotalEarning = double.parse(
          snap.snapshot.value.toString(),
        );
        double fareAmountForThisAmount = double.parse(fareAmount);
        double newTotalEarning = previousTotalEarning + fareAmountForThisAmount;
        driverEarningRef.set(newTotalEarning);
      } else {
        driverEarningRef.set(fareAmount);
      }
    });
  }

  saveDriverDataToTripInfo() async {
    Map<String, dynamic> driverDataMap = {
      "status": "accepted",
      "driverId": FirebaseAuth.instance.currentUser!.uid,
      "driverName": "$driverName $driverSecondName",
      "driverPhone": driverPhone,
      "driverPhoto": driverPhoto,
      "carDetails": "$carModel - $carNumber - $carColor",
    };

    Map<String, dynamic> driverCurrentLocation = {
      'latitude': (driverCurrentPosition?.latitude ?? 10.3357).toString(),
      'longitude': (driverCurrentPosition?.longitude ?? 37.7285).toString(),
    };

    await FirebaseDatabase.instance
        .ref()
        .child("tripRequest")
        .child(widget.newTripDetailsInfo!.tripID!)
        .update(driverDataMap);
    await FirebaseDatabase.instance
        .ref()
        .child("tripRequest")
        .child(widget.newTripDetailsInfo!.tripID!)
        .child("driverLocation")
        .update(driverCurrentLocation);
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
    saveDriverDataToTripInfo();
  }

  @override
  Widget build(BuildContext context) {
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
                height:
                    (widget.newTripDetailsInfo?.serviceType == "delivery")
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
                                  "Package: ${widget.newTripDetailsInfo?.packageNote?.isNotEmpty == true ? widget.newTripDetailsInfo!.packageNote : 'Parcel'}",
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
                                    child: const Row(
                                      children: [
                                        Icon(Icons.call,
                                            size: 14, color: Colors.white),
                                        SizedBox(width: 4),
                                        Text(
                                          "Recipient",
                                          style: TextStyle(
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            widget.newTripDetailsInfo!.userName ?? "No Name",
                            style: const TextStyle(
                                color: Colors.green,
                                fontSize: 20,
                                fontWeight: FontWeight.bold),
                          ),
                          GestureDetector(
                            onTap: () {
                              launchUrl(
                                Uri.parse(
                                    "tel://${widget.newTripDetailsInfo!.userPhone}"),
                              );
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(Icons.phone_android_outlined,
                                  color: Colors.white),
                            ),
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
                                    fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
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
                                  fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 15,
                      ),
                      Center(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (statusOfTrip == "accepted") {
                              setState(() {
                                buttonTitleText = "START TRIP";
                                buttonColor = Colors.green;
                              });
                              statusOfTrip = "arrived";
                              FirebaseDatabase.instance
                                  .ref()
                                  .child("tripRequest")
                                  .child(widget.newTripDetailsInfo!.tripID!)
                                  .child("status")
                                  .set("arrived");

                              await obtainDirectionAndDrawRoute(
                                  widget.newTripDetailsInfo!.pickUpLatLng,
                                  widget.newTripDetailsInfo!.dropOffLatLng!);
                            } else if (statusOfTrip == "arrived") {
                              setState(() {
                                buttonTitleText = "END TRIP";
                                buttonColor = Colors.amber;
                                statusOfTrip = "ontrip";
                                FirebaseDatabase.instance
                                    .ref()
                                    .child("tripRequest")
                                    .child(widget.newTripDetailsInfo!.tripID!)
                                    .child("status")
                                    .set("ontrip");
                              });
                            } else if (statusOfTrip == "ontrip") {
                              if (widget.newTripDetailsInfo?.serviceType ==
                                      "delivery" &&
                                  widget.newTripDetailsInfo?.deliveryOtp !=
                                      null &&
                                  widget.newTripDetailsInfo!.deliveryOtp!
                                      .trim()
                                      .isNotEmpty) {
                                _verifyDeliveryOtpAndEndTrip();
                              } else {
                                endTripNow();
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: buttonColor),
                          child: Text(
                            buttonTitleText,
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
