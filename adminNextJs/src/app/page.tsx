"use client";

import { useState, useEffect, useMemo } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import MotionGallerySlider from "@/components/MotionGallerySlider";
import { useLanguage } from "@/context/LanguageContext";
import { useAuth } from "@/context/AuthContext";
import LanguageSwitcher from "@/components/LanguageSwitcher";
import UnifiedAuthModal from "@/components/UnifiedAuthModal";
import Hero3DImmersive from "@/components/Hero3DImmersive";
import { djangoApi, type AdminKpiOverview } from "@/lib/djangoApi";
import {
  Car,
  ShieldCheck,
  Compass,
  Lock,
  Mail,
  ArrowRight,
  Sparkles,
  CheckCircle2,
  ChevronRight,
  Smartphone,
  Globe,
  Layers,
  Activity,
  Zap,
  ExternalLink,
  Key,
  X,
  Building2,
  Navigation,
  Award,
  Eye,
  Flame,
  BadgeDollarSign,
  Phone,
  Clock,
  HelpCircle,
  Check,
  Sun,
  Moon,
  ChevronDown,
  Calculator,
  Package,
  Users,
  User,
  LogOut,
  Search,
  Sliders,
  DollarSign,
  FileCheck,
  AlertTriangle,
  RotateCcw,
  QrCode,
  Tag,
  Share2
} from "lucide-react";

// Curated list of prominent Debre Markos hubs for the interactive fare calculator
const PROMINENT_LANDMARKS = [
  { id: "piassa", name: "Piassa Downtown Core (መነሊክ አደባባይ)", nameAm: "ፒያሳ ማዕከል", lat: 10.3362, lng: 37.7292, kebele: "Kebele 01" },
  { id: "dmu", name: "Debre Markos University (ዩኒቨርሲቲ በር)", nameAm: "ደብረ ማርቆስ ዩኒቨርሲቲ", lat: 10.3235, lng: 37.7495, kebele: "Kebele 07" },
  { id: "menekheria", name: "Central Bus Station (መናኸሪያ)", nameAm: "ዋናው መናኸሪያ", lat: 10.3440, lng: 37.7210, kebele: "Kebele 03" },
  { id: "gojjam_ber", name: "Gojjam Ber Gate (ጎጃም በር)", nameAm: "ጎጃም በር መውጫ", lat: 10.3550, lng: 37.7150, kebele: "Kebele 05" },
  { id: "referral_hosp", name: "Debre Markos Referral Hospital (ሪፈራል ሆስፒታል)", nameAm: "ሪፈራል ሆስፒታል", lat: 10.3415, lng: 37.7330, kebele: "Kebele 02" },
  { id: "kebele04", name: "Kebele 04 Commercial Hub (ቀበሌ 04)", nameAm: "ቀበሌ 04 ገበያ", lat: 10.3320, lng: 37.7180, kebele: "Kebele 04" },
  { id: "stadium", name: "Hidase Stadium (ህዳሴ ስታዲየም)", nameAm: "ህዳሴ ስታዲየም", lat: 10.3280, lng: 37.7360, kebele: "Kebele 06" },
  { id: "teachers_college", name: "Teachers Training College (መምህራን ኮሌጅ)", nameAm: "መምህራን ኮሌጅ", lat: 10.3390, lng: 37.7420, kebele: "Kebele 08" }
];

// Sample landmark directory items
const LANDMARK_DIRECTORY = [
  { id: "DM-K001", name: "Kebele 01 (Piassa Downtown)", nameAm: "ቀበሌ 01 (ፒያሳ ማዕከል)", cat: "Administrative", kebele: "Kebele 01", lat: 10.3362, lng: 37.7292 },
  { id: "DM-E001", name: "Debre Markos University (DMU)", nameAm: "ደብረ ማርቆስ ዩኒቨርሲቲ", cat: "Education", kebele: "Kebele 07", lat: 10.3235, lng: 37.7495 },
  { id: "DM-T001", name: "Debre Markos Grand Bus Station", nameAm: "ደብረ ማርቆስ ታላቁ መናኸሪያ", cat: "Transport", kebele: "Kebele 03", lat: 10.3440, lng: 37.7210 },
  { id: "DM-H001", name: "Debre Markos Referral Hospital", nameAm: "ደብረ ማርቆስ ሪፈራል ሆስፒታል", cat: "Healthcare", kebele: "Kebele 02", lat: 10.3415, lng: 37.7330 },
  { id: "DM-C001", name: "Gojjam Ber Commercial Corridor", nameAm: "ጎጃም በር የንግድ መስመር", cat: "Commercial", kebele: "Kebele 05", lat: 10.3550, lng: 37.7150 },
  { id: "DM-C002", name: "Kebele 04 Sunday Market", nameAm: "ቀበሌ 04 እሁድ ገበያ", cat: "Commercial", kebele: "Kebele 04", lat: 10.3320, lng: 37.7180 },
  { id: "DM-E002", name: "Debre Markos Teachers College", nameAm: "ደብረ ማርቆስ መምህራን ኮሌጅ", cat: "Education", kebele: "Kebele 08", lat: 10.3390, lng: 37.7420 },
  { id: "DM-A001", name: "East Gojjam High Court", nameAm: "ምስራቅ ጎጃም ከፍተኛ ፍርድ ቤት", cat: "Administrative", kebele: "Kebele 01", lat: 10.3375, lng: 37.7280 },
  { id: "DM-S001", name: "Hidase Municipal Stadium", nameAm: "ህዳሴ የማዘጋጃ ቤት ስታዲየም", cat: "Sports", kebele: "Kebele 06", lat: 10.3280, lng: 37.7360 },
  { id: "DM-H002", name: "Shegaw Motta Memorial Hospital", nameAm: "ሸጋው ሞጣ መታሰቢያ ሆስፒታል", cat: "Healthcare", kebele: "Kebele 03", lat: 10.3470, lng: 37.7240 }
];

export default function NeoBrutalistLandingPage() {
  const router = useRouter();
  const { language, setLanguage, toggleLanguage, t, faqs, isAmharic } = useLanguage();
  const { user, role, logout } = useAuth();

  // Color Theme: Electric Blue & Obsidian Black (default)
  const [isDarkMode, setIsDarkMode] = useState(true);

  const [overview, setOverview] = useState<AdminKpiOverview | null>(null);
  const [overviewError, setOverviewError] = useState<string | null>(null);
  const activeFleetCount = overview?.online_bajajs ?? null;
  const totalDriversCount = overview?.total_registered_bajajs ?? null;
  const totalTripsCount = overview?.total_trips_recorded ?? null;
  const totalRevenueETB = overview?.gross_platform_volume_etb ?? null;

  // Interactive Fare Calculator State
  const [calcServiceType, setCalcServiceType] = useState<"ride" | "parcel">("ride");
  const [calcPickup, setCalcPickup] = useState(PROMINENT_LANDMARKS[0].id);
  const [calcDropoff, setCalcDropoff] = useState(PROMINENT_LANDMARKS[1].id);
  const [isNightSurge, setIsNightSurge] = useState(false);

  // Landmarks Directory State
  const [landmarkSearch, setLandmarkSearch] = useState("");
  const [selectedCategory, setSelectedCategory] = useState("All");

  // Unified Sign In / Sign Up Modal State
  const [isSignInOpen, setIsSignInOpen] = useState(false);

  // FAQ Accordion State
  const [expandedFaq, setExpandedFaq] = useState<number | null>(0);

  // Active App Tab State
  const [activeAppTab, setActiveAppTab] = useState<"passenger" | "driver" | "admin">("passenger");

  useEffect(() => {
    if (role !== "admin") {
      setOverview(null);
      setOverviewError(null);
      return;
    }
    let active = true;
    const loadOverview = async () => {
      try {
        const data = await djangoApi.getAdminKpiOverview();
        if (!active) return;
        setOverview(data);
        setOverviewError(null);
      } catch (error) {
        if (!active) return;
        setOverviewError(
          error instanceof Error ? error.message : "Could not load municipal overview statistics.",
        );
      }
    };
    void loadOverview();
    const interval = window.setInterval(() => void loadOverview(), 30_000);
    return () => {
      active = false;
      window.clearInterval(interval);
    };
  }, [role]);

  // Calculate Distance & Fare between selected landmarks
  const calculatedFare = useMemo(() => {
    const p1 = PROMINENT_LANDMARKS.find((l) => l.id === calcPickup) || PROMINENT_LANDMARKS[0];
    const p2 = PROMINENT_LANDMARKS.find((l) => l.id === calcDropoff) || PROMINENT_LANDMARKS[1];

    // Haversine formula
    const R = 6371; // km
    const dLat = ((p2.lat - p1.lat) * Math.PI) / 180;
    const dLon = ((p2.lng - p1.lng) * Math.PI) / 180;
    const a =
      Math.sin(dLat / 2) * Math.sin(dLat / 2) +
      Math.cos((p1.lat * Math.PI) / 180) *
        Math.cos((p2.lat * Math.PI) / 180) *
        Math.sin(dLon / 2) *
        Math.sin(dLon / 2);
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    const rawDistance = R * c;
    const distanceKm = Math.max(0.8, parseFloat((rawDistance * 1.25).toFixed(1)));
    const travelTimeMins = Math.max(4, Math.round(distanceKm * 3.5));

    let baseFare = calcServiceType === "ride" ? 30 : 40;
    let kmRate = calcServiceType === "ride" ? 15 : 18;
    let minRate = calcServiceType === "ride" ? 1.0 : 1.5;

    let total = baseFare + distanceKm * kmRate + travelTimeMins * minRate;
    if (isNightSurge) total *= 1.25;

    return {
      pickupName: p1.name,
      dropoffName: p2.name,
      distanceKm,
      travelTimeMins,
      fareETB: Math.round(total),
      baseFare,
      distanceFare: Math.round(distanceKm * kmRate),
      timeFare: Math.round(travelTimeMins * minRate),
      surgeMultiplier: isNightSurge ? 1.25 : 1.0
    };
  }, [calcPickup, calcDropoff, calcServiceType, isNightSurge]);

  // Filtered Landmarks
  const filteredLandmarks = useMemo(() => {
    return LANDMARK_DIRECTORY.filter((l) => {
      const matchQuery =
        l.name.toLowerCase().includes(landmarkSearch.toLowerCase()) ||
        l.nameAm.includes(landmarkSearch) ||
        l.kebele.toLowerCase().includes(landmarkSearch.toLowerCase());
      const matchCat = selectedCategory === "All" || l.cat === selectedCategory;
      return matchQuery && matchCat;
    });
  }, [landmarkSearch, selectedCategory]);

  const categories = useMemo(
    () => [
      { id: "All", label: t("landmarksAllCat") },
      { id: "Administrative", label: t("landmarksAdminCat") },
      { id: "Education", label: t("landmarksEduCat") },
      { id: "Transport", label: t("landmarksTransportCat") },
      { id: "Healthcare", label: t("landmarksHealthCat") },
      { id: "Commercial", label: t("landmarksCommercialCat") },
      { id: "Sports", label: t("landmarksSportsCat") },
    ],
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [language]
  );

  return (
    <div className={`min-h-screen ${isDarkMode ? "bg-[#0A0A0A] text-[#F4F4F5]" : "bg-[#F5F5F0] text-[#111111]"} font-sans selection:bg-[#FFC72C] selection:text-black`}>
      {/* ============================================================== */}
      {/* 1. MUNICIPAL DISPATCH TICKER TAPE (CONTINUOUS MARQUEE)          */}
      {/* ============================================================== */}
      <div className="bg-[#FFC72C] text-black border-b-4 border-black font-mono font-black text-xs md:text-sm uppercase tracking-wider py-2 overflow-hidden select-none">
        <div className="animate-ticker flex whitespace-nowrap">
          <span className="mx-4 flex items-center gap-2">
            <span className="w-2.5 h-2.5 bg-white rounded-full inline-block animate-ping"></span>
            {t("tickerText")}
            {activeFleetCount !== null ? ` [LIVE FLEET: ${activeFleetCount}]` : ""}
          </span>
          <span className="mx-4 flex items-center gap-2">
            <span className="w-2.5 h-2.5 bg-white rounded-full inline-block animate-ping"></span>
            {t("tickerText")}
            {activeFleetCount !== null ? ` [LIVE FLEET: ${activeFleetCount}]` : ""}
          </span>
        </div>
      </div>

      {/* ============================================================== */}
      {/* 2. NEO-BRUTALIST STICKY HEADER                                  */}
      {/* ============================================================== */}
      <header className={`sticky top-0 z-40 border-b-4 border-black ${isDarkMode ? "bg-[#0A0A0A]/95" : "bg-white/95"} backdrop-blur-md transition-colors`}>
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 min-h-[84px] py-3 flex items-center justify-between gap-3 flex-wrap lg:flex-nowrap">
          {/* Brand Neo-Brutalist Box */}
          <Link
            href="/"
            className={`border-3 border-black p-2.5 shadow-[4px_4px_0px_#000000] hover:shadow-[5px_5px_0px_#FFC72C] hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all flex items-center gap-3 shrink-0 ${
              isDarkMode ? "bg-zinc-950 text-white" : "bg-white text-black"
            }`}
          >
            <div className="w-11 h-11 bg-[#FFC72C] border-2 border-black shadow-[2px_2px_0px_#000000] flex items-center justify-center font-black text-xl text-black shrink-0">
              DM
            </div>
            <div className="text-left">
              <div className="flex items-center gap-2">
                <span className="font-black text-base sm:text-lg tracking-tight uppercase leading-none">
                  {t("brandName")}
                </span>
                <span className="bg-[#FFC72C] text-black border-2 border-black text-[9px] font-mono font-black px-1.5 py-0.5 uppercase tracking-wider">
                  {t("municipalTag")}
                </span>
              </div>
              <p className="text-[11px] font-mono opacity-70 leading-tight mt-0.5 max-w-[210px] truncate sm:max-w-none">
                {t("brandSub")}
              </p>
            </div>
          </Link>

          {/* Navigation Links — Every Nav Item "On The Box" */}
          <nav className="hidden lg:flex items-center gap-1.5 xl:gap-2">
            <a
              href="#fare-calculator"
              className={`px-2.5 xl:px-3 py-2 border-2 border-black shadow-[3px_3px_0px_#000000] hover:shadow-[4px_4px_0px_#FFC72C] hover:bg-[#FFC72C] hover:text-black hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all font-mono font-black text-xs uppercase tracking-wider ${
                isDarkMode ? "bg-zinc-900 text-zinc-200" : "bg-white text-zinc-900"
              }`}
            >
              {t("navMeter")}
            </a>
            <a
              href="#services"
              className={`px-2.5 xl:px-3 py-2 border-2 border-black shadow-[3px_3px_0px_#000000] hover:shadow-[4px_4px_0px_#FFC72C] hover:bg-[#FFC72C] hover:text-black hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all font-mono font-black text-xs uppercase tracking-wider ${
                isDarkMode ? "bg-zinc-900 text-zinc-200" : "bg-white text-zinc-900"
              }`}
            >
              {t("navServices")}
            </a>
            <a
              href="#fleet-gallery"
              className="px-2.5 xl:px-3 py-2 border-2 border-black shadow-[3px_3px_0px_#000000] hover:shadow-[4px_4px_0px_#FFFFFF] bg-[#FFC72C] text-black hover:bg-amber-400 hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all font-mono font-black text-xs uppercase tracking-wider flex items-center gap-1.5"
            >
              <Sparkles className="w-3.5 h-3.5 text-white" />
              <span>{t("navGallery")}</span>
            </a>
            <a
              href="#apps"
              className={`px-2.5 xl:px-3 py-2 border-2 border-black shadow-[3px_3px_0px_#000000] hover:shadow-[4px_4px_0px_#FFC72C] hover:bg-[#FFC72C] hover:text-black hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all font-mono font-black text-xs uppercase tracking-wider ${
                isDarkMode ? "bg-zinc-900 text-zinc-200" : "bg-white text-zinc-900"
              }`}
            >
              {t("navApps")}
            </a>
            <a
              href="#landmarks"
              className={`px-2.5 xl:px-3 py-2 border-2 border-black shadow-[3px_3px_0px_#000000] hover:shadow-[4px_4px_0px_#FFC72C] hover:bg-[#FFC72C] hover:text-black hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all font-mono font-black text-xs uppercase tracking-wider ${
                isDarkMode ? "bg-zinc-900 text-zinc-200" : "bg-white text-zinc-900"
              }`}
            >
              {t("navLandmarks")}
            </a>
            <a
              href="#faq"
              className={`px-2.5 xl:px-3 py-2 border-2 border-black shadow-[3px_3px_0px_#000000] hover:shadow-[4px_4px_0px_#FFC72C] hover:bg-[#FFC72C] hover:text-black hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all font-mono font-black text-xs uppercase tracking-wider ${
                isDarkMode ? "bg-zinc-900 text-zinc-200" : "bg-white text-zinc-900"
              }`}
            >
              {t("navFaq")}
            </a>
          </nav>

          {/* Action Buttons: Language Switcher + Theme Toggle + Admin Portal */}
          <div className="flex items-center gap-2 sm:gap-3 shrink-0">
            {/* Amharic / English Language Changer */}
            <LanguageSwitcher variant="header" />

            {/* Theme Toggle Button */}
            <button
              onClick={() => setIsDarkMode(!isDarkMode)}
              title="Toggle Theme"
              className={`p-2.5 border-3 border-black ${isDarkMode ? "bg-zinc-800 text-[#FFC72C]" : "bg-zinc-100 text-black"} shadow-[3px_3px_0px_#000000] active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all`}
            >
              {isDarkMode ? <Sun className="w-5 h-5" /> : <Moon className="w-5 h-5" />}
            </button>

            {/* Municipal Admin & Unified Role Portal Button */}
            {user ? (
              <div className="flex items-center gap-2">
                <Link
                  href={role === "admin" ? "/dashboard" : role === "driver" ? "/driver" : "/passenger"}
                  className="bg-[#10B981] text-black font-black text-xs sm:text-sm px-3.5 py-2.5 border-3 border-black shadow-[4px_4px_0px_#000000] hover:shadow-[6px_6px_0px_#000000] hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-1 active:translate-y-1 active:shadow-none transition-all flex items-center gap-2 uppercase tracking-wider"
                >
                  <Activity className="w-4 h-4 text-black animate-pulse" />
                  <span>
                    {role === "admin"
                      ? isAmharic ? "አስተዳዳሪ" : "Admin Panel"
                      : role === "driver"
                      ? isAmharic ? "አሽከርካሪ" : "Driver Meter"
                      : isAmharic ? "ተሳፋሪ" : "Passenger App"}
                  </span>
                </Link>
                <button
                  onClick={logout}
                  title={isAmharic ? "ውጣ" : "Sign Out"}
                  className="p-2.5 border-3 border-black bg-red-600 text-white shadow-[3px_3px_0px_#000000] hover:bg-red-700 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all"
                >
                  <LogOut className="w-4 h-4" />
                </button>
              </div>
            ) : (
              <button
                onClick={() => setIsSignInOpen(true)}
                className="bg-[#FFC72C] text-black font-black text-xs sm:text-sm px-4 py-2.5 border-3 border-black shadow-[4px_4px_0px_#FFFFFF] hover:shadow-[6px_6px_0px_#FFFFFF] hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-1 active:translate-y-1 active:shadow-none transition-all flex items-center gap-2 uppercase tracking-wider"
              >
                <Key className="w-4 h-4" />
                {isAmharic ? "መግቢያ / ምዝገባ" : "Sign In / Register"}
              </button>
            )}
          </div>
        </div>
      </header>

      {/* ============================================================== */}
      {/* 3. HERO SECTION: 3D IMMERSIVE UI & SPATIAL TELEMETRY STAGE     */}
      {/* ============================================================== */}
      <Hero3DImmersive
        isDarkMode={isDarkMode}
        isAmharic={isAmharic}
        activeFleetCount={activeFleetCount}
        onOpenAuth={() => setIsSignInOpen(true)}
        t={t}
      />

      {/* ============================================================== */}
      {/* 4. INTERACTIVE LIVE DIGITAL TAXI METER (THE CORE HERO TOOL)     */}
      {/* ============================================================== */}
      <section id="fare-calculator" className={`py-24 border-b-4 border-black ${isDarkMode ? "bg-[#121212]" : "bg-amber-50/30"} transition-colors`}>
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center max-w-3xl mx-auto mb-16 space-y-4">
            <div className="inline-block bg-[#FFC72C] text-black px-3 py-1 border-2 border-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#000000]">
              {t("meterBadge")}
            </div>
            <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight">
              {t("meterTitle")}
            </h2>
            <p className={`text-base sm:text-lg font-medium ${isDarkMode ? "text-zinc-400" : "text-zinc-600"}`}>
              {t("meterSubtitle")}
            </p>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
            {/* Calculator Controls (Left 7 Cols) */}
            <div className={`lg:col-span-7 border-4 border-black shadow-[8px_8px_0px_#000000] p-6 sm:p-8 ${isDarkMode ? "bg-zinc-900" : "bg-white"}`}>
              {/* Service Type Switcher */}
              <div className="mb-6">
                <label className="block font-mono font-black text-xs uppercase mb-2">{t("meterSelectService")}</label>
                <div className="grid grid-cols-2 gap-4">
                  <button
                    onClick={() => setCalcServiceType("ride")}
                    className={`py-3 px-4 border-3 border-black font-black text-sm uppercase tracking-wider flex items-center justify-center gap-2 transition-all ${
                      calcServiceType === "ride"
                        ? "bg-[#FFC72C] text-black shadow-[4px_4px_0px_#000000] -translate-x-0.5 -translate-y-0.5"
                        : "bg-transparent opacity-70 hover:opacity-100"
                    }`}
                  >
                    <Car className="w-5 h-5" />
                    {t("meterRideHailing")}
                  </button>

                  <button
                    onClick={() => setCalcServiceType("parcel")}
                    className={`py-3 px-4 border-3 border-black font-black text-sm uppercase tracking-wider flex items-center justify-center gap-2 transition-all ${
                      calcServiceType === "parcel"
                        ? "bg-[#FFC72C] text-black shadow-[4px_4px_0px_#000000] -translate-x-0.5 -translate-y-0.5"
                        : "bg-transparent opacity-70 hover:opacity-100"
                    }`}
                  >
                    <Package className="w-5 h-5" />
                    {t("meterParcelDelivery")}
                  </button>
                </div>
              </div>

              {/* Pickup & Destination Selectors */}
              <div className="space-y-4 mb-6">
                <div>
                  <label className="block font-mono font-black text-xs uppercase mb-2 flex items-center gap-1.5 text-emerald-400">
                    <span className="w-2.5 h-2.5 bg-emerald-400 rounded-full inline-block"></span>
                    {t("meterPickupLandmark")}
                  </label>
                  <select
                    value={calcPickup}
                    onChange={(e) => setCalcPickup(e.target.value)}
                    className={`w-full p-3.5 border-3 border-black font-bold text-sm shadow-[3px_3px_0px_#000000] focus:outline-none focus:bg-[#FFC72C]/10 ${
                      isDarkMode ? "bg-zinc-800 text-white" : "bg-zinc-50 text-black"
                    }`}
                  >
                    {PROMINENT_LANDMARKS.map((lm) => (
                      <option key={lm.id} value={lm.id}>
                        {isAmharic ? lm.nameAm : lm.name} — {lm.kebele}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="block font-mono font-black text-xs uppercase mb-2 flex items-center gap-1.5 text-[#FFC72C]">
                    <span className="w-2.5 h-2.5 bg-[#60A5FA] rounded-full inline-block"></span>
                    {t("meterDropoffLandmark")}
                  </label>
                  <select
                    value={calcDropoff}
                    onChange={(e) => setCalcDropoff(e.target.value)}
                    className={`w-full p-3.5 border-3 border-black font-bold text-sm shadow-[3px_3px_0px_#000000] focus:outline-none focus:bg-[#FFC72C]/10 ${
                      isDarkMode ? "bg-zinc-800 text-white" : "bg-zinc-50 text-black"
                    }`}
                  >
                    {PROMINENT_LANDMARKS.map((lm) => (
                      <option key={lm.id} value={lm.id}>
                        {isAmharic ? lm.nameAm : lm.name} — {lm.kebele}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              {/* Night Surge Toggle */}
              <div className="flex items-center justify-between p-4 border-3 border-black bg-[#FFC72C]/10 shadow-[3px_3px_0px_#000000] mb-6">
                <div className="flex items-center gap-3">
                  <Clock className="w-5 h-5 text-[#FFC72C]" />
                  <div>
                    <span className="font-bold text-sm block">{t("meterNightSurcharge")}</span>
                    <span className="text-xs font-mono opacity-70">{t("meterNightDescription")}</span>
                  </div>
                </div>
                <button
                  type="button"
                  onClick={() => setIsNightSurge(!isNightSurge)}
                  className={`px-3 py-1.5 border-2 border-black font-mono font-black text-xs uppercase transition-all ${
                    isNightSurge ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#000000]" : "bg-zinc-700 text-white"
                  }`}
                >
                  {isNightSurge ? (isAmharic ? "ነቅቷል (+25%)" : "ACTIVE (+25%)") : (isAmharic ? "መደበኛ" : "STANDARD")}
                </button>
              </div>

              {/* Formula Transparency Note */}
              <div className="text-xs font-mono opacity-75 border-t-2 border-dashed border-zinc-700 pt-4">
                {isAmharic
                  ? `ይፋዊ ቀመር፡ መነሻ (${calculatedFare.baseFare} ብር) + ርቀት (${calculatedFare.distanceKm} ኪ.ሜ × ${calcServiceType === "ride" ? "15" : "18"} ብር) + የጉዞ ጊዜ (${calculatedFare.travelTimeMins} ደቂቃ × ${calcServiceType === "ride" ? "1.0" : "1.5"} ብር)`
                  : `Official Formula: Base (${calculatedFare.baseFare} ETB) + Distance (${calculatedFare.distanceKm} km × ${calcServiceType === "ride" ? "15" : "18"} ETB) + Duration (${calculatedFare.travelTimeMins} mins × ${calcServiceType === "ride" ? "1.0" : "1.5"} ETB)`
                }
              </div>
            </div>

            {/* The Printed Taxi Meter Receipt (Right 5 Cols) */}
            <div className="lg:col-span-5">
              <div className="border-4 border-black bg-[#FFC72C] text-black p-6 sm:p-8 shadow-[10px_10px_0px_#000000] relative">
                {/* Receipt Header */}
                <div className="border-b-3 border-black pb-4 mb-4 text-center">
                  <div className="inline-block bg-black text-white font-mono font-black text-[10px] px-2 py-0.5 uppercase mb-2 border border-black">
                    {t("meterCalculatedReceipt")}
                  </div>
                  <h3 className="font-black text-2xl tracking-tight uppercase">{t("brandName")}</h3>
                  <p className="font-mono text-xs font-bold text-zinc-900">{t("meterLiveMunicipalRate")}</p>
                </div>

                {/* Main Estimated Fare Output */}
                <div className="bg-black text-[#FFC72C] border-3 border-black p-4 mb-4 text-center shadow-[4px_4px_0px_#FFFFFF]">
                  <span className="font-mono text-xs uppercase tracking-widest block text-zinc-400">{t("meterTotalFare")}</span>
                  <div className="text-4xl sm:text-5xl font-black tracking-tight my-1 text-white">
                    {isAmharic ? `${calculatedFare.fareETB}.00 ብር` : `ETB ${calculatedFare.fareETB}.00`}
                  </div>
                  <span className="font-mono text-[11px] text-zinc-300">
                    {calculatedFare.distanceKm} {isAmharic ? "ኪ.ሜ" : "km"} • ~{calculatedFare.travelTimeMins} {isAmharic ? "የጉዞ ደቂቃዎች" : "minutes travel time"}
                  </span>
                </div>

                {/* Line Item Breakdown */}
                <div className="space-y-2 font-mono text-xs font-bold border-b-3 border-black pb-4 mb-4 text-white">
                  <div className="flex justify-between">
                    <span>{t("meterBaseFare")}:</span>
                    <span>{isAmharic ? `${calculatedFare.baseFare}.00 ብር` : `ETB ${calculatedFare.baseFare}.00`}</span>
                  </div>
                  <div className="flex justify-between">
                    <span>{t("meterDistanceCharge")} ({calculatedFare.distanceKm} {isAmharic ? "ኪ.ሜ" : "km"}):</span>
                    <span>{isAmharic ? `${calculatedFare.distanceFare}.00 ብር` : `ETB ${calculatedFare.distanceFare}.00`}</span>
                  </div>
                  <div className="flex justify-between">
                    <span>{t("meterTimeCharge")} ({calculatedFare.travelTimeMins} {isAmharic ? "ደቂቃ" : "min"}):</span>
                    <span>{isAmharic ? `${calculatedFare.timeFare}.00 ብር` : `ETB ${calculatedFare.timeFare}.00`}</span>
                  </div>
                  {isNightSurge && (
                    <div className="flex justify-between text-amber-300 font-black">
                      <span>{t("meterNightSurchargeFee")}:</span>
                      <span>+25%</span>
                    </div>
                  )}
                  {calcServiceType === "parcel" && (
                    <div className="flex justify-between text-emerald-300 font-black">
                      <span>{isAmharic ? "ባለ 4 አሃዝ ሚስጥር ቁጥር የዕቃ ደህንነት፦" : "4-Digit PIN Security Handshake:"}</span>
                      <span>{isAmharic ? "ተካቷል (0 ብር)" : "INCLUDED (0 ETB)"}</span>
                    </div>
                  )}
                </div>

                {/* Barcode & Municipal Seal */}
                <div className="flex items-center justify-between pt-2">
                  <div className="font-mono text-[10px] font-bold text-zinc-900">
                    <span suppressHydrationWarning>ID: DM-TX-771234</span>
                    <br />
                    <span>STATUS: {isAmharic ? "የተረጋገጠ" : "VALIDATED"}</span>
                  </div>
                  <div className="flex gap-1 h-8 items-end">
                    {[3, 1, 4, 2, 5, 2, 3, 1, 4, 2, 3].map((w, i) => (
                      <span key={i} className="bg-black h-full inline-block" style={{ width: `${w * 2}px` }}></span>
                    ))}
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* ============================================================== */}
      {/* 5. THE MUNICIPAL REALITY: BEFORE VS. AFTER IN DEBRE MARKOS       */}
      {/* ============================================================== */}
      <section className="py-24 border-b-4 border-black">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center max-w-3xl mx-auto mb-16 space-y-4">
            <div className="inline-block bg-[#FFC72C] text-black px-3 py-1 border-2 border-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#000000]">
              {t("impactBadge")}
            </div>
            <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight">
              {t("impactTitle")}
            </h2>
            <p className={`text-base sm:text-lg font-medium ${isDarkMode ? "text-zinc-400" : "text-zinc-600"}`}>
              {t("impactSubtitle")}
            </p>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-8">
            {/* The Old Way: Chaotic Street Hailing */}
            <div className={`border-4 border-black shadow-[8px_8px_0px_#EF4444] p-8 ${isDarkMode ? "bg-zinc-950" : "bg-white"} relative`}>
              <div className="inline-block bg-red-600 text-white font-mono font-black text-xs px-2.5 py-1 uppercase mb-4 border-2 border-black">
                {t("beforeBadge")}
              </div>
              <h3 className="text-2xl font-black uppercase tracking-tight mb-4 text-red-500">
                {t("beforeTitle")}
              </h3>
              <ul className="space-y-4 font-bold text-sm">
                <li className="flex items-start gap-3">
                  <span className="w-6 h-6 rounded-none bg-red-500/20 text-red-500 border-2 border-red-500 flex items-center justify-center shrink-0 font-mono text-xs font-black">✕</span>
                  <span><strong>{t("before1Title")}</strong> {t("before1Desc")}</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="w-6 h-6 rounded-none bg-red-500/20 text-red-500 border-2 border-red-500 flex items-center justify-center shrink-0 font-mono text-xs font-black">✕</span>
                  <span><strong>{t("before2Title")}</strong> {t("before2Desc")}</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="w-6 h-6 rounded-none bg-red-500/20 text-red-500 border-2 border-red-500 flex items-center justify-center shrink-0 font-mono text-xs font-black">✕</span>
                  <span><strong>{t("before3Title")}</strong> {t("before3Desc")}</span>
                </li>
              </ul>
            </div>

            {/* The New Way: Calibrated Smart Meter */}
            <div className={`border-4 border-black shadow-[8px_8px_0px_#10B981] p-8 ${isDarkMode ? "bg-zinc-950" : "bg-white"} relative`}>
              <div className="inline-block bg-emerald-600 text-white font-mono font-black text-xs px-2.5 py-1 uppercase mb-4 border-2 border-black">
                {t("afterBadge")}
              </div>
              <h3 className="text-2xl font-black uppercase tracking-tight mb-4 text-emerald-500">
                {t("afterTitle")}
              </h3>
              <ul className="space-y-4 font-bold text-sm">
                <li className="flex items-start gap-3">
                  <span className="w-6 h-6 rounded-none bg-emerald-500/20 text-emerald-500 border-2 border-emerald-500 flex items-center justify-center shrink-0 font-mono text-xs font-black">✓</span>
                  <span><strong>{t("after1Title")}</strong> {t("after1Desc")}</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="w-6 h-6 rounded-none bg-emerald-500/20 text-emerald-500 border-2 border-emerald-500 flex items-center justify-center shrink-0 font-mono text-xs font-black">✓</span>
                  <span><strong>{t("after2Title")}</strong> {t("after2Desc")}</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="w-6 h-6 rounded-none bg-emerald-500/20 text-emerald-500 border-2 border-emerald-500 flex items-center justify-center shrink-0 font-mono text-xs font-black">✓</span>
                  <span><strong>{t("after3Title")}</strong> {t("after3Desc")}</span>
                </li>
              </ul>
            </div>
          </div>
        </div>
      </section>

      {/* ============================================================== */}
      {/* 5.5 INTERACTIVE MOTION GALLERY: DEBRE MARKOS IN MOTION        */}
      {/* ============================================================== */}
      <section id="fleet-gallery" className={`py-24 border-b-4 border-black ${isDarkMode ? "bg-[#0A0A0A]" : "bg-zinc-100"}`}>
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center max-w-3xl mx-auto mb-16 space-y-4">
            <div className="inline-block bg-[#FFC72C] text-black px-3 py-1 border-2 border-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#000000]">
              {t("galleryBadge")}
            </div>
            <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight">
              {t("galleryTitle")}
            </h2>
            <p className={`text-base sm:text-lg font-medium ${isDarkMode ? "text-zinc-400" : "text-zinc-600"}`}>
              {t("gallerySubtitle")}
            </p>
          </div>

          <MotionGallerySlider variant="showcase" isDarkMode={isDarkMode} />
        </div>
      </section>

      {/* ============================================================== */}
      {/* 6. DUAL SERVICE ENGINE: RIDE HAILING & PARCEL DELIVERY          */}
      {/* ============================================================== */}
      <section id="services" className={`py-24 border-b-4 border-black ${isDarkMode ? "bg-[#121212]" : "bg-white"} transition-colors`}>
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center max-w-3xl mx-auto mb-16 space-y-4">
            <div className="inline-block bg-[#FFC72C] text-black px-3 py-1 border-2 border-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#000000]">
              {t("servicesBadge")}
            </div>
            <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight">
              {t("servicesTitle")}
            </h2>
            <p className={`text-base sm:text-lg font-medium ${isDarkMode ? "text-zinc-400" : "text-zinc-600"}`}>
              {t("servicesSubtitle")}
            </p>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
            {/* Service 1: Ride Hailing */}
            <div className={`border-4 border-black shadow-[8px_8px_0px_#000000] p-8 ${isDarkMode ? "bg-zinc-900" : "bg-amber-50/30"} space-y-6 flex flex-col justify-between`}>
              <div className="space-y-6">
                <div className="flex items-center justify-between">
                  <div className="w-14 h-14 bg-[#FFC72C] border-3 border-black shadow-[4px_4px_0px_#000000] flex items-center justify-center text-black">
                    <Car className="w-8 h-8" />
                  </div>
                  <span className="bg-black text-[#FFC72C] font-mono text-xs font-black px-2.5 py-1 uppercase border border-black">
                    {t("rideAmTitle")}
                  </span>
                </div>

                <div>
                  <h3 className="text-2xl font-black uppercase tracking-tight">{t("rideTitle")}</h3>
                  <p className={`mt-2 font-medium text-sm ${isDarkMode ? "text-zinc-400" : "text-zinc-700"}`}>
                    {t("rideDesc")}
                  </p>
                </div>

                {/* Photo Showcase: Taxi 1 & Taxi 2 */}
                <div className="grid grid-cols-2 gap-3 pt-1">
                  <div className="border-3 border-black bg-black shadow-[4px_4px_0px_#000000] overflow-hidden group relative">
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img
                      src="/images/taxi1.jpeg"
                      alt="Debre Markos Regulated Bajaj Taxi"
                      className="w-full h-36 object-cover filter contrast-105 group-hover:scale-105 transition-transform duration-300"
                    />
                    <span className="absolute bottom-1 left-1 bg-black text-[#FFC72C] font-mono text-[9px] font-black px-1.5 py-0.5 border border-black uppercase">
                      Fleet Unit #01
                    </span>
                  </div>
                  <div className="border-3 border-black bg-black shadow-[4px_4px_0px_#000000] overflow-hidden group relative">
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img
                      src="/images/taxi2.jpeg"
                      alt="Active Smart Meter Bajaj"
                      className="w-full h-36 object-cover filter contrast-105 group-hover:scale-105 transition-transform duration-300"
                    />
                    <span className="absolute bottom-1 left-1 bg-[#FFC72C] text-black font-mono text-[9px] font-black px-1.5 py-0.5 border border-black uppercase">
                      Transit Meter
                    </span>
                  </div>
                </div>

                <div className="space-y-3 font-mono text-xs font-bold">
                  <div className="flex items-center gap-2">
                    <CheckCircle2 className="w-4 h-4 text-[#FFC72C]" />
                    <span>{t("rideFeature1")}</span>
                  </div>
                  <div className="flex items-center gap-2">
                    <CheckCircle2 className="w-4 h-4 text-[#FFC72C]" />
                    <span>{t("rideFeature2")}</span>
                  </div>
                  <div className="flex items-center gap-2">
                    <CheckCircle2 className="w-4 h-4 text-[#FFC72C]" />
                    <span>{t("rideFeature3")}</span>
                  </div>
                </div>
              </div>

              <div className="p-4 border-3 border-black bg-black text-[#FFC72C] font-mono text-xs mt-4">
                {t("rideTariffPill")}
              </div>
            </div>

            {/* Service 2: Parcel Delivery */}
            <div className={`border-4 border-black shadow-[8px_8px_0px_#000000] p-8 ${isDarkMode ? "bg-zinc-900" : "bg-amber-50/30"} space-y-6 flex flex-col justify-between`}>
              <div className="space-y-6">
                <div className="flex items-center justify-between">
                  <div className="w-14 h-14 bg-emerald-400 border-3 border-black shadow-[4px_4px_0px_#000000] flex items-center justify-center text-black">
                    <Package className="w-8 h-8" />
                  </div>
                  <span className="bg-black text-emerald-400 font-mono text-xs font-black px-2.5 py-1 uppercase border border-black">
                    {t("parcelAmTitle")}
                  </span>
                </div>

                <div>
                  <h3 className="text-2xl font-black uppercase tracking-tight">{t("parcelTitle")}</h3>
                  <p className={`mt-2 font-medium text-sm ${isDarkMode ? "text-zinc-400" : "text-zinc-700"}`}>
                    {t("parcelDesc")}
                  </p>
                </div>

                {/* Photo Showcase: Delivery */}
                <div className="pt-1">
                  <div className="border-3 border-black bg-black shadow-[4px_4px_0px_#000000] overflow-hidden group relative">
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img
                      src="/images/delivery.jpeg"
                      alt="Debre Markos Door-to-Door Parcel Delivery"
                      className="w-full h-36 object-cover filter contrast-105 group-hover:scale-105 transition-transform duration-300"
                    />
                    <div className="absolute top-2 right-2 bg-emerald-400 text-black font-mono text-[10px] font-black px-2 py-0.5 border border-black shadow-[2px_2px_0px_#000000] uppercase">
                      4-Digit PIN Handshake
                    </div>
                    <span className="absolute bottom-1 left-1 bg-black text-emerald-400 font-mono text-[9px] font-black px-1.5 py-0.5 border border-black uppercase">
                      Express Courier
                    </span>
                  </div>
                </div>

                <div className="space-y-3 font-mono text-xs font-bold">
                  <div className="flex items-center gap-2">
                    <CheckCircle2 className="w-4 h-4 text-emerald-400" />
                    <span>{t("parcelFeature1")}</span>
                  </div>
                  <div className="flex items-center gap-2">
                    <CheckCircle2 className="w-4 h-4 text-emerald-400" />
                    <span>{t("parcelFeature2")}</span>
                  </div>
                  <div className="flex items-center gap-2">
                    <CheckCircle2 className="w-4 h-4 text-emerald-400" />
                    <span>{t("parcelFeature3")}</span>
                  </div>
                </div>
              </div>

              <div className="p-4 border-3 border-black bg-black text-emerald-400 font-mono text-xs mt-4">
                {t("parcelTariffPill")}
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* ============================================================== */}
      {/* 7. THE TRI-SYSTEM ARCHITECTURE & REAL APP SCREENSHOT SHOWCASE   */}
      {/* ============================================================== */}
      <section id="apps" className="py-24 border-b-4 border-black">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center max-w-3xl mx-auto mb-16 space-y-4">
            <div className="inline-block bg-[#FFC72C] text-black px-3 py-1 border-2 border-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#000000]">
              {t("appsBadge")}
            </div>
            <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight">
              {t("appsTitle")}
            </h2>
            <p className={`text-base sm:text-lg font-medium ${isDarkMode ? "text-zinc-400" : "text-zinc-600"}`}>
              {t("appsSubtitle")}
            </p>
          </div>

          {/* Interactive Subsystem Switcher Tabs */}
          <div className="flex justify-center mb-12">
            <div className="inline-flex border-4 border-black shadow-[6px_6px_0px_#000000] p-1.5 gap-2 bg-black">
              <button
                onClick={() => setActiveAppTab("passenger")}
                className={`px-4 sm:px-6 py-2.5 font-black text-xs sm:text-sm uppercase tracking-wider transition-all ${
                  activeAppTab === "passenger" ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]" : "text-white hover:text-[#FFC72C]"
                }`}
              >
                {t("appTabPassenger")}
              </button>
              <button
                onClick={() => setActiveAppTab("driver")}
                className={`px-4 sm:px-6 py-2.5 font-black text-xs sm:text-sm uppercase tracking-wider transition-all ${
                  activeAppTab === "driver" ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]" : "text-white hover:text-[#FFC72C]"
                }`}
              >
                {t("appTabDriver")}
              </button>
              <button
                onClick={() => setActiveAppTab("admin")}
                className={`px-4 sm:px-6 py-2.5 font-black text-xs sm:text-sm uppercase tracking-wider transition-all ${
                  activeAppTab === "admin" ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]" : "text-white hover:text-[#FFC72C]"
                }`}
              >
                {t("appTabAdmin")}
              </button>
            </div>
          </div>

          {/* Tab Content 1: Passenger App */}
          {activeAppTab === "passenger" && (
            <div className={`border-4 border-black shadow-[10px_10px_0px_#000000] p-8 ${isDarkMode ? "bg-zinc-900" : "bg-white"} grid grid-cols-1 lg:grid-cols-12 gap-8 items-center`}>
              <div className="lg:col-span-6 space-y-6">
                <span className="bg-[#FFC72C] text-black border-2 border-black font-mono font-black text-xs px-2.5 py-1 uppercase">
                  FLUTTER ANDROID CLIENT • PASSENGER
                </span>
                <h3 className="text-3xl font-black uppercase tracking-tight">{t("passengerClientTitle")}</h3>
                <p className={`font-medium ${isDarkMode ? "text-zinc-300" : "text-zinc-700"}`}>
                  {t("passengerClientDesc")}
                </p>
                <div className="space-y-3 font-mono text-xs font-bold">
                  <div className="p-3 border-2 border-black bg-zinc-800 text-white flex items-center justify-between">
                    <span>{isAmharic ? "• 158 ባለ ሁለት ቋንቋ መለያ ቦታዎች" : "• 158 Bilingual Debre Markos Landmarks"}</span>
                    <span className="text-[#FFC72C]">Amharic & English</span>
                  </div>
                  <div className="p-3 border-2 border-black bg-zinc-800 text-white flex items-center justify-between">
                    <span>{isAmharic ? "• 0.00 ዶላር የካርታ አጠቃቀም" : "• Zero-Cost Map Layer"}</span>
                    <span className="text-emerald-400">OSM HOT + ESRI Hybrid</span>
                  </div>
                  <div className="p-3 border-2 border-black bg-zinc-800 text-white flex items-center justify-between">
                    <span>{isAmharic ? "• ግልጽና ሕጋዊ የታሪፍ ዋጋ" : "• Verified Fare Transparency"}</span>
                    <span className="text-[#FFC72C]">Exact ETB Pre-Quote</span>
                  </div>
                </div>

                <div className="pt-2">
                  <Link
                    href="/passenger"
                    className="inline-flex items-center gap-3 bg-[#FFC72C] text-black font-black text-sm px-6 py-3.5 border-3 border-black shadow-[5px_5px_0px_#000000] hover:shadow-[7px_7px_0px_#000000] hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-1 active:translate-y-1 active:shadow-none transition-all uppercase tracking-wider"
                  >
                    <Smartphone className="w-5 h-5" />
                    {isAmharic ? "የተሳፋሪ ዌብ አፕሊኬሽን ክፈት ➔" : "Launch Passenger Web App ➔"}
                  </Link>
                </div>
              </div>
              <div className="lg:col-span-6 flex justify-center">
                <div className="border-4 border-black shadow-[8px_8px_0px_#000000] overflow-hidden max-w-sm bg-black">
                  <img
                    src="/images/screenshots/passenger_route_ride_sheet.png"
                    alt="Passenger App Route Preview"
                    className="w-full object-cover"
                  />
                </div>
              </div>
            </div>
          )}

          {/* Tab Content 2: Driver App */}
          {activeAppTab === "driver" && (
            <div className={`border-4 border-black shadow-[10px_10px_0px_#000000] p-8 ${isDarkMode ? "bg-zinc-900" : "bg-white"} grid grid-cols-1 lg:grid-cols-12 gap-8 items-center`}>
              <div className="lg:col-span-6 space-y-6">
                <span className="bg-emerald-400 text-black border-2 border-black font-mono font-black text-xs px-2.5 py-1 uppercase">
                  FLUTTER ANDROID CLIENT • DRIVER
                </span>
                <h3 className="text-3xl font-black uppercase tracking-tight">{t("driverClientTitle")}</h3>
                <p className={`font-medium ${isDarkMode ? "text-zinc-300" : "text-zinc-700"}`}>
                  {t("driverClientDesc")}
                </p>
                <div className="space-y-3 font-mono text-xs font-bold">
                  <div className="p-3 border-2 border-black bg-zinc-800 text-white flex items-center justify-between">
                    <span>{isAmharic ? "• ቅደም ተከተል ጠባቂ የጉዞ አሰራር" : "• Turn-by-Turn State Machine"}</span>
                    <span className="text-emerald-400">Accept ➔ Arrived ➔ Start ➔ End</span>
                  </div>
                  <div className="p-3 border-2 border-black bg-zinc-800 text-white flex items-center justify-between">
                    <span>{isAmharic ? "• ባለ 4 አሃዝ ሚስጥር ቁጥር ማስገቢያ" : "• 4-Digit Recipient OTP Input"}</span>
                    <span className="text-[#FFC72C]">Secure Delivery Closure</span>
                  </div>
                  <div className="p-3 border-2 border-black bg-zinc-800 text-white flex items-center justify-between">
                    <span>{isAmharic ? "• የቀጥታ የጂፒኤስ (GPS) መገኛ ስርጭት" : "• Real-Time GeoFire GPS Stream"}</span>
                    <span className="text-emerald-400">Debre Markos Centric</span>
                  </div>
                </div>

                <div className="pt-2">
                  <Link
                    href="/driver"
                    className="inline-flex items-center gap-3 bg-[#10B981] text-black font-black text-sm px-6 py-3.5 border-3 border-black shadow-[5px_5px_0px_#000000] hover:shadow-[7px_7px_0px_#000000] hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-1 active:translate-y-1 active:shadow-none transition-all uppercase tracking-wider"
                  >
                    <Car className="w-5 h-5" />
                    {isAmharic ? "የአሽከርካሪ ዲጂታል ሚተር ክፈት ➔" : "Launch Driver Web Meter ➔"}
                  </Link>
                </div>
              </div>
              <div className="lg:col-span-6 flex justify-center">
                <div className="border-4 border-black shadow-[8px_8px_0px_#000000] overflow-hidden max-w-sm bg-black">
                  <img
                    src="/images/screenshots/driver_accepted_trip.png"
                    alt="Driver App Active Trip"
                    className="w-full object-cover"
                  />
                </div>
              </div>
            </div>
          )}

          {/* Tab Content 3: Municipal Admin Web Console */}
          {activeAppTab === "admin" && (
            <div className={`border-4 border-black shadow-[10px_10px_0px_#000000] p-8 ${isDarkMode ? "bg-zinc-900" : "bg-white"} grid grid-cols-1 lg:grid-cols-12 gap-8 items-center`}>
              <div className="lg:col-span-6 space-y-6">
                <span className="bg-[#FFC72C] text-black border-2 border-black font-mono font-black text-xs px-2.5 py-1 uppercase">
                  NEXT.JS 14 MUNICIPAL CONTROL PLATFORM
                </span>
                <h3 className="text-3xl font-black uppercase tracking-tight">{t("adminClientTitle")}</h3>
                <p className={`font-medium ${isDarkMode ? "text-zinc-300" : "text-zinc-700"}`}>
                  {t("adminClientDesc")}
                </p>
                <div className="space-y-3 font-mono text-xs font-bold">
                  <div className="p-3 border-2 border-black bg-zinc-800 text-white flex items-center justify-between">
                    <span>{isAmharic ? "• የቀጥታ የባጃጆች የቴሌሜትሪ ክትትል" : "• Real-time Live Fleet Telemetry"}</span>
                    <span className="text-[#FFC72C]">Active Bajaj Coordinates</span>
                  </div>
                  <div className="p-3 border-2 border-black bg-zinc-800 text-white flex items-center justify-between">
                    <span>{isAmharic ? "• የታሪፍ ማስተካከያ ፓነል" : "• Tariff Calibration GUI"}</span>
                    <span className="text-emerald-400">Base, Km, & Surge Controls</span>
                  </div>
                  <div className="p-3 border-2 border-black bg-zinc-800 text-white flex items-center justify-between">
                    <span>{isAmharic ? "• የአሽከርካሪ ዶሴ እና መታወቂያ ማረጋገጫ" : "• Driver Dossier & Kebele ID Check"}</span>
                    <span className="text-[#FFC72C]">Document Vetting</span>
                  </div>
                </div>

                <div className="pt-2">
                  <Link
                    href="/dashboard"
                    className="inline-flex items-center gap-3 bg-[#FFC72C] text-black font-black text-sm px-6 py-3.5 border-3 border-black shadow-[5px_5px_0px_#000000] hover:shadow-[7px_7px_0px_#000000] hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-1 active:translate-y-1 active:shadow-none transition-all uppercase tracking-wider"
                  >
                    <ShieldCheck className="w-5 h-5" />
                    {isAmharic ? "የማዘጋጃ ቤት መቆጣጠሪያ ፓነል ክፈት ➔" : "Launch Municipal Admin Console ➔"}
                  </Link>
                </div>
              </div>
              <div className="lg:col-span-6 flex justify-center">
                <div className="border-4 border-black shadow-[8px_8px_0px_#000000] overflow-hidden w-full bg-black">
                  <img
                    src="/images/screenshots/02_overview_dashboard.png"
                    alt="Admin Panel Live Overview"
                    className="w-full object-cover"
                  />
                </div>
              </div>
            </div>
          )}
        </div>
      </section>

      {/* ============================================================== */}
      {/* 8. ZERO-USD MAPPING INNOVATION SHOWCASE                         */}
      {/* ============================================================== */}
      <section className={`py-24 border-b-4 border-black ${isDarkMode ? "bg-[#0A0A0A]" : "bg-zinc-100"}`}>
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="border-4 border-black bg-[#FFC72C] text-black p-8 sm:p-12 shadow-[12px_12px_0px_#000000] relative">
            <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-center">
              <div className="lg:col-span-8 space-y-4">
                <div className="inline-block bg-black text-[#FFC72C] font-mono font-black text-xs px-3 py-1 uppercase border-2 border-black">
                  {t("mapBadge")}
                </div>
                <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight text-white">
                  {t("mapTitle")}
                </h2>
                <p className="font-medium text-base sm:text-lg leading-relaxed text-zinc-900">
                  {t("mapDesc")}
                </p>
                <div className="grid grid-cols-2 sm:grid-cols-3 gap-4 pt-4 font-mono text-xs font-black">
                  <div className="p-3 bg-black text-white border-2 border-black shadow-[3px_3px_0px_#FFFFFF]">
                    <span className="block text-[#FFC72C] text-lg">$0.00 USD</span>
                    <span>{t("mapBillPill")}</span>
                  </div>
                  <div className="p-3 bg-black text-white border-2 border-black shadow-[3px_3px_0px_#FFFFFF]">
                    <span className="block text-[#FFC72C] text-lg">158</span>
                    <span>{t("mapLandmarksPill")}</span>
                  </div>
                  <div className="p-3 bg-black text-white border-2 border-black shadow-[3px_3px_0px_#FFFFFF]">
                    <span className="block text-emerald-400 text-lg">100%</span>
                    <span>{t("mapOfflinePill")}</span>
                  </div>
                </div>
              </div>

              <div className="lg:col-span-4 flex justify-center">
                <div className="border-4 border-black shadow-[8px_8px_0px_#000000] overflow-hidden bg-black max-w-xs">
                  <img
                    src="/images/screenshots/04_live_map_satellite.png"
                    alt="ESRI Satellite Live Layer"
                    className="w-full object-cover"
                  />
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* ============================================================== */}
      {/* 9. INTERACTIVE 158 LANDMARKS EXPLORER                           */}
      {/* ============================================================== */}
      <section id="landmarks" className={`py-24 border-b-4 border-black ${isDarkMode ? "bg-[#121212]" : "bg-white"} transition-colors`}>
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center max-w-3xl mx-auto mb-16 space-y-4">
            <div className="inline-block bg-[#FFC72C] text-black px-3 py-1 border-2 border-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#000000]">
              {t("landmarksBadge")}
            </div>
            <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight">
              {t("landmarksTitle")}
            </h2>
            <p className={`text-base sm:text-lg font-medium ${isDarkMode ? "text-zinc-400" : "text-zinc-600"}`}>
              {t("landmarksSubtitle")}
            </p>
          </div>

          {/* Search & Filter Bar */}
          <div className="max-w-4xl mx-auto mb-8 space-y-4">
            <div className="relative">
              <input
                type="text"
                placeholder={t("landmarksSearchPlaceholder")}
                value={landmarkSearch}
                onChange={(e) => setLandmarkSearch(e.target.value)}
                className={`w-full p-4 pl-12 border-4 border-black font-bold text-base shadow-[6px_6px_0px_#000000] focus:outline-none focus:bg-[#FFC72C]/10 ${
                  isDarkMode ? "bg-zinc-900 text-white" : "bg-white text-black"
                }`}
              />
              <Search className="w-6 h-6 absolute left-4 top-4.5 text-[#FFC72C]" />
            </div>

            {/* Category Pills */}
            <div className="flex flex-wrap gap-2">
              {categories.map((cat) => (
                <button
                  key={cat.id}
                  onClick={() => setSelectedCategory(cat.id)}
                  className={`px-3.5 py-1.5 border-2 border-black font-mono font-black text-xs uppercase transition-all ${
                    selectedCategory === cat.id
                      ? "bg-[#FFC72C] text-black shadow-[3px_3px_0px_#000000] -translate-x-0.5 -translate-y-0.5"
                      : "bg-zinc-800 text-zinc-300 hover:bg-zinc-700"
                  }`}
                >
                  {cat.label}
                </button>
              ))}
            </div>
          </div>

          {/* Landmarks Grid */}
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6 max-w-6xl mx-auto">
            {filteredLandmarks.map((lm) => (
              <div
                key={lm.id}
                className={`border-3 border-black p-5 shadow-[5px_5px_0px_#000000] hover:shadow-[7px_7px_0px_#FFC72C] hover:-translate-x-0.5 hover:-translate-y-0.5 transition-all ${
                  isDarkMode ? "bg-zinc-900" : "bg-zinc-50"
                }`}
              >
                <div className="flex items-center justify-between mb-2">
                  <span className="font-mono text-[10px] font-black bg-black text-[#FFC72C] px-2 py-0.5 uppercase border border-black">
                    {lm.id}
                  </span>
                  <span className="font-mono text-xs font-bold text-emerald-400">{lm.kebele}</span>
                </div>
                <h4 className="font-black text-base uppercase tracking-tight">{isAmharic ? lm.nameAm : lm.name}</h4>
                <p className="font-bold text-sm text-[#FFC72C] mt-0.5">{isAmharic ? lm.name : lm.nameAm}</p>
                <div className="mt-4 pt-3 border-t-2 border-dashed border-zinc-700 flex items-center justify-between font-mono text-[11px] opacity-75">
                  <span>{isAmharic ? "ምድብ፦ " : "Category: "}{lm.cat}</span>
                  <span>{lm.lat.toFixed(4)}, {lm.lng.toFixed(4)}</span>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* ============================================================== */}
      {/* 10. DRIVER VETTING & MUNICIPAL REGULATORY DOSSIER               */}
      {/* ============================================================== */}
      <section className="py-24 border-b-4 border-black">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center max-w-3xl mx-auto mb-16 space-y-4">
            <div className="inline-block bg-[#FFC72C] text-black px-3 py-1 border-2 border-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#000000]">
              {t("driverVettingBadge")}
            </div>
            <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight">
              {t("driverVettingTitle")}
            </h2>
            <p className={`text-base sm:text-lg font-medium ${isDarkMode ? "text-zinc-400" : "text-zinc-600"}`}>
              {t("driverVettingSubtitle")}
            </p>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-6">
            <div className={`border-3 border-black p-6 shadow-[6px_6px_0px_#000000] ${isDarkMode ? "bg-zinc-900" : "bg-white"} space-y-3`}>
              <div className="w-12 h-12 bg-[#FFC72C] text-black border-2 border-black flex items-center justify-center font-black text-xl">
                01
              </div>
              <h4 className="font-black text-lg uppercase tracking-tight">{t("doc1Title")}</h4>
              <p className="text-xs font-medium opacity-80">
                {t("doc1Desc")}
              </p>
            </div>

            <div className={`border-3 border-black p-6 shadow-[6px_6px_0px_#000000] ${isDarkMode ? "bg-zinc-900" : "bg-white"} space-y-3`}>
              <div className="w-12 h-12 bg-[#FFC72C] text-black border-2 border-black flex items-center justify-center font-black text-xl">
                02
              </div>
              <h4 className="font-black text-lg uppercase tracking-tight">{t("doc2Title")}</h4>
              <p className="text-xs font-medium opacity-80">
                {t("doc2Desc")}
              </p>
            </div>

            <div className={`border-3 border-black p-6 shadow-[6px_6px_0px_#000000] ${isDarkMode ? "bg-zinc-900" : "bg-white"} space-y-3`}>
              <div className="w-12 h-12 bg-[#FFC72C] text-black border-2 border-black flex items-center justify-center font-black text-xl">
                03
              </div>
              <h4 className="font-black text-lg uppercase tracking-tight">{t("doc3Title")}</h4>
              <p className="text-xs font-medium opacity-80">
                {t("doc3Desc")}
              </p>
            </div>

            <div className={`border-3 border-black p-6 shadow-[6px_6px_0px_#000000] ${isDarkMode ? "bg-zinc-900" : "bg-white"} space-y-3`}>
              <div className="w-12 h-12 bg-[#FFC72C] text-black border-2 border-black flex items-center justify-center font-black text-xl">
                04
              </div>
              <h4 className="font-black text-lg uppercase tracking-tight">{t("doc4Title")}</h4>
              <p className="text-xs font-medium opacity-80">
                {t("doc4Desc")}
              </p>
            </div>
          </div>
        </div>
      </section>

      {/* ============================================================== */}
      {/* 11. ADMIN-ONLY PLATFORM METRICS                                */}
      {/* ============================================================== */}
      {role === "admin" && (
      <section className={`py-24 border-b-4 border-black ${isDarkMode ? "bg-[#0A0A0A]" : "bg-amber-50/30"}`}>
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          {overviewError && (
            <p role="alert" className="mb-6 border border-red-800 bg-red-950/60 p-3 text-xs text-red-200">
              Could not refresh municipal statistics: {overviewError}
            </p>
          )}
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-6 text-center">
            <div className="border-4 border-black bg-[#FFC72C] text-black p-6 shadow-[6px_6px_0px_#000000]">
              <span className="font-mono text-xs font-black uppercase tracking-wider block mb-1">
                {isAmharic ? "ተንቀሳቃሽ ባጃጆች" : "Active Fleet"}
              </span>
              <span className="text-4xl sm:text-5xl font-black block tracking-tight">
                {activeFleetCount ?? "—"}
              </span>
              <span className="font-mono text-[11px] font-bold mt-2 block text-zinc-900">
                {isAmharic ? "በመስመር ላይ ያሉ" : "Bajajs Online Now"}
              </span>
            </div>

            <div className={`border-4 border-black p-6 shadow-[6px_6px_0px_#000000] ${isDarkMode ? "bg-zinc-900 text-white" : "bg-white text-black"}`}>
              <span className="font-mono text-xs font-black uppercase tracking-wider block mb-1">
                {isAmharic ? "የተመዘገቡ አሽከርካሪዎች" : "Registered Drivers"}
              </span>
              <span className="text-4xl sm:text-5xl font-black block tracking-tight text-[#FFC72C]">
                {totalDriversCount ?? "—"}
              </span>
              <span className="font-mono text-[11px] font-bold mt-2 block">
                {isAmharic ? "ሁሉም የምዝገባ ሁኔታዎች" : "All registration statuses"}
              </span>
            </div>

            <div className={`border-4 border-black p-6 shadow-[6px_6px_0px_#000000] ${isDarkMode ? "bg-zinc-900 text-white" : "bg-white text-black"}`}>
              <span className="font-mono text-xs font-black uppercase tracking-wider block mb-1">
                {isAmharic ? "ጠቅላላ ጉዞዎች" : "Trips Recorded"}
              </span>
              <span className="text-4xl sm:text-5xl font-black block tracking-tight text-[#FFC72C]">
                {totalTripsCount ?? "—"}
              </span>
              <span className="font-mono text-[11px] font-bold mt-2 block">
                {isAmharic ? "ሁሉም የጉዞ ሁኔታዎች" : "All trip statuses"}
              </span>
            </div>

            <div className="border-4 border-black bg-[#FFC72C] text-black p-6 shadow-[6px_6px_0px_#000000]">
              <span className="font-mono text-xs font-black uppercase tracking-wider block mb-1">
                {isAmharic ? "የተጠናቀቁ ጉዞ ክፍያዎች" : "Completed Trip Volume"}
              </span>
              <span className="text-3xl sm:text-4xl font-black block tracking-tight">
                {isAmharic
                  ? `${totalRevenueETB === null ? "—" : Number(totalRevenueETB).toLocaleString()} ብር`
                  : `ETB ${totalRevenueETB === null ? "—" : Number(totalRevenueETB).toLocaleString()}`}
              </span>
              <span className="font-mono text-[11px] font-bold mt-2 block text-zinc-900">
                {isAmharic ? "የክፍያ አቅራቢ ማረጋገጫ አይደለም" : "Not provider-settled revenue"}
              </span>
            </div>
          </div>
        </div>
      </section>
      )}

      {/* ============================================================== */}
      {/* 12. VOICES OF DEBRE MARKOS (CITIZEN & DRIVER TESTIMONIALS)     */}
      {/* ============================================================== */}
      <section className={`py-24 border-b-4 border-black ${isDarkMode ? "bg-[#121212]" : "bg-white"} transition-colors`}>
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center max-w-3xl mx-auto mb-16 space-y-4">
            <div className="inline-block bg-[#FFC72C] text-black px-3 py-1 border-2 border-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#000000]">
              {isAmharic ? "የማህበረሰብ ምስክርነቶች" : "COMMUNITY VOICES"}
            </div>
            <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight">
              {isAmharic ? "በደብረ ማርቆስ የታመነ" : "Trusted by Debre Markos"}
            </h2>
            <p className={`text-base sm:text-lg font-medium ${isDarkMode ? "text-zinc-400" : "text-zinc-600"}`}>
              {isAmharic
                ? "በምስራቅ ጎጃም የመድረኩ ተጠቃሚ ከሆኑ ተማሪዎች፣ ነጋዴዎች እና ባጃጅ አሽከርካሪዎች የተሰጡ አስተያየቶች።"
                : "Hear from students, daily commuters, and Bajaj drivers using the platform across East Gojjam."}
            </p>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
            <div className={`border-3 border-black p-6 shadow-[6px_6px_0px_#000000] ${isDarkMode ? "bg-zinc-900" : "bg-zinc-50"} space-y-4`}>
              <div className="flex items-center gap-1 text-[#FFC72C]">
                {"★".repeat(5)}
              </div>
              <p className="font-medium text-sm italic">
                {isAmharic
                  ? "«ከምኒልክ አደባባይ ወደ ደብረ ማርቆስ ዩኒቨርሲቲ በምሽት መጓዝ አሽከርካሪው የፈለገውን ዋጋ ይጠይቅ ነበር። አሁን ግን ታሪፉ በሜትሩ የተወሰነ ነው—ምንም ክርክር እና ጭንቀት የለም።»"
                  : "“Traveling between Menelik Square and Debre Markos University late at night used to cost whatever the driver felt like asking. Now the fare is fixed on the meter—no arguments, no stress.”"}
              </p>
              <div className="pt-2 border-t border-zinc-700">
                <span className="font-black text-sm block">{isAmharic ? "ዮሐንስ ተ." : "Yohannes T."}</span>
                <span className="text-xs font-mono opacity-70">
                  {isAmharic ? "የደ/ማ/ዩ የምህንድስና ተማሪ • ቀበሌ 07" : "DMU Engineering Student • Kebele 07"}
                </span>
              </div>
            </div>

            <div className={`border-3 border-black p-6 shadow-[6px_6px_0px_#000000] ${isDarkMode ? "bg-zinc-900" : "bg-zinc-50"} space-y-4`}>
              <div className="flex items-center gap-1 text-[#FFC72C]">
                {"★".repeat(5)}
              </div>
              <p className="font-medium text-sm italic">
                {isAmharic
                  ? "«ጎጃም በር ላይ የመኪና መለዋወጫ ሱቅ አለኝ። ለቀበሌ 04 ጋራዦች እቃ ለመላክ በየቀኑ የጥቅል ማድረሻውን እንጠቀማለን። ባለ 4 አሃዝ ሚስጥር ቁጥሩ ደንበኛው እቃውን በትክክል መቀበሉን 100% እንድተማመን ያደርገኛል።»"
                  : "“I run an auto parts shop in Gojjam Ber. We use the parcel delivery service daily to send spares to garages in Kebele 04. The 4-digit PIN gives me 100% confidence that the customer received it.”"}
              </p>
              <div className="pt-2 border-t border-zinc-700">
                <span className="font-black text-sm block">{isAmharic ? "አልማዝ ከ." : "Almaz K."}</span>
                <span className="text-xs font-mono opacity-70">
                  {isAmharic ? "ነጋዴ • ጎጃም በር" : "Retail Merchant • Gojjam Ber"}
                </span>
              </div>
            </div>

            <div className={`border-3 border-black p-6 shadow-[6px_6px_0px_#000000] ${isDarkMode ? "bg-zinc-900" : "bg-zinc-50"} space-y-4`}>
              <div className="flex items-center gap-1 text-[#FFC72C]">
                {"★".repeat(5)}
              </div>
              <p className="font-medium text-sm italic">
                {isAmharic
                  ? "«ተሳፋሪዎች ሜትሩን ያከብሩታል። በትክክለኛ ርቀት የተሰላውን የብር ሂሳብ ሲመለከቱ ያለምንም ክርክር ይከፍላሉ። የእለት ገቢዬ ጨምሯል እንዲሁም አስተማማኝ ሆኗል።»"
                  : "“Passengers respect the meter. When they see the digital ETB calculation based on real distance, they pay without arguing. My daily earnings are higher and more consistent.”"}
              </p>
              <div className="pt-2 border-t border-zinc-700">
                <span className="font-black text-sm block">{isAmharic ? "ሙሉጌታ በ." : "Mulugeta B."}</span>
                <span className="text-xs font-mono opacity-70">
                  {isAmharic ? "የባጃጅ አሽከርካሪ (ታርጋ 03-A2814)" : "Bajaj Operator (Plate 03-A2814)"}
                </span>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* ============================================================== */}
      {/* 13. MUNICIPAL REGULATORY FAQ ACCORDION                          */}
      {/* ============================================================== */}
      <section id="faq" className="py-24 border-b-4 border-black">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center max-w-2xl mx-auto mb-16 space-y-4">
            <div className="inline-block bg-[#FFC72C] text-black px-3 py-1 border-2 border-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#000000]">
              {t("faqBadge")}
            </div>
            <h2 className="text-3xl sm:text-5xl font-black uppercase tracking-tight">
              {t("faqTitle")}
            </h2>
            <p className={`text-base font-medium ${isDarkMode ? "text-zinc-400" : "text-zinc-600"}`}>
              {t("faqSubtitle")}
            </p>
          </div>

          <div className="space-y-4">
            {faqs.map((faq, i) => (
              <div
                key={i}
                className={`border-3 border-black shadow-[5px_5px_0px_#000000] transition-all ${
                  isDarkMode ? "bg-zinc-900" : "bg-white"
                }`}
              >
                <button
                  onClick={() => setExpandedFaq(expandedFaq === i ? null : i)}
                  className="w-full p-5 text-left font-black text-base sm:text-lg flex items-center justify-between gap-4 uppercase tracking-tight"
                >
                  <span>{faq.q}</span>
                  <ChevronDown className={`w-5 h-5 shrink-0 transition-transform ${expandedFaq === i ? "rotate-180 text-[#FFC72C]" : ""}`} />
                </button>
                {expandedFaq === i && (
                  <div className="px-5 pb-5 pt-1 border-t-2 border-dashed border-zinc-700 font-medium text-sm leading-relaxed opacity-90">
                    {faq.a}
                  </div>
                )}
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* ============================================================== */}
      {/* 14. GRAND NEO-BRUTALIST MUNICIPAL FOOTER                       */}
      {/* ============================================================== */}
      <footer className="bg-black text-white border-t-4 border-black py-16">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 md:grid-cols-12 gap-12 pb-12 border-b-2 border-zinc-800">
            {/* Column 1: Municipal Brand */}
            <div className="md:col-span-5 space-y-4">
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 bg-[#FFC72C] border-2 border-black flex items-center justify-center font-black text-xl text-black">
                  DM
                </div>
                <div>
                  <h3 className="font-black text-lg tracking-tight uppercase">{t("brandName")}</h3>
                  <p className="text-xs font-mono text-[#FFC72C]">{t("brandSub")}</p>
                </div>
              </div>
              <p className="text-zinc-400 text-sm max-w-sm">
                {t("footerSubhead")}
              </p>
              <div className="font-mono text-xs font-bold text-zinc-300">
                {t("footerSupportDispatch")} <span className="text-[#FFC72C]">+251 58 771 1234</span>
              </div>
            </div>

            {/* Column 2: Navigation Links */}
            <div className="md:col-span-3 space-y-3 font-mono text-xs font-bold">
              <span className="text-[#FFC72C] uppercase tracking-wider block">{t("footerNavTitle")}</span>
              <ul className="space-y-2">
                <li><a href="#fare-calculator" className="hover:text-[#FFC72C] transition-colors">{t("navMeter")}</a></li>
                <li><a href="#services" className="hover:text-[#FFC72C] transition-colors">{t("navServices")}</a></li>
                <li><a href="#fleet-gallery" className="text-[#FFC72C] hover:underline transition-colors font-bold">{t("navGallery")}</a></li>
                <li><a href="#apps" className="hover:text-[#FFC72C] transition-colors">{t("navApps")}</a></li>
                <li><a href="#landmarks" className="hover:text-[#FFC72C] transition-colors">{t("navLandmarks")}</a></li>
                <li><a href="#faq" className="hover:text-[#FFC72C] transition-colors">{t("navFaq")}</a></li>
              </ul>
            </div>

            {/* Column 3: Tech Architecture & Credentials */}
            <div className="md:col-span-4 space-y-3 font-mono text-xs">
              <span className="text-[#FFC72C] uppercase tracking-wider block font-bold">{t("footerTechTitle")}</span>
              <p className="text-zinc-400">
                {t("footerTechDesc")}
              </p>
              <div className="p-3 border border-zinc-700 bg-zinc-950 text-zinc-300 font-bold">
                {t("footerZeroBilledPill")}
              </div>
            </div>
          </div>

          {/* Bottom Copyright Bar */}
          <div className="pt-8 flex flex-col sm:flex-row items-center justify-between gap-4 font-mono text-xs text-zinc-500">
            <span>{t("footerCopyright")}</span>
            <div className="flex items-center gap-4 text-zinc-400">
              <span>{isAmharic ? "ከቀበሌ 01 እስከ 08 ሽፋን" : "Kebele 01–08 Coverage"}</span>
              <span>•</span>
              <span>{isAmharic ? "ምስራቅ ጎጃም፣ አማራ፣ ኢትዮጵያ" : "East Gojjam, Amhara, Ethiopia"}</span>
            </div>
          </div>
        </div>
      </footer>

      {/* ============================================================== */}
      {/* 15. UNIFIED ROLE SIGN-IN / SIGN-UP MODAL (ADMIN, PASSENGER, DRIVER) */}
      {/* ============================================================== */}
      <UnifiedAuthModal
        isOpen={isSignInOpen}
        onClose={() => setIsSignInOpen(false)}
      />
    </div>
  );
}
