"use client";

import React, { useState, useEffect, useMemo } from "react";
import dynamic from "next/dynamic";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useAuth } from "@/context/AuthContext";
import { useLanguage } from "@/context/LanguageContext";
import LanguageSwitcher from "@/components/LanguageSwitcher";
import {
  ALL_LANDMARKS,
  calculateDistanceKm,
  calculateCalibratedFare,
  LandmarkItem,
} from "@/lib/landmarks";
import { ref, push, set, onValue, update } from "firebase/database";
import { rtdb } from "@/lib/firebase";
import {
  Car,
  Package,
  MapPin,
  Clock,
  ShieldCheck,
  Phone,
  CheckCircle2,
  X,
  Star,
  Activity,
  LogOut,
  History,
  RotateCw,
  Search,
  Sparkles,
  Layers,
  ArrowRight,
  AlertTriangle,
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

export default function PassengerWebApp() {
  const router = useRouter();
  const { user, role, logout } = useAuth();
  const { isAmharic } = useLanguage();

  const [activeTab, setActiveTab] = useState<"book" | "history">("book");
  const [isSatellite, setIsSatellite] = useState(true);

  // Service Mode: ride vs delivery
  const [serviceType, setServiceType] = useState<"ride" | "delivery">("ride");

  // Selected Pickup & Dropoff IDs
  const [pickupId, setPickupId] = useState<string>("DM-K001"); // Piassa
  const [dropoffId, setDropoffId] = useState<string>("DM-E001"); // DMU Main Gate
  const [isNightRate, setIsNightRate] = useState<boolean>(false);

  // Delivery Specific States
  const [recipientPhone, setRecipientPhone] = useState<string>("");
  const [packageNote, setPackageNote] = useState<string>("");
  const [generatedPin, setGeneratedPin] = useState<string>("5824");

  // Search filter
  const [pickupSearch, setPickupSearch] = useState<string>("");
  const [dropoffSearch, setDropoffSearch] = useState<string>("");

  // Active Trip State
  const [activeTripId, setActiveTripId] = useState<string | null>(null);
  const [activeTrip, setActiveTrip] = useState<any | null>(null);
  const [isRequesting, setIsRequesting] = useState<boolean>(false);
  const [showRatingModal, setShowRatingModal] = useState<boolean>(false);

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
  const [pastTrips, setPastTrips] = useState<any[]>([]);

  // Nearby active drivers from RTDB
  const [nearbyDrivers, setNearbyDrivers] = useState<any[]>([]);

  // Generate 4-digit PIN when switching to delivery
  useEffect(() => {
    if (serviceType === "delivery" && !generatedPin) {
      setGeneratedPin(Math.floor(1000 + Math.random() * 9000).toString());
    }
  }, [serviceType, generatedPin]);

  // Lookup landmark objects
  const pickupLandmark = useMemo(
    () => ALL_LANDMARKS.find((l) => l.id === pickupId) || ALL_LANDMARKS[0],
    [pickupId]
  );
  const dropoffLandmark = useMemo(
    () => ALL_LANDMARKS.find((l) => l.id === dropoffId) || ALL_LANDMARKS[1],
    [dropoffId]
  );

  // Calculate Distance & Fare
  const distanceKm = useMemo(() => {
    return calculateDistanceKm(
      pickupLandmark.latitude,
      pickupLandmark.longitude,
      dropoffLandmark.latitude,
      dropoffLandmark.longitude
    );
  }, [pickupLandmark, dropoffLandmark]);

  const fareEstimate = useMemo(() => {
    return calculateCalibratedFare(distanceKm, serviceType, isNightRate);
  }, [distanceKm, serviceType, isNightRate]);

  // Listen to Nearby Online Drivers in RTDB
  useEffect(() => {
    const driversRef = ref(rtdb, "drivers");
    const unsubscribe = onValue(driversRef, (snap) => {
      const data = snap.val();
      if (!data) return;

      const driversList = Object.entries(data)
        .map(([id, d]: [string, any]) => {
          const lat = Number(d?.location?.latitude || d?.latitude || 10.3362);
          const lng = Number(d?.location?.longitude || d?.longitude || 37.7292);
          return {
            id,
            lat,
            lng,
            name: d?.name || "Active Bajaj",
            plate: d?.car_details?.carNumber || d?.vehicleInfo?.registrationPlateNumber || "3-AM",
            isOnline: d?.status === "online" || d?.isOnline === true,
          };
        })
        .filter((d) => d.isOnline);

      setNearbyDrivers(driversList);
    });

    return () => unsubscribe();
  }, []);

  // Listen to Active Trip in RTDB
  useEffect(() => {
    if (!activeTripId) return;

    const tripRef = ref(rtdb, `tripRequest/${activeTripId}`);
    const unsubscribe = onValue(tripRef, (snap) => {
      const data = snap.val();
      if (data) {
        setActiveTrip(data);
        if (data.status === "ended") {
          setShowRatingModal(true);
        }
      }
    });

    return () => unsubscribe();
  }, [activeTripId]);

  // Load Past Trips from RTDB
  useEffect(() => {
    const tripsRef = ref(rtdb, "tripRequest");
    const unsubscribe = onValue(tripsRef, (snap) => {
      const data = snap.val();
      if (!data) return;

      const list = Object.entries(data)
        .map(([id, t]: [string, any]) => ({ id, ...t }))
        .filter((t) => (user?.uid ? t.userID === user.uid : true))
        .reverse()
        .slice(0, 20);

      setPastTrips(list);
    });

    return () => unsubscribe();
  }, [user]);

  // Request Bajaj Action
  const handleRequestTrip = async () => {
    setIsRequesting(true);
    const newTripRef = push(ref(rtdb, "tripRequest"));
    const newTripId = newTripRef.key!;

    const pin = serviceType === "delivery" ? (generatedPin || String(Math.floor(1000 + Math.random() * 9000))) : "";

    const tripPayload = {
      tripID: newTripId,
      publishDateTime: new Date().toISOString(),
      userID: user?.uid || "guest_passenger",
      userName: user?.name || "Passenger (ተሳፋሪ)",
      userPhone: user?.phone || "+251911000000",
      serviceType,
      vehicleType: "Bajaj",
      status: "new",
      fareAmount: String(fareEstimate.totalFare),
      pickUpAddress: `${pickupLandmark.name} (${pickupLandmark.kebele})`,
      dropOffAddress: `${dropoffLandmark.name} (${dropoffLandmark.kebele})`,
      pickUpLatLng: {
        latitude: String(pickupLandmark.latitude),
        longitude: String(pickupLandmark.longitude),
      },
      dropOffLatLng: {
        latitude: String(dropoffLandmark.latitude),
        longitude: String(dropoffLandmark.longitude),
      },
      distanceKm: String(fareEstimate.distanceKm),
      travelTimeMins: String(fareEstimate.travelTimeMins),
      recipientPhone: serviceType === "delivery" ? recipientPhone : "",
      packageNote: serviceType === "delivery" ? packageNote : "",
      deliveryOtp: pin,
      driverId: "waiting",
      driverName: "",
      driverPhone: "",
      carDetails: "",
      driverLocation: {
        latitude: "",
        longitude: "",
      },
    };

    try {
      await set(newTripRef, tripPayload);
      updateActiveTripId(newTripId);
      setActiveTrip(tripPayload);
    } catch (e) {
      console.error("Trip request error:", e);
    } finally {
      setIsRequesting(false);
    }
  };

  // Cancel Request Action
  const handleCancelTrip = async () => {
    if (!activeTripId) return;
    try {
      await update(ref(rtdb, `tripRequest/${activeTripId}`), {
        status: "canceled",
      });
      updateActiveTripId(null);
      setActiveTrip(null);
    } catch (e) {
      console.error("Cancel error:", e);
    }
  };

  // Close rating & reset
  const handleCompleteRating = () => {
    setShowRatingModal(false);
    updateActiveTripId(null);
    setActiveTrip(null);
    setGeneratedPin(Math.floor(1000 + Math.random() * 9000).toString());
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
              {user?.name || "Kassahun M. (ተሳፋሪ)"} • {user?.phone || "+251 91 123 4567"}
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
          </div>
        </div>

        {/* Right Side: Interactive Booking / Status Controller */}
        <div className="md:col-span-5 lg:col-span-4 h-full bg-zinc-950 border-t-4 md:border-t-0 md:border-l-4 border-black p-5 sm:p-6 overflow-y-auto space-y-5">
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
                  Trip ID: #{activeTrip.tripID.slice(-6)} • Regulated Fare: ETB {activeTrip.fareAmount}.00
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
                  className="w-full py-2.5 border-2 border-black bg-red-600 text-white font-black text-xs uppercase shadow-[2px_2px_0px_#FFFFFF] hover:bg-red-500 transition-all"
                >
                  {isAmharic ? "ጥሪውን ሰርዝ / Cancel Request" : "Cancel Bajaj Request"}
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

                  {/* Generated PIN Badge */}
                  <div className="flex items-center justify-between p-2.5 bg-black border-2 border-emerald-500 font-mono text-xs">
                    <span className="text-zinc-300 font-bold">
                      {isAmharic ? "የደህንነት ሚስጥር ቁጥር፦" : "Generated 4-Digit PIN:"}
                    </span>
                    <span className="text-base font-black text-emerald-400 bg-zinc-900 px-2 py-0.5 border border-emerald-400">
                      {generatedPin}
                    </span>
                  </div>
                </div>
              )}

              {/* Night Surge Toggle */}
              <div className="flex items-center justify-between p-3 border-2 border-black bg-zinc-900 shadow-[2px_2px_0px_#000000]">
                <div className="flex items-center gap-2">
                  <Clock className="w-4 h-4 text-amber-400" />
                  <div>
                    <span className="font-bold text-xs block">
                      {isAmharic ? "የምሽት ሰዓት ታሪፍ (+25%)" : "Night Hours (+25%)"}
                    </span>
                    <span className="text-[10px] font-mono text-zinc-400">8:00 PM – 6:00 AM</span>
                  </div>
                </div>
                <button
                  type="button"
                  onClick={() => setIsNightRate(!isNightRate)}
                  className={`px-2.5 py-1 border border-black font-mono font-black text-[10px] uppercase transition-all ${
                    isNightRate
                      ? "bg-amber-400 text-black shadow-[1px_1px_0px_#FFFFFF]"
                      : "bg-zinc-800 text-zinc-400"
                  }`}
                >
                  {isNightRate ? "ON" : "OFF"}
                </button>
              </div>

              {/* Tariff Calibration Receipt Ticket */}
              <div className="border-3 border-black bg-[#FFC72C] text-black p-4 shadow-[5px_5px_0px_#000000] space-y-3">
                <div className="flex items-center justify-between border-b-2 border-black pb-2">
                  <span className="font-mono text-[10px] font-black uppercase text-zinc-900">
                    {isAmharic ? "ይፋዊ የማዘጋጃ ቤት ታሪፍ" : "MUNICIPAL TARIFF PRE-QUOTE"}
                  </span>
                  <span className="font-mono text-[10px] bg-black text-white px-1.5 py-0.5">
                    {fareEstimate.distanceKm} KM • ~{fareEstimate.travelTimeMins} MINS
                  </span>
                </div>

                <div className="flex items-baseline justify-between">
                  <span className="font-mono text-xs uppercase tracking-wider text-zinc-900">
                    {isAmharic ? "ጠቅላላ ሕጋዊ ዋጋ፦" : "Total Regulated Fare:"}
                  </span>
                  <span className="text-3xl font-black tracking-tight">
                    ETB {fareEstimate.totalFare}.00
                  </span>
                </div>

                <div className="space-y-1 font-mono text-[11px] opacity-90 border-t border-amber-400 pt-2">
                  <div className="flex justify-between">
                    <span>Base Fare:</span>
                    <span>ETB {fareEstimate.baseFare}.00</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Distance Fare:</span>
                    <span>ETB {fareEstimate.distanceFare}.00</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Duration Time Fare:</span>
                    <span>ETB {fareEstimate.timeFare}.00</span>
                  </div>
                  {isNightRate && (
                    <div className="flex justify-between text-amber-300 font-bold">
                      <span>Night Surge (25%):</span>
                      <span>+ETB {fareEstimate.nightSurcharge}</span>
                    </div>
                  )}
                </div>
              </div>

              {/* Request Bajaj Action Button */}
              <button
                onClick={handleRequestTrip}
                disabled={isRequesting}
                className="w-full py-4 bg-[#10B981] text-black font-black text-base uppercase tracking-wider border-3 border-black shadow-[5px_5px_0px_#FFFFFF] hover:bg-emerald-400 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all flex items-center justify-center gap-2"
              >
                <Car className="w-5 h-5" />
                <span>
                  {isRequesting
                    ? isAmharic ? "በመላክ ላይ..." : "Broadcasting..."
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
                    <span className="text-emerald-400">ETB {t.fareAmount}.00</span>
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
                {isAmharic ? "የክፍያ እና የአገልግሎት ማረጋገጫ" : "Settlement & Rating"}
              </h3>
              <p className="text-zinc-400 text-xs mt-1">
                {isAmharic
                  ? "ጉዞዎ በተሳካ ሁኔታ ተጠናቋል። እባክዎ ለአሽከርካሪው ደረጃ ይስጡ።"
                  : "Thank you for riding with Debre Markos Meter Taxi."}
              </p>
            </div>

            <div className="p-4 border-2 border-black bg-zinc-900 font-mono space-y-2">
              <span className="text-xs uppercase text-zinc-400 block">Total Fare Paid:</span>
              <div className="text-4xl font-black text-emerald-400">
                ETB {activeTrip?.fareAmount || "0"}.00
              </div>
              <span className="text-xs text-zinc-400 block">Settled via Cash / Telebirr</span>
            </div>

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
              className="w-full py-3.5 bg-[#FFC72C] text-black font-black text-sm uppercase tracking-wider border-2 border-black shadow-[3px_3px_0px_#FFFFFF] hover:bg-amber-400 active:translate-x-0.5 active:translate-y-0.5 transition-all"
            >
              {isAmharic ? "ጨርስ / አዲስ ጉዞ ጀምር" : "Submit & Book Next Trip"}
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
