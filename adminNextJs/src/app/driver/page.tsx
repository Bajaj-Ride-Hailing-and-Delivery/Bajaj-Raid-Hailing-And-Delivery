"use client";

import React, { useState, useEffect } from "react";
import dynamic from "next/dynamic";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useAuth } from "@/context/AuthContext";
import { useLanguage } from "@/context/LanguageContext";
import LanguageSwitcher from "@/components/LanguageSwitcher";
import {
  ApiError,
  djangoApi,
  type DriverEarningsSummary,
  type DjangoTrip,
} from "@/lib/djangoApi";
import { toDashboardTrip, type DashboardTrip } from "@/lib/tripAdapter";
import {
  ShieldCheck,
  Phone,
  CheckCircle2,
  X,
  LogOut,
  Layers,
  KeyRound,
  Check,
  Power,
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

function safeFare(val: unknown): string {
  const amount = Number(val);
  return Number.isFinite(amount) ? amount.toFixed(2) : "—";
}

function getCurrentBrowserLocation(): Promise<{ latitude: number; longitude: number }> {
  if (typeof navigator === "undefined" || !navigator.geolocation) {
    return Promise.reject(new Error("This browser does not provide location access."));
  }
  return new Promise((resolve, reject) => {
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => resolve({
        latitude: coords.latitude,
        longitude: coords.longitude,
      }),
      (error) => reject(new Error(error.message || "Could not read the driver's location.")),
      { enableHighAccuracy: true, maximumAge: 15_000, timeout: 15_000 },
    );
  });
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
  const { user, isLoading: isAuthLoading, updateUser, logout } = useAuth();
  const { isAmharic } = useLanguage();

  // Duty Status: Online vs Offline
  const [isOnline, setIsOnline] = useState<boolean>(user?.isOnline ?? false);
  const [isSatellite, setIsSatellite] = useState<boolean>(true);

  const [driverLat, setDriverLat] = useState<number | null>(
    user?.currentLatitude ?? null,
  );
  const [driverLng, setDriverLng] = useState<number | null>(
    user?.currentLongitude ?? null,
  );

  // Blacklist of declined/expired trip IDs to prevent infinite popup loops
  const [declinedTripIds, setDeclinedTripIds] = useState<string[]>([]);

  // Incoming Trip Request Notification Modal
  const [incomingRequest, setIncomingRequest] = useState<any | null>(null);
  const [requestCountdown, setRequestCountdown] = useState<number>(20);

  // Active Accepted Trip
  const [activeTrip, setActiveTrip] = useState<DashboardTrip | null>(null);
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
  const [tripError, setTripError] = useState<string | null>(null);
  const [presenceError, setPresenceError] = useState<string | null>(null);
  const [isTripActionPending, setIsTripActionPending] = useState(false);
  const [driverEarnings, setDriverEarnings] = useState<DriverEarningsSummary | null>(null);
  const [driverHistory, setDriverHistory] = useState<DashboardTrip[]>([]);

  useEffect(() => {
    if (!isAuthLoading && (!user || user.role !== "driver")) {
      router.replace("/");
    }
  }, [isAuthLoading, router, user]);

  useEffect(() => {
    if (user?.role !== "driver") return;
    setIsOnline(user.isOnline ?? false);
    setDriverLat(user.currentLatitude ?? null);
    setDriverLng(user.currentLongitude ?? null);
  }, [user]);

  // Keep Django's online-driver map data fresh while this approved driver is online.
  useEffect(() => {
    if (user?.role !== "driver" || user.status !== "approved" || !isOnline) return;
    let active = true;
    const sendHeartbeat = async () => {
      try {
        const location = await getCurrentBrowserLocation();
        await djangoApi.sendDriverHeartbeat(location.latitude, location.longitude);
        if (active) {
          setDriverLat(location.latitude);
          setDriverLng(location.longitude);
          setPresenceError(null);
        }
      } catch (error) {
        console.error("Driver heartbeat failed:", error);
        if (active) {
          setPresenceError(
            error instanceof Error ? error.message : "Could not refresh driver availability.",
          );
        }
      }
    };
    void sendHeartbeat();
    const interval = window.setInterval(() => void sendHeartbeat(), 60_000);
    return () => {
      active = false;
      window.clearInterval(interval);
    };
  }, [isOnline, user?.role, user?.status]);

  // Poll the authenticated Django feed; RTDB is reserved for live presence.
  useEffect(() => {
    if (
      !isOnline ||
      activeTripId ||
      user?.role !== "driver" ||
      user.status !== "approved"
    ) {
      return;
    }
    let active = true;
    const pollAvailableTrips = async () => {
      try {
        const trips = await djangoApi.getAvailableTrips();
        if (!active) return;
        const available = trips
          .filter((trip) => !declinedTripIds.includes(trip.id))
          .map(toDashboardTrip);
        if (incomingRequest && !available.some((trip) => trip.id === incomingRequest.id)) {
          setIncomingRequest(null);
        } else if (!incomingRequest && available.length > 0) {
          setIncomingRequest(available[0]);
          setRequestCountdown(20);
        }
        setTripError(null);
      } catch (error) {
        if (active) {
          setTripError(error instanceof Error ? error.message : "Could not load available trips.");
        }
      }
    };
    void pollAvailableTrips();
    const interval = window.setInterval(() => void pollAvailableTrips(), 5000);
    return () => {
      active = false;
      window.clearInterval(interval);
    };
  }, [isOnline, activeTripId, declinedTripIds, incomingRequest, user]);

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

  // Restore and refresh the driver's active trip from Django.
  useEffect(() => {
    if (!activeTripId || user?.role !== "driver") return;
    let active = true;
    const loadTrip = async () => {
      try {
        const trip = await djangoApi.getTrip(activeTripId);
        if (!active) return;
        const dashboardTrip = toDashboardTrip(trip);
        if (trip.status === "completed") {
          setSettledFare(Number(trip.fare_amount_etb).toFixed(2));
          setShowSettlementModal(true);
          setActiveTrip(dashboardTrip);
          updateActiveTripId(null);
        } else if (trip.status === "cancelled") {
          setActiveTrip(null);
          updateActiveTripId(null);
          setTripError("This trip was cancelled.");
        } else {
          setActiveTrip(dashboardTrip);
          setTripError(null);
        }
      } catch (error) {
        if (!active) return;
        if (error instanceof ApiError && error.status === 404) {
          updateActiveTripId(null);
          setActiveTrip(null);
          setTripError("The saved trip is no longer assigned to this account.");
        } else {
          setTripError(error instanceof Error ? error.message : "Could not load trip status.");
        }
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
    if (user?.role !== "driver") return;
    let active = true;
    const loadDriverData = async () => {
      try {
        const [earningsResult, trips] = await Promise.all([
          djangoApi.getDriverEarnings(),
          djangoApi.getTripHistory(),
        ]);
        if (!active) return;
        setDriverEarnings(earningsResult);
        setDriverHistory(trips.map(toDashboardTrip));
      } catch (error) {
        if (active) {
          setTripError(error instanceof Error ? error.message : "Could not load driver records.");
        }
      }
    };
    void loadDriverData();
    const interval = window.setInterval(() => void loadDriverData(), 30000);
    return () => {
      active = false;
      window.clearInterval(interval);
    };
  }, [user?.role]);

  // Commit trip state changes through Django; never invent local success state.
  const handleAcceptTrip = async () => {
    if (!incomingRequest || isTripActionPending) return;
    setIsTripActionPending(true);
    try {
      const { trip } = await djangoApi.acceptTrip(incomingRequest.id);
      updateActiveTripId(trip.id);
      setActiveTrip(toDashboardTrip(trip));
      setIncomingRequest(null);
      setTripError(null);
    } catch (error) {
      console.error("Trip acceptance failed:", error);
      setTripError(error instanceof Error ? error.message : "Could not accept this trip.");
    } finally {
      setIsTripActionPending(false);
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
    if (!activeTripId || isTripActionPending) return;
    setIsTripActionPending(true);
    try {
      const { trip } = await djangoApi.updateTripStatus(activeTripId, "arrived");
      setActiveTrip(toDashboardTrip(trip));
      setTripError(null);
    } catch (error) {
      console.error("Could not mark driver arrival:", error);
      setTripError(error instanceof Error ? error.message : "Could not update trip status.");
    } finally {
      setIsTripActionPending(false);
    }
  };

  // 7. State Machine: Start Trip (OnTrip)
  const handleStartTrip = async () => {
    if (!activeTripId || isTripActionPending) return;
    setIsTripActionPending(true);
    try {
      const { trip } = await djangoApi.updateTripStatus(activeTripId, "started");
      setActiveTrip(toDashboardTrip(trip));
      setTripError(null);
    } catch (error) {
      console.error("Could not start trip:", error);
      setTripError(error instanceof Error ? error.message : "Could not update trip status.");
    } finally {
      setIsTripActionPending(false);
    }
  };

  // 8. State Machine: End Trip (Ride)
  const handleEndRideTrip = async () => {
    if (!activeTripId || !activeTrip || isTripActionPending) return;
    setIsTripActionPending(true);
    try {
      const { trip } = await djangoApi.updateTripStatus(activeTripId, "completed");
      setActiveTrip(toDashboardTrip(trip));
      setSettledFare(Number(trip.fare_amount_etb).toFixed(2));
      setShowSettlementModal(true);
      updateActiveTripId(null);
      setTripError(null);
    } catch (error) {
      console.error("Trip completion failed:", error);
      setTripError(error instanceof Error ? error.message : "Could not complete this trip.");
      return;
    } finally {
      setIsTripActionPending(false);
    }

    try {
      const [earningsResult, trips] = await Promise.all([
        djangoApi.getDriverEarnings(),
        djangoApi.getTripHistory(),
      ]);
      setDriverEarnings(earningsResult);
      setDriverHistory(trips.map(toDashboardTrip));
    } catch (error) {
      console.error("Trip completed, but driver records could not be refreshed:", error);
      setTripError("Trip completed, but earnings and history could not be refreshed.");
    }
  };

  // 9. State Machine: End Delivery (Requires 4-Digit PIN)
  const handleVerifyOtpAndEndDelivery = async () => {
    if (!activeTrip || !activeTripId || isTripActionPending) return;
    setOtpError("");
    setIsTripActionPending(true);
    try {
      await djangoApi.verifyDeliveryCode(activeTripId, enteredOtp.trim());
      setActiveTrip({ ...activeTrip, status: "ended", deliveryOtp: "" });
      setShowOtpModal(false);
      setEnteredOtp("");
      setSettledFare(Number(activeTrip.fareAmount).toFixed(2));
      setShowSettlementModal(true);
      updateActiveTripId(null);
      setTripError(null);
    } catch (error) {
      console.error("Delivery PIN verification failed:", error);
      const message =
        error instanceof Error ? error.message : "Could not verify the delivery PIN.";
      setOtpError(message);
      setTripError(message);
      return;
    } finally {
      setIsTripActionPending(false);
    }

    try {
      const [earningsResult, trips] = await Promise.all([
        djangoApi.getDriverEarnings(),
        djangoApi.getTripHistory(),
      ]);
      setDriverEarnings(earningsResult);
      setDriverHistory(trips.map(toDashboardTrip));
    } catch (error) {
      console.error("Delivery completed, but driver records could not be refreshed:", error);
      setTripError("Delivery completed, but earnings and history could not be refreshed.");
    }
  };

  const handleRefreshLocation = async () => {
    if (user?.status !== "approved") {
      setTripError("Driver location updates require an approved driver account.");
      return;
    }
    try {
      const location = await getCurrentBrowserLocation();
      await djangoApi.updateDriverLocation(
        isOnline,
        location.latitude,
        location.longitude,
      );
      setDriverLat(location.latitude);
      setDriverLng(location.longitude);
      updateUser({
        currentLatitude: location.latitude,
        currentLongitude: location.longitude,
      });
      setPresenceError(null);
      setTripError(null);
    } catch (error) {
      console.error("Driver location update failed:", error);
      setPresenceError(
        error instanceof Error ? error.message : "Could not update driver location.",
      );
    }
  };

  const handleToggleOnline = async () => {
    if (user?.status !== "approved" || isTripActionPending) {
      setTripError("Only approved drivers can change their online status.");
      return;
    }
    const nextIsOnline = !isOnline;
    setIsTripActionPending(true);
    try {
      const location = nextIsOnline
        ? await getCurrentBrowserLocation()
        : null;
      await djangoApi.updateDriverLocation(
        nextIsOnline,
        location?.latitude ?? driverLat ?? undefined,
        location?.longitude ?? driverLng ?? undefined,
      );
      if (location) {
        setDriverLat(location.latitude);
        setDriverLng(location.longitude);
        updateUser({
          currentLatitude: location.latitude,
          currentLongitude: location.longitude,
        });
      }
      setIsOnline(nextIsOnline);
      updateUser({ isOnline: nextIsOnline });
      setPresenceError(null);
      setTripError(null);
    } catch (error) {
      console.error("Driver online status update failed:", error);
      setTripError(error instanceof Error ? error.message : "Could not update online status.");
    } finally {
      setIsTripActionPending(false);
    }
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
              {safeString(user?.name, "Driver")} • {safeString(user?.plateNumber, "Vehicle not set")}
            </p>
          </div>
        </div>

        {/* Online Duty Status Switcher */}
        <div className="flex items-center gap-3">
          <button
            onClick={handleToggleOnline}
            disabled={user?.status !== "approved" || isTripActionPending}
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
            driverLat={driverLat ?? undefined}
            driverLng={driverLng ?? undefined}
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
            <button
              onClick={handleRefreshLocation}
              disabled={user?.status !== "approved"}
              className="bg-black text-white px-3 py-1.5 border-2 border-black shadow-[3px_3px_0px_#000000] uppercase focus:outline-none"
            >
              {isAmharic ? "📍 GPS ቦታ አድስ" : "📍 Refresh GPS"}
            </button>
          </div>
        </div>

        {/* Right Side: Driver Meter & Shift Command Console */}
        <div className="md:col-span-5 lg:col-span-4 h-full bg-zinc-950 border-t-4 md:border-t-0 md:border-l-4 border-black p-5 sm:p-6 overflow-y-auto space-y-5">
          {user?.status !== "approved" && (
            <p className="border border-amber-700 bg-amber-950/60 p-3 text-xs text-amber-200">
              {isAmharic
                ? "የአሽከርካሪ መለያዎ በማዘጋጃ ቤት ግምገማ ላይ ነው። ከፀደቀ በኋላ ጉዞዎችን መቀበል ይችላሉ።"
                : "Driver approval is pending. You can receive trips after the municipality approves your account."}
            </p>
          )}
          {tripError && (
            <p role="alert" className="border border-red-800 bg-red-950/60 p-3 text-xs text-red-200">
              {tripError}
            </p>
          )}
          {presenceError && (
            <p role="alert" className="border border-amber-800 bg-amber-950/60 p-3 text-xs text-amber-200">
              Driver availability is not refreshing: {presenceError}
            </p>
          )}

          {/* Shift Telemetry & Earnings Hub */}
          <div className="grid grid-cols-2 gap-3">
            <div className="border-3 border-black bg-black p-3.5 shadow-[4px_4px_0px_#10B981]">
              <span className="font-mono text-[10px] font-black uppercase text-zinc-400 block mb-1">
                {isAmharic ? "የዛሬ ገቢ (Today)" : "Today's Earnings"}
              </span>
              <span className="text-2xl font-black text-emerald-400 tracking-tight block">
                ETB {(driverEarnings?.today.earnings_etb ?? 0).toFixed(2)}
              </span>
              <span className="text-[10px] font-mono text-zinc-500">Recorded fare total</span>
            </div>

            <div className="border-3 border-black bg-black p-3.5 shadow-[4px_4px_0px_#FFC72C]">
              <span className="font-mono text-[10px] font-black uppercase text-zinc-400 block mb-1">
                {isAmharic ? "የተጠናቀቁ ጉዞዎች" : "Trips Finished"}
              </span>
              <span className="text-2xl font-black text-[#FFC72C] tracking-tight block">
                {driverEarnings?.today.trips ?? 0}
              </span>
              <span className="text-[10px] font-mono text-zinc-500">
                {user?.rating || "—"} ★ Rating
              </span>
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
                    ETB {safeFare(activeTrip.fareAmount)}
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
                    {safeString(activeTrip.userPhone, "Phone unavailable")}
                  </span>
                </div>
                {activeTrip.userPhone && (
                  <a
                    href={`tel:${activeTrip.userPhone}`}
                    className="px-3 py-1.5 border border-black bg-[#FFC72C] text-black font-black text-xs uppercase flex items-center gap-1 shadow-[2px_2px_0px_#FFFFFF]"
                  >
                    <Phone className="w-3.5 h-3.5" />
                    <span>Call</span>
                  </a>
                )}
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
                    disabled={isTripActionPending}
                    className="w-full py-3.5 bg-[#FFC72C] text-black font-black text-sm uppercase tracking-wider border-3 border-black shadow-[4px_4px_0px_#FFFFFF] hover:bg-amber-400 active:translate-x-0.5 active:translate-y-0.5 transition-all"
                  >
                    {isAmharic ? "መነሻ ቦታ ደርሻለሁ / ARRIVED AT PICKUP" : "ARRIVED AT PICKUP"}
                  </button>
                )}

                {activeTrip.status === "arrived" && (
                  <button
                    onClick={handleStartTrip}
                    disabled={isTripActionPending}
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
                        disabled={isTripActionPending}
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
                        disabled={isTripActionPending}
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
            /* Standby state */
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

              {/* Approval state from the driver's actual account */}
              <div className="p-3 border-2 border-black bg-black font-mono text-xs text-left space-y-1">
                <div className={`flex items-center gap-1.5 font-bold ${user?.status === "approved" ? "text-emerald-400" : "text-amber-300"}`}>
                  <ShieldCheck className="w-4 h-4" />
                  <span>
                    {user?.status === "approved"
                      ? (isAmharic ? "የማዘጋጃ ቤት የፀደቀ አሽከርካሪ" : "Municipally approved driver")
                      : (isAmharic ? "የአሽከርካሪ ማረጋገጫ በመጠባበቅ ላይ" : "Driver approval pending")}
                  </span>
                </div>
                <p className="text-[11px] text-zinc-400">
                  {user?.kebele || ""}
                </p>
              </div>
            </div>
          )}

          {/* Shift Details Feed */}
          <div className="border-t-2 border-zinc-800 pt-4 space-y-2">
            <span className="font-mono text-xs font-black uppercase text-[#10B981] block">
              {isAmharic ? "የቅርብ ጊዜ ጉዞዎች" : "Recent Trips"}
            </span>
            <div className="space-y-2 font-mono text-xs">
              {driverHistory.slice(0, 3).map((trip) => (
                <div key={trip.id} className="p-2.5 bg-black border-2 border-black flex justify-between items-center gap-2">
                  <div className="min-w-0">
                    <span className="font-bold text-white block truncate">
                      {trip.pickUpAddress} ➔ {trip.dropOffAddress}
                    </span>
                    <span className="text-[10px] text-zinc-500">
                      {new Date(trip.createdAt).toLocaleString()} • {trip.serviceType}
                    </span>
                  </div>
                  <span className="shrink-0 text-emerald-400 font-bold">
                    ETB {Number(trip.fareAmount).toFixed(2)}
                  </span>
                </div>
              ))}
              {driverHistory.length === 0 && (
                <p className="text-xs text-zinc-500">
                  Completed trips will appear here after they are recorded by Django.
                </p>
              )}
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
                ETB {safeFare(incomingRequest.fareAmount)}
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
                disabled={isTripActionPending}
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
              disabled={isTripActionPending}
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
                {isAmharic ? "ጉዞው ተጠናቋል!" : "Trip Completed!"}
              </h3>
              <p className="text-zinc-400 text-xs mt-1">
                {isAmharic
                  ? "የጉዞ ማጠናቀቂያ ተመዝግቧል። ውጫዊ ክፍያ በመተግበሪያው አልተረጋገጠም።"
                  : "Trip marked completed and added to your daily earnings."}
              </p>
            </div>

            <div className="p-4 border-2 border-black bg-zinc-900 font-mono space-y-1">
              <span className="text-xs uppercase text-zinc-400">Earnings Credited:</span>
              <div className="text-4xl font-black text-emerald-400">
                ETB {settledFare}
              </div>
              <span className="text-[11px] text-zinc-400">
                {isAmharic
                  ? "የክፍያ ማረጋገጫ በተሳፋሪው ተመዝግቧል፤ ውጫዊ ዝውውር አልተረጋገጠም።"
                  : "Payment confirmation is passenger-reported; external transfers are not verified."}
              </span>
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
