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
  String? paymentMethod;
  Map<String, dynamic>? carpoolPartnerTrip;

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
    this.paymentMethod,
    this.carpoolPartnerTrip,
  });

  factory TripDetails.fromApi(Map<String, dynamic> trip) {
    final match = trip['carpool_match'];
    final partnerTrip = match is Map ? match['partner_trip'] : null;
    return TripDetails(
      tripID: trip['id']?.toString(),
      pickUpLatLng: LatLng(
        (trip['pickup_latitude'] as num).toDouble(),
        (trip['pickup_longitude'] as num).toDouble(),
      ),
      pickupAddress: trip['pickup_landmark_name']?.toString(),
      dropOffLatLng: LatLng(
        (trip['dropoff_latitude'] as num).toDouble(),
        (trip['dropoff_longitude'] as num).toDouble(),
      ),
      dropOffAddress: trip['dropoff_landmark_name']?.toString(),
      userName: trip['passenger_name']?.toString(),
      userPhone: trip['passenger_phone']?.toString(),
      serviceType: trip['trip_type']?.toString() ?? 'ride',
      recipientPhone: trip['recipient_phone']?.toString(),
      packageNote: trip['package_note']?.toString(),
      deliveryOtp: trip['delivery_code']?.toString(),
      paymentMethod: trip['payment_method']?.toString() ?? 'cash',
      carpoolPartnerTrip:
          partnerTrip is Map ? Map<String, dynamic>.from(partnerTrip) : null,
    );
  }
}
