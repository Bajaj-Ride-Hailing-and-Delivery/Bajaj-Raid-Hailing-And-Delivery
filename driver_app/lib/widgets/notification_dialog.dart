import 'dart:async';

import 'package:flutter/material.dart';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../global/global.dart';
import '../l10n/app_localizations.dart';
import '../models/trip_details.dart';
import '../services/api_service.dart';
import '../services/landmark_service.dart';

class NotificationDialog extends StatefulWidget {
  static final Set<String> _activeTripRequestIds = {};

  final TripDetails? tripDetailsInfo;
  final String? fareAmount;
  final String? bidAmount;

  const NotificationDialog({
    super.key,
    this.tripDetailsInfo,
    this.fareAmount,
    this.bidAmount,
  });

  static bool claimTripRequest(String tripId) {
    return tripId.isNotEmpty && _activeTripRequestIds.add(tripId);
  }

  static void releaseTripRequest(String tripId) {
    _activeTripRequestIds.remove(tripId);
  }

  @override
  State<NotificationDialog> createState() => _NotificationDialogState();
}

class _NotificationDialogState extends State<NotificationDialog> {
  Timer? timer;
  bool _isAccepting = false;
  String? _errorMessage;

  void _startTimeoutTimer() {
    timer?.cancel();
    timer = Timer(const Duration(seconds: 40), () {
      _stopAlertSound();
      if (mounted) Navigator.of(context).pop(false);
    });
  }

  Future<void> _stopAlertSound() async {
    try {
      await audioPlayer.stop();
    } on Exception catch (error, stackTrace) {
      debugPrint('Could not stop trip request alert: $error\n$stackTrace');
    }
  }

  String _localizedPaymentMethod(String? value, AppLocalizations l10n) {
    switch (value?.toLowerCase()) {
      case 'cash':
        return l10n.cash;
      case 'telebirr':
        return l10n.telebirr;
      case 'cbe_birr':
        return l10n.cbeBirr;
      case 'wallet':
        return l10n.wallet;
      case null:
      case '':
        return l10n.cash;
      default:
        return value!;
    }
  }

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

  @override
  void initState() {
    super.initState();
    _startTimeoutTimer();
  }

  @override
  void dispose() {
    timer?.cancel();
    unawaited(_stopAlertSound());
    super.dispose();
  }

  Future<void> _acceptTrip() async {
    if (_isAccepting) return;
    final tripId = widget.tripDetailsInfo?.tripID;
    if (tripId == null) {
      setState(() {
        _errorMessage = AppLocalizations.of(context)!.tripIdMissing;
      });
      return;
    }

    timer?.cancel();
    setState(() {
      _isAccepting = true;
      _errorMessage = null;
    });

    final response = await ApiService.acceptTrip(tripId);
    if (!mounted) return;
    if (response['statusCode'] != 200) {
      final l10n = AppLocalizations.of(context)!;
      final data = response['data'];
      final message = data is Map
          ? data['error']?.toString() ?? l10n.tripUnavailable
          : l10n.tripUnavailable;
      setState(() {
        _isAccepting = false;
        _errorMessage = message;
      });
      _startTimeoutTimer();
      return;
    }

    final responseData = response['data'];
    final acceptedTrip = responseData is Map ? responseData['trip'] : null;
    if (acceptedTrip is Map) {
      final match = acceptedTrip['carpool_match'];
      final partnerTrip = match is Map ? match['partner_trip'] : null;
      if (partnerTrip is Map && widget.tripDetailsInfo != null) {
        widget.tripDetailsInfo!.carpoolPartnerTrip =
            Map<String, dynamic>.from(partnerTrip);
      }
    }

    timer?.cancel();
    unawaited(_stopAlertSound());
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final String fareAmount = widget.fareAmount ?? "N/A";
    final String bidAmount = widget.bidAmount == "null" ||
            widget.bidAmount == null ||
            widget.bidAmount!.trim().isEmpty
        ? l10n.noBid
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
                    ? "📦 ${l10n.deliveryRequest}"
                    : "🛺 ${l10n.passengerRide}",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            ),

            if (widget.tripDetailsInfo?.serviceType == "delivery")
              Padding(
                padding:
                    const EdgeInsets.only(left: 16.0, right: 16.0, top: 10.0),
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
                          "📦 ${l10n.item}: ${widget.tripDetailsInfo!.packageNote}",
                          style: TextStyle(
                              color: Colors.orange.shade900,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      if (widget.tripDetailsInfo?.recipientPhone != null &&
                          widget.tripDetailsInfo!.recipientPhone!.isNotEmpty)
                        Text(
                          "📞 ${l10n.recipient}: ${widget.tripDetailsInfo!.recipientPhone}",
                          style: TextStyle(
                              color: Colors.grey.shade800, fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 12.0),

            if (widget.tripDetailsInfo?.carpoolPartnerTrip != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.carpoolSharedRide,
                      style: TextStyle(
                        color: Colors.amber.shade900,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.carpoolOtherPickup}: ${widget.tripDetailsInfo!.carpoolPartnerTrip!['pickup_landmark_name'] ?? ''}',
                      style: const TextStyle(color: Colors.black87),
                    ),
                    Text(
                      '${l10n.carpoolOtherDropoff}: ${widget.tripDetailsInfo!.carpoolPartnerTrip!['dropoff_landmark_name'] ?? ''}',
                      style: const TextStyle(color: Colors.black87),
                    ),
                  ],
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
                          _getResolvedAddress(
                              widget.tripDetailsInfo?.pickupAddress,
                              widget.tripDetailsInfo?.pickUpLatLng),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                          style: const TextStyle(
                              color: Colors.black,
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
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
                          _getResolvedAddress(
                              widget.tripDetailsInfo?.dropOffAddress,
                              widget.tripDetailsInfo?.dropOffLatLng),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                          style: const TextStyle(
                              color: Colors.black,
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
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
                    "${l10n.estimatedFare}: ETB $fareAmount",
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "${l10n.bidAmount}: $bidAmount",
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${l10n.paymentMethod}: ${_localizedPaymentMethod(widget.tripDetailsInfo?.paymentMethod, l10n)}',
                    style: const TextStyle(fontSize: 16),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                      ),
                    ),
                  ],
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
                      onPressed: _isAccepting
                          ? null
                          : () {
                              timer?.cancel();
                              unawaited(_stopAlertSound());
                              Navigator.of(context).pop(false);
                            },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink),
                      child: Text(
                        l10n.decline,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isAccepting ? null : _acceptTrip,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green),
                      child: _isAccepting
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.pleaseWait,
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ],
                            )
                          : Text(
                              l10n.accept,
                              style: const TextStyle(color: Colors.white),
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
