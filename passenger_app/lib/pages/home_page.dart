import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_geofire/flutter_geofire.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:provider/provider.dart';
import 'package:restart_app/restart_app.dart';
import 'package:passenger_app/appInfo/app_info.dart';
import 'package:passenger_app/appInfo/auth_provider.dart';
import 'package:passenger_app/authentication/register_screen.dart';
import 'package:passenger_app/pages/search_destination_place.dart';
import 'package:passenger_app/widgets/custome_drawer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../global/global_var.dart';
import '../global/trip_var.dart';
import '../models/address_models.dart';
import '../methods/common_methods.dart';
import '../methods/manage_drivers_methods.dart';
import '../methods/push_notification_service.dart';
import '../models/direction_details.dart';
import '../models/online_nearby_drivers.dart';
import '../widgets/bid_dialog.dart';
import '../widgets/info_dialog.dart';
import '../widgets/loading_dialog.dart';
import '../widgets/payment_dialog.dart';
import '../helpers/map_tile_provider.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:latlong2/latlong.dart' as osm;
import '../widgets/debre_markos_map.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Completer<GoogleMapController> googleMapCompleterController =
      Completer<GoogleMapController>();
  GoogleMapController? controllerGoogleMap;
  Position? currentPositionOfUser;
  GlobalKey<ScaffoldState> sKey = GlobalKey<ScaffoldState>();
  CommonMethods cMethods = CommonMethods();
  double searchContainerHeight = 230;
  double bottomMapPadding = 0;
  double rideDetailsContainerHeight = 0;
  double requestContainerHeight = 0;
  double tripContainerHeight = 0;
  DirectionDetails? tripDirectionDetailsInfo;
  List<LatLng> polylineCoOrdinates = [];
  Set<Polyline> polylineSet = {};
  Set<Marker> markerSet = {};
  Set<Circle> circleSet = {};
  final fmap.MapController osmMapController = fmap.MapController();
  LatLng? driverLocation;

  List<fmap.Polyline> _getOsmPolylines() {
    if (polylineCoOrdinates.isEmpty) return [];
    return [
      fmap.Polyline(
        points: polylineCoOrdinates
            .map((p) => osm.LatLng(p.latitude, p.longitude))
            .toList(),
        strokeWidth: 5.5,
        color: const Color(0xFF1E88E5),
      ),
    ];
  }

  List<fmap.Marker> _getOsmMarkers() {
    List<fmap.Marker> list = [];

    // 1. User pin if normal state and not on trip
    if (currentPositionOfUser != null && tripRequestRef == null) {
      list.add(
        fmap.Marker(
          point: osm.LatLng(
              currentPositionOfUser!.latitude, currentPositionOfUser!.longitude),
          width: 38,
          height: 38,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blueAccent,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
            ),
            child: const Icon(Icons.my_location, color: Colors.white, size: 20),
          ),
        ),
      );
    }

    // 2. Pickup marker
    var pickUpLoc =
        Provider.of<AppInfoClass>(context, listen: false).pickUpLocation;
    if (pickUpLoc != null && pickUpLoc.latitudePosition != null) {
      list.add(
        fmap.Marker(
          point: osm.LatLng(
              pickUpLoc.latitudePosition!, pickUpLoc.longitudePosition!),
          width: 40,
          height: 40,
          child: Image.asset("assets/images/initial.png"),
        ),
      );
    }

    // 3. Dropoff marker
    var dropOffLoc =
        Provider.of<AppInfoClass>(context, listen: false).dropOffLocation;
    if (dropOffLoc != null && dropOffLoc.latitudePosition != null) {
      list.add(
        fmap.Marker(
          point: osm.LatLng(
              dropOffLoc.latitudePosition!, dropOffLoc.longitudePosition!),
          width: 40,
          height: 40,
          child: Image.asset("assets/images/final.png"),
        ),
      );
    }

    // 4. Online nearby drivers
    if (ManageDriversMethods.nearbyOnlineDriversList.isNotEmpty) {
      for (var d in ManageDriversMethods.nearbyOnlineDriversList) {
        if (d.latDriver != null && d.lngDriver != null) {
          list.add(
            fmap.Marker(
              point: osm.LatLng(d.latDriver!, d.lngDriver!),
              width: 36,
              height: 36,
              child: Image.asset("assets/images/tracking.png"),
            ),
          );
        }
      }
    }

    // 5. Assigned trip driver position
    if (driverLocation != null) {
      list.add(
        fmap.Marker(
          point: osm.LatLng(driverLocation!.latitude, driverLocation!.longitude),
          width: 44,
          height: 44,
          child: Image.asset("assets/images/tracking.png"),
        ),
      );
    }

    return list;
  }

  List<fmap.CircleMarker> _getOsmCircles() {
    if (currentPositionOfUser == null) return [];
    return [
      fmap.CircleMarker(
        point: osm.LatLng(
            currentPositionOfUser!.latitude, currentPositionOfUser!.longitude),
        radius: 40,
        useRadiusInMeter: true,
        color: Colors.blueAccent.withOpacity(0.15),
        borderColor: Colors.blueAccent,
        borderStrokeWidth: 1.5,
      ),
    ];
  }
  bool isDrawerOpened = true;
  String stateOfApp = "normal";
  bool nearbyOnlineDriversKeysLoaded = false;
  BitmapDescriptor? carIconNearbyDriver;
  final DebreMarkosTileProvider _debreMarkosTileProvider = DebreMarkosTileProvider();
  MapType currentMapType = MapType.none; // Defaults to high-resolution Debre Markos street tiles
  DatabaseReference? tripRequestRef;
  List<OnlineNearbyDrivers>? availableNearbyOnlineDriversList;
  StreamSubscription<DatabaseEvent>? tripStreamSubscription;
  bool requestingDirectionDetailsInfo = false;
  String selectedPaymentMethod = "Cash"; // Default selection
  TextEditingController bidController = TextEditingController();
  double actualFareAmountCar = 0.0; // To store the actual fare amount
  double? bidAmount; // To store the entered bid amount
  String selectedVehicle = "Auto"; // Default to Bajaj for Debre Markos
  String estimatedTimeCar = "";
  double actualFareAmount = 0.0;
  String estimatedTime = "";
  bool isDeliveryMode = false;
  final TextEditingController recipientPhoneController = TextEditingController();
  final TextEditingController packageNoteController = TextEditingController();
  String generatedDeliveryOtp = "";

  makeDriverNearbyCarIcon() {
    if (carIconNearbyDriver == null) {
      ImageConfiguration configuration =
          createLocalImageConfiguration(context, size: const Size(45, 45));
      BitmapDescriptor.fromAssetImage(
              configuration, "assets/images/tracking.png")
          .then((iconImage) {
        if (mounted) {
          setState(() {
            carIconNearbyDriver = iconImage;
          });
        }
      }).catchError((_) {});
    }
  }

  void updateMapTheme(GoogleMapController controller) {
    getJsonFileFromThemes("themes/night_style.json")
        .then((value) => setGoogleMapStyle(value, controller));
  }

  Future<String> getJsonFileFromThemes(String mapStylePath) async {
    ByteData byteData = await rootBundle.load(mapStylePath);
    var list = byteData.buffer
        .asUint8List(byteData.offsetInBytes, byteData.lengthInBytes);
    return utf8.decode(list);
  }

  setGoogleMapStyle(String googleMapStyle, GoogleMapController controller) {
    controller.setMapStyle(googleMapStyle);
  }

  getCurrentLiveLocationOfUser() async {
    try {
      Position positionOfUser = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.bestForNavigation,
          timeLimit: const Duration(seconds: 5));
      currentPositionOfUser = positionOfUser;
    } catch (_) {
      try {
        currentPositionOfUser = await Geolocator.getLastKnownPosition();
      } catch (_) {}
    }

    if (currentPositionOfUser == null) {
      currentPositionOfUser = Position(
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

    LatLng positionOfUserInLatLng = LatLng(
        currentPositionOfUser!.latitude, currentPositionOfUser!.longitude);

    CameraPosition cameraPosition =
        CameraPosition(target: positionOfUserInLatLng, zoom: 15);
    try {
      controllerGoogleMap!
          .animateCamera(CameraUpdate.newCameraPosition(cameraPosition));
    } catch (_) {}

    try {
      osmMapController.move(
        osm.LatLng(currentPositionOfUser!.latitude, currentPositionOfUser!.longitude),
        15.5,
      );
    } catch (_) {}

    await CommonMethods.convertGeoGraphicCoOrdinatesIntoHumanReadableAddress(
        currentPositionOfUser!, context);

    if (mounted) {
      final currentAddress = Provider.of<AppInfoClass>(context, listen: false)
              .pickUpLocation
              ?.placeName ??
          "Debre Markos, Ethiopia";
      setState(() {
        markerSet.removeWhere((m) => m.markerId.value == "userLocationPin");
        markerSet.add(
          Marker(
            markerId: const MarkerId("userLocationPin"),
            position: positionOfUserInLatLng,
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueCyan),
            infoWindow: InfoWindow(
              title: "የእኔ አካባቢ / My Location",
              snippet: currentAddress,
            ),
          ),
        );
      });
    }

    await getUserInfoAndCheckBlockStatus();

    await initializeGeoFireListener();
  }

  getUserInfoAndCheckBlockStatus() async {
    DatabaseReference usersRef = FirebaseDatabase.instance
        .ref()
        .child("users")
        .child(FirebaseAuth.instance.currentUser!.uid);

    await usersRef.once().then((snap) {
      if (snap.snapshot.value != null) {
        if ((snap.snapshot.value as Map)["blockStatus"] == "no") {
          if (mounted) {
            setState(() {
              userName = (snap.snapshot.value as Map)["name"];
              userPhone = (snap.snapshot.value as Map)["phone"];
              userEmail = (snap.snapshot.value as Map)["email"];
            });
          }
        } else {
          FirebaseAuth.instance.signOut();

          Navigator.push(context,
              MaterialPageRoute(builder: (c) => const RegisterScreen()));

          cMethods.displaySnackBar(
              "You are blocked. Contact admin: gulzarsoft@gmail.com", context);
        }
      } else {
        FirebaseAuth.instance.signOut();
        Navigator.push(
            context, MaterialPageRoute(builder: (c) => const RegisterScreen()));
      }
    });
  }

  displayUserRideDetailsContainer() async {
    if (mounted) {
      setState(() {
        searchContainerHeight = 0;
        bottomMapPadding = isDeliveryMode ? 460 : 380;
        rideDetailsContainerHeight = isDeliveryMode ? 560 : 440;
        isDrawerOpened = false;
      });
    }

    ///Directions API
    await retrieveDirectionDetails();
  }

  retrieveDirectionDetails() async {
    var pickUpLocation =
        Provider.of<AppInfoClass>(context, listen: false).pickUpLocation;
    var dropOffDestinationLocation =
        Provider.of<AppInfoClass>(context, listen: false).dropOffLocation;

    if (pickUpLocation == null || pickUpLocation.latitudePosition == null) {
      AddressModel defaultPickup = AddressModel();
      defaultPickup.latitudePosition = 10.3357;
      defaultPickup.longitudePosition = 37.7285;
      defaultPickup.placeName = "Debre Markos Center (መናኸሪያ / ፒያሳ)";
      defaultPickup.humanReadableAddress = "Debre Markos Center (መናኸሪያ / ፒያሳ)";
      Provider.of<AppInfoClass>(context, listen: false)
          .updatePickUpLocation(defaultPickup);
      pickUpLocation = defaultPickup;
    }

    if (dropOffDestinationLocation == null ||
        dropOffDestinationLocation.latitudePosition == null) {
      cMethods.displaySnackBar("Please select a destination place", context);
      return;
    }

    var pickupGeoGraphicCoOrdinates = LatLng(
        pickUpLocation.latitudePosition!, pickUpLocation.longitudePosition!);
    var dropOffDestinationGeoGraphicCoOrdinates = LatLng(
        dropOffDestinationLocation.latitudePosition!,
        dropOffDestinationLocation.longitudePosition!);

    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) =>
          LoadingDialog(messageText: "Getting direction..."),
    );

    ///Directions API
    var detailsFromDirectionAPI =
        await CommonMethods.getDirectionDetailsFromAPI(
            pickupGeoGraphicCoOrdinates,
            dropOffDestinationGeoGraphicCoOrdinates);
    if (mounted) {
      setState(() {
        tripDirectionDetailsInfo = detailsFromDirectionAPI;
      });
    }

    Navigator.pop(context);

    //draw route from pickup to dropOffDestination
    polylineCoOrdinates.clear();
    if (tripDirectionDetailsInfo != null &&
        tripDirectionDetailsInfo!.encodedPoints != null &&
        tripDirectionDetailsInfo!.encodedPoints!.isNotEmpty) {
      try {
        PolylinePoints pointsPolyline = PolylinePoints();
        List<PointLatLng> latLngPointsFromPickUpToDestination =
            pointsPolyline.decodePolyline(tripDirectionDetailsInfo!.encodedPoints!);
        if (latLngPointsFromPickUpToDestination.isNotEmpty) {
          for (PointLatLng latLngPoint in latLngPointsFromPickUpToDestination) {
            polylineCoOrdinates
                .add(LatLng(latLngPoint.latitude, latLngPoint.longitude));
          }
        }
      } catch (e) {
        // Fallback below
      }
    }
    if (polylineCoOrdinates.isEmpty) {
      polylineCoOrdinates.add(pickupGeoGraphicCoOrdinates);
      polylineCoOrdinates.add(dropOffDestinationGeoGraphicCoOrdinates);
    }

    if (mounted) {
      setState(() {
        polylineSet = {
          // Casing / dark outline for crisp contrast on map
          Polyline(
            polylineId: const PolylineId("routeCasingID"),
            color: const Color(0xFF0D47A1),
            points: List<LatLng>.from(polylineCoOrdinates),
            jointType: JointType.round,
            width: 10,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
            geodesic: true,
            zIndex: 1,
          ),
          // Main prominent navigation road line
          Polyline(
            polylineId: const PolylineId("polylineID"),
            color: const Color(0xFF1E88E5),
            points: List<LatLng>.from(polylineCoOrdinates),
            jointType: JointType.round,
            width: 6,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
            geodesic: true,
            zIndex: 2,
          ),
        };
      });
    }

    //fit the polyline and both points cleanly into the map
    double minLat = min(pickupGeoGraphicCoOrdinates.latitude,
        dropOffDestinationGeoGraphicCoOrdinates.latitude);
    double maxLat = max(pickupGeoGraphicCoOrdinates.latitude,
        dropOffDestinationGeoGraphicCoOrdinates.latitude);
    double minLng = min(pickupGeoGraphicCoOrdinates.longitude,
        dropOffDestinationGeoGraphicCoOrdinates.longitude);
    double maxLng = max(pickupGeoGraphicCoOrdinates.longitude,
        dropOffDestinationGeoGraphicCoOrdinates.longitude);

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
            ?.animateCamera(CameraUpdate.newLatLngBounds(boundsLatLng, 80));
      } catch (_) {
        try {
          controllerGoogleMap?.animateCamera(CameraUpdate.newLatLngZoom(
            LatLng(
              (pickupGeoGraphicCoOrdinates.latitude +
                      dropOffDestinationGeoGraphicCoOrdinates.latitude) /
                  2,
              (pickupGeoGraphicCoOrdinates.longitude +
                      dropOffDestinationGeoGraphicCoOrdinates.longitude) /
                  2,
            ),
            14.5,
          ));
        } catch (_) {}
      }

      try {
        if (polylineCoOrdinates.isNotEmpty) {
          final osmPoints = polylineCoOrdinates
              .map((p) => osm.LatLng(p.latitude, p.longitude))
              .toList();
          final bounds = fmap.LatLngBounds.fromPoints(osmPoints);
          osmMapController.fitCamera(
            fmap.CameraFit.bounds(
              bounds: bounds,
              padding: EdgeInsets.only(
                top: 80,
                bottom: bottomMapPadding.toDouble() + 40,
                left: 50,
                right: 50,
              ),
            ),
          );
        }
      } catch (_) {}
    });

    //add markers to pickup and dropOffDestination points
    Marker pickUpPointMarker = Marker(
      markerId: const MarkerId("pickUpPointMarkerID"),
      position: pickupGeoGraphicCoOrdinates,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      infoWindow: InfoWindow(
          title: "መነሻ / Start",
          snippet: pickUpLocation.placeName ?? "Pickup Location"),
    );

    Marker dropOffDestinationPointMarker = Marker(
      markerId: const MarkerId("dropOffDestinationPointMarkerID"),
      position: dropOffDestinationGeoGraphicCoOrdinates,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      infoWindow: InfoWindow(
          title: "መዳረሻ / Destination",
          snippet: dropOffDestinationLocation.placeName ?? "Destination Location"),
    );

    //add circles to pickup and dropOffDestination points
    Circle pickUpPointCircle = Circle(
      circleId: const CircleId('pickupCircleID'),
      strokeColor: Colors.green,
      strokeWidth: 3,
      radius: 16,
      center: pickupGeoGraphicCoOrdinates,
      fillColor: Colors.green.withOpacity(0.25),
    );

    Circle dropOffDestinationPointCircle = Circle(
      circleId: const CircleId('dropOffDestinationCircleID'),
      strokeColor: Colors.red,
      strokeWidth: 3,
      radius: 16,
      center: dropOffDestinationGeoGraphicCoOrdinates,
      fillColor: Colors.red.withOpacity(0.25),
    );

    if (mounted) {
      setState(() {
        markerSet = {
          ...markerSet.where((m) =>
              m.markerId.value != "pickUpPointMarkerID" &&
              m.markerId.value != "dropOffDestinationPointMarkerID" &&
              m.markerId.value != "userLocationPin"),
          pickUpPointMarker,
          dropOffDestinationPointMarker,
        };
        circleSet = {pickUpPointCircle, dropOffDestinationPointCircle};
      });
    }
  }

  resetAppNow() {
    setState(() {
      polylineCoOrdinates.clear();
      polylineSet.clear();
      markerSet.clear();
      circleSet.clear();
      rideDetailsContainerHeight = 0;
      requestContainerHeight = 0;
      tripContainerHeight = 0;
      searchContainerHeight = 230;
      bottomMapPadding = 300;
      isDrawerOpened = true;

      status = "";
      driverLocation = null;
      nameDriver = "";
      photoDriver = "";
      phoneNumberDriver = "";
      carDetailsDriver = "";
      tripStatusDisplay = 'Driver is Arriving';
      isDeliveryMode = false;
      recipientPhoneController.clear();
      packageNoteController.clear();
      generatedDeliveryOtp = "";
    });
  }

  cancelRideRequest() {
    try {
      tripRequestRef?.remove();
    } catch (_) {}
    tripRequestRef = null;

    try {
      tripStreamSubscription?.cancel();
    } catch (_) {}
    tripStreamSubscription = null;

    if (mounted) {
      setState(() {
        stateOfApp = "normal";
      });
    }
  }

  displayRequestContainer() {
    if (mounted) {
      setState(() {
        rideDetailsContainerHeight = 0;
        requestContainerHeight = 220;
        bottomMapPadding = 200;
        isDrawerOpened = true;
      });
    }

    //send ride request
    makeTripRequest();
  }

  updateAvailableNearbyOnlineDriversOnMap() {
    Set<Marker> markersTempSet = <Marker>{};

    for (OnlineNearbyDrivers eachOnlineNearbyDriver
        in ManageDriversMethods.nearbyOnlineDriversList) {
      if (eachOnlineNearbyDriver.latDriver == null ||
          eachOnlineNearbyDriver.lngDriver == null) {
        continue;
      }
      LatLng driverCurrentPosition = LatLng(
          eachOnlineNearbyDriver.latDriver!, eachOnlineNearbyDriver.lngDriver!);

      Marker driverMarker = Marker(
        markerId: MarkerId(
            "driver ID = ${eachOnlineNearbyDriver.uidDriver}"),
        position: driverCurrentPosition,
        icon: carIconNearbyDriver ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
      );

      markersTempSet.add(driverMarker);
    }

    if (mounted) {
      setState(() {
        markerSet = {
          ...markerSet.where(
              (element) => !element.markerId.value.contains("driver ID")),
          ...markersTempSet,
        };
      });
    }
  }

  initializeGeoFireListener() {
    try {
      Geofire.initialize("onlineDrivers");

      // Guard against no drivers collection - default to Debre Markos center if user GPS is still resolving
      Geofire.queryAtLocation(currentPositionOfUser?.latitude ?? 10.3357,
              currentPositionOfUser?.longitude ?? 37.7285, 50)
          ?.listen(
        (driverEvent) {
          try {
            if (driverEvent != null) {
              var onlineDriverChild = driverEvent["callBack"];

              switch (onlineDriverChild) {
                case Geofire.onKeyEntered:
                  if (driverEvent["key"] != null &&
                      driverEvent["latitude"] != null &&
                      driverEvent["longitude"] != null) {
                    OnlineNearbyDrivers onlineNearbyDrivers =
                        OnlineNearbyDrivers();
                    onlineNearbyDrivers.uidDriver = driverEvent["key"];
                    onlineNearbyDrivers.latDriver = driverEvent["latitude"];
                    onlineNearbyDrivers.lngDriver = driverEvent["longitude"];
                    ManageDriversMethods.nearbyOnlineDriversList
                        .add(onlineNearbyDrivers);

                    if (nearbyOnlineDriversKeysLoaded == true) {
                      updateAvailableNearbyOnlineDriversOnMap();
                    }
                  }
                  break;

                case Geofire.onKeyExited:
                  if (driverEvent["key"] != null) {
                    ManageDriversMethods.removeDriverFromList(driverEvent["key"]);
                    updateAvailableNearbyOnlineDriversOnMap();
                  }
                  break;

                case Geofire.onKeyMoved:
                  if (driverEvent["key"] != null &&
                      driverEvent["latitude"] != null &&
                      driverEvent["longitude"] != null) {
                    OnlineNearbyDrivers onlineNearbyDrivers =
                        OnlineNearbyDrivers();
                    onlineNearbyDrivers.uidDriver = driverEvent["key"];
                    onlineNearbyDrivers.latDriver = driverEvent["latitude"];
                    onlineNearbyDrivers.lngDriver = driverEvent["longitude"];
                    ManageDriversMethods.updateOnlineNearbyDriversLocation(
                        onlineNearbyDrivers);
                    updateAvailableNearbyOnlineDriversOnMap();
                  }
                  break;

                case Geofire.onGeoQueryReady:
                  nearbyOnlineDriversKeysLoaded = true;
                  updateAvailableNearbyOnlineDriversOnMap();
                  break;
              }
            }
          } catch (e) {
            print('GeoFire event error (malformed driver data): $e');
            // Skip malformed driver entries - don't crash
          }
        },
        onError: (error) {
          print('GeoFire stream error: $error');
          nearbyOnlineDriversKeysLoaded = true;
        },
      );
    } catch (e) {
      print('GeoFire initialization error (no drivers online yet): $e');
      // Silently continue - app works fine without nearby drivers initially
      nearbyOnlineDriversKeysLoaded = true;
    }
  }

  makeTripRequest() {
    tripRequestRef =
        FirebaseDatabase.instance.ref().child("tripRequest").push();

    var pickUpLocation =
        Provider.of<AppInfoClass>(context, listen: false).pickUpLocation;
    var dropOffDestinationLocation =
        Provider.of<AppInfoClass>(context, listen: false).dropOffLocation;

    // Guard against null locations
    if (pickUpLocation == null || dropOffDestinationLocation == null) {
      print('Error: Pickup or Drop-off location is null.');
      return;
    }

    Map<String, String> pickUpCoOrdinatesMap = {
      "latitude": pickUpLocation.latitudePosition.toString(),
      "longitude": pickUpLocation.longitudePosition.toString(),
    };

    Map<String, String> dropOffDestinationCoOrdinatesMap = {
      "latitude": dropOffDestinationLocation.latitudePosition.toString(),
      "longitude": dropOffDestinationLocation.longitudePosition.toString(),
    };

    Map<String, String> driverCoOrdinates = {
      "latitude": "",
      "longitude": "",
    };

    if (isDeliveryMode && generatedDeliveryOtp.isEmpty) {
      generatedDeliveryOtp = (1000 + Random().nextInt(9000)).toString();
    }

    Map<String, dynamic> dataMap = {
      "tripID": tripRequestRef?.key ?? "",
      "publishDateTime": DateTime.now().toString(),
      "userName": userName,
      "userPhone": userPhone,
      "userID": userID,
      "pickUpLatLng": pickUpCoOrdinatesMap,
      "dropOffLatLng": dropOffDestinationCoOrdinatesMap,
      "pickUpAddress": pickUpLocation.placeName,
      "dropOffAddress": dropOffDestinationLocation.placeName,
      "driverId": "waiting",
      "carDetails": "",
      "driverLocation": driverCoOrdinates,
      "driverName": "",
      "driverPhone": "",
      "driverPhoto": "",
      "fareAmount": selectedVehicle == "Car"
          ? actualFareAmountCar.toString()
          : actualFareAmount.toString(),
      "status": "new",
      "bidAmount": bidAmount.toString(),
      "vehicleType": selectedVehicle.toString(),
      "serviceType": isDeliveryMode ? "delivery" : "ride",
      "recipientPhone":
          isDeliveryMode ? recipientPhoneController.text.trim() : "",
      "packageNote": isDeliveryMode ? packageNoteController.text.trim() : "",
      "deliveryOtp": isDeliveryMode ? generatedDeliveryOtp : "",
    };
    print("Bidded Amount ${bidAmount}");

    tripRequestRef?.set(dataMap);

    tripStreamSubscription =
        tripRequestRef?.onValue.listen((eventSnapshot) async {
      var data = eventSnapshot.snapshot.value as Map?;
      if (data == null) return;

      nameDriver = data["driverName"] ?? nameDriver;
      phoneNumberDriver = data["driverPhone"] ?? phoneNumberDriver;
      photoDriver = data["driverPhoto"] ?? photoDriver;
      carDetailsDriver = data["carDetails"] ?? carDetailsDriver;
      status = data["status"] ?? status;
      if (data["driverLocation"] != null) {
        var latitudeString = data["driverLocation"]["latitude"].toString();
        var longitudeString = data["driverLocation"]["longitude"].toString();

        // Ensure the latitude and longitude are not empty and valid numbers
        if (latitudeString.isNotEmpty && longitudeString.isNotEmpty) {
          try {
            double driverLatitude = double.parse(latitudeString);
            double driverLongitude = double.parse(longitudeString);

            // Update driver's current location
            LatLng driverCurrentLocationLatLng =
                LatLng(driverLatitude, driverLongitude);
            driverLocation = driverCurrentLocationLatLng;

            // Update status based on trip phase
            if (status == "accepted") {
              updateFromDriverCurrentLocationToPickUp(
                  driverCurrentLocationLatLng);
            } else if (status == "arrived") {
              setState(() {
                tripStatusDisplay = 'Driver has Arrived';
              });
            } else if (status == "ontrip") {
              updateFromDriverCurrentLocationToDropOffDestination(
                  driverCurrentLocationLatLng);
            }

            double driverHeading = 0.0;
            if (data["driverLocation"] != null &&
                data["driverLocation"]["heading"] != null) {
              driverHeading = double.tryParse(
                      data["driverLocation"]["heading"].toString()) ??
                  0.0;
            }

            // Draw driver live car marker on map
            Marker liveDriverMarker = Marker(
              markerId: const MarkerId("activeTripDriverMarker"),
              position: driverCurrentLocationLatLng,
              icon: carIconNearbyDriver ??
                  BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueYellow),
              rotation: driverHeading,
              flat: true,
              anchor: const Offset(0.5, 0.5),
              infoWindow: InfoWindow(
                title: nameDriver.isNotEmpty ? nameDriver : "Driver",
                snippet: carDetailsDriver,
              ),
            );

            if (mounted) {
              setState(() {
                markerSet = {
                  ...markerSet.where(
                      (m) => m.markerId.value != "activeTripDriverMarker"),
                  liveDriverMarker,
                };
              });
            }
          } catch (e) {
            // Log an error if parsing fails
            print('Error parsing driver location: $e');
          }
        } else {
          print('Driver latitude or longitude is empty.');
        }
      }

      if (status == "accepted") {
        displayTripDetailsContainer();
        Geofire.stopListener();

        setState(() {
          markerSet.removeWhere(
              (element) => element.markerId.value.contains("driver"));
        });
      }

      if (status == "ended") {
        // Parse the actual fare amount from the trip data
        double fareAmount = double.parse(data["fareAmount"].toString());

        // Determine the amount to pass to the PaymentDialog based on bidAmount
        double? finalFareAmount = bidAmount ?? fareAmount;

        var responseFromPaymentDialog = await showDialog(
          context: context,
          builder: (BuildContext context) =>
              PaymentDialog(fareAmount: finalFareAmount.toString()),
        );

        if (responseFromPaymentDialog == "paid") {
          tripRequestRef?.onDisconnect();
          tripRequestRef = null;

          tripStreamSubscription?.cancel();
          tripStreamSubscription = null;

          resetAppNow();
          Restart.restartApp();
        }
      }
    });
  }

  displayTripDetailsContainer() {
    setState(() {
      requestContainerHeight = 0;
      tripContainerHeight = 295;
      bottomMapPadding = 281;
    });
  }

  updateFromDriverCurrentLocationToPickUp(driverCurrentLocationLatLng) async {
    if (!requestingDirectionDetailsInfo) {
      requestingDirectionDetailsInfo = true;

      // Check if currentPositionOfUser is null
      if (currentPositionOfUser == null) {
        requestingDirectionDetailsInfo = false;
        return; // Early return to avoid further execution
      }

      var userPickUpLocationLatLng = LatLng(
        currentPositionOfUser!.latitude,
        currentPositionOfUser!.longitude,
      );

      var directionDetailsPickup =
          await CommonMethods.getDirectionDetailsFromAPI(
              driverCurrentLocationLatLng, userPickUpLocationLatLng);

      if (directionDetailsPickup == null) {
        requestingDirectionDetailsInfo =
            false; // Reset the flag in case of null
        return;
      }

      setState(() {
        tripStatusDisplay =
            "Driver is Coming ${directionDetailsPickup.durationTextString}";
      });

      requestingDirectionDetailsInfo = false;
    }
  }

  updateFromDriverCurrentLocationToDropOffDestination(
      driverCurrentLocationLatLng) async {
    if (!requestingDirectionDetailsInfo) {
      requestingDirectionDetailsInfo = true;

      // Check if dropOffLocation is null
      var dropOffLocation =
          Provider.of<AppInfoClass>(context, listen: false).dropOffLocation;

      if (dropOffLocation == null) {
        requestingDirectionDetailsInfo = false;
        return; // Early return to avoid further execution
      }

      var userDropOffLocationLatLng = LatLng(
        dropOffLocation.latitudePosition!,
        dropOffLocation.longitudePosition!,
      );

      var directionDetailsPickup =
          await CommonMethods.getDirectionDetailsFromAPI(
              driverCurrentLocationLatLng, userDropOffLocationLatLng);

      if (directionDetailsPickup == null) {
        requestingDirectionDetailsInfo =
            false; // Reset the flag in case of null
        return;
      }

      setState(() {
        tripStatusDisplay =
            "Drop Off Location ${directionDetailsPickup.durationTextString}";
      });

      requestingDirectionDetailsInfo = false;
    }
  }

  noDriverAvailable() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => InfoDialog(
        title: "No Driver Available",
        description:
            "No driver found in the nearby location. Please try again shortly.",
      ),
    );
  }

  searchDriver() async {
    // 1. Refresh available drivers: start with a copy of GeoFire's active list
    availableNearbyOnlineDriversList =
        List<OnlineNearbyDrivers>.from(ManageDriversMethods.nearbyOnlineDriversList);

    // 2. Query Firebase Realtime Database /onlineDrivers directly to catch all stationary or reconnecting drivers
    try {
      var snap =
          await FirebaseDatabase.instance.ref().child("onlineDrivers").once();
      if (snap.snapshot.value != null && snap.snapshot.value is Map) {
        Map driversMap = snap.snapshot.value as Map;
        availableNearbyOnlineDriversList ??= [];
        driversMap.forEach((key, val) {
          OnlineNearbyDrivers d = OnlineNearbyDrivers();
          d.uidDriver = key.toString();
          if (val is Map) {
            if (val["l"] is List && (val["l"] as List).length >= 2) {
              d.latDriver = double.tryParse(val["l"][0].toString()) ?? 10.3357;
              d.lngDriver = double.tryParse(val["l"][1].toString()) ?? 37.7285;
            } else if (val["latitude"] != null && val["longitude"] != null) {
              d.latDriver =
                  double.tryParse(val["latitude"].toString()) ?? 10.3357;
              d.lngDriver =
                  double.tryParse(val["longitude"].toString()) ?? 37.7285;
            } else {
              d.latDriver = 10.3357;
              d.lngDriver = 37.7285;
            }
          } else {
            d.latDriver = 10.3357;
            d.lngDriver = 37.7285;
          }
          if (!availableNearbyOnlineDriversList!
              .any((item) => item.uidDriver == d.uidDriver)) {
            availableNearbyOnlineDriversList!.add(d);
          }
        });
      }
    } catch (e) {
      debugPrint("Online drivers query error: $e");
    }

    if (availableNearbyOnlineDriversList == null ||
        availableNearbyOnlineDriversList!.isEmpty) {
      cancelRideRequest();
      resetAppNow();
      noDriverAvailable();
      return;
    }

    // Filter and Sort drivers by distance to passenger pickup location (Nearest First)
    var pickUpLoc =
        Provider.of<AppInfoClass>(context, listen: false).pickUpLocation;
    double userLat = pickUpLoc?.latitudePosition ??
        currentPositionOfUser?.latitude ??
        10.3357;
    double userLng = pickUpLoc?.longitudePosition ??
        currentPositionOfUser?.longitude ??
        37.7285;

    double calcDistanceKm(double lat1, double lon1, double lat2, double lon2) {
      const double rEarth = 6371.0;
      final dLat = (lat2 - lat1) * (pi / 180.0);
      final dLon = (lon2 - lon1) * (pi / 180.0);
      final a = sin(dLat / 2) * sin(dLat / 2) +
          cos(lat1 * (pi / 180.0)) *
              cos(lat2 * (pi / 180.0)) *
              sin(dLon / 2) *
              sin(dLon / 2);
      final c = 2 * atan2(sqrt(a), sqrt(1 - a));
      return rEarth * c;
    }

    // Filter out phantom/stale test drivers located outside Debre Markos (>25 km away)
    List<OnlineNearbyDrivers> localDrivers = availableNearbyOnlineDriversList!
        .where((d) =>
            calcDistanceKm(userLat, userLng, d.latDriver ?? 10.3357,
                d.lngDriver ?? 37.7285) <=
            25.0)
        .toList();

    if (localDrivers.isNotEmpty) {
      availableNearbyOnlineDriversList = localDrivers;
    }

    if (availableNearbyOnlineDriversList == null ||
        availableNearbyOnlineDriversList!.isEmpty) {
      cancelRideRequest();
      resetAppNow();
      noDriverAvailable();
      return;
    }

    // Sort ascending by distance so index 0 is always the TRUE NEAREST driver
    availableNearbyOnlineDriversList!.sort((a, b) {
      double da = calcDistanceKm(userLat, userLng, a.latDriver ?? 10.3357,
          a.lngDriver ?? 37.7285);
      double db = calcDistanceKm(userLat, userLng, b.latDriver ?? 10.3357,
          b.lngDriver ?? 37.7285);
      return da.compareTo(db);
    });

    var currentDriver = availableNearbyOnlineDriversList![0];
    availableNearbyOnlineDriversList!.removeAt(0);

    //send notification to this currentDriver - currentDriver means selected driver
    sendNotificationToDriver(currentDriver);
  }

  sendNotificationToDriver(OnlineNearbyDrivers currentDriver) {
    // Ensure tripRequestRef and driver UID are not null
    if (tripRequestRef == null || currentDriver.uidDriver == null) {
      print("Error: tripRequestRef or driver UID is null.");
      return;
    }

    // Update driver's newTripStatus - assign tripID to current driver in Realtime Database
    DatabaseReference currentDriverRef = FirebaseDatabase.instance
        .ref()
        .child("drivers")
        .child(currentDriver.uidDriver.toString())
        .child("newTripStatus");

    try {
      currentDriverRef.set(tripRequestRef!.key);
    } catch (e) {
      print("Error updating driver's newTripStatus: $e");
      return;
    }

    // Best-effort background push notification via FCM
    DatabaseReference tokenOfCurrentDriverRef = FirebaseDatabase.instance
        .ref()
        .child("drivers")
        .child(currentDriver.uidDriver.toString())
        .child("deviceToken");

    tokenOfCurrentDriverRef.once().then((dataSnapshot) {
      if (dataSnapshot.snapshot.value != null) {
        String deviceToken = dataSnapshot.snapshot.value.toString();
        PushNotificationService.sendNotificationToSelectedDriver(
            deviceToken, context, tripRequestRef!.key.toString());
      }
    }).catchError((error) {
      print("Non-fatal: Error fetching driver's device token: $error");
    });

    // Start 20-second acceptance timer and listen for driver acceptance via Realtime Database (FR-4.2)
    requestTimeoutDriver = 20;
    const oneTickPerSec = Duration(seconds: 1);
    Timer? timer;
    StreamSubscription<DatabaseEvent>? driverResponseSubscription;

    timer = Timer.periodic(oneTickPerSec, (t) {
      requestTimeoutDriver = requestTimeoutDriver - 1;

      // When trip request is canceled or state changes
      if (stateOfApp != "requesting") {
        t.cancel();
        driverResponseSubscription?.cancel();
        currentDriverRef.set("cancelled");
        currentDriverRef.onDisconnect();
        requestTimeoutDriver = 20;
        return;
      }

      // If timeout occurs after 20 seconds, notify the next available driver
      if (requestTimeoutDriver <= 0) {
        t.cancel();
        driverResponseSubscription?.cancel();
        currentDriverRef.set("timeout");
        currentDriverRef.onDisconnect();
        requestTimeoutDriver = 20;

        // Search for the next available driver
        searchDriver();
      }
    });

    // Listen for driver acceptance in Realtime Database
    driverResponseSubscription = currentDriverRef.onValue.listen((dataSnapshot) {
      if (dataSnapshot.snapshot.value != null &&
          dataSnapshot.snapshot.value.toString() == "accepted") {
        timer?.cancel();
        driverResponseSubscription?.cancel();
        currentDriverRef.onDisconnect();
        requestTimeoutDriver = 20;
      }
    });
  }

  CommonMethods commonMethods = CommonMethods();

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppInfoClass>(context);
    String? userAddress = appProvider.pickUpLocation != null
        ? (appProvider.pickUpLocation!.placeName != null &&
                appProvider.pickUpLocation!.placeName!.length > 35
            ? "${appProvider.pickUpLocation!.placeName!.substring(0, 35)}..."
            : appProvider.pickUpLocation!.placeName)
        : 'Fetching Your Current Location.';

    if (tripDirectionDetailsInfo != null) {
      var fareString = cMethods.calculateFareAmountInPKR(
        tripDirectionDetailsInfo!,
      ); // Save the fare amount
      actualFareAmountCar = double.tryParse(fareString) ?? 0.0;
      estimatedTimeCar =
          tripDirectionDetailsInfo!.durationTextString.toString();
    }

    void calculateFareAndTime() {
      // Parse the time for the car into total minutes
      int totalMinutes = 0;
      if (estimatedTimeCar.contains("hours")) {
        List<String> timeParts = estimatedTimeCar.split(" ");
        int hours = int.tryParse(timeParts[0]) ?? 0; // Parse the hours
        int minutes = int.tryParse(timeParts[2]) ?? 0; // Parse the minutes
        totalMinutes = (hours * 60) + minutes;
      } else {
        // If it's just minutes, like "24 mins"
        totalMinutes = int.tryParse(estimatedTimeCar.split(" ")[0]) ?? 0;
      }

      // Adjust fare and time based on selected vehicle
      if (selectedVehicle == "Car") {
        setState(() {
          actualFareAmount = actualFareAmountCar;
          estimatedTime =
              estimatedTimeCar; // Show the car's estimated time directly
        });
      } else if (selectedVehicle == "Auto") {
        setState(() {
          actualFareAmount =
              actualFareAmountCar * 0.8; // Auto fare is 80% of the car fare
          int updatedMinutes =
              (totalMinutes * 1.2).toInt(); // Increase time by 20%
          estimatedTime = commonMethods
              .formatTime(updatedMinutes); // Convert back to hours and minutes
        });
      } else if (selectedVehicle == "Bike") {
        setState(() {
          actualFareAmount =
              actualFareAmountCar * 0.4; // Bike fare is 40% of car fare
          int updatedMinutes =
              (totalMinutes * 0.8).toInt(); // Decrease time by 20%
          estimatedTime = commonMethods
              .formatTime(updatedMinutes); // Convert back to hours and minutes
        });
      }
    }

    if (tripDirectionDetailsInfo != null) {
      calculateFareAndTime();
    }

    final authProvider =
        Provider.of<AuthenticationProvider>(context, listen: false);
    makeDriverNearbyCarIcon();

    return SafeArea(
      child: Scaffold(
        key: sKey,
        drawer: CustomDrawer(userName: userName, authProvider: authProvider),
        body: Stack(
          children: [
            /// OpenStreetMap view with Debre Markos street & satellite tiles
            DebreMarkosMapView(
              mapController: osmMapController,
              initialCenter: currentPositionOfUser != null
                  ? osm.LatLng(currentPositionOfUser!.latitude,
                      currentPositionOfUser!.longitude)
                  : const osm.LatLng(10.3357, 37.7285),
              initialZoom: 15.0,
              bottomPadding: bottomMapPadding.toDouble(),
              myLocation: currentPositionOfUser != null
                  ? osm.LatLng(currentPositionOfUser!.latitude,
                      currentPositionOfUser!.longitude)
                  : null,
              polylines: _getOsmPolylines(),
              markers: _getOsmMarkers(),
              circles: _getOsmCircles(),
              onMapReady: () async {
                setState(() {
                  bottomMapPadding = 300;
                });
                await getCurrentLiveLocationOfUser();
              },
              onMyLocationTap: () {
                if (currentPositionOfUser != null) {
                  osmMapController.move(
                    osm.LatLng(currentPositionOfUser!.latitude,
                        currentPositionOfUser!.longitude),
                    16.0,
                  );
                }
              },
            ),

            ///drawer button
            Positioned(
              top: 20,
              left: 20,
              child: GestureDetector(
                onTap: () {
                  if (isDrawerOpened == true) {
                    sKey.currentState!.openDrawer();
                  } else {
                    resetAppNow();
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 5,
                        spreadRadius: 0.5,
                        offset: Offset(0.7, 0.7),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    backgroundColor: Colors.white60,
                    radius: 30,
                    child: Icon(
                      isDrawerOpened == true ? Icons.menu : Icons.close,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
            ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedSize(
                curve: Curves.easeInOut,
                duration: const Duration(microseconds: 122),
                child: Container(
                  height: searchContainerHeight,
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(15),
                      topRight: Radius.circular(15),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white12,
                        blurRadius: 15.0,
                        spreadRadius: 0.5,
                        offset: Offset(.7, .7),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.add_location_alt_outlined,
                              color: Colors.white,
                            ),
                            const SizedBox(
                              width: 13,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "From",
                                    style: TextStyle(
                                        fontSize: 14, color: Colors.white),
                                  ),
                                  Text(
                                    userAddress!,
                                    style: const TextStyle(
                                        fontSize: 14, color: Colors.white),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(),
                        const SizedBox(
                          height: 10,
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.add_location_alt_outlined,
                              color: Colors.white,
                            ),
                            const SizedBox(
                              width: 13,
                            ),
                            GestureDetector(
                              onTap: () async {
                                var responseFromSearchPage =
                                    await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (c) =>
                                                const SearchDestinationPlace()));

                                if (responseFromSearchPage == "placeSelected") {
                                  displayUserRideDetailsContainer();
                                }
                              },
                              child: const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "To",
                                    style: TextStyle(
                                        fontSize: 14, color: Colors.white),
                                  ),
                                  Text(
                                    "Where would you like to go?",
                                    style: TextStyle(
                                        fontSize: 14, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(
                          height: 3,
                        ),
                        const Divider(),
                        const SizedBox(
                          height: 10,
                        ),
                        SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: const Text(
                              "Select Desination",
                              style: TextStyle(color: Colors.black),
                            ),
                            onPressed: () async {
                              var responseFromSearchPage = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (c) =>
                                          const SearchDestinationPlace()));

                              if (responseFromSearchPage == "placeSelected") {
                                displayUserRideDetailsContainer();
                              }
                            },
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),

            ///ride details container
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: rideDetailsContainerHeight,
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(15),
                      topRight: Radius.circular(15)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white12,
                      blurRadius: 15.0,
                      spreadRadius: 0.5,
                      offset: Offset(.7, .7),
                    ),
                  ],
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 18, horizontal: 18),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Service Mode Toggle: Ride vs Delivery
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white12,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    setState(() {
                                      isDeliveryMode = false;
                                      rideDetailsContainerHeight = 520;
                                    });
                                  },
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: !isDeliveryMode
                                          ? Colors.amber.shade700
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.person,
                                          size: 16,
                                          color: !isDeliveryMode
                                              ? Colors.black
                                              : Colors.white70,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          "Ride (ሰው ማጓጓዣ)",
                                          style: TextStyle(
                                            color: !isDeliveryMode
                                                ? Colors.black
                                                : Colors.white70,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    setState(() {
                                      isDeliveryMode = true;
                                      if (generatedDeliveryOtp.isEmpty) {
                                        generatedDeliveryOtp =
                                            (1000 + Random().nextInt(9000))
                                                .toString();
                                      }
                                      rideDetailsContainerHeight = 660;
                                    });
                                  },
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isDeliveryMode
                                          ? Colors.amber.shade700
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.inventory_2,
                                          size: 16,
                                          color: isDeliveryMode
                                              ? Colors.black
                                              : Colors.white70,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          "Delivery (ዕቃ ማድረስ)",
                                          style: TextStyle(
                                            color: isDeliveryMode
                                                ? Colors.black
                                                : Colors.white70,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isDeliveryMode) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: Colors.amber.shade400, width: 0.8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.verified_user,
                                        color: Colors.amber, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      "Delivery Handshake PIN: $generatedDeliveryOtp",
                                      style: const TextStyle(
                                        color: Colors.amber,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: recipientPhoneController,
                                  keyboardType: TextInputType.phone,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 13),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    hintText:
                                        "Recipient Phone (የተቀባይ ስልክ - 09...)",
                                    hintStyle: TextStyle(
                                        color: Colors.white54, fontSize: 12),
                                    prefixIcon: Icon(Icons.phone,
                                        color: Colors.white70, size: 16),
                                    filled: true,
                                    fillColor: Colors.black26,
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.all(
                                            Radius.circular(8))),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: packageNoteController,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 13),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    hintText:
                                        "Item Note (e.g. መድኃኒት / ሰነድ / እቃ)",
                                    hintStyle: TextStyle(
                                        color: Colors.white54, fontSize: 12),
                                    prefixIcon: Icon(Icons.note_alt,
                                        color: Colors.white70, size: 16),
                                    filled: true,
                                    fillColor: Colors.black26,
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.all(
                                            Radius.circular(8))),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedVehicle = "Car";
                              });
                              calculateFareAndTime();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.grey,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: selectedVehicle == "Car"
                                      ? Colors.white
                                      : Colors.transparent,
                                ),
                              ),
                              width: 100,
                              height: 70,
                              child: FittedBox(
                                fit: BoxFit.none,
                                child: Image.asset(
                                  "assets/vehicles/home_car.png",
                                  width: 100,
                                  height: 70,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 20,
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedVehicle = "Auto";
                              });
                              calculateFareAndTime();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.grey,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: selectedVehicle == "Auto"
                                      ? Colors.white
                                      : Colors.transparent,
                                ),
                              ),
                              width: 100,
                              height: 70,
                              child: FittedBox(
                                fit: BoxFit.none,
                                child: Image.asset(
                                  "assets/vehicles/auto.png",
                                  height: 50,
                                  width: 60,
                                ), // Ensures the image stays at its original size
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 20,
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedVehicle = "Bike";
                              });
                              calculateFareAndTime();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.grey,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                    color: selectedVehicle == "Bike"
                                        ? Colors.white
                                        : Colors.transparent),
                              ),
                              width: 100,
                              height: 70,
                              child: FittedBox(
                                child: Image.asset(
                                  "assets/vehicles/bike.png",
                                  width: 60,
                                  height: 50,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 20,
                      ),
                      Row(
                        children: [
                          FittedBox(
                            child: Image.asset(
                              "assets/images/initial.png",
                              width: 20,
                              height: 40,
                            ),
                          ),
                          const SizedBox(
                            width: 10,
                          ),
                          Expanded(
                            child: Text(
                              // First check if pickUpLocation is null, then access placeName
                              (appProvider.pickUpLocation != null &&
                                      appProvider.pickUpLocation!.placeName !=
                                          null)
                                  ? appProvider.pickUpLocation!.placeName
                                      .toString()
                                  : "Location not available", // Fallback text if null
                              style: const TextStyle(color: Colors.white),
                              textAlign: TextAlign.start,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                      Row(
                        children: [
                          FittedBox(
                            child: Image.asset(
                              "assets/images/final.png",
                              width: 20,
                              height: 20,
                            ),
                          ),
                          const SizedBox(
                            width: 10,
                          ),
                          Expanded(
                            child: Text(
                              // First check if dropOffLocation and placeName are not null
                              (appProvider.dropOffLocation != null &&
                                      appProvider.dropOffLocation!.placeName !=
                                          null)
                                  ? appProvider.dropOffLocation!.placeName
                                      .toString()
                                  : "Location not available", // Fallback text if null
                              style: const TextStyle(color: Colors.white),
                              textAlign: TextAlign.start,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 3,
                      ),
                      const Divider(
                        thickness: 2.0,
                      ),
                      const SizedBox(
                        height: 3,
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.travel_explore_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(
                            width: 10,
                          ),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  "Total Distance",
                                  style: TextStyle(color: Colors.white),
                                ),
                                Text(
                                  (tripDirectionDetailsInfo != null)
                                      ? tripDirectionDetailsInfo!
                                          .distanceTextString!
                                      : "",
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 3,
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.time_to_leave,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(
                            width: 10,
                          ),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  "Estimated Time",
                                  style: TextStyle(color: Colors.white),
                                ),
                                Text(
                                  selectedVehicle == "Car"
                                      ? estimatedTimeCar
                                      : estimatedTime, // Fallback if estimatedTime is null
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 3,
                      ),
                      const Divider(
                        thickness: 2.0,
                      ),
                      const SizedBox(
                        height: 3,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.money_sharp,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(
                                    width: 10,
                                  ),
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          "Fare Fee",
                                          style: TextStyle(color: Colors.white),
                                        ),
                                        Text(
                                          selectedVehicle == "Car"
                                              ? "ETB ${actualFareAmountCar.toStringAsFixed(2)}" // Use null-aware operator
                                              : "ETB ${actualFareAmount.toStringAsFixed(2)}", // Use null-aware operator here as well
                                          style: const TextStyle(
                                            fontSize: 18,
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(
                                height: 5,
                              ),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.payment,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(
                                    width: 10,
                                  ),
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          "Payment Method",
                                          style: TextStyle(color: Colors.white),
                                        ),
                                        DropdownButton<String>(
                                          value: selectedPaymentMethod,
                                          dropdownColor: Colors.grey,
                                          style: const TextStyle(
                                              color: Colors.white),
                                          icon: const Icon(
                                            Icons.arrow_drop_down,
                                            color: Colors.white,
                                          ),
                                          onChanged: (String? newValue) {
                                            setState(() {
                                              selectedPaymentMethod = newValue!;
                                            });
                                          },
                                          items: <String>[
                                            'Cash',
                                            'Telebirr',
                                          ].map<DropdownMenuItem<String>>(
                                              (String value) {
                                            return DropdownMenuItem<String>(
                                              value: value,
                                              child: Text(value),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(
                                height: 5,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(
                        height: 3,
                      ),
                      const Divider(
                        thickness: 2.0,
                      ),
                      const SizedBox(
                        height: 3,
                      ),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: SizedBox(
                              height: 50,
                              child: BidDialogWidget(
                                initialFareAmount: actualFareAmount,
                                onBidAmountChanged: (bidAmountNew) {
                                  setState(() {
                                    bidAmount = bidAmountNew;
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 10,
                          ),
                          Expanded(
                            child: SizedBox(
                              height: 50,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),
                                child: const Text(
                                  "Find Driver",
                                  style: TextStyle(color: Colors.black),
                                ),
                                onPressed: () {
                                  setState(() {
                                    stateOfApp = "requesting";
                                    displayRequestContainer();

                                    //get nearest available online drivers
                                    availableNearbyOnlineDriversList =
                                        List<OnlineNearbyDrivers>.from(
                                            ManageDriversMethods
                                                .nearbyOnlineDriversList);

                                    //search driver
                                    searchDriver();
                                  });
                                },
                              ),
                            ),
                          )
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ),

            ///request container
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: requestContainerHeight,
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white12,
                      blurRadius: 15.0,
                      spreadRadius: 0.5,
                      offset: Offset(
                        0.7,
                        0.7,
                      ),
                    ),
                  ],
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(
                        height: 12,
                      ),
                      const Text(
                        "Searhing For Nearset Drivers..",
                        style: TextStyle(color: Colors.white),
                      ),
                      const SizedBox(
                        height: 12,
                      ),
                      SizedBox(
                        width: 200,
                        child: LoadingAnimationWidget.flickr(
                          leftDotColor: Colors.greenAccent,
                          rightDotColor: Colors.pinkAccent,
                          size: 50,
                        ),
                      ),
                      const SizedBox(
                        height: 20,
                      ),
                      GestureDetector(
                        onTap: () {
                          resetAppNow();
                          cancelRideRequest();
                        },
                        child: Container(
                          height: 50,
                          width: 50,
                          decoration: BoxDecoration(
                            color: Colors.white70,
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(width: 1.5, color: Colors.grey),
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.black,
                            size: 25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            ///trip details container
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: tripContainerHeight,
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white12,
                      blurRadius: 15.0,
                      spreadRadius: 0.5,
                      offset: Offset(
                        0.7,
                        0.7,
                      ),
                    ),
                  ],
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(
                        height: 5,
                      ),
                      //trip status display text
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            tripStatusDisplay,
                            style: const TextStyle(
                              fontSize: 19,
                              color: Colors.white,
                              overflow: TextOverflow.visible,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 19,
                      ),

                      const Divider(
                        height: 1,
                        color: Colors.white,
                        thickness: 1,
                      ),

                      const SizedBox(
                        height: 19,
                      ),

                      //image - driver name and driver car details
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ClipOval(
                            child: Image.network(
                              photoDriver == ''
                                  ? "https://firebasestorage.googleapis.com/v0/b/everyone-2de50.appspot.com/o/avatarman.png?alt=media&token=702d209c-9f99-46b2-832f-5bb986bc5eac"
                                  : photoDriver,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(
                            width: 8,
                          ),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nameDriver,
                                style: const TextStyle(
                                  fontSize: 20,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                carDetailsDriver,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 15,
                      ),

                      const Divider(
                        height: 1,
                        color: Colors.white,
                        thickness: 1,
                      ),

                      const SizedBox(
                        height: 15,
                      ),

                      //call driver btn
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () {
                              launchUrl(Uri.parse("tel://$phoneNumberDriver"));
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  height: 50,
                                  width: 50,
                                  decoration: BoxDecoration(
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(25)),
                                    border: Border.all(
                                      width: 1,
                                      color: Colors.white,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.phone,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(
                                  height: 11,
                                ),
                                const Text(
                                  "Call",
                                  style: TextStyle(
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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
