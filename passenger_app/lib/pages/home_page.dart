import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:provider/provider.dart';
import 'package:passenger_app/appInfo/app_info.dart';
import 'package:passenger_app/appInfo/auth_provider.dart';
import 'package:passenger_app/authentication/register_screen.dart';
import 'package:passenger_app/l10n/app_localizations.dart';
import 'package:passenger_app/pages/search_destination_place.dart';
import 'package:passenger_app/widgets/custome_drawer.dart';
import 'package:passenger_app/pages/favorite_locations_page.dart';
import 'package:passenger_app/pages/trip_chat_page.dart';
import 'package:url_launcher/url_launcher.dart';
import '../global/global_var.dart';
import '../global/trip_var.dart';
import '../models/address_models.dart';
import '../methods/common_methods.dart';
import '../methods/manage_drivers_methods.dart';
import '../models/direction_details.dart';
import '../models/online_nearby_drivers.dart';
import '../widgets/bid_dialog.dart';
import '../widgets/loading_dialog.dart';
import '../widgets/payment_dialog.dart';
import '../widgets/fare_adjustment_dialog.dart';
import '../helpers/map_tile_provider.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:latlong2/latlong.dart' as osm;
import '../widgets/debre_markos_map.dart';
import '../services/api_service.dart';
import '../services/fcm_registration_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    unawaited(FcmRegistrationService.initialize());
  }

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
  StreamSubscription<DatabaseEvent>? driverLocationSubscription;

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
    if (currentPositionOfUser != null && activeTripId.isEmpty) {
      list.add(
        fmap.Marker(
          point: osm.LatLng(currentPositionOfUser!.latitude,
              currentPositionOfUser!.longitude),
          width: 38,
          height: 38,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blueAccent,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 4)
              ],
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
          point:
              osm.LatLng(driverLocation!.latitude, driverLocation!.longitude),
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
  final DebreMarkosTileProvider _debreMarkosTileProvider =
      DebreMarkosTileProvider();
  MapType currentMapType =
      MapType.none; // Defaults to high-resolution Debre Markos street tiles
  Timer? tripStatusTimer;
  bool completionDialogShown = false;
  bool _isRefreshingTripStatus = false;
  bool _isShowingCarpoolConsent = false;
  bool _carpoolWaitingForOtherConsent = false;
  bool _carpoolOptIn = false;
  String? _carpoolMatchStatus;
  final Set<String> _handledCarpoolMatchIds = {};
  StreamSubscription<DatabaseEvent>? onlineDriversSubscription;
  Timer? _onlineDriversPruneTimer;
  bool requestingDirectionDetailsInfo = false;
  String selectedPaymentMethod = "Cash"; // Default selection
  DateTime? scheduledFor;
  TextEditingController bidController = TextEditingController();
  double actualFareAmountCar = 0.0; // To store the actual fare amount
  double? bidAmount; // To store the entered bid amount
  String selectedVehicle = "Auto"; // Default to Bajaj for Debre Markos
  String estimatedTimeCar = "";
  double actualFareAmount = 0.0;
  String estimatedTime = "";
  bool isDeliveryMode = false;
  final TextEditingController recipientPhoneController =
      TextEditingController();
  final TextEditingController packageNoteController = TextEditingController();
  final TextEditingController promoCodeController = TextEditingController();
  String generatedDeliveryOtp = "";

  Future<void> _chooseScheduledTime() async {
    final strings = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: scheduledFor ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 7)),
    );
    if (date == null || !mounted) return;

    final initialTime = scheduledFor == null
        ? TimeOfDay.fromDateTime(now.add(const Duration(minutes: 30)))
        : TimeOfDay.fromDateTime(scheduledFor!);
    final time = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (time == null || !mounted) return;

    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!selected.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.chooseFuturePickup)),
      );
      return;
    }
    setState(() => scheduledFor = selected);
  }

  Future<void> _openFavoriteLocations() async {
    final appProvider = Provider.of<AppInfoClass>(context, listen: false);
    final favorite = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => FavoriteLocationsPage(
          locationToSave: appProvider.dropOffLocation,
        ),
      ),
    );
    if (favorite == null || !mounted) return;

    final location = AddressModel(
      placeName: favorite['landmark_name']?.toString(),
      humanReadableAddress: favorite['landmark_name']?.toString(),
      latitudePosition: (favorite['latitude'] as num).toDouble(),
      longitudePosition: (favorite['longitude'] as num).toDouble(),
    );
    Provider.of<AppInfoClass>(context, listen: false)
        .updateDropOffLocation(location);
    await displayUserRideDetailsContainer();
  }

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
        osm.LatLng(
            currentPositionOfUser!.latitude, currentPositionOfUser!.longitude),
        15.5,
      );
    } catch (_) {}

    await CommonMethods.convertGeoGraphicCoOrdinatesIntoHumanReadableAddress(
        currentPositionOfUser!, context);

    if (mounted) {
      final currentAddress = Provider.of<AppInfoClass>(context, listen: false)
              .pickUpLocation
              ?.placeName ??
          AppLocalizations.of(context)!.defaultLocationName;
      setState(() {
        markerSet.removeWhere((m) => m.markerId.value == "userLocationPin");
        markerSet.add(
          Marker(
            markerId: const MarkerId("userLocationPin"),
            position: positionOfUserInLatLng,
            icon:
                BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
            infoWindow: InfoWindow(
              title: AppLocalizations.of(context)!.myLocationTitle,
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
      cMethods.displaySnackBar(
          AppLocalizations.of(context)!.selectDestinationPrompt, context);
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
      builder: (BuildContext context) => LoadingDialog(
        messageText: AppLocalizations.of(context)!.gettingDirections,
      ),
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
        List<PointLatLng> latLngPointsFromPickUpToDestination = pointsPolyline
            .decodePolyline(tripDirectionDetailsInfo!.encodedPoints!);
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
          title: AppLocalizations.of(context)!.pickup,
          snippet: pickUpLocation.placeName ??
              AppLocalizations.of(context)!.pickupAddress),
    );

    Marker dropOffDestinationPointMarker = Marker(
      markerId: const MarkerId("dropOffDestinationPointMarkerID"),
      position: dropOffDestinationGeoGraphicCoOrdinates,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      infoWindow: InfoWindow(
          title: AppLocalizations.of(context)!.dropoff,
          snippet:
              dropOffDestinationLocation.placeName ??
                  AppLocalizations.of(context)!.destinationAddress),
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
    final strings = AppLocalizations.of(context)!;
    tripStatusTimer?.cancel();
    tripStatusTimer = null;
    driverLocationSubscription?.cancel();
    driverLocationSubscription = null;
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
      stateOfApp = "normal";

      status = "";
      driverLocation = null;
      nameDriver = "";
      photoDriver = "";
      phoneNumberDriver = "";
      carDetailsDriver = "";
      tripStatusDisplay = strings.driverArriving;
      isDeliveryMode = false;
      recipientPhoneController.clear();
      packageNoteController.clear();
      promoCodeController.clear();
      generatedDeliveryOtp = "";
      completionDialogShown = false;
      activeTripId = "";
      _carpoolMatchStatus = null;
      _carpoolWaitingForOtherConsent = false;
      _carpoolOptIn = false;
    });
    _handledCarpoolMatchIds.clear();
  }

  Future<void> cancelRideRequest() async {
    if (activeTripId.isNotEmpty) {
      final response = await ApiService.cancelTrip(
        activeTripId,
        'Cancelled by passenger',
      );
      if ((response['statusCode'] as int? ?? 500) >= 400 && mounted) {
        final data = response['data'];
        final message = data is Map
            ? data['error']?.toString() ??
                AppLocalizations.of(context)!.cancelTripFailed
            : AppLocalizations.of(context)!.cancelTripFailed;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
        return;
      }
    }
    if (mounted) resetAppNow();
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
        markerId: MarkerId("driver ID = ${eachOnlineNearbyDriver.uidDriver}"),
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

  void _pruneStaleOnlineDrivers() {
    final staleBefore = DateTime.now()
        .subtract(const Duration(minutes: 5))
        .millisecondsSinceEpoch;
    final previousCount = ManageDriversMethods.nearbyOnlineDriversList.length;
    ManageDriversMethods.nearbyOnlineDriversList.removeWhere(
      (driver) => driver.timestamp == null || driver.timestamp! < staleBefore,
    );
    if (ManageDriversMethods.nearbyOnlineDriversList.length != previousCount) {
      updateAvailableNearbyOnlineDriversOnMap();
    }
  }

  Future<void> initializeGeoFireListener() async {
    // Simple Firebase listener instead of buggy GeoFire
    try {
      _onlineDriversPruneTimer ??= Timer.periodic(
        const Duration(minutes: 1),
        (_) => _pruneStaleOnlineDrivers(),
      );
      onlineDriversSubscription = FirebaseDatabase.instance
          .ref()
          .child("onlineDrivers")
          .onValue
          .listen((event) {
        try {
          final driversData = event.snapshot.value;
          ManageDriversMethods.nearbyOnlineDriversList.clear();
          if (driversData is Map) {
            final staleBefore = DateTime.now()
                .subtract(const Duration(minutes: 5))
                .millisecondsSinceEpoch;
            driversData.forEach((key, value) {
              if (value is! Map) return;
              final latitude = double.tryParse(value['latitude']?.toString() ?? '');
              final longitude =
                  double.tryParse(value['longitude']?.toString() ?? '');
              final timestampValue = value['timestamp'];
              if (latitude == null ||
                  longitude == null ||
                  timestampValue is! num ||
                  !latitude.isFinite ||
                  !longitude.isFinite ||
                  !timestampValue.isFinite ||
                  timestampValue < staleBefore ||
                  latitude < -90 ||
                  latitude > 90 ||
                  longitude < -180 ||
                  longitude > 180) {
                return;
              }
              ManageDriversMethods.nearbyOnlineDriversList.add(
                OnlineNearbyDrivers(
                  uidDriver: key.toString(),
                  latDriver: latitude,
                  lngDriver: longitude,
                  timestamp: timestampValue.toInt(),
                ),
              );
            });
          }
          updateAvailableNearbyOnlineDriversOnMap();
          nearbyOnlineDriversKeysLoaded = true;
        } catch (e) {
          print('Error processing driver data: $e');
        }
      }, onError: (error) {
        print('Firebase onlineDrivers error: $error');
        nearbyOnlineDriversKeysLoaded = true;
      });
    } catch (e) {
      print('Error initializing driver listener: $e');
      nearbyOnlineDriversKeysLoaded = true;
    }
  }

  Future<void> makeTripRequest() async {
    final strings = AppLocalizations.of(context)!;
    var pickUpLocation =
        Provider.of<AppInfoClass>(context, listen: false).pickUpLocation;
    var dropOffDestinationLocation =
        Provider.of<AppInfoClass>(context, listen: false).dropOffLocation;

    if (pickUpLocation == null || dropOffDestinationLocation == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.choosePickupAndDestination)),
        );
      }
      return;
    }

    final response = await ApiService.requestTrip(
      tripType: isDeliveryMode ? 'delivery' : 'ride',
      pickupLandmark: pickUpLocation.placeName ?? strings.pickupAddress,
      dropoffLandmark:
          dropOffDestinationLocation.placeName ?? strings.destinationAddress,
      pickupLat: pickUpLocation.latitudePosition!,
      pickupLng: pickUpLocation.longitudePosition!,
      dropoffLat: dropOffDestinationLocation.latitudePosition!,
      dropoffLng: dropOffDestinationLocation.longitudePosition!,
      packageNote: isDeliveryMode ? packageNoteController.text.trim() : null,
      recipientPhone:
          isDeliveryMode ? recipientPhoneController.text.trim() : null,
      paymentMethod: switch (selectedPaymentMethod) {
        'Telebirr' => 'telebirr',
        'CBE Birr' => 'cbe_birr',
        _ => 'cash',
      },
      scheduledFor: scheduledFor?.toUtc().toIso8601String(),
      bidAmount: bidAmount,
      promoCode: promoCodeController.text,
      carpoolOptIn: !isDeliveryMode && _carpoolOptIn,
    );
    final trip =
        response['data'] is Map ? (response['data'] as Map)['trip'] : null;
    if ((response['statusCode'] as int? ?? 500) != 201 ||
        trip is! Map<String, dynamic>) {
      if (mounted) {
        final body = response['data'];
        final error = body is Map
            ? body['error']?.toString() ?? body.toString()
            : strings.tripRequestFailed;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }

    activeTripId = trip['id'].toString();
    promoCodeController.clear();
    final promoDiscount =
        (trip['promo_discount_applied_etb'] as num?)?.toDouble() ?? 0;
    if (promoDiscount > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings.promoDiscountApplied}: ETB ${promoDiscount.toStringAsFixed(2)}',
          ),
        ),
      );
    }
    generatedDeliveryOtp = trip['delivery_code']?.toString() ?? '';
    actualFareAmount = (trip['fare_estimate_etb'] as num?)?.toDouble() ?? 0;
    status = trip['status']?.toString() ?? 'requested';
    completionDialogShown = false;
    _watchTripStatus();
  }

  void _watchTripStatus() {
    tripStatusTimer?.cancel();
    _refreshTripStatus();
    tripStatusTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _refreshTripStatus(),
    );
  }

  Future<void> _handleCarpoolProposal(Map<String, dynamic> match) async {
    final matchId = match['match_id']?.toString();
    if (matchId == null ||
        matchId.isEmpty ||
        _isShowingCarpoolConsent ||
        _handledCarpoolMatchIds.contains(matchId) ||
        match['status'] != 'passenger_pending' ||
        match['current_passenger_accepted'] == true) {
      return;
    }

    _isShowingCarpoolConsent = true;
    try {
      final strings = AppLocalizations.of(context)!;
      final partner = match['partner_trip'] is Map
          ? Map<String, dynamic>.from(match['partner_trip'] as Map)
          : const <String, dynamic>{};
      final accepted = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.carpoolProposalTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.carpoolProposalMessage),
              if (partner.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('${strings.pickup}: ${partner['pickup_landmark_name'] ?? ''}'),
                Text('${strings.dropoff}: ${partner['dropoff_landmark_name'] ?? ''}'),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(strings.carpoolDecline),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(strings.carpoolAccept),
            ),
          ],
        ),
      );
      if (accepted == null || !mounted) return;

      final response = await ApiService.respondToCarpoolMatch(
        matchId: matchId,
        accept: accepted,
      );
      if (response['statusCode'] != 200) {
        final data = response['data'];
        final error = data is Map
            ? data['error']?.toString() ?? strings.tripRequestFailed
            : strings.tripRequestFailed;
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(error)));
        }
        return;
      }

      _handledCarpoolMatchIds.add(matchId);
      if (accepted && mounted) {
        setState(() => _carpoolWaitingForOtherConsent = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.carpoolWaitingConsent)),
        );
      }
    } finally {
      _isShowingCarpoolConsent = false;
    }
  }

  Future<void> _refreshTripStatus() async {
    final strings = AppLocalizations.of(context)!;
    if (activeTripId.isEmpty || _isRefreshingTripStatus) return;
    _isRefreshingTripStatus = true;
    Map<String, dynamic>? trip;
    try {
      trip = await ApiService.getTripStatus(activeTripId);
    } catch (error) {
      debugPrint('Trip status polling failed: $error');
      _isRefreshingTripStatus = false;
      return;
    }
    if (!mounted || trip == null) {
      _isRefreshingTripStatus = false;
      return;
    }

    if (trip['payment_status'] == 'paid' && trip['status'] == 'completed') {
      _isRefreshingTripStatus = false;
      resetAppNow();
      return;
    }
    final matchValue = trip['carpool_match'];
    if (matchValue is Map) {
      final match = Map<String, dynamic>.from(matchValue);
      final matchStatus = match['status']?.toString();
      final waitingForConsent = matchStatus == 'passenger_pending' &&
          match['current_passenger_accepted'] == true;
      if (_carpoolMatchStatus != matchStatus ||
          _carpoolWaitingForOtherConsent != waitingForConsent) {
        setState(() {
          _carpoolMatchStatus = matchStatus;
          _carpoolWaitingForOtherConsent = waitingForConsent;
        });
      }
      if (matchStatus == 'passenger_pending') {
        await _handleCarpoolProposal(match);
      }
    }
    final newStatus = trip['status']?.toString();
    final driverName = trip['driver_name']?.toString() ?? '';
    final driverPhone = trip['driver_phone']?.toString() ?? '';
    final driverVehicle = trip['driver_vehicle']?.toString() ?? '';
    final driverPlate = trip['driver_plate']?.toString() ?? '';
    final driverUid = trip['driver_firebase_uid']?.toString();
    final fare = (trip['fare_amount_etb'] as num?)?.toDouble() ??
        (trip['fare_estimate_etb'] as num?)?.toDouble() ??
        actualFareAmount;

    if (newStatus != null && newStatus != status) {
      status = newStatus;
      if (newStatus == 'accepted') {
        displayTripDetailsContainer();
        tripStatusDisplay = strings.driverOnTheWay;
      } else if (newStatus == 'arrived') {
        tripStatusDisplay = strings.driverHasArrived;
      } else if (newStatus == 'started') {
        tripStatusDisplay = strings.tripInProgress;
      } else if (newStatus == 'cancelled') {
        tripStatusTimer?.cancel();
        driverLocationSubscription?.cancel();
        activeTripId = '';
        setState(() {
          tripContainerHeight = 0;
          requestContainerHeight = 0;
          stateOfApp = 'normal';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.tripCancelled)),
        );
        _isRefreshingTripStatus = false;
        return;
      }
    }

    if (driverName.isNotEmpty) nameDriver = driverName;
    if (driverPhone.isNotEmpty) phoneNumberDriver = driverPhone;
    if (driverVehicle.isNotEmpty || driverPlate.isNotEmpty) {
      carDetailsDriver = '$driverVehicle $driverPlate'.trim();
    }

    final lat = (trip['driver_latitude'] as num?)?.toDouble();
    final lng = (trip['driver_longitude'] as num?)?.toDouble();
    if (lat != null && lng != null) {
      final location = LatLng(lat, lng);
      driverLocation = location;
      final marker = Marker(
        markerId: const MarkerId('activeTripDriverMarker'),
        position: location,
        icon: carIconNearbyDriver ??
            BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueYellow,
            ),
        infoWindow: InfoWindow(title: nameDriver, snippet: carDetailsDriver),
      );
      markerSet = {
        ...markerSet.where(
          (item) => item.markerId.value != 'activeTripDriverMarker',
        ),
        marker,
      };
    }

    if (driverUid != null &&
        driverUid.isNotEmpty &&
        driverLocationSubscription == null) {
      driverLocationSubscription = FirebaseDatabase.instance
          .ref()
          .child('onlineDrivers')
          .child(driverUid)
          .onValue
          .listen((event) {
        final data = event.snapshot.value;
        if (data is! Map) return;
        final lat = double.tryParse(data['latitude']?.toString() ?? '');
        final lng = double.tryParse(data['longitude']?.toString() ?? '');
        if (lat == null || lng == null) return;
        final location = LatLng(lat, lng);
        driverLocation = location;
        final marker = Marker(
          markerId: const MarkerId('activeTripDriverMarker'),
          position: location,
          icon: carIconNearbyDriver ??
              BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueYellow,
              ),
          infoWindow: InfoWindow(title: nameDriver, snippet: carDetailsDriver),
        );
        if (!mounted) return;
        setState(() {
          markerSet = {
            ...markerSet.where(
              (item) => item.markerId.value != 'activeTripDriverMarker',
            ),
            marker,
          };
        });
        if (status == 'accepted' || status == 'arrived') {
          updateFromDriverCurrentLocationToPickUp(location);
        } else if (status == 'started') {
          updateFromDriverCurrentLocationToDropOffDestination(location);
        }
      }, onError: (Object error) {
        debugPrint('Driver location subscription failed: $error');
      });
    }

    if (newStatus == 'completed' && !completionDialogShown) {
      completionDialogShown = true;
      tripStatusTimer?.cancel();
      final paymentFare = await _resolveFareAdjustment(trip, fare);
      if (paymentFare == null) {
        if (mounted) completionDialogShown = false;
        _isRefreshingTripStatus = false;
        if (mounted && activeTripId.isNotEmpty) _watchTripStatus();
        return;
      }
      if (!mounted) {
        _isRefreshingTripStatus = false;
        return;
      }
      final result = paymentFare <= 0
          ? 'paid'
          : await showDialog<String>(
              context: context,
              barrierDismissible: false,
              builder: (_) => PaymentDialog(
                fareAmount: paymentFare.toStringAsFixed(2),
                paymentMethod: trip?['payment_method']?.toString() ?? 'cash',
                walletCreditApplied:
                    (trip?['wallet_credit_applied_etb'] as num?)?.toDouble() ??
                        0,
              ),
            );
      if (result == 'paid') {
        final payment = await ApiService.confirmTripPayment(
          activeTripId,
          trip['payment_method']?.toString() ?? 'cash',
        );
        if (payment['statusCode'] == 200) {
          _isRefreshingTripStatus = false;
          resetAppNow();
          return;
        }
        final body = payment['data'];
        final error = body is Map
            ? body['error']?.toString() ??
                strings.paymentConfirmationFailed
            : strings.paymentConfirmationFailed;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
        }
      } else {
        if (mounted) completionDialogShown = false;
      }
      _isRefreshingTripStatus = false;
      if (mounted && activeTripId.isNotEmpty) _watchTripStatus();
      return;
    }

    if (mounted) setState(() {});
    _isRefreshingTripStatus = false;
  }

  Future<double?> _resolveFareAdjustment(
    Map<String, dynamic> trip,
    double fallbackFare,
  ) async {
    final strings = AppLocalizations.of(context)!;
    final walletCredit =
        (trip['wallet_credit_applied_etb'] as num?)?.toDouble() ?? 0;
    if (trip['fare_adjustment_status'] != 'pending') {
      final payable = (trip['passenger_payable_etb'] as num?)?.toDouble();
      if (payable != null) return payable;
      final fullFare =
          (trip['fare_amount_etb'] as num?)?.toDouble() ?? fallbackFare;
      return (fullFare - walletCredit).clamp(0, double.infinity).toDouble();
    }

    final originalFare =
        (trip['fare_amount_etb'] as num?)?.toDouble() ?? fallbackFare;
    final proposedFare = (trip['proposed_fare_amount_etb'] as num?)?.toDouble();
    if (proposedFare == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.fareAdjustmentIncomplete)),
      );
      return null;
    }
    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => FareAdjustmentDialog(
        originalFare: originalFare,
        proposedFare: proposedFare,
        walletCreditApplied: walletCredit,
      ),
    );
    if (action == null || !mounted) return null;

    try {
      final response = await ApiService.confirmFareAdjustment(
        activeTripId,
        action,
      );
      if (response['statusCode'] != 200) {
        final data = response['data'];
        final message = data is Map
            ? data['error']?.toString() ??
                strings.fareAdjustmentCouldNotBeSaved
            : strings.fareAdjustmentCouldNotBeSaved;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
        return null;
      }
      final data = response['data'];
      final amount = data is Map ? data['fare_amount_etb'] : null;
      if (amount is! num) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(strings.updatedFareNotReturned)),
          );
        }
        return null;
      }
      return (amount.toDouble() - walletCredit)
          .clamp(0, double.infinity)
          .toDouble();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${strings.couldNotConfirmFareAdjustment} $error'),
          ),
        );
      }
      return null;
    }
  }

  displayTripDetailsContainer() {
    if (!mounted) return;
    setState(() {
      requestContainerHeight = 0;
      tripContainerHeight = 295;
      bottomMapPadding = 281;
    });
  }

  updateFromDriverCurrentLocationToPickUp(driverCurrentLocationLatLng) async {
    final strings = AppLocalizations.of(context)!;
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
            "${strings.driverIsComing} ${directionDetailsPickup.durationTextString}";
      });

      requestingDirectionDetailsInfo = false;
    }
  }

  updateFromDriverCurrentLocationToDropOffDestination(
      driverCurrentLocationLatLng) async {
    final strings = AppLocalizations.of(context)!;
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
            "${strings.dropOffLocationStatus} ${directionDetailsPickup.durationTextString}";
      });

      requestingDirectionDetailsInfo = false;
    }
  }

  CommonMethods commonMethods = CommonMethods();

  @override
  void dispose() {
    tripStatusTimer?.cancel();
    _onlineDriversPruneTimer?.cancel();
    driverLocationSubscription?.cancel();
    onlineDriversSubscription?.cancel();
    recipientPhoneController.dispose();
    packageNoteController.dispose();
    promoCodeController.dispose();
    bidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final appProvider = Provider.of<AppInfoClass>(context);
    String? userAddress = appProvider.pickUpLocation != null
        ? (appProvider.pickUpLocation!.placeName != null &&
                appProvider.pickUpLocation!.placeName!.length > 35
            ? "${appProvider.pickUpLocation!.placeName!.substring(0, 35)}..."
            : appProvider.pickUpLocation!.placeName)
        : strings.fetchingLocation;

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
                                  Text(
                                    strings.from,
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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    strings.to,
                                    style: TextStyle(
                                        fontSize: 14, color: Colors.white),
                                  ),
                                  Text(
                                    strings.whereTo,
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
                          child: Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                  ),
                                  child: Text(
                                    strings.selectDestination,
                                    style: TextStyle(color: Colors.black),
                                  ),
                                  onPressed: () async {
                                    var responseFromSearchPage =
                                        await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (c) =>
                                            const SearchDestinationPlace(),
                                      ),
                                    );

                                    if (responseFromSearchPage ==
                                        "placeSelected") {
                                      displayUserRideDetailsContainer();
                                    }
                                  },
                                ),
                              ),
                              IconButton(
                                tooltip: strings.favoriteLocations,
                                onPressed: _openFavoriteLocations,
                                icon: const Icon(
                                  Icons.bookmark_outline,
                                  color: Colors.white,
                                ),
                              ),
                            ],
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
                                      _carpoolOptIn = false;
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
                                      "${strings.deliveryPin}: $generatedDeliveryOtp",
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
                                  decoration: InputDecoration(
                                    isDense: true,
                                    hintText: strings.recipientPhoneHint,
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
                                  maxLength: 500,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 13),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    hintText: strings.itemNoteHint,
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
                                    : strings.locationUnavailable,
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
                                        appProvider
                                                .dropOffLocation!.placeName !=
                                            null)
                                    ? appProvider.dropOffLocation!.placeName
                                        .toString()
                                    : strings.locationUnavailable,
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    strings.totalDistance,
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    strings.estimatedTime,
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
                                          Text(
                                            strings.fareFee,
                                            style:
                                                TextStyle(color: Colors.white),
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
                                TextField(
                                  controller: promoCodeController,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    labelText: strings.promoCodeHint,
                                    isDense: true,
                                    prefixIcon: const Icon(
                                      Icons.discount_outlined,
                                      color: Colors.white70,
                                    ),
                                    filled: true,
                                    fillColor: Colors.black26,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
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
                                          Text(
                                            strings.paymentMethodLabel,
                                            style:
                                                TextStyle(color: Colors.white),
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
                                                selectedPaymentMethod =
                                                    newValue!;
                                              });
                                            },
                                            items: [
                                              DropdownMenuItem(
                                                value: 'Cash',
                                                child: Text(strings.cash),
                                              ),
                                              DropdownMenuItem(
                                                value: 'Telebirr',
                                                child: Text(strings.telebirr),
                                              ),
                                              DropdownMenuItem(
                                                value: 'CBE Birr',
                                                child: Text(strings.cbeBirr),
                                              ),
                                            ],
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
                                      Icons.schedule,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        scheduledFor == null
                                            ? strings.bookForNow
                                            : '${strings.scheduledFor}: ${MaterialLocalizations.of(context).formatMediumDate(scheduledFor!)} ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(scheduledFor!))}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _chooseScheduledTime,
                                      child: Text(
                                        scheduledFor == null
                                            ? strings.schedule
                                            : strings.change,
                                      ),
                                    ),
                                    if (scheduledFor != null)
                                      IconButton(
                                        onPressed: () {
                                          setState(() => scheduledFor = null);
                                        },
                                        icon: const Icon(
                                          Icons.close,
                                          color: Colors.white,
                                        ),
                                      ),
                                  ],
                                ),
                                if (!isDeliveryMode)
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    title: Text(
                                      strings.carpoolOptInTitle,
                                      style:
                                          const TextStyle(color: Colors.white),
                                    ),
                                    subtitle: Text(
                                      strings.carpoolOptInDescription,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                      ),
                                    ),
                                    value: _carpoolOptIn,
                                    activeColor: Colors.amber,
                                    onChanged: (value) => setState(
                                      () => _carpoolOptIn = value,
                                    ),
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
                                  child: Text(
                                    strings.findDriver,
                                    style: TextStyle(color: Colors.black),
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      stateOfApp = "requesting";
                                      displayRequestContainer();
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
                      Text(
                        strings.searchingDrivers,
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
                      if (_carpoolMatchStatus == 'passenger_pending' &&
                          _carpoolWaitingForOtherConsent) ...[
                        const SizedBox(height: 8),
                        Text(
                          strings.carpoolWaitingConsent,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      if (_carpoolMatchStatus == 'driver_pending') ...[
                        const SizedBox(height: 8),
                        Text(
                          strings.carpoolSearchingDriver,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      if (isDeliveryMode &&
                          generatedDeliveryOtp.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${strings.recipientPinLabel}: $generatedDeliveryOtp',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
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
                                Text(
                                  strings.call,
                                  style: const TextStyle(
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 36),
                                GestureDetector(
                                  onTap: activeTripId.isEmpty
                                      ? null
                                      : () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => TripChatPage(
                                                tripId: activeTripId,
                                              ),
                                            ),
                                          );
                                        },
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        height: 50,
                                        width: 50,
                                        decoration: BoxDecoration(
                                          borderRadius: const BorderRadius.all(
                                            Radius.circular(25),
                                          ),
                                          border: Border.all(
                                            width: 1,
                                            color: Colors.white,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.chat_bubble_outline,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 11),
                                      Text(
                                        strings.chatLabel,
                                        style: const TextStyle(
                                            color: Colors.white),
                                      ),
                                    ],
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
