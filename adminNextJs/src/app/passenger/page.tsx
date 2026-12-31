"use client";

import React, { useState, useEffect, useMemo } from "react";
import dynamic from "next/dynamic";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useAuth } from "@/context/AuthContext";
import { useLanguage } from "@/context/LanguageContext";
import LanguageSwitcher from "@/components/LanguageSwitcher";
import { ALL_LANDMARKS } from "@/lib/landmarks";
import {
  ApiError,
  djangoApi,
  type NearbyDriver,
  type RouteFareEstimate,
  type DjangoTrip,
} from "@/lib/djangoApi";
import { toDashboardTrip, type DashboardTrip } from "@/lib/tripAdapter";
import {
  Car,
  Package,
  ShieldCheck,
  Phone,
  CheckCircle2,
  X,
  LogOut,
  History,
  Layers,
  ArrowRight,
  KeyRound,
} from "lucide-react";

// Client-only Dynamic Leaflet Map
const PassengerMap = dynamic(() => import("@/components/PassengerMap"), {
  ssr: false,
  loading: () => (
    <div className="w-full h-full min-h-[450px] bg-zinc-950 flex flex-col items-center justify-center text-zinc-400 font-mono text-xs gap-3">
      <div className="w-8 h-8 border-3 border-[#FFC72C] border-t-transparent animate-spin"></div>
      <span>Loading Debre Markos Satellite Layer...</span>
    </div>
  ),
});

interface NearbyMapDriver {
  id: string;
  lat: number;
  lng: number;
  name: string;
  plate: string;
  isOnline: boolean;
}

export default function PassengerWebApp() {
  const router = useRouter();
  const { user, isLoading: isAuthLoading, logout } = useAuth();
  const { isAmharic } = useLanguage();

  const [activeTab, setActiveTab] = useState<"book" | "history">("book");
  const [isSatellite, setIsSatellite] = useState(true);

  // Service Mode: ride vs delivery
  const [serviceType, setServiceType] = useState<"ride" | "delivery">("ride");
  const [pickupId, setPickupId] = useState<string>("DM-K001");
  const [dropoffId, setDropoffId] = useState<string>("DM-E001");
  const [paymentMethod, setPaymentMethod] =
    useState<DjangoTrip["payment_method"]>("cash");

  // Delivery Specific States
  const [recipientPhone, setRecipientPhone] = useState<string>("");
  const [packageNote, setPackageNote] = useState<string>("");

  // Active Trip State
  const [activeTripId, setActiveTripId] = useState<string | null>(null);
  const [activeTrip, setActiveTrip] = useState<DashboardTrip | null>(null);
  const [isRequesting, setIsRequesting] = useState<boolean>(false);
  const [isCancelling, setIsCancelling] = useState(false);
  const [showRatingModal, setShowRatingModal] = useState<boolean>(false);
  const [tripError, setTripError] = useState<string | null>(null);
  const [feedbackError, setFeedbackError] = useState<string | null>(null);
  const [isSubmittingFeedback, setIsSubmittingFeedback] = useState(false);
  const [fareEstimate, setFareEstimate] = useState<RouteFareEstimate | null>(null);
  const [fareError, setFareError] = useState<string | null>(null);
  const [isLoadingFare, setIsLoadingFare] = useState(false);

  // Restore active trip from localStorage if exists
  useEffect(() => {
    const saved = localStorage.getItem("dm_active_passenger_trip");
    if (saved) setActiveTripId(saved);
  }, []);

  const updateActiveTripId = (id: string | null) => {
    setActiveTripId(id);
    if (id) {
      localStorage.setItem("dm_active_passenger_trip", id);
    } else {
      localStorage.removeItem("dm_active_passenger_trip");
    }
  };
  const [ratingStars, setRatingStars] = useState<number>(5);

  // History trips
  const [pastTrips, setPastTrips] = useState<DashboardTrip[]>([]);

  // Nearby active drivers from RTDB
  const [nearbyDrivers, setNearbyDrivers] = useState<NearbyMapDriver[]>([]);
  const [nearbyDriversError, setNearbyDriversError] = useState<string | null>(null);

  useEffect(() => {
    if (!isAuthLoading && (!user || user.role !== "passenger")) {
      router.replace("/");
    }
  }, [isAuthLoading, router, user]);

  // Lookup landmark objects
  const pickupLandmark = useMemo(
    () => ALL_LANDMARKS.find((l) => l.id === pickupId) || ALL_LANDMARKS[0],
    [pickupId]
  );
  const dropoffLandmark = useMemo(
    () => ALL_LANDMARKS.find((l) => l.id === dropoffId) || ALL_LANDMARKS[1],
    [dropoffId]
  );

  useEffect(() => {
    let active = true;
    setFareEstimate(null);
    setFareError(null);
    setIsLoadingFare(true);
    djangoApi
      .estimateRouteFare({
        pickup_latitude: pickupLandmark.latitude,
        pickup_longitude: pickupLandmark.longitude,
        dropoff_latitude: dropoffLandmark.latitude,
        dropoff_longitude: dropoffLandmark.longitude,
        is_delivery: serviceType === "delivery",
      })
      .then((estimate) => {
        if (active) setFareEstimate(estimate);
      })
      .catch((error: unknown) => {
        if (active) {
          setFareError(
            error instanceof Error ? error.message : "Could not estimate the fare.",
          );
        }
      })
      .finally(() => {
        if (active) setIsLoadingFare(false);
      });
    return () => {
      active = false;
    };
  }, [pickupLandmark, dropoffLandmark, serviceType]);

  // Poll recent approved-driver locations from Django.
  useEffect(() => {
    if (user?.role !== "passenger") return;
    let active = true;
    const loadNearbyDrivers = async () => {
      try {
        const drivers: NearbyDriver[] = await djangoApi.getNearbyDrivers();
        if (!active) return;
        setNearbyDrivers(
          drivers
            .filter(
              (driver) =>
                Number.isFinite(driver.latitude) &&
                Number.isFinite(driver.longitude),
            )
            .map((driver) => ({
              id: driver.id,
              lat: driver.latitude,
              lng: driver.longitude,
              name: driver.name,
              plate: driver.plate_number || "Vehicle not set",
              isOnline: true,
            })),
        );
        setNearbyDriversError(null);
      } catch (error) {
        if (!active) return;
        console.error("Could not load nearby drivers:", error);
        setNearbyDrivers([]);
        setNearbyDriversError(
          error instanceof Error ? error.message : "Could not load nearby driver locations.",
        );
      }
    };
    void loadNearbyDrivers();
    const interval = window.setInterval(() => void loadNearbyDrivers(), 15_000);
    return () => {
      active = false;
      window.clearInterval(interval);
    };
  }, [user?.role]);

  // Poll authenticated Django trip state while the passenger's trip is active.
  useEffect(() => {
    if (!activeTripId || user?.role !== "passenger") return;
    let active = true;
    const loadTrip = async () => {
      try {
        const trip = await djangoApi.getTrip(activeTripId);
        if (!active) return;
        const dashboardTrip = toDashboardTrip(trip);
        setActiveTrip(dashboardTrip);
        setTripError(null);
        if (trip.status === "completed") setShowRatingModal(true);
        if (trip.status === "cancelled") {
          updateActiveTripId(null);
          setActiveTrip(null);
          setTripError(null);
        }
      } catch (error) {
        if (!active) return;
        if (error instanceof ApiError && error.status === 404) {
          updateActiveTripId(null);
          setActiveTrip(null);
          setTripError("The saved trip is no longer available in your account.");
          return;
        }
        setTripError(error instanceof Error ? error.message : "Could not load trip status.");
      }
    };
    void loadTrip();
    const interval = window.setInterval(() => void loadTrip(), 5000);
    return () => {
      active = false;
      window.clearInterval(interval);
    };
  }, [activeTripId, user?.role]);

  useEffect(() => {
    if (user?.role !== "passenger") return;
    let active = true;
    const loadHistory = async () => {
      try {
        const trips = await djangoApi.getTripHistory();
        if (active) setPastTrips(trips.map(toDashboardTrip));
      } catch (error) {
        if (active) {
          console.error("Could not load passenger trip history:", error);
          setTripError(error instanceof Error ? error.message : "Could not load trip history.");
        }
      }
    };
    void loadHistory();
    const interval = window.setInterval(() => void loadHistory(), 30000);
    return () => {
      active = false;
      window.clearInterval(interval);
    };
  }, [user?.role, activeTripId]);

  // Request Bajaj Action
  const handleRequestTrip = async () => {
    if (serviceType === "delivery" && !recipientPhone.trim()) {
      setTripError("Enter the recipient's phone number before requesting delivery.");
      return;
    }
    setTripError(null);
    if (!fareEstimate) {
      setTripError(fareError || "Wait for the server fare estimate before booking.");
      return;
    }
    setIsRequesting(true);
    try {
      const { trip } = await djangoApi.requestTrip({
        trip_type: serviceType,
        pickup_landmark_name: `${pickupLandmark.name} (${pickupLandmark.kebele})`,
        dropoff_landmark_name: `${dropoffLandmark.name} (${dropoffLandmark.kebele})`,
        pickup_latitude: pickupLandmark.latitude,
        pickup_longitude: pickupLandmark.longitude,
        dropoff_latitude: dropoffLandmark.latitude,
        dropoff_longitude: dropoffLandmark.longitude,
        recipient_phone: serviceType === "delivery" ? recipientPhone : "",
        package_note: serviceType === "delivery" ? packageNote : "",
        payment_method: paymentMethod,
      });
      updateActiveTripId(trip.id);
      setActiveTrip(toDashboardTrip(trip));
      setTripError(null);
    } catch (error) {
      console.error("Trip request failed:", error);
      setTripError(error instanceof Error ? error.message : "Could not request a trip.");
    } finally {
      setIsRequesting(false);
    }
  };

  // Cancel Request Action
  const handleCancelTrip = async () => {
    if (!activeTripId || isCancelling) return;
    setIsCancelling(true);
    setTripError(null);
    try {
      await djangoApi.cancelTrip(activeTripId, "Passenger cancelled from web app.");
      updateActiveTripId(null);
      setActiveTrip(null);
      setTripError(null);
    } catch (error) {
      console.error("Trip cancellation failed:", error);
      setTripError(error instanceof Error ? error.message : "Could not cancel this trip.");
    } finally {
      setIsCancelling(false);
    }
  };

  const handleCompleteRating = async () => {
    if (!activeTripId || !activeTrip || isSubmittingFeedback) return;
    setFeedbackError(null);
    setIsSubmittingFeedback(true);
    try {
      if (activeTrip.paymentStatus !== "paid") {
        await djangoApi.confirmTripPayment(activeTripId, activeTrip.paymentMethod);
      }
      await djangoApi.rateTrip(activeTripId, ratingStars);
      const trips = await djangoApi.getTripHistory();
      setPastTrips(trips.map(toDashboardTrip));
      setShowRatingModal(false);
      updateActiveTripId(null);
      setActiveTrip(null);
      setTripError(null);
    } catch (error) {
      console.error("Payment confirmation or rating failed:", error);
      setFeedbackError(error instanceof Error ? error.message : "Could not submit payment confirmation and rating.");
    } finally {
      setIsSubmittingFeedback(false);
    }
  };

  return (
    <div className="h-screen bg-[#0A0A0A] text-white font-sans selection:bg-[#FFC72C] selection:text-black flex flex-col overflow-hidden">
      {/* Top Navigation Bar */}
      <header className="sticky top-0 z-40 bg-black border-b-4 border-black px-4 sm:px-6 py-3 flex items-center justify-between shadow-[4px_4px_0px_#FFC72C]">
        {/* Brand & Passenger Badge */}
        <div className="flex items-center gap-3">
          <Link
            href="/"
            className="w-10 h-10 bg-[#FFC72C] border-2 border-black flex items-center justify-center font-black text-xl text-black shadow-[2px_2px_0px_#000000]"
          >
            DM
          </Link>
          <div>
            <div className="flex items-center gap-2">
              <span className="font-black text-sm uppercase tracking-tight">
                {isAmharic ? "ደብረ ማርቆስ ተሳፋሪ" : "DM Passenger Web"}
              </span>
              <span className="bg-[#FFC72C] text-black border border-black font-mono font-black text-[10px] px-1.5 py-0.5 uppercase">
                {isAmharic ? "ተሳፋሪ አፕ" : "PASSENGER"}
              </span>
            </div>
            <p className="text-[11px] font-mono text-zinc-400">
              {user?.name || "Passenger"} • {user?.phone || "Phone not provided"}
            </p>
          </div>
        </div>

        {/* View Mode Switcher */}
        <div className="hidden md:flex items-center border-2 border-black bg-zinc-900 p-1 shadow-[2px_2px_0px_#FFFFFF]">
          <button
            onClick={() => setActiveTab("book")}
            className={`px-3 py-1.5 font-black text-xs uppercase tracking-wider flex items-center gap-1.5 transition-all ${
              activeTab === "book"
                ? "bg-[#FFC72C] text-black shadow-[1px_1px_0px_#FFFFFF]"
                : "text-zinc-400 hover:text-white"
            }`}
          >
            <Car className="w-3.5 h-3.5" />
            <span>{isAmharic ? "ባጃጅ ጥራ / ዕቃ ላክ" : "Book Ride / Parcel"}</span>
          </button>
          <button
            onClick={() => setActiveTab("history")}
            className={`px-3 py-1.5 font-black text-xs uppercase tracking-wider flex items-center gap-1.5 transition-all ${
              activeTab === "history"
                ? "bg-[#FFC72C] text-black shadow-[1px_1px_0px_#FFFFFF]"
                : "text-zinc-400 hover:text-white"
            }`}
          >
            <History className="w-3.5 h-3.5" />
            <span>{isAmharic ? "የጉዞ ታሪክ" : "Trip History"}</span>
          </button>
        </div>

        {/* Actions: Language + Logout */}
        <div className="flex items-center gap-3">
          <LanguageSwitcher variant="header" />
          <button
            onClick={logout}
            title="Sign out / ውጣ"
            className="p-2 border-2 border-black bg-red-600 text-white shadow-[2px_2px_0px_#FFFFFF] hover:bg-red-500 transition-all font-mono text-xs font-black flex items-center gap-1"
          >
            <LogOut className="w-3.5 h-3.5" />
            <span className="hidden sm:inline">{isAmharic ? "ውጣ" : "Exit"}</span>
          </button>
        </div>
      </header>

      {/* Main View Area */}
      <main className="flex-1 grid grid-cols-1 md:grid-cols-12 overflow-hidden relative">
        {/* Left Side: Map Viewport */}
        <div className="md:col-span-7 lg:col-span-8 h-full relative min-h-[350px]">
          <PassengerMap
            pickupLat={pickupLandmark.latitude}
            pickupLng={pickupLandmark.longitude}
            dropoffLat={dropoffLandmark.latitude}
            dropoffLng={dropoffLandmark.longitude}
            driverLat={activeTrip?.driverLocation?.latitude ? Number(activeTrip.driverLocation.latitude) : undefined}
            driverLng={activeTrip?.driverLocation?.longitude ? Number(activeTrip.driverLocation.longitude) : undefined}
            nearbyDrivers={nearbyDrivers}
            isSatellite={isSatellite}
          />

          {/* Map Controls Floating Badge */}
          <div className="absolute top-4 left-4 z-[400] flex flex-wrap gap-2 font-mono text-xs font-black">
            <button
              onClick={() => setIsSatellite(!isSatellite)}
              className="bg-black text-white px-3 py-1.5 border-2 border-black shadow-[3px_3px_0px_#FFC72C] flex items-center gap-1.5 uppercase hover:bg-zinc-900"
            >
              <Layers className="w-3.5 h-3.5 text-[#FFC72C]" />
              <span>{isSatellite ? "ESRI Satellite" : "OSM Streets"}</span>
            </button>

            <div className="bg-black text-[#10B981] px-3 py-1.5 border-2 border-black shadow-[3px_3px_0px_#000000] flex items-center gap-1.5 uppercase">
              <span className="w-2.5 h-2.5 bg-emerald-400 rounded-full animate-ping"></span>
              <span>{nearbyDrivers.length} {isAmharic ? "ባጃጆች በስራ ላይ" : "Bajajs Online"}</span>
            </div>
            {nearbyDriversError && (
              <p role="alert" className="max-w-xs border border-red-800 bg-red-950/90 px-3 py-1.5 text-xs text-red-200">
                {isAmharic ? "የአሽከርካሪ ቦታ አልተጫነም፦ " : "Driver locations unavailable: "}
                {nearbyDriversError}
              </p>
            )}
          </div>
        </div>

        {/* Right Side: Interactive Booking / Status Controller */}
        <div className="md:col-span-5 lg:col-span-4 h-full bg-zinc-950 border-t-4 md:border-t-0 md:border-l-4 border-black p-5 sm:p-6 overflow-y-auto space-y-5">
          {tripError && (
            <p role="alert" className="border border-red-800 bg-red-950/60 p-3 text-xs text-red-200">
              {tripError}
            </p>
          )}

          {/* Active Trip Tracker Card (When trip is ongoing) */}
          {activeTrip && activeTrip.status !== "canceled" && activeTrip.status !== "ended" ? (
            <div className="border-4 border-black bg-zinc-900 p-5 shadow-[6px_6px_0px_#FFC72C] space-y-4">
              <div className="flex items-center justify-between border-b-2 border-black pb-3">
                <span className="bg-[#FFC72C] text-black font-mono font-black text-[10px] px-2 py-0.5 uppercase border border-black">
                  {activeTrip.serviceType === "delivery" ? (isAmharic ? "ዕቃ ማድረስ" : "PARCEL DELIVERY") : (isAmharic ? "ሰው ማጓጓዣ" : "PASSENGER RIDE")}
                </span>
                <span className="font-mono text-xs font-black text-emerald-400 uppercase flex items-center gap-1.5">
                  <span className="w-2.5 h-2.5 bg-emerald-400 rounded-full animate-pulse"></span>
                  {activeTrip.status.toUpperCase()}
                </span>
              </div>

              {/* Status Header */}
              <div>
                <h3 className="text-xl font-black uppercase text-white tracking-tight">
                  {activeTrip.status === "new"
                    ? isAmharic ? "ባጃጅ በመፈለግ ላይ..." : "Searching for Nearby Bajaj..."
                    : activeTrip.status === "accepted"
                    ? isAmharic ? "አሽከርካሪው ተቀብሏል (ወደ መነሻ በመምጣት ላይ)" : "Driver Accepted & En Route"
                    : activeTrip.status === "arrived"
                    ? isAmharic ? "ባጃጁ መነሻ ቦታ ደርሷል!" : "Driver Arrived At Pickup!"
                    : isAmharic ? "ጉዞ በመካሄድ ላይ ነው..." : "Trip In Progress to Destination"}
                </h3>
                <p className="text-xs font-mono text-zinc-400 mt-1">
                  Trip ID: #{activeTrip.tripID.slice(-6)} • Fare: ETB {Number(activeTrip.fareAmount).toFixed(2)}
                </p>
              </div>

              {/* Delivery 4-Digit Security PIN Callout */}
              {activeTrip.serviceType === "delivery" && activeTrip.deliveryOtp && (
                <div className="p-3 border-2 border-black bg-emerald-950/80 text-emerald-300 font-mono text-xs space-y-1">
                  <div className="flex items-center justify-between font-black text-sm">
                    <span className="flex items-center gap-1.5">
                      <KeyRound className="w-4 h-4 text-emerald-400" />
                      {isAmharic ? "ባለ 4 አሃዝ ሚስጥር ቁጥር፦" : "4-Digit Delivery PIN:"}
                    </span>
                    <span className="text-xl font-mono font-black text-white bg-black px-2 py-0.5 border border-emerald-400">
                      {activeTrip.deliveryOtp}
                    </span>
                  </div>
                  <p className="text-[11px] opacity-80">
                    {isAmharic
                      ? "ይህን ቁጥር ለተቀባዩ ብቻ ይስጡ። አሽከርካሪው ቁጥሩን ሳያረጋግጥ ዕቃውን ማስረከብ አይችልም።"
                      : "Share this OTP with the recipient only. Driver must enter it to complete delivery."}
                  </p>
                </div>
              )}

              {/* Driver Details (If accepted) */}
              {activeTrip.driverName && (
                <div className="p-3 border-2 border-black bg-black space-y-2">
                  <div className="flex items-center justify-between">
                    <div>
                      <span className="font-black text-sm text-white block">{activeTrip.driverName}</span>
                      <span className="text-xs font-mono text-[#FFC72C]">{activeTrip.carDetails || "Bajaj RE 205 (Blue)"}</span>
                    </div>
                    {activeTrip.driverPhone && (
                      <a
                        href={`tel:${activeTrip.driverPhone}`}
                        className="p-2 border border-black bg-emerald-500 text-black font-black text-xs flex items-center gap-1 uppercase shadow-[2px_2px_0px_#FFFFFF]"
                      >
                        <Phone className="w-3.5 h-3.5" />
                        <span>Call</span>
                      </a>
                    )}
                  </div>
                </div>
              )}

              {/* Locations Breakdown */}
              <div className="space-y-2 font-mono text-xs border-t border-zinc-800 pt-3">
                <div className="flex items-start gap-2">
                  <span className="w-2.5 h-2.5 bg-emerald-400 rounded-full mt-1 shrink-0"></span>
                  <div>
                    <span className="text-zinc-400 block text-[10px] uppercase">{isAmharic ? "መነሻ ቦታ" : "Pickup Landmark"}</span>
                    <span className="font-bold text-white">{activeTrip.pickUpAddress}</span>
                  </div>
                </div>
                <div className="flex items-start gap-2">
                  <span className="w-2.5 h-2.5 bg-[#FFC72C] rounded-full mt-1 shrink-0"></span>
                  <div>
                    <span className="text-zinc-400 block text-[10px] uppercase">{isAmharic ? "መድረሻ ቦታ" : "Dropoff Destination"}</span>
                    <span className="font-bold text-white">{activeTrip.dropOffAddress}</span>
                  </div>
                </div>
              </div>

              {/* Cancel Request Button */}
              {activeTrip.status === "new" && (
                <button
                  onClick={handleCancelTrip}
                  disabled={isCancelling}
                  className="w-full py-2.5 border-2 border-black bg-red-600 text-white font-black text-xs uppercase shadow-[2px_2px_0px_#FFFFFF] hover:bg-red-500 transition-all"
                >
                  {isCancelling
                    ? isAmharic ? "በመሰረዝ ላይ..." : "Cancelling..."
                    : isAmharic ? "ጥሪውን ሰርዝ / Cancel Request" : "Cancel Bajaj Request"}
                </button>
              )}
            </div>
          ) : (
            /* Standard Booking Form */
            <div className="space-y-5">
              {/* Service Modality Switcher */}
              <div>
                <label className="block text-xs font-mono font-black uppercase text-zinc-400 mb-2">
                  {isAmharic ? "1. የአገልግሎት ዓይነት ይምረጡ" : "1. Select Transport Modality"}
                </label>
                <div className="grid grid-cols-2 gap-3">
                  <button
                    onClick={() => setServiceType("ride")}
                    className={`py-3 px-3 border-3 border-black font-black text-xs uppercase tracking-wider flex items-center justify-center gap-2 transition-all ${
                      serviceType === "ride"
                        ? "bg-[#FFC72C] text-black shadow-[3px_3px_0px_#FFFFFF] -translate-x-0.5 -translate-y-0.5"
                        : "bg-zinc-900 text-zinc-400 hover:text-white"
                    }`}
                  >
                    <Car className="w-4 h-4" />
                    <span>{isAmharic ? "ሰው ማጓጓዣ" : "Ride Hailing"}</span>
                  </button>

                  <button
                    onClick={() => setServiceType("delivery")}
                    className={`py-3 px-3 border-3 border-black font-black text-xs uppercase tracking-wider flex items-center justify-center gap-2 transition-all ${
                      serviceType === "delivery"
                        ? "bg-[#10B981] text-black shadow-[3px_3px_0px_#FFFFFF] -translate-x-0.5 -translate-y-0.5"
                        : "bg-zinc-900 text-zinc-400 hover:text-white"
                    }`}
                  >
                    <Package className="w-4 h-4" />
                    <span>{isAmharic ? "ዕቃ ማድረስ" : "Parcel Courier"}</span>
                  </button>
                </div>
              </div>

              {/* Pickup Landmark Selector */}
              <div>
                <label className="block text-xs font-mono font-black uppercase text-emerald-400 mb-1.5 flex items-center gap-1.5">
                  <span className="w-2.5 h-2.5 bg-emerald-400 rounded-full inline-block"></span>
                  {isAmharic ? "2. የመነሻ ቦታ ይምረጡ (Pickup Landmark)" : "2. Select Pickup Landmark"}
                </label>
                <select
                  value={pickupId}
                  onChange={(e) => setPickupId(e.target.value)}
                  className="w-full p-3 border-3 border-black bg-zinc-900 text-white font-mono text-xs shadow-[3px_3px_0px_#000000] focus:outline-none focus:bg-zinc-800"
                >
                  {ALL_LANDMARKS.map((lm) => (
                    <option key={lm.id} value={lm.id}>
                      {isAmharic ? lm.name_am : lm.name} — {lm.kebele}
                    </option>
                  ))}
                </select>
              </div>

              {/* Destination Landmark Selector */}
              <div>
                <label className="block text-xs font-mono font-black uppercase text-[#FFC72C] mb-1.5 flex items-center gap-1.5">
                  <span className="w-2.5 h-2.5 bg-[#60A5FA] rounded-full inline-block"></span>
                  {isAmharic ? "3. የመድረሻ ቦታ ይምረጡ (Destination)" : "3. Select Dropoff Destination"}
                </label>
                <select
                  value={dropoffId}
                  onChange={(e) => setDropoffId(e.target.value)}
                  className="w-full p-3 border-3 border-black bg-zinc-900 text-white font-mono text-xs shadow-[3px_3px_0px_#000000] focus:outline-none focus:bg-zinc-800"
                >
                  {ALL_LANDMARKS.map((lm) => (
                    <option key={lm.id} value={lm.id}>
                      {isAmharic ? lm.name_am : lm.name} — {lm.kebele}
                    </option>
                  ))}
                </select>
              </div>

              {/* Parcel Specific Inputs */}
              {serviceType === "delivery" && (
                <div className="p-4 border-3 border-black bg-zinc-900 shadow-[3px_3px_0px_#10B981] space-y-3">
                  <div className="flex items-center gap-1.5 text-xs font-mono font-black text-emerald-400 uppercase">
                    <ShieldCheck className="w-4 h-4" />
                    <span>{isAmharic ? "የጥቅል ዕቃ ደህንነት መረጃ" : "Parcel Security & PIN Handshake"}</span>
                  </div>

                  <div>
                    <label className="block font-mono text-[11px] uppercase mb-1 text-zinc-300">
                      {isAmharic ? "የተቀባይ ስልክ ቁጥር (Recipient Phone)" : "Recipient Phone Number"}
                    </label>
                    <input
                      type="tel"
                      required
                      placeholder="+251 9XX XXX XXX"
                      value={recipientPhone}
                      onChange={(e) => setRecipientPhone(e.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-black text-white font-mono text-xs focus:outline-none"
                    />
                  </div>

                  <div>
                    <label className="block font-mono text-[11px] uppercase mb-1 text-zinc-300">
                      {isAmharic ? "የዕቃው ማብራሪያ (Package Notes)" : "Package Description"}
                    </label>
                    <input
                      type="text"
                      placeholder={isAmharic ? "ለምሳሌ፡ ሰነድ፣ መድኃኒት፣ መለዋወጫ..." : "e.g., Medical supplies, documents"}
                      value={packageNote}
                      onChange={(e) => setPackageNote(e.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-black text-white font-mono text-xs focus:outline-none"
                    />
                  </div>

                  <div className="flex items-center justify-between p-2.5 bg-black border-2 border-emerald-500 font-mono text-xs">
                    <span className="text-zinc-300 font-bold">
                      {isAmharic ? "የማስረከቢያ ሚስጥር ቁጥር" : "Delivery PIN"}
                    </span>
                    <span className="text-xs font-bold text-emerald-300">
                      {isAmharic ? "ከጥሪ በኋላ ይታያል" : "Shown after booking"}
                    </span>
                  </div>
                </div>
              )}

              <div>
                <label className="mb-1.5 block text-xs font-mono font-black uppercase text-zinc-400">
                  {isAmharic ? "የክፍያ ዘዴ" : "Payment Method"}
                </label>
                <select
                  value={paymentMethod}
                  onChange={(event) =>
                    setPaymentMethod(event.target.value as DjangoTrip["payment_method"])
                  }
                  className="w-full border-2 border-black bg-zinc-900 p-3 font-mono text-xs text-white"
                >
                  <option value="cash">Cash</option>
                  <option value="telebirr">Telebirr (external; not verified)</option>
                  <option value="cbe_birr">CBE Birr (external; not verified)</option>
                </select>
              </div>

              {/* Server-calculated fare estimate */}
              <div className="border-3 border-black bg-[#FFC72C] text-black p-4 shadow-[5px_5px_0px_#000000] space-y-3">
                <div className="flex items-center justify-between border-b-2 border-black pb-2">
                  <span className="font-mono text-[10px] font-black uppercase text-zinc-900">
                    {isAmharic ? "የአገልጋይ ዋጋ ግምት" : "SERVER FARE ESTIMATE"}
                  </span>
                  <span className="font-mono text-[10px] bg-black text-white px-1.5 py-0.5">
                    {fareEstimate
                      ? `${fareEstimate.distance_km.toFixed(2)} KM • ~${fareEstimate.duration_minutes.toFixed(0)} MINS`
                      : isLoadingFare
                      ? "Calculating..."
                      : "Estimate unavailable"}
                  </span>
                </div>

                <div className="flex items-baseline justify-between">
                  <span className="font-mono text-xs uppercase tracking-wider text-zinc-900">
                    {isAmharic ? "የተገመተ ዋጋ፦" : "Estimated Fare:"}
                  </span>
                  <span className="text-3xl font-black tracking-tight">
                    {fareEstimate
                      ? `ETB ${Number(fareEstimate.fare_etb).toFixed(2)}`
                      : "ETB —"}
                  </span>
                </div>
                {fareError && (
                  <p role="alert" className="border-t border-amber-500 pt-2 text-xs font-bold">
                    {fareError}
                  </p>
                )}
              </div>

              {/* Request Bajaj Action Button */}
              <button
                onClick={handleRequestTrip}
                disabled={isRequesting || isLoadingFare || !fareEstimate}
                className="w-full py-4 bg-[#10B981] text-black font-black text-base uppercase tracking-wider border-3 border-black shadow-[5px_5px_0px_#FFFFFF] hover:bg-emerald-400 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all flex items-center justify-center gap-2"
              >
                <Car className="w-5 h-5" />
                <span>
                  {isRequesting
                    ? isAmharic ? "በመላክ ላይ..." : "Broadcasting..."
                    : isLoadingFare
                    ? isAmharic ? "ዋጋ በማስላት ላይ..." : "Calculating fare..."
                    : isAmharic ? "ባጃጅ ጥራ / REQUEST BAJAJ" : "REQUEST BAJAJ NOW"}
                </span>
                <ArrowRight className="w-5 h-5" />
              </button>
            </div>
          )}

          {/* Past Trips Mini-Feed */}
          <div className="border-t-2 border-zinc-800 pt-4">
            <span className="font-mono text-xs font-black uppercase text-[#FFC72C] block mb-3">
              {isAmharic ? "የቅርብ ጊዜ የጉዞ መዝገብ (Recent Orders)" : "Recent Travel Orders"}
            </span>
            <div className="space-y-2">
              {pastTrips.slice(0, 3).map((t) => (
                <div key={t.id} className="p-2.5 bg-black border-2 border-black font-mono text-xs space-y-1">
                  <div className="flex justify-between font-bold text-white">
                    <span>{t.serviceType === "delivery" ? "📦 Parcel" : "🛺 Ride"} • #{t.id.slice(-6)}</span>
                    <span className="text-emerald-400">ETB {Number(t.fareAmount).toFixed(2)}</span>
                  </div>
                  <p className="text-[11px] text-zinc-400 truncate">
                    {t.pickUpAddress} ➔ {t.dropOffAddress}
                  </p>
                </div>
              ))}
            </div>
          </div>
        </div>
      </main>

      {/* Trip Completed & Rating Settlement Modal */}
      {showRatingModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/85 backdrop-blur-sm animate-fade-in">
          <div className="relative w-full max-w-md border-4 border-black bg-black text-white p-6 shadow-[10px_10px_0px_#10B981] text-center space-y-5">
            <div className="w-14 h-14 bg-[#10B981] text-black border-3 border-black shadow-[3px_3px_0px_#FFFFFF] mx-auto flex items-center justify-center font-black">
              <CheckCircle2 className="w-8 h-8" />
            </div>

            <div>
              <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border border-black inline-block mb-1">
                {isAmharic ? "ጉዞ ተጠናቋል" : "TRIP COMPLETED"}
              </span>
              <h3 className="text-2xl font-black uppercase tracking-tight text-white">
                {isAmharic ? "የክፍያ ማረጋገጫ እና ደረጃ" : "Payment Confirmation & Rating"}
              </h3>
              <p className="text-zinc-400 text-xs mt-1">
                {isAmharic
                  ? "ጉዞዎ በተሳካ ሁኔታ ተጠናቋል። እባክዎ ለአሽከርካሪው ደረጃ ይስጡ።"
                  : "Thank you for riding with Debre Markos Meter Taxi."}
              </p>
            </div>

            <div className="p-4 border-2 border-black bg-zinc-900 font-mono space-y-2">
              <span className="text-xs uppercase text-zinc-400 block">
                {isAmharic ? "የጉዞ ክፍያ:" : "Trip Fare:"}
              </span>
              <div className="text-4xl font-black text-emerald-400">
                ETB {Number(activeTrip?.fareAmount || 0).toFixed(2)}
              </div>
              <span className="text-xs text-zinc-400 block">
                {isAmharic
                  ? "በዚህ ቁልፍ ሲጫኑ የክፍያ ማረጋገጫ ይመዘገባል። ውጫዊ ዝውውር አልተረጋገጠም።"
                  : "Tapping submit records your payment confirmation; external transfers are not verified."}
              </span>
            </div>

            {feedbackError && (
              <p role="alert" className="border border-red-800 bg-red-950/60 p-3 text-xs text-red-200">
                {feedbackError}
              </p>
            )}

            {/* Rating Stars */}
            <div className="flex justify-center gap-2">
              {[1, 2, 3, 4, 5].map((star) => (
                <button
                  key={star}
                  type="button"
                  onClick={() => setRatingStars(star)}
                  className="p-1 text-2xl transition-transform hover:scale-125"
                >
                  <span className={star <= ratingStars ? "text-amber-400" : "text-zinc-600"}>
                    ★
                  </span>
                </button>
              ))}
            </div>

            <button
              onClick={handleCompleteRating}
              disabled={isSubmittingFeedback}
              className="w-full py-3.5 bg-[#FFC72C] text-black font-black text-sm uppercase tracking-wider border-2 border-black shadow-[3px_3px_0px_#FFFFFF] hover:bg-amber-400 active:translate-x-0.5 active:translate-y-0.5 transition-all"
            >
              {isSubmittingFeedback
                ? (isAmharic ? "በመላክ ላይ..." : "Submitting...")
                : (isAmharic ? "ክፍያ አረጋግጥ፣ ደረጃ ስጥና ጨርስ" : "Confirm Payment, Rate & Finish")}
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
