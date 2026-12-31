import type { DjangoTrip } from "@/lib/djangoApi";

export interface DashboardTrip {
  id: string;
  tripID: string;
  status: "new" | "accepted" | "arrived" | "ontrip" | "ended" | "canceled";
  serviceType: "ride" | "delivery";
  fareAmount: string;
  distanceKm: string;
  travelTimeMins: string;
  pickUpAddress: string;
  dropOffAddress: string;
  pickUpLatLng: { latitude: number; longitude: number };
  dropOffLatLng: { latitude: number; longitude: number };
  userName: string;
  userPhone: string;
  driverName: string;
  driverPhone: string;
  carDetails: string;
  driverLocation: { latitude: number | null; longitude: number | null };
  deliveryOtp: string;
  recipientPhone: string;
  packageNote: string;
  paymentMethod: DjangoTrip["payment_method"];
  paymentStatus: DjangoTrip["payment_status"];
  createdAt: string;
}

const DASHBOARD_STATUSES: Record<DjangoTrip["status"], DashboardTrip["status"]> = {
  requested: "new",
  accepted: "accepted",
  arrived: "arrived",
  started: "ontrip",
  completed: "ended",
  cancelled: "canceled",
};

export function toDashboardTrip(trip: DjangoTrip): DashboardTrip {
  return {
    id: trip.id,
    tripID: trip.id,
    status: DASHBOARD_STATUSES[trip.status],
    serviceType: trip.trip_type,
    fareAmount: String(trip.fare_amount_etb),
    distanceKm: String(trip.distance_km),
    travelTimeMins: String(trip.estimated_duration_minutes),
    pickUpAddress: trip.pickup_landmark_name,
    dropOffAddress: trip.dropoff_landmark_name,
    pickUpLatLng: {
      latitude: trip.pickup_latitude,
      longitude: trip.pickup_longitude,
    },
    dropOffLatLng: {
      latitude: trip.dropoff_latitude,
      longitude: trip.dropoff_longitude,
    },
    userName: trip.passenger_name || "",
    userPhone: trip.status === "requested" ? "" : trip.passenger_phone || "",
    driverName: trip.driver_name || "",
    driverPhone: trip.driver_phone || "",
    carDetails: trip.driver_vehicle || "",
    driverLocation: {
      latitude: trip.driver_latitude ?? null,
      longitude: trip.driver_longitude ?? null,
    },
    deliveryOtp: trip.delivery_code || "",
    recipientPhone: trip.recipient_phone || "",
    packageNote: trip.package_note || "",
    paymentMethod: trip.payment_method,
    paymentStatus: trip.payment_status,
    createdAt: trip.created_at,
  };
}
