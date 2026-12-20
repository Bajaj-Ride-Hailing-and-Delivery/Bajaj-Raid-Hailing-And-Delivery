"use client";

import React, { useState, useEffect, useMemo, useRef } from "react";
import dynamic from "next/dynamic";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useAuth } from "@/context/AuthContext";
import { useLanguage } from "@/context/LanguageContext";
import LanguageSwitcher from "@/components/LanguageSwitcher";
import { ALL_LANDMARKS } from "@/lib/landmarks";
import { ref, set, update, onValue, remove } from "firebase/database";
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
  Check,
  Power,
  TrendingUp,
  Award,
  Zap,
} from "lucide-react";

// Safe string parser to prevent React Error #31
function safeString(val: any, fallback = ""): string {
  if (val === null || val === undefined) return fallback;
  if (typeof val === "string") return val.trim() || fallback;
  if (typeof val === "number" || typeof val === "boolean") return String(val);
  if (typeof val === "object") {
    return val.name || val.title || val.address || val.label || fallback;
  }
  return fallback;
}

function safeFare(val: any, fallback = "45"): string {
  if (val === null || val === undefined) return fallback;
  const num = parseFloat(String(val));
  return isNaN(num) ? fallback : num.toFixed(0);
}

// Client-only Dynamic Leaflet Map
const DriverMap = dynamic(() => import("@/components/DriverMap"), {
  ssr: false,
  loading: () => (
    <div className="w-full h-full min-h-[450px] bg-zinc-950 flex flex-col items-center justify-center text-zinc-400 font-mono text-xs gap-3">
      <div className="w-8 h-8 border-3 border-[#10B981] border-t-transparent animate-spin"></div>
      <span>Loading Debre Markos Fleet Telemetry...</span>
    </div>
  ),
});

export default function DriverWebApp() {
  const router = useRouter();
  const { user, logout } = useAuth();
  const { isAmharic } = useLanguage();

  const driverId = user?.uid || "DM_DRV_02";

  // Duty Status: Online vs Offline
  const [isOnline, setIsOnline] = useState<boolean>(true);
  const [isSatellite, setIsSatellite] = useState<boolean>(true);

  // Driver Location (Default: Piassa Core)
  const [driverLat, setDriverLat] = useState<number>(10.3362);
  const [driverLng, setDriverLng] = useState<number>(37.7292);

  // Blacklist of declined/expired trip IDs to prevent infinite popup loops
  const [declinedTripIds, setDeclinedTripIds] = useState<string[]>([]);

  // Incoming Trip Request Notification Modal
  const [incomingRequest, setIncomingRequest] = useState<any | null>(null);
  const [requestCountdown, setRequestCountdown] = useState<number>(20);

  // Active Accepted Trip
  const [activeTrip, setActiveTrip] = useState<any | null>(null);
  const [activeTripId, setActiveTripId] = useState<string | null>(null);

  // Restore active driver trip from localStorage on client load
  useEffect(() => {
    try {
      const saved = localStorage.getItem("dm_active_driver_trip");
      if (saved && saved.trim()) {
        setActiveTripId(saved.trim());
      }
    } catch (e) {
      // ignore
    }
  }, []);

  const updateActiveTripId = (id: string | null) => {
    setActiveTripId(id);
    try {
      if (id) {
        localStorage.setItem("dm_active_driver_trip", id);
      } else {
        localStorage.removeItem("dm_active_driver_trip");
      }
    } catch (e) {
      // ignore
    }
  };

  // Parcel OTP Validation Modal
  const [showOtpModal, setShowOtpModal] = useState<boolean>(false);
  const [enteredOtp, setEnteredOtp] = useState<string>("");
  const [otpError, setOtpError] = useState<string>("");

  // Payment Settlement Dialog
  const [showSettlementModal, setShowSettlementModal] = useState<boolean>(false);
  const [settledFare, setSettledFare] = useState<string>("0");

  // Driver Stats & Earnings
  const [earnings, setEarnings] = useState<number>(user?.earnings || 2120);
  const [completedTripsCount, setCompletedTripsCount] = useState<number>(14);

  // 1. Sync Driver Online Status in Firebase RTDB
  useEffect(() => {
    const driverRef = ref(rtdb, `drivers/${driverId}`);
    const onlineDriversRef = ref(rtdb, `onlineDrivers/${driverId}`);

    if (isOnline) {
      update(driverRef, {
        status: "online",
        isOnline: true,
        location: {
          latitude: driverLat,
          longitude: driverLng,
          heading: 0,
          updatedAt: Date.now(),
        },
      }).catch((e) => console.warn("Driver online sync err:", e));

      set(onlineDriversRef, {
        latitude: driverLat,
        longitude: driverLng,
        name: user?.name || "Abebe Worku (አበበ ወርቁ)",
        plate: user?.plateNumber || "3-12890 AM",
        type: "Bajaj",
      }).catch((e) => console.warn("OnlineDrivers set err:", e));
    } else {
      update(driverRef, {
        status: "offline",
        isOnline: false,
      }).catch((e) => console.warn("Driver offline sync err:", e));
      remove(onlineDriversRef).catch((e) => console.warn("Remove online driver err:", e));
    }
  }, [isOnline, driverLat, driverLng, driverId, user]);

  // 2. Listen for Incoming "new" Trips in RTDB (Filter out stale trips & declined IDs)
  useEffect(() => {
    if (!isOnline || activeTripId) return;

    const tripsRef = ref(rtdb, "tripRequest");
    const unsubscribe = onValue(
      tripsRef,
      (snap) => {
        const data = snap.val();
        if (!data) return;

        const now = Date.now();
        const unacceptedTrips = Object.entries(data)
          .map(([id, t]: [string, any]) => ({ id, ...t }))
          .filter((t) => {
            if (t.status !== "new") return false;
            if (declinedTripIds.includes(t.id)) return false;

            // Only consider recent trips (created in the last 30 minutes)
            if (t.publishDateTime) {
              const tripTimestamp = new Date(t.publishDateTime).getTime();
              if (!isNaN(tripTimestamp) && now - tripTimestamp > 30 * 60 * 1000) {
                return false;
              }
            }
            return true;
          });

        if (unacceptedTrips.length > 0) {
          const latest = unacceptedTrips[unacceptedTrips.length - 1];
          // Show popup if not currently viewing this request
          if (!incomingRequest || incomingRequest.id !== latest.id) {
            setIncomingRequest(latest);
            setRequestCountdown(20);
          }
        }
      },
      (error) => {
        console.warn("Trip request listener notice:", error);
      }
    );

    return () => unsubscribe();
  }, [isOnline, activeTripId, incomingRequest, declinedTripIds]);

  // Request Countdown Timer
  useEffect(() => {
    if (!incomingRequest) return;

    if (requestCountdown <= 0) {
      // Countdown expired: add to declined list to prevent infinite loop
      setDeclinedTripIds((prev) => (incomingRequest?.id ? [...prev, incomingRequest.id] : prev));
      setIncomingRequest(null);
      return;
    }

    const timer = setInterval(() => {
      setRequestCountdown((prev) => prev - 1);
    }, 1000);

    return () => clearInterval(timer);
  }, [incomingRequest, requestCountdown]);

  // 3. Listen to Active Trip in RTDB
  useEffect(() => {
    if (!activeTripId) return;

    const tripRef = ref(rtdb, `tripRequest/${activeTripId}`);
    const unsubscribe = onValue(
      tripRef,
      (snap) => {
        const data = snap.val();
        if (data) {
          if (data.status === "ended" || data.status === "canceled") {
            // Trip completed or canceled by passenger: reset driver state
            updateActiveTripId(null);
            setActiveTrip(null);
            return;
          }
          setActiveTrip(data);
        } else {
          // Trip deleted from database
          updateActiveTripId(null);
          setActiveTrip(null);
        }
      },
      (error) => {
        console.warn("Active trip listener notice:", error);
      }
    );

    return () => unsubscribe();
  }, [activeTripId]);

  // 4. Accept Incoming Trip
  const handleAcceptTrip = async () => {
    if (!incomingRequest) return;

    const tripId = incomingRequest.id;
    const updatePayload = {
      status: "accepted",
      driverId: driverId,
      driverName: user?.name || "Abebe Worku (አበበ ወርቁ)",
      driverPhone: user?.phone || "+251 91 144 5566",
      carDetails: user?.carDetails || "Bajaj RE 4-Stroke - 3-12890 AM - Forest Green",
      driverPhoto: "/images/taxi1.jpeg",
      driverLocation: {
        latitude: String(driverLat),
        longitude: String(driverLng),
        heading: 0,
      },
    };

    try {
      await update(ref(rtdb, `tripRequest/${tripId}`), updatePayload);
      updateActiveTripId(tripId);
      setActiveTrip({ ...incomingRequest, ...updatePayload });
      setIncomingRequest(null);
    } catch (e) {
      console.error("Accept error:", e);
      // Fallback local update if network lags
      updateActiveTripId(tripId);
      setActiveTrip({ ...incomingRequest, ...updatePayload });
      setIncomingRequest(null);
    }
  };

  // 5. Decline Incoming Trip
  const handleDeclineTrip = () => {
    if (incomingRequest?.id) {
      setDeclinedTripIds((prev) => [...prev, incomingRequest.id]);
    }
    setIncomingRequest(null);
  };

  // 6. State Machine: Arrived at Pickup
  const handleArrivedAtPickup = async () => {
    if (!activeTripId) return;
    try {
      await update(ref(rtdb, `tripRequest/${activeTripId}`), {
        status: "arrived",
      });
      setActiveTrip((prev: any) => (prev ? { ...prev, status: "arrived" } : prev));
    } catch (e) {
      console.error("Arrived error:", e);
      setActiveTrip((prev: any) => (prev ? { ...prev, status: "arrived" } : prev));
    }
  };

  // 7. State Machine: Start Trip (OnTrip)
  const handleStartTrip = async () => {
    if (!activeTripId) return;
    try {
      await update(ref(rtdb, `tripRequest/${activeTripId}`), {
        status: "ontrip",
      });
      setActiveTrip((prev: any) => (prev ? { ...prev, status: "ontrip" } : prev));
    } catch (e) {
      console.error("Start trip error:", e);
      setActiveTrip((prev: any) => (prev ? { ...prev, status: "ontrip" } : prev));
    }
  };

  // 8. State Machine: End Trip (Ride)
  const handleEndRideTrip = async () => {
    if (!activeTripId || !activeTrip) return;

    const fare = safeFare(activeTrip.fareAmount, "45");
    try {
      await update(ref(rtdb, `tripRequest/${activeTripId}`), {
        status: "ended",
      });

      const newTotal = earnings + Number(fare);
      setEarnings(newTotal);
      setCompletedTripsCount((prev) => prev + 1);

      update(ref(rtdb, `drivers/${driverId}`), {
        earnings: String(newTotal),
      }).catch((e) => console.warn("Earnings update err:", e));

      setSettledFare(fare);
      setShowSettlementModal(true);
      updateActiveTripId(null);
      setActiveTrip(null);
    } catch (e) {
      console.error("End ride error:", e);
      setSettledFare(fare);
      setShowSettlementModal(true);
      updateActiveTripId(null);
      setActiveTrip(null);
    }
  };

  // 9. State Machine: End Delivery (Requires 4-Digit PIN)
  const handleVerifyOtpAndEndDelivery = async () => {
    if (!activeTrip) return;
    setOtpError("");

    const correctOtp = safeString(activeTrip.deliveryOtp, "").trim();

    if (correctOtp && enteredOtp.trim() !== correctOtp) {
      setOtpError(
        isAmharic
          ? "የተሳሳተ ሚስጥር ቁጥር! ተቀባዩ በትክክል የሰጠዎትን 4 አሃዝ ቁጥር ያስገቡ።"
          : "Invalid PIN! The recipient must provide the exact 4-digit security code."
      );
      return;
    }

    const fare = safeFare(activeTrip.fareAmount, "60");
    try {
      if (activeTripId) {
        await update(ref(rtdb, `tripRequest/${activeTripId}`), {
          status: "ended",
        });
      }

      const newTotal = earnings + Number(fare);
      setEarnings(newTotal);
      setCompletedTripsCount((prev) => prev + 1);

      update(ref(rtdb, `drivers/${driverId}`), {
        earnings: String(newTotal),
      }).catch((e) => console.warn("Earnings update err:", e));

      setShowOtpModal(false);
      setEnteredOtp("");
      setSettledFare(fare);
      setShowSettlementModal(true);
      updateActiveTripId(null);
      setActiveTrip(null);
    } catch (e) {
      console.error("End delivery error:", e);
      setShowOtpModal(false);
      setSettledFare(fare);
      setShowSettlementModal(true);
      updateActiveTripId(null);
      setActiveTrip(null);
    }
  };

  // Quick Location Relocator (For Demo testing across Debre Markos)
  const handleRelocate = (landmark: typeof ALL_LANDMARKS[0]) => {
    setDriverLat(landmark.latitude);
    setDriverLng(landmark.longitude);

    if (isOnline) {
      const driverRef = ref(rtdb, `drivers/${driverId}/location`);
      const onlineDriversRef = ref(rtdb, `onlineDrivers/${driverId}`);
      update(driverRef, {
        latitude: landmark.latitude,
        longitude: landmark.longitude,
        updatedAt: Date.now(),
      }).catch((e) => console.warn("Relocate driver err:", e));
      update(onlineDriversRef, {
        latitude: landmark.latitude,
        longitude: landmark.longitude,
      }).catch((e) => console.warn("Relocate onlineDrivers err:", e));
    }
  };

  // 1-Click Simulated Trip Trigger (For Testing & Live Committee Demos)
  const handleTriggerSimulatedTrip = (type: "ride" | "delivery" = "ride") => {
    const pickup = ALL_LANDMARKS[0]; // Piassa
    const dropoff = ALL_LANDMARKS[8] || ALL_LANDMARKS[1]; // DMU Campus
    const simId = `sim_trip_${Date.now()}`;
    const simPayload = {
      id: simId,
      tripID: simId,
      status: "new",
      serviceType: type,
      userName: type === "delivery" ? "Meron Kassa (ላኪ)" : "Dawit Bekele (ተሳፋሪ)",
      userPhone: "+251 91 223 3445",
      pickUpAddress: `${pickup.name} (${pickup.kebele})`,
      pickUpLatLng: {
        latitude: String(pickup.latitude),
        longitude: String(pickup.longitude),
      },
      dropOffAddress: `${dropoff.name} (${dropoff.kebele})`,
      dropOffLatLng: {
        latitude: String(dropoff.latitude),
        longitude: String(dropoff.longitude),
      },
      fareAmount: type === "delivery" ? "75" : "55",
      distanceKm: "3.2",
      travelTimeMins: "11",
      deliveryOtp: "4892",
      recipientPhone: type === "delivery" ? "+251 92 334 4556" : "",
      packageNote: type === "delivery" ? "Important architectural blueprint folder" : "",
      publishDateTime: new Date().toISOString(),
    };

    setIncomingRequest(simPayload);
    setRequestCountdown(20);
  };

  return (
    <div className="h-screen bg-[#0A0A0A] text-white font-sans selection:bg-[#10B981] selection:text-black flex flex-col overflow-hidden">
      {/* Top Navigation Bar */}
      <header className="sticky top-0 z-40 bg-black border-b-4 border-black px-4 sm:px-6 py-3 flex items-center justify-between shadow-[4px_4px_0px_#10B981]">
        {/* Brand & Driver Badge */}
        <div className="flex items-center gap-3">
          <Link
            href="/"
            className="w-10 h-10 bg-[#10B981] text-black border-2 border-black flex items-center justify-center font-black text-xl shadow-[2px_2px_0px_#FFFFFF]"
          >
            🛺
          </Link>
          <div>
            <div className="flex items-center gap-2">
              <span className="font-black text-sm uppercase tracking-tight">
                {isAmharic ? "ደብረ ማርቆስ ባጃጅ ሜትር" : "DM Bajaj Meter"}
              </span>
              <span className="bg-[#10B981] text-black border border-black font-mono font-black text-[10px] px-1.5 py-0.5 uppercase">
                {isAmharic ? "አሽከርካሪ አፕ" : "DRIVER CONSOLE"}
              </span>
            </div>
            <p className="text-[11px] font-mono text-zinc-400">
              {safeString(user?.name, "Abebe Worku (አበበ ወርቁ)")} • {safeString(user?.plateNumber, "3-12890 AM")}
            </p>
          </div>
        </div>

        {/* Online Duty Status Switcher */}
        <div className="flex items-center gap-3">
          <button
            onClick={() => setIsOnline(!isOnline)}
            className={`px-4 py-2 border-3 border-black font-black text-xs uppercase tracking-wider flex items-center gap-2 transition-all ${
              isOnline
                ? "bg-[#10B981] text-black shadow-[3px_3px_0px_#FFFFFF]"
                : "bg-red-600 text-white shadow-[3px_3px_0px_#FFFFFF]"
            }`}
          >
            <Power className="w-4 h-4" />
            <span>
              {isOnline
                ? isAmharic
                  ? "በስራ ላይ (ONLINE)"
                  : "ONLINE (READY)"
                : isAmharic
                ? "እረፍት (OFFLINE)"
                : "OFFLINE"}
            </span>
          </button>

          <LanguageSwitcher variant="header" />

          <button
            onClick={logout}
            title="Sign out / ውጣ"
            className="p-2 border-2 border-black bg-zinc-800 text-white shadow-[2px_2px_0px_#FFFFFF] hover:bg-zinc-700 transition-all font-mono text-xs font-black"
          >
            <LogOut className="w-3.5 h-3.5" />
          </button>
        </div>
      </header>

      {/* Main View Area */}
      <main className="flex-1 grid grid-cols-1 md:grid-cols-12 overflow-hidden relative">
        {/* Left Side: Driver Map Viewport */}
        <div className="md:col-span-7 lg:col-span-8 h-full relative min-h-[350px]">
          <DriverMap
            driverLat={driverLat}
            driverLng={driverLng}
            pickupLat={
              activeTrip?.pickUpLatLng?.latitude
                ? Number(activeTrip.pickUpLatLng.latitude)
                : undefined
            }
            pickupLng={
              activeTrip?.pickUpLatLng?.longitude
                ? Number(activeTrip.pickUpLatLng.longitude)
                : undefined
            }
            dropoffLat={
              activeTrip?.dropOffLatLng?.latitude
                ? Number(activeTrip.dropOffLatLng.latitude)
                : undefined
            }
            dropoffLng={
              activeTrip?.dropOffLatLng?.longitude
                ? Number(activeTrip.dropOffLatLng.longitude)
                : undefined
            }
            tripStatus={activeTrip?.status}
            isSatellite={isSatellite}
          />

          {/* Map Controls Floating Badge */}
          <div className="absolute top-4 left-4 z-[400] flex flex-wrap gap-2 font-mono text-xs font-black">
            <button
              onClick={() => setIsSatellite(!isSatellite)}
              className="bg-black text-white px-3 py-1.5 border-2 border-black shadow-[3px_3px_0px_#10B981] flex items-center gap-1.5 uppercase hover:bg-zinc-900"
            >
              <Layers className="w-3.5 h-3.5 text-emerald-400" />
              <span>{isSatellite ? "ESRI Satellite" : "OSM Streets"}</span>
            </button>

            {/* Quick Relocator Dropdown */}
            <select
              onChange={(e) => {
                const lm = ALL_LANDMARKS.find((l) => l.id === e.target.value);
                if (lm) handleRelocate(lm);
              }}
              className="bg-black text-white px-3 py-1.5 border-2 border-black shadow-[3px_3px_0px_#000000] uppercase focus:outline-none"
            >
              <option value="">{isAmharic ? "📍 ቦታ ቀይር (Simulate)" : "📍 Relocate Bajaj"}</option>
              {ALL_LANDMARKS.slice(0, 10).map((lm) => (
                <option key={lm.id} value={lm.id}>
                  {lm.name} ({lm.kebele})
                </option>
              ))}
            </select>
          </div>
        </div>

        {/* Right Side: Driver Meter & Shift Command Console */}
        <div className="md:col-span-5 lg:col-span-4 h-full bg-zinc-950 border-t-4 md:border-t-0 md:border-l-4 border-black p-5 sm:p-6 overflow-y-auto space-y-5">
          {/* Shift Telemetry & Earnings Hub */}
          <div className="grid grid-cols-2 gap-3">
            <div className="border-3 border-black bg-black p-3.5 shadow-[4px_4px_0px_#10B981]">
              <span className="font-mono text-[10px] font-black uppercase text-zinc-400 block mb-1">
                {isAmharic ? "የዛሬ ገቢ (Today)" : "Today's Earnings"}
              </span>
              <span className="text-2xl font-black text-emerald-400 tracking-tight block">
                ETB {earnings}.00
              </span>
              <span className="text-[10px] font-mono text-zinc-500">Gross Calibrated</span>
            </div>

            <div className="border-3 border-black bg-black p-3.5 shadow-[4px_4px_0px_#FFC72C]">
              <span className="font-mono text-[10px] font-black uppercase text-zinc-400 block mb-1">
                {isAmharic ? "የተጠናቀቁ ጉዞዎች" : "Trips Finished"}
              </span>
              <span className="text-2xl font-black text-[#FFC72C] tracking-tight block">
                {completedTripsCount}
              </span>
              <span className="text-[10px] font-mono text-zinc-500">5.0 ★ Rating</span>
            </div>
          </div>

          {/* Active Trip State Machine Card */}
          {activeTrip && activeTrip.status !== "ended" && activeTrip.status !== "canceled" ? (
            <div className="border-4 border-black bg-zinc-900 p-5 shadow-[6px_6px_0px_#10B981] space-y-4">
              <div className="flex items-center justify-between border-b-2 border-black pb-2.5">
                <span className="bg-[#10B981] text-black font-mono font-black text-xs px-2 py-0.5 uppercase border border-black">
                  {activeTrip.serviceType === "delivery" ? "📦 PARCEL COURIER" : "🛺 PASSENGER RIDE"}
                </span>
                <span className="font-mono text-xs font-black text-amber-400 uppercase">
                  {safeString(activeTrip.status).toUpperCase()}
                </span>
              </div>

              {/* Trip Phase Header */}
              <div>
                <h3 className="text-xl font-black uppercase text-white tracking-tight">
                  {activeTrip.status === "accepted"
                    ? isAmharic
                      ? "ወደ መነሻ ቦታ በመጓዝ ላይ"
                      : "En Route to Pickup Landmark"
                    : activeTrip.status === "arrived"
                    ? isAmharic
                      ? "መነሻ ቦታ ደርሰዋል (ተሳፋሪ ይጠብቁ)"
                      : "Arrived at Pickup (Waiting)"
                    : isAmharic
                    ? "ጉዞ በመካሄድ ላይ (ወደ መድረሻ)"
                    : "On Trip to Dropoff Destination"}
                </h3>
                <p className="text-xs font-mono text-zinc-400 mt-1">
                  Fare Quote:{" "}
                  <span className="text-emerald-400 font-bold">
                    ETB {safeFare(activeTrip.fareAmount)}.00
                  </span>{" "}
                  • ~{safeString(activeTrip.travelTimeMins, "10")} mins
                </p>
              </div>

              {/* Passenger Info & Call */}
              <div className="p-3 border-2 border-black bg-black flex items-center justify-between">
                <div>
                  <span className="font-black text-sm text-white block">
                    {safeString(activeTrip.userName, "Passenger")}
                  </span>
                  <span className="text-xs font-mono text-zinc-400">
                    {safeString(activeTrip.userPhone, "+251 91 123 4567")}
                  </span>
                </div>
                <a
                  href={`tel:${safeString(activeTrip.userPhone, "+251911223344")}`}
                  className="px-3 py-1.5 border border-black bg-[#FFC72C] text-black font-black text-xs uppercase flex items-center gap-1 shadow-[2px_2px_0px_#FFFFFF]"
                >
                  <Phone className="w-3.5 h-3.5" />
                  <span>Call</span>
                </a>
              </div>

              {/* Locations Route Details */}
              <div className="space-y-2 font-mono text-xs border-t border-zinc-800 pt-3">
                <div className="flex items-start gap-2">
                  <span className="w-2.5 h-2.5 bg-emerald-400 rounded-full mt-1 shrink-0"></span>
                  <div>
                    <span className="text-zinc-500 block text-[10px] uppercase">
                      {isAmharic ? "መነሻ ቦታ" : "Pickup"}
                    </span>
                    <span className="font-bold text-white">
                      {safeString(activeTrip.pickUpAddress, "Pickup Landmark")}
                    </span>
                  </div>
                </div>
                <div className="flex items-start gap-2">
                  <span className="w-2.5 h-2.5 bg-[#FFC72C] rounded-full mt-1 shrink-0"></span>
                  <div>
                    <span className="text-zinc-500 block text-[10px] uppercase">
                      {isAmharic ? "መድረሻ ቦታ" : "Dropoff"}
                    </span>
                    <span className="font-bold text-white">
                      {safeString(activeTrip.dropOffAddress, "Dropoff Destination")}
                    </span>
                  </div>
                </div>
              </div>

              {/* Delivery Extra Details */}
              {activeTrip.serviceType === "delivery" && (
                <div className="p-3 border-2 border-black bg-emerald-950/60 text-emerald-300 font-mono text-xs space-y-1">
                  <div className="font-black text-[11px] uppercase flex items-center gap-1">
                    <ShieldCheck className="w-3.5 h-3.5" />
                    <span>{isAmharic ? "የጥቅል ዕቃ መረጃ" : "Parcel Delivery Details"}</span>
                  </div>
                  <p>Recipient: {safeString(activeTrip.recipientPhone, "Contact at dropoff")}</p>
                  {activeTrip.packageNote && (
                    <p className="italic text-zinc-400">Note: {safeString(activeTrip.packageNote)}</p>
                  )}
                </div>
              )}

              {/* Turn-by-Turn Action Buttons */}
              <div className="pt-2">
                {activeTrip.status === "accepted" && (
                  <button
                    onClick={handleArrivedAtPickup}
                    className="w-full py-3.5 bg-[#FFC72C] text-black font-black text-sm uppercase tracking-wider border-3 border-black shadow-[4px_4px_0px_#FFFFFF] hover:bg-amber-400 active:translate-x-0.5 active:translate-y-0.5 transition-all"
                  >
                    {isAmharic ? "መነሻ ቦታ ደርሻለሁ / ARRIVED AT PICKUP" : "ARRIVED AT PICKUP"}
                  </button>
                )}

                {activeTrip.status === "arrived" && (
                  <button
                    onClick={handleStartTrip}
                    className="w-full py-3.5 bg-[#10B981] text-black font-black text-sm uppercase tracking-wider border-3 border-black shadow-[4px_4px_0px_#FFFFFF] hover:bg-emerald-400 active:translate-x-0.5 active:translate-y-0.5 transition-all"
                  >
                    {isAmharic ? "ጉዞ ጀምር / START TRIP" : "START TRIP (ON TRIP)"}
                  </button>
                )}

                {activeTrip.status === "ontrip" && (
                  <>
                    {activeTrip.serviceType === "delivery" ? (
                      <button
                        onClick={() => setShowOtpModal(true)}
                        className="w-full py-3.5 bg-amber-400 text-black font-black text-sm uppercase tracking-wider border-3 border-black shadow-[4px_4px_0px_#FFFFFF] hover:bg-amber-300 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center justify-center gap-2"
                      >
                        <KeyRound className="w-5 h-5" />
                        <span>
                          {isAmharic
                            ? "ሚስጥር ቁጥር አረጋግጥና አጠናቅቅ"
                            : "VERIFY 4-DIGIT PIN & DELIVER"}
                        </span>
                      </button>
                    ) : (
                      <button
                        onClick={handleEndRideTrip}
                        className="w-full py-3.5 bg-red-600 text-white font-black text-sm uppercase tracking-wider border-3 border-black shadow-[4px_4px_0px_#FFFFFF] hover:bg-red-500 active:translate-x-0.5 active:translate-y-0.5 transition-all"
                      >
                        {isAmharic
                          ? "ጉዞ አጠናቅቅና ክፍያ ተቀበል / END TRIP"
                          : "END TRIP & COLLECT FARE"}
                      </button>
                    )}
                  </>
                )}
              </div>
            </div>
          ) : (
            /* Standby State: Listening Radar & 1-Click Simulation Toolbar */
            <div className="border-4 border-black bg-zinc-900 p-6 shadow-[6px_6px_0px_#000000] text-center space-y-4">
              <div className="relative w-16 h-16 mx-auto flex items-center justify-center">
                <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-60"></span>
                <div className="relative w-12 h-12 bg-black border-2 border-emerald-400 rounded-full flex items-center justify-center text-xl">
                  🛺
                </div>
              </div>

              <div>
                <h3 className="text-lg font-black uppercase text-white tracking-tight">
                  {isOnline
                    ? isAmharic
                      ? "የጥሪ ጥበቃ ላይ ነዎት..."
                      : "Listening for Nearby Requests..."
                    : isAmharic
                    ? "በእረፍት ላይ ነዎት"
                    : "You Are Currently Offline"}
                </h3>
                <p className="text-xs font-mono text-zinc-400 mt-1">
                  {isOnline
                    ? isAmharic
                      ? "በደብረ ማርቆስ የሚላኩ የሰው ማጓጓዣ እና የዕቃ ጥሪዎች እዚህ ይደርስዎታል"
                      : "Waiting for ride hailing and parcel dispatches in Debre Markos"
                    : isAmharic
                    ? "ጥሪዎችን ለመቀበል ከላይ ያለውን አረንጓዴ ቁልፍ ያብሩ"
                    : "Switch duty status to Online to accept requests"}
                </p>
              </div>

              {/* 1-Click Demonstration Actions */}
              <div className="pt-2 border-t border-zinc-800 space-y-2">
                <span className="font-mono text-[10px] font-black uppercase text-zinc-500 block">
                  {isAmharic ? "ፈጣን የሙከራ ጥሪዎች (Demo Triggers)" : "Live Committee Demo Triggers"}
                </span>
                <div className="grid grid-cols-2 gap-2">
                  <button
                    onClick={() => handleTriggerSimulatedTrip("ride")}
                    className="p-2 border-2 border-black bg-emerald-600 hover:bg-emerald-500 text-black font-black text-[11px] uppercase shadow-[2px_2px_0px_#FFFFFF] flex items-center justify-center gap-1 active:translate-x-0.5 active:translate-y-0.5 transition-all"
                  >
                    <Zap className="w-3.5 h-3.5" />
                    <span>{isAmharic ? "የሰው ጉዞ ጥራ" : "Test Ride"}</span>
                  </button>
                  <button
                    onClick={() => handleTriggerSimulatedTrip("delivery")}
                    className="p-2 border-2 border-black bg-amber-400 hover:bg-amber-300 text-black font-black text-[11px] uppercase shadow-[2px_2px_0px_#FFFFFF] flex items-center justify-center gap-1 active:translate-x-0.5 active:translate-y-0.5 transition-all"
                  >
                    <Package className="w-3.5 h-3.5" />
                    <span>{isAmharic ? "የእቃ ጥሪ" : "Test Parcel"}</span>
                  </button>
                </div>
              </div>

              {/* Vetted Municipal Badge */}
              <div className="p-3 border-2 border-black bg-black font-mono text-xs text-left space-y-1">
                <div className="flex items-center gap-1.5 text-emerald-400 font-bold">
                  <ShieldCheck className="w-4 h-4" />
                  <span>
                    {isAmharic
                      ? "የማዘጋጃ ቤት የተረጋገጠ አሽከርካሪ"
                      : "Municipal Certified Bajaj Operator"}
                  </span>
                </div>
                <p className="text-[11px] text-zinc-400">
                  Kebele ID Verified • Libre #3-12890 AM • Realtime GeoFire Telemetry Active
                </p>
              </div>
            </div>
          )}

          {/* Shift Details Feed */}
          <div className="border-t-2 border-zinc-800 pt-4 space-y-2">
            <span className="font-mono text-xs font-black uppercase text-[#10B981] block">
              {isAmharic ? "የዛሬ የተጠናቀቁ ጉዞዎች (Shift Feed)" : "Today's Shift Log"}
            </span>
            <div className="space-y-2 font-mono text-xs">
              <div className="p-2.5 bg-black border-2 border-black flex justify-between items-center">
                <div>
                  <span className="font-bold text-white block">Piassa ➔ DMU Gate</span>
                  <span className="text-[10px] text-zinc-500">14:20 • Passenger Ride</span>
                </div>
                <span className="text-emerald-400 font-bold">+ETB 45.00</span>
              </div>
              <div className="p-2.5 bg-black border-2 border-black flex justify-between items-center">
                <div>
                  <span className="font-bold text-white block">Gojjam Ber ➔ Hospital</span>
                  <span className="text-[10px] text-zinc-500">13:05 • Parcel Handshake</span>
                </div>
                <span className="text-emerald-400 font-bold">+ETB 60.00</span>
              </div>
            </div>
          </div>
        </div>
      </main>

      {/* Incoming Request Neo-Brutalist Modal Alert */}
      {incomingRequest && !activeTripId && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/85 backdrop-blur-sm animate-fade-in">
          <div className="relative w-full max-w-md border-4 border-black bg-black text-white p-6 shadow-[10px_10px_0px_#10B981] space-y-5 animate-bounce-subtle">
            {/* Header with Countdown */}
            <div className="flex items-center justify-between border-b-2 border-black pb-3">
              <span className="bg-[#10B981] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border border-black">
                {incomingRequest.serviceType === "delivery"
                  ? "📦 NEW PARCEL DISPATCH"
                  : "🛺 NEW RIDE REQUEST"}
              </span>
              <span className="font-mono text-xs font-black text-amber-400 bg-zinc-900 px-2 py-0.5 border border-black">
                ⏱ {requestCountdown}s
              </span>
            </div>

            {/* Fare Big Display */}
            <div className="bg-zinc-900 border-2 border-black p-4 text-center">
              <span className="font-mono text-[10px] uppercase text-zinc-400 block">
                Municipal Calibrated Fare
              </span>
              <div className="text-4xl font-black text-emerald-400 my-1">
                ETB {safeFare(incomingRequest.fareAmount)}.00
              </div>
              <span className="font-mono text-xs text-zinc-300">
                ~{safeString(incomingRequest.distanceKm, "3.2")} km •{" "}
                {safeString(incomingRequest.travelTimeMins, "12")} mins
              </span>
            </div>

            {/* Passenger & Routing Details */}
            <div className="space-y-2.5 font-mono text-xs">
              <div className="flex justify-between border-b border-zinc-800 pb-1.5">
                <span className="text-zinc-400">Passenger:</span>
                <span className="font-bold text-white">
                  {safeString(incomingRequest.userName, "Passenger")}
                </span>
              </div>
              <div className="flex justify-between border-b border-zinc-800 pb-1.5">
                <span className="text-zinc-400">Pickup:</span>
                <span className="font-bold text-white text-right max-w-[240px] truncate">
                  {safeString(incomingRequest.pickUpAddress, "Pickup Location")}
                </span>
              </div>
              <div className="flex justify-between border-b border-zinc-800 pb-1.5">
                <span className="text-zinc-400">Dropoff:</span>
                <span className="font-bold text-white text-right max-w-[240px] truncate">
                  {safeString(incomingRequest.dropOffAddress, "Dropoff Destination")}
                </span>
              </div>
              {incomingRequest.serviceType === "delivery" && (
                <div className="p-2 border border-emerald-500 bg-emerald-950/60 text-emerald-300 text-[11px]">
                  🔒 4-Digit Recipient Handshake Protected
                </div>
              )}
            </div>

            {/* Accept / Decline Action Buttons */}
            <div className="grid grid-cols-2 gap-3 pt-2">
              <button
                onClick={handleDeclineTrip}
                className="py-3 border-2 border-black bg-zinc-800 text-white font-black text-xs uppercase shadow-[2px_2px_0px_#FFFFFF] hover:bg-zinc-700 transition-all"
              >
                {isAmharic ? "እለፍ (DECLINE)" : "DECLINE"}
              </button>

              <button
                onClick={handleAcceptTrip}
                className="py-3 border-2 border-black bg-[#10B981] text-black font-black text-xs uppercase shadow-[2px_2px_0px_#FFFFFF] hover:bg-emerald-400 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center justify-center gap-1.5"
              >
                <Check className="w-4 h-4" />
                <span>{isAmharic ? "ተቀበል (ACCEPT)" : "ACCEPT TRIP"}</span>
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Parcel 4-Digit Security PIN Verification Modal */}
      {showOtpModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/85 backdrop-blur-sm animate-fade-in">
          <div className="relative w-full max-w-md border-4 border-black bg-black text-white p-6 shadow-[10px_10px_0px_#F59E0B] space-y-4">
            <button
              onClick={() => setShowOtpModal(false)}
              className="absolute top-4 right-4 p-1 border-2 border-black bg-zinc-800 text-white"
            >
              <X className="w-4 h-4" />
            </button>

            <div className="text-center">
              <div className="w-12 h-12 bg-amber-400 text-black border-2 border-black mx-auto flex items-center justify-center font-black mb-2">
                <KeyRound className="w-6 h-6" />
              </div>
              <h3 className="text-xl font-black uppercase text-white tracking-tight">
                {isAmharic ? "የጥቅል ርክክብ ሚስጥር ቁጥር" : "Recipient Security PIN"}
              </h3>
              <p className="text-zinc-400 text-xs mt-1">
                {isAmharic
                  ? "እቃውን ለተቀባዩ ከማስረከብዎ በፊት ተቀባዩ የሰጠዎትን ባለ 4 አሃዝ ሚስጥር ቁጥር ያስገቡ።"
                  : "Ask the recipient for the 4-digit security code to unlock parcel delivery."}
              </p>
            </div>

            {otpError && (
              <div className="p-2.5 bg-red-600 border border-black font-mono text-white text-xs">
                {otpError}
              </div>
            )}

            <div>
              <label className="block font-mono text-xs uppercase text-zinc-300 mb-1 text-center">
                {isAmharic ? "ባለ 4 አሃዝ ሚስጥር ቁጥር" : "Enter 4-Digit OTP"}
              </label>
              <input
                type="text"
                maxLength={4}
                required
                placeholder="••••"
                value={enteredOtp}
                onChange={(e) => setEnteredOtp(e.target.value)}
                className="w-full text-center tracking-widest text-3xl font-mono font-black p-3 border-3 border-black bg-zinc-900 text-emerald-400 focus:outline-none"
              />
            </div>

            <button
              onClick={handleVerifyOtpAndEndDelivery}
              className="w-full py-3.5 bg-[#10B981] text-black font-black text-sm uppercase tracking-wider border-2 border-black shadow-[3px_3px_0px_#FFFFFF] hover:bg-emerald-400 transition-all"
            >
              {isAmharic ? "አረጋግጥና አስረክብ / VERIFY & DELIVER" : "VERIFY & DELIVER PARCEL"}
            </button>
          </div>
        </div>
      )}

      {/* Fare Settlement Modal */}
      {showSettlementModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/85 backdrop-blur-sm animate-fade-in">
          <div className="relative w-full max-w-md border-4 border-black bg-black text-white p-6 shadow-[10px_10px_0px_#10B981] text-center space-y-4">
            <div className="w-14 h-14 bg-[#10B981] text-black border-3 border-black shadow-[3px_3px_0px_#FFFFFF] mx-auto flex items-center justify-center font-black">
              <CheckCircle2 className="w-8 h-8" />
            </div>

            <div>
              <h3 className="text-2xl font-black uppercase tracking-tight text-white">
                {isAmharic ? "ክፍያ ተሰብስቧል!" : "Fare Collected!"}
              </h3>
              <p className="text-zinc-400 text-xs mt-1">
                {isAmharic
                  ? "ጉዞው በተሳካ ሁኔታ ተጠናቋል። ገቢዎ ወደ ሂሳብዎ ተጨምሯል።"
                  : "Trip marked completed and added to your daily earnings."}
              </p>
            </div>

            <div className="p-4 border-2 border-black bg-zinc-900 font-mono space-y-1">
              <span className="text-xs uppercase text-zinc-400">Earnings Credited:</span>
              <div className="text-4xl font-black text-emerald-400">
                ETB {settledFare}.00
              </div>
              <span className="text-[11px] text-zinc-400">Settled via Cash / Telebirr</span>
            </div>

            <button
              onClick={() => setShowSettlementModal(false)}
              className="w-full py-3.5 bg-[#10B981] text-black font-black text-sm uppercase tracking-wider border-2 border-black shadow-[3px_3px_0px_#FFFFFF] hover:bg-emerald-400 transition-all"
            >
              {isAmharic ? "ወደ ስራ ተመለስ / READY FOR NEXT" : "READY FOR NEXT REQUEST"}
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
