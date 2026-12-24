import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../global/global.dart';
import '../methods/common_method.dart';
import '../models/trip_details.dart';
import '../pages/newTrip/new_trip_page.dart';
import '../services/landmark_service.dart';
import 'loading_dialog.dart';

class NotificationDialog extends StatefulWidget {
  final TripDetails? tripDetailsInfo;
  final String? fareAmount;
  final String? bidAmount;

  NotificationDialog({
    super.key,
    this.tripDetailsInfo,
    this.fareAmount,
    this.bidAmount,
  });

  @override
  State<NotificationDialog> createState() => _NotificationDialogState();
}

class _NotificationDialogState extends State<NotificationDialog> {
  String tripRequestStatus = "";
  CommonMethods cMethods = CommonMethods();
  late Timer timer;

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

  void _resetDriverToWaiting() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        FirebaseDatabase.instance
            .ref()
            .child("drivers")
            .child(user.uid)
            .child("newTripStatus")
            .set("waiting");
      }
    } catch (_) {}
  }

  cancelNotificationDialogAfter20Sec() {
    const oneTickPerSecond = Duration(seconds: 1);

    timer = Timer.periodic(oneTickPerSecond, (timer) {
      driverTripRequestTimeout = driverTripRequestTimeout - 1;

      if (tripRequestStatus == "accepted") {
        timer.cancel();
        driverTripRequestTimeout = 40;
        return;
      }

      if (driverTripRequestTimeout == 0) {
        timer.cancel();
        driverTripRequestTimeout = 40;
        audioPlayer.stop();
        _resetDriverToWaiting();

        if (mounted) {
          Navigator.pop(context);
        }
      }
    });
  }

  StreamSubscription<DatabaseEvent>? tripCancelledSubscription;

  @override
  void initState() {
    super.initState();
    cancelNotificationDialogAfter20Sec();
    try {
      tripCancelledSubscription = FirebaseDatabase.instance
          .ref()
          .child("drivers")
          .child(FirebaseAuth.instance.currentUser!.uid)
          .child("newTripStatus")
          .onValue
          .listen((event) {
        if (event.snapshot.value != null) {
          String val = event.snapshot.value.toString();
          if (val == "cancelled" || val == "timeout") {
            timer.cancel();
            audioPlayer.stop();
            tripCancelledSubscription?.cancel();
            _resetDriverToWaiting();
            if (mounted) {
              Navigator.pop(context);
            }
          }
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    timer.cancel(); // Cancel timer when widget is disposed
    tripCancelledSubscription?.cancel();
    try {
      audioPlayer.stop();
    } catch (_) {}
    if (tripRequestStatus != "accepted") {
      _resetDriverToWaiting();
    }
    super.dispose();
  }

  checkAvailabilityOfTripRequest(BuildContext context) async {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) => const LoadingDialog(
        messageText: 'Please wait...',
      ),
    );

    DatabaseReference driverTripStatusRef = FirebaseDatabase.instance
        .ref()
        .child("drivers")
        .child(FirebaseAuth.instance.currentUser!.uid)
        .child("newTripStatus");

    await driverTripStatusRef.once().then((snap) async {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        Navigator.pop(context); // Close notification dialog
      }

      String newTripStatusValue = snap.snapshot.value?.toString() ?? "";

      if (newTripStatusValue == widget.tripDetailsInfo?.tripID) {
        driverTripStatusRef.set("accepted");

        // Disable homepage location updates
        cMethods.turnOffLocationUpdatesForHomePage();

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (c) =>
                NewTripPage(newTripDetailsInfo: widget.tripDetailsInfo),
          ),
        );
      } else {
        _resetDriverToWaiting();
        String message = newTripStatusValue == "cancelled"
            ? "Trip Request has been Cancelled by user."
            : newTripStatusValue == "timeout"
                ? "Trip Request timed out."
                : "Trip Request removed. Not Found.";
        cMethods.displaySnackBar(message, context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Null safety and string handling
    final String fareAmount = widget.fareAmount ?? "N/A";
    final String bidAmount =
        widget.bidAmount == "null" || widget.bidAmount == null
            ? "No Bid"
            : "ETB ${widget.bidAmount}";

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      backgroundColor: Colors.white54,
      child: Container(
        margin: const EdgeInsets.all(5),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white54,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 15.0),

            Image.asset(
              "assets/images/taxi.png",
              width: 140,
            ),

            const SizedBox(height: 15.0),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: (widget.tripDetailsInfo?.serviceType == "delivery")
                    ? Colors.orange.shade800
                    : Colors.amber.shade800,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                (widget.tripDetailsInfo?.serviceType == "delivery")
                    ? "📦 DELIVERY REQUEST (ዕቃ ማድረስ)"
                    : "🛺 PASSENGER RIDE (ሰው ማጓጓዣ)",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            ),

            if (widget.tripDetailsInfo?.serviceType == "delivery")
              Padding(
                padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 10.0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.tripDetailsInfo?.packageNote != null &&
                          widget.tripDetailsInfo!.packageNote!.isNotEmpty)
                        Text(
                          "📦 Item: ${widget.tripDetailsInfo!.packageNote}",
                          style: TextStyle(
                              color: Colors.orange.shade900,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      if (widget.tripDetailsInfo?.recipientPhone != null &&
                          widget.tripDetailsInfo!.recipientPhone!.isNotEmpty)
                        Text(
                          "📞 Recipient: ${widget.tripDetailsInfo!.recipientPhone}",
                          style: TextStyle(
                              color: Colors.grey.shade800,
                              fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 12.0),

            const Divider(height: 1, color: Colors.black, thickness: 1),

            const SizedBox(height: 10.0),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.asset("assets/images/initial.png",
                          height: 16, width: 16),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Text(
                          _getResolvedAddress(widget.tripDetailsInfo?.pickupAddress, widget.tripDetailsInfo?.pickUpLatLng),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                          style: const TextStyle(
                              color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.asset("assets/images/final.png",
                          height: 16, width: 16),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Text(
                          _getResolvedAddress(widget.tripDetailsInfo?.dropOffAddress, widget.tripDetailsInfo?.dropOffLatLng),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                          style: const TextStyle(
                              color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15.0),
            // Fare and Bid Amount at the Start
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Actual Fare Amount: ETB $fareAmount",
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "Bidded Amount: $bidAmount",
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            const Divider(height: 1, color: Colors.black, thickness: 1),

            const SizedBox(height: 8),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        audioPlayer.stop();
                        _resetDriverToWaiting();
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink),
                      child: const Text(
                        "DECLINE",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        audioPlayer.stop();
                        setState(() {
                          tripRequestStatus = "accepted";
                        });
                        await checkAvailabilityOfTripRequest(context);
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green),
                      child: const Text(
                        "ACCEPT",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10.0),
          ],
        ),
      ),
    );
  }
}
