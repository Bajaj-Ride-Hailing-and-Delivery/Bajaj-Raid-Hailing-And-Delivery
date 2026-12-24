import 'package:google_maps_flutter/google_maps_flutter.dart';

class TripDetails {
  String? tripID;

  LatLng? pickUpLatLng;
  String? pickupAddress;

  LatLng? dropOffLatLng;
  String? dropOffAddress;

  String? userName;
  String? userPhone;

  // Debre Markos Delivery & Logistics Support
  String? serviceType; // "ride" or "delivery"
  String? recipientPhone;
  String? packageNote;
  String? deliveryOtp;

  TripDetails({
    this.tripID,
    this.pickUpLatLng,
    this.pickupAddress,
    this.dropOffLatLng,
    this.dropOffAddress,
    this.userName,
    this.userPhone,
    this.serviceType = "ride",
    this.recipientPhone,
    this.packageNote,
    this.deliveryOtp,
  });
}
