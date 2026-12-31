"use client";

import React from "react";
import Link from "next/link";
import {
  Sparkles,
  ArrowRight,
  Calculator,
  Users,
  MapPin,
  BadgeDollarSign,
  Car,
  ShieldCheck,
  ChevronRight,
  Navigation,
} from "lucide-react";

interface Hero3DImmersiveProps {
  isDarkMode: boolean;
  isAmharic: boolean;
  activeFleetCount: number | null;
  onOpenAuth: () => void;
  t: (key: string) => string;
}

export default function Hero3DImmersive({
  isDarkMode,
  isAmharic,
  activeFleetCount,
  onOpenAuth,
  t,
}: Hero3DImmersiveProps) {
  return (
    <section className="relative w-full min-h-[90vh] flex items-center justify-center overflow-hidden border-b-4 border-black select-none">
      {/* ============================================================== */}
      {/* 1. FULL-SCREEN BACKGROUND IMAGE (dm2.jpeg) & CINEMATIC VIGNETTE */}
      {/* ============================================================== */}
      <div
        className="absolute inset-0 w-full h-full bg-cover bg-center bg-no-repeat transition-transform duration-700 ease-out"
        style={{
          backgroundImage: "url('/images/dm2.jpeg')",
        }}
      />

      {/* Dark gradient overlay for high contrast and readability */}
      <div className="absolute inset-0 bg-gradient-to-b from-black/80 via-black/65 to-black/90 pointer-events-none" />

      {/* Subtle Yellow Brand Accent Glow in the center */}
      <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[600px] h-[350px] bg-[#FFC72C]/10 blur-[120px] rounded-full pointer-events-none" />

      {/* ============================================================== */}
      {/* 2. SIMPLE, CLEAN & HIGH-CONTRAST HERO CONTENT                  */}
      {/* ============================================================== */}
      <div className="relative z-10 max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-16 sm:py-20 text-center flex flex-col items-center">
        
        {/* Top Badge: Tactile Neo-Brutalist Yellow Pill */}
        <div className="inline-flex items-center gap-2 bg-[#FFC72C] text-black px-4 py-1.5 border-3 border-black shadow-[4px_4px_0px_#000000] text-xs font-mono font-black uppercase mb-6 tracking-wide">
          <Sparkles className="w-4 h-4 text-black" />
          <span>
            {isAmharic
              ? "ደብረ ማርቆስ • ይፋዊ ስማርት ሜትር ታክሲና ፈጣን ማድረሻ"
              : "DEBRE MARKOS • OFFICIAL SMART METER TAXI & EXPRESS"}
          </span>
        </div>

        {/* Scaled-Down, Balanced Headline */}
        <h1 className="text-3xl sm:text-5xl lg:text-6xl font-black tracking-tight leading-[1.1] uppercase text-white max-w-4xl">
          {t("heroHeadline1")}{" "}
          <span className="inline-block bg-[#FFC72C] text-black px-3.5 py-1 border-3 border-black shadow-[5px_5px_0px_#000000] mx-1 my-1 rotate-[-0.5deg]">
            {t("heroHeadlineHighlight")}
          </span>{" "}
          {t("heroHeadline2")}
        </h1>

        {/* Clear, Readable Subtitle */}
        <p className="text-sm sm:text-base md:text-lg text-zinc-200 font-medium leading-relaxed max-w-2xl mt-5">
          {t("heroSubhead")}
        </p>

        {/* Primary Action Buttons in High-Contrast Neo-Brutalism */}
        <div className="flex flex-wrap items-center justify-center gap-3 sm:gap-4 mt-8">
          {/* Passenger App Button (Yellow) */}
          <Link
            href="/passenger"
            className="group bg-[#FFC72C] text-black font-black text-xs sm:text-sm px-6 py-3.5 border-3 border-black shadow-[5px_5px_0px_#000000] hover:bg-amber-400 hover:shadow-[7px_7px_0px_#FFFFFF] hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-1 active:translate-y-1 active:shadow-none transition-all flex items-center gap-2.5 uppercase tracking-wider"
          >
            <Car className="w-4 h-4 text-black" />
            <span>{isAmharic ? "ታክሲ ይጥሩ / ዕቃ ይላኩ" : "Book Ride & Delivery"}</span>
            <ArrowRight className="w-4 h-4 text-black group-hover:translate-x-1 transition-transform" />
          </Link>

          {/* Driver Web Meter Button (White) */}
          <Link
            href="/driver"
            className="bg-white text-black font-black text-xs sm:text-sm px-6 py-3.5 border-3 border-black shadow-[5px_5px_0px_#000000] hover:bg-zinc-100 hover:shadow-[7px_7px_0px_#FFC72C] hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-1 active:translate-y-1 active:shadow-none transition-all flex items-center gap-2.5 uppercase tracking-wider"
          >
            <Navigation className="w-4 h-4 text-black" />
            <span>{isAmharic ? "የአሽከርካሪ ሜትር" : "Driver Meter"}</span>
          </Link>

          {/* Fare Calculator Button */}
          <a
            href="#fare-calculator"
            className="bg-black/80 text-white font-black text-xs sm:text-sm px-5 py-3.5 border-3 border-black shadow-[5px_5px_0px_#000000] hover:bg-zinc-900 hover:shadow-[7px_7px_0px_#FFC72C] hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-1 active:translate-y-1 active:shadow-none transition-all flex items-center gap-2 uppercase tracking-wider"
          >
            <Calculator className="w-4 h-4 text-[#FFC72C]" />
            <span>{t("heroCalculateBtn")}</span>
          </a>

          {/* 1-Click Demo Profiles Modal */}
          <button
            onClick={onOpenAuth}
            className="bg-zinc-900 text-zinc-200 font-mono font-bold text-xs px-4 py-3.5 border-3 border-black shadow-[5px_5px_0px_#000000] hover:bg-zinc-800 hover:text-white active:translate-x-1 active:translate-y-1 active:shadow-none transition-all flex items-center gap-2 uppercase tracking-wider"
          >
            <Users className="w-4 h-4 text-[#FFC72C]" />
            <span>{isAmharic ? "መግቢያ" : "Sign In"}</span>
          </button>
        </div>

        {/* Clean, Compact Telemetry Chips Row */}
        <div className="mt-10 p-3 sm:px-6 sm:py-3 bg-black/75 backdrop-blur-md border-3 border-black shadow-[6px_6px_0px_#000000] flex flex-wrap items-center justify-center gap-4 sm:gap-6 font-mono text-xs font-black text-white">
          {activeFleetCount !== null && (
            <>
              <div className="flex items-center gap-2">
                <span className="w-2.5 h-2.5 bg-emerald-400 border border-black rounded-full animate-ping"></span>
                <span className="text-emerald-400">
                  {activeFleetCount} {t("heroFleetOnline")}
                </span>
              </div>
              <div className="h-4 w-px bg-zinc-700 hidden sm:block"></div>
            </>
          )}

          <div className="flex items-center gap-1.5">
            <MapPin className="w-4 h-4 text-[#FFC72C]" />
            <span>{t("heroLandmarksIndexed")}</span>
          </div>

          <div className="h-4 w-px bg-zinc-700 hidden sm:block"></div>

          <div className="flex items-center gap-1.5">
            <ShieldCheck className="w-4 h-4 text-[#FFC72C]" />
            <span>4-DIGIT PIN OTP</span>
          </div>

          <div className="h-4 w-px bg-zinc-700 hidden sm:block"></div>

          <div className="flex items-center gap-1.5 text-amber-300">
            <BadgeDollarSign className="w-4 h-4 text-[#FFC72C]" />
            <span>{isAmharic ? "የዋጋ ግምት" : "FARE ESTIMATE"}</span>
          </div>
        </div>

      </div>
    </section>
  );
}
