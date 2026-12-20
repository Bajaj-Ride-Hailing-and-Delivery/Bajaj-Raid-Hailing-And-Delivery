"use client";

import React, { useState, useEffect, useRef } from "react";
import { motion, AnimatePresence, Variants } from "framer-motion";
import { useLanguage } from "@/context/LanguageContext";
import {
  ChevronLeft,
  ChevronRight,
  Play,
  Pause,
  Layers,
  Sparkles,
  MapPin,
  ShieldCheck,
  CheckCircle2,
  Clock,
  Compass,
} from "lucide-react";

export interface GallerySlide {
  id: string;
  src: string;
  alt: string;
  title: string;
  titleAm: string;
  category: string;
  tag: string;
  description: string;
  statLabel: string;
  statValue: string;
  kebele: string;
}

export const GALLERY_SLIDES: GallerySlide[] = [
  {
    id: "dm2",
    src: "/images/dm2.jpeg",
    alt: "Debre Markos Urban Corridor",
    title: "Urban Transit Corridor",
    titleAm: "የደብረ ማርቆስ ከተማ ዋና የትራንስፖርት መስመር",
    category: "URBAN INFRASTRUCTURE",
    tag: "KEBELE 01-08 AXIS",
    description:
      "The primary transit corridor connecting Debre Markos University, Kebele administrative sectors, and commercial market districts.",
    statLabel: "Coverage Index",
    statValue: "158 Landmarks",
    kebele: "Central Transit Beltway",
  },
  {
    id: "delivery",
    src: "/images/delivery.jpeg",
    alt: "Door-to-Door Parcel Delivery",
    title: "4-Digit PIN Parcel Dispatch",
    titleAm: "የጥቅል እና ዕቃ ማድረሻ አገልግሎት",
    category: "EXPRESS LOGISTICS",
    tag: "SECURE HANDSHAKE",
    description:
      "Direct parcel courier service for merchants and residents. Sealed packages released only upon physical recipient 4-digit OTP entry.",
    statLabel: "Security Handshake",
    statValue: "4-Digit OTP",
    kebele: "All 8 Kebeles",
  },
  {
    id: "taxi1",
    src: "/images/taxi1.jpeg",
    alt: "Regulated Debre Markos Bajaj Taxi",
    title: "Municipal Metered Bajaj Fleet",
    titleAm: "የተስተካከለ የታክሲ ሚተር ባጃጅ",
    category: "PASSENGER MOBILITY",
    tag: "FLEET UNIT #042",
    description:
      "Modernized Bajaj taxis outfitted with digital kilometer metering, eliminating arbitrary pricing and street haggling across Debre Markos.",
    statLabel: "Base Calibration",
    statValue: "15.00 ETB",
    kebele: "Kebele 03 / Piassa",
  },
  {
    id: "taxi2",
    src: "/images/taxi2.jpeg",
    alt: "Active Meter Taxi in Transit",
    title: "High-Mobility City Transit",
    titleAm: "ፈጣን እና አስተማማኝ የከተማ ታክሲ",
    category: "RAPID HAILING",
    tag: "GEOFIRE ACTIVE",
    description:
      "Real-time municipal dispatch connecting riders to the nearest verified driver within 300 meters using battery-efficient GeoFire queries.",
    statLabel: "Avg Dispatch",
    statValue: "< 3.5 Mins",
    kebele: "Kebele 05 / Bus Station",
  },
  {
    id: "dmb",
    src: "/images/dmb.jpeg",
    alt: "Debre Markos Central Transport Gateway",
    title: "Municipal Station & Hub Gateway",
    titleAm: "የደብረ ማርቆስ ማዘጋጃ ቤት ዋና ጣቢያ",
    category: "CIVIC TRANSPORTATION",
    tag: "CENTRAL INTERCHANGE",
    description:
      "The heartbeat of East Gojjam transit. Coordinated departure hubs for student corridors, agricultural markets, and municipal centers.",
    statLabel: "Daily Flow",
    statValue: "4,200+ Trips",
    kebele: "Kebele 02 / Menelik Sq",
  },
  {
    id: "iiii",
    src: "/images/iiii.png",
    alt: "Digital Smart Taxi Subsystem",
    title: "Tri-Subsystem Architecture",
    titleAm: "ሦስቱ የዲጂታል ሲስተሙ ክፍሎች",
    category: "SOFTWARE ARCHITECTURE",
    tag: "RTDB REALTIME SYNC",
    description:
      "Comprehensive software integration uniting Flutter Passenger app, Driver Meter terminal, and the Next.js Municipal Admin Command Center.",
    statLabel: "API Cost",
    statValue: "$0.00 USD",
    kebele: "Municipal Cloud Core",
  },
];

interface MotionGallerySliderProps {
  variant?: "hero" | "showcase";
  isDarkMode?: boolean;
}

export default function MotionGallerySlider({
  variant = "showcase",
  isDarkMode = true,
}: MotionGallerySliderProps) {
  const { isAmharic } = useLanguage();
  const [currentIndex, setCurrentIndex] = useState(0);
  const [direction, setDirection] = useState(1); // 1 = next, -1 = prev
  const [animMode, setAnimMode] = useState<"slide" | "fade">("slide");
  const [isPlaying, setIsPlaying] = useState(true);
  const [progress, setProgress] = useState(0);
  const isHoveredRef = useRef(false);

  const SLIDE_DURATION = 5000; // 5 seconds per slide
  const TICK_INTERVAL = 50;

  // Autoplay timer
  useEffect(() => {
    if (!isPlaying) {
      setProgress(0);
      return;
    }

    const timer = setInterval(() => {
      if (isHoveredRef.current) return;

      setProgress((prev) => {
        if (prev >= 100) {
          setDirection(1);
          setCurrentIndex((idx) => (idx + 1) % GALLERY_SLIDES.length);
          return 0;
        }
        return prev + (TICK_INTERVAL / SLIDE_DURATION) * 100;
      });
    }, TICK_INTERVAL);

    return () => clearInterval(timer);
  }, [isPlaying, currentIndex]);

  const goToSlide = (index: number) => {
    setDirection(index > currentIndex ? 1 : -1);
    setCurrentIndex(index);
    setProgress(0);
  };

  const handleNext = () => {
    setDirection(1);
    setCurrentIndex((prev) => (prev + 1) % GALLERY_SLIDES.length);
    setProgress(0);
  };

  const handlePrev = () => {
    setDirection(-1);
    setCurrentIndex(
      (prev) => (prev - 1 + GALLERY_SLIDES.length) % GALLERY_SLIDES.length
    );
    setProgress(0);
  };

  const currentSlide = GALLERY_SLIDES[currentIndex];

  // Motion variants for Slide vs Fade
  const slideVariants: Variants = {
    enter: (dir: number) => ({
      x: dir > 0 ? "100%" : "-100%",
      opacity: 0,
      scale: 0.95,
    }),
    center: {
      x: 0,
      opacity: 1,
      scale: 1,
      transition: {
        x: { type: "spring" as const, stiffness: 300, damping: 30 },
        opacity: { duration: 0.35 },
        scale: { duration: 0.35 },
      },
    },
    exit: (dir: number) => ({
      x: dir > 0 ? "-100%" : "100%",
      opacity: 0,
      scale: 0.95,
      transition: {
        x: { type: "spring" as const, stiffness: 300, damping: 30 },
        opacity: { duration: 0.3 },
      },
    }),
  };

  const fadeVariants: Variants = {
    enter: {
      opacity: 0,
      scale: 0.96,
      filter: "blur(4px)",
    },
    center: {
      opacity: 1,
      scale: 1,
      filter: "blur(0px)",
      transition: {
        duration: 0.45,
        ease: "easeOut",
      },
    },
    exit: {
      opacity: 0,
      scale: 1.04,
      filter: "blur(4px)",
      transition: {
        duration: 0.35,
        ease: "easeIn",
      },
    },
  };

  // -------------------------------------------------------------
  // Compact Hero Variant
  // -------------------------------------------------------------
  if (variant === "hero") {
    return (
      <div
        className="relative z-10 w-full"
        onMouseEnter={() => (isHoveredRef.current = true)}
        onMouseLeave={() => (isHoveredRef.current = false)}
      >
        {/* Main Stage Card */}
        <div className="relative border-4 border-black shadow-[10px_10px_0px_#000000] bg-black overflow-hidden">
          {/* Top Control Bar */}
          <div className="bg-zinc-900 border-b-3 border-black p-2.5 flex items-center justify-between text-white font-mono text-xs">
            <div className="flex items-center gap-2">
              <span className="w-2.5 h-2.5 bg-red-500 border border-black inline-block"></span>
              <span className="w-2.5 h-2.5 bg-[#FFC72C] border border-black inline-block"></span>
              <span className="w-2.5 h-2.5 bg-emerald-400 border border-black inline-block"></span>
              <span className="font-black text-[11px] text-[#FFC72C] ml-2 uppercase">
                MOTION VIEW [{currentIndex + 1}/6]
              </span>
            </div>

            <div className="flex items-center gap-2">
              <button
                onClick={() =>
                  setAnimMode(animMode === "slide" ? "fade" : "slide")
                }
                title="Toggle Slide or Fade Animation"
                className="px-2 py-0.5 border border-black bg-black text-[#FFC72C] hover:bg-[#FFC72C] hover:text-black transition-colors text-[10px] font-black uppercase flex items-center gap-1"
              >
                {animMode === "slide" ? (
                  <>
                    <Layers className="w-3 h-3" /> {isAmharic ? "ወደ ጎን" : "Side Slide"}
                  </>
                ) : (
                  <>
                    <Sparkles className="w-3 h-3" /> {isAmharic ? "ለስላሳ" : "Fade Motion"}
                  </>
                )}
              </button>

              <button
                onClick={() => setIsPlaying(!isPlaying)}
                className="p-1 border border-black bg-black text-white hover:bg-[#FFC72C] transition-colors"
                title={isPlaying ? "Pause Autoplay" : "Resume Autoplay"}
              >
                {isPlaying ? (
                  <Pause className="w-3 h-3" />
                ) : (
                  <Play className="w-3 h-3" />
                )}
              </button>
            </div>
          </div>

          {/* Autoplay Progress Line */}
          {isPlaying && (
            <div className="h-1 bg-zinc-800 w-full overflow-hidden">
              <div
                className="h-full bg-[#FFC72C] transition-all duration-75"
                style={{ width: `${progress}%` }}
              />
            </div>
          )}

          {/* Animated Image Viewport */}
          <div className="relative h-80 sm:h-96 w-full bg-zinc-950 overflow-hidden flex items-center justify-center">
            <AnimatePresence initial={false} custom={direction} mode="wait">
              <motion.div
                key={currentSlide.id + animMode}
                custom={direction}
                variants={animMode === "slide" ? slideVariants : fadeVariants}
                initial="enter"
                animate="center"
                exit="exit"
                className="absolute inset-0 w-full h-full"
              >
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src={currentSlide.src}
                  alt={currentSlide.alt}
                  className="w-full h-full object-cover filter contrast-105"
                />
                <div className="absolute inset-0 bg-gradient-to-t from-black/85 via-black/20 to-black/30 pointer-events-none" />
              </motion.div>
            </AnimatePresence>

            {/* Slide Badges */}
            <div className="absolute top-3 left-3 z-20 flex flex-col gap-1.5 pointer-events-none">
              <span className="inline-block bg-black text-[#FFC72C] border-2 border-black px-2.5 py-0.5 font-mono font-black text-[11px] uppercase shadow-[2px_2px_0px_#FFC72C]">
                {currentSlide.category}
              </span>
              <span className="inline-block bg-[#FFC72C] text-black border-2 border-black px-2 py-0.5 font-mono font-black text-[10px] uppercase shadow-[2px_2px_0px_#000000]">
                {currentSlide.tag}
              </span>
            </div>

            {/* Bottom Slide Info Overlay */}
            <div className="absolute bottom-3 left-3 right-3 z-20 pointer-events-none">
              <div className="bg-black/90 border-2 border-black p-3 backdrop-blur-sm shadow-[4px_4px_0px_#FFC72C]">
                <div className="flex items-center justify-between gap-2 mb-1">
                  <h4 className="font-black text-sm text-white uppercase tracking-tight truncate">
                    {isAmharic ? currentSlide.titleAm : currentSlide.title}
                  </h4>
                  <span className="font-mono text-[10px] text-emerald-400 font-bold shrink-0">
                    {currentSlide.statValue}
                  </span>
                </div>
                <p className="font-mono text-xs text-[#FFC72C] font-bold truncate">
                  {isAmharic ? currentSlide.title : currentSlide.titleAm}
                </p>
              </div>
            </div>

            {/* Left/Right Click Triggers */}
            <button
              onClick={handlePrev}
              className="absolute left-2 top-1/2 -translate-y-1/2 z-30 p-2 bg-black/80 hover:bg-[#FFC72C] text-black border-2 border-black shadow-[2px_2px_0px_#FFFFFF] active:translate-x-0.5 active:translate-y-0.5 transition-all"
              aria-label="Previous Slide"
            >
              <ChevronLeft className="w-5 h-5" />
            </button>
            <button
              onClick={handleNext}
              className="absolute right-2 top-1/2 -translate-y-1/2 z-30 p-2 bg-black/80 hover:bg-[#FFC72C] text-black border-2 border-black shadow-[2px_2px_0px_#FFFFFF] active:translate-x-0.5 active:translate-y-0.5 transition-all"
              aria-label="Next Slide"
            >
              <ChevronRight className="w-5 h-5" />
            </button>
          </div>

          {/* Bottom Dot Navigation */}
          <div className="bg-zinc-950 border-t-3 border-black p-2 flex items-center justify-between">
            <div className="flex gap-1.5">
              {GALLERY_SLIDES.map((slide, idx) => (
                <button
                  key={slide.id}
                  onClick={() => goToSlide(idx)}
                  className={`h-2.5 transition-all border border-black ${
                    currentIndex === idx
                      ? "w-8 bg-[#FFC72C] shadow-[1px_1px_0px_#FFFFFF]"
                      : "w-2.5 bg-zinc-700 hover:bg-zinc-500"
                  }`}
                  aria-label={`Go to slide ${idx + 1}`}
                />
              ))}
            </div>
            <span className="font-mono text-[10px] text-zinc-400 font-bold">
              {currentSlide.kebele}
            </span>
          </div>
        </div>

        {/* Offset Decorative Brutalist Card */}
        <div className="absolute -bottom-8 -left-6 z-20 bg-[#FFC72C] text-black border-3 border-black shadow-[6px_6px_0px_#000000] p-4 max-w-xs rotate-[-2deg]">
          <div className="flex items-center gap-2 font-mono font-black text-xs uppercase mb-1 text-white">
            <ShieldCheck className="w-4 h-4 text-white" />
            Regulated Safety Handshake
          </div>
          <p className="font-bold text-xs leading-tight text-white/90">
            No arbitrary pricing. Every passenger and package is tracked via
            municipal GPS coordinates.
          </p>
        </div>
      </div>
    );
  }

  // -------------------------------------------------------------
  // Full Showcase Variant (for Dedicated Section on Landing Page)
  // -------------------------------------------------------------
  return (
    <div
      className="w-full"
      onMouseEnter={() => (isHoveredRef.current = true)}
      onMouseLeave={() => (isHoveredRef.current = false)}
    >
      {/* Top Controls Bar */}
      <div className="border-4 border-black bg-black text-white p-4 shadow-[6px_6px_0px_#FFC72C] mb-6 flex flex-wrap items-center justify-between gap-4">
        {/* Left: Mode Title & Current Index */}
        <div className="flex items-center gap-3">
          <div className="w-9 h-9 bg-[#FFC72C] border-2 border-black flex items-center justify-center font-mono font-black text-base text-black">
            0{currentIndex + 1}
          </div>
          <div>
            <div className="font-mono text-[11px] text-[#FFC72C] font-black uppercase tracking-wider">
              {isAmharic ? "የማዘጋጃ ቤት ተሽከርካሪዎች በእንቅስቃሴ ላይ" : "MUNICIPAL FLEET VISUALS IN MOTION"}
            </div>
            <h3 className="font-black text-base uppercase tracking-tight text-white">
              {isAmharic ? currentSlide.titleAm : currentSlide.title}
            </h3>
          </div>
        </div>

        {/* Right: Controls & Animation Switcher */}
        <div className="flex flex-wrap items-center gap-2 font-mono text-xs font-black">
          {/* Slide vs Fade Toggle */}
          <div className="flex border-2 border-black bg-zinc-900 p-0.5">
            <button
              onClick={() => setAnimMode("slide")}
              className={`px-3 py-1.5 transition-all uppercase flex items-center gap-1.5 ${
                animMode === "slide"
                  ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]"
                  : "text-zinc-400 hover:text-white"
              }`}
            >
              <Layers className="w-3.5 h-3.5" /> {isAmharic ? "ወደ ጎን አሸብልብ" : "Side Slide"}
            </button>
            <button
              onClick={() => setAnimMode("fade")}
              className={`px-3 py-1.5 transition-all uppercase flex items-center gap-1.5 ${
                animMode === "fade"
                  ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]"
                  : "text-zinc-400 hover:text-white"
              }`}
            >
              <Sparkles className="w-3.5 h-3.5" /> {isAmharic ? "ለስላሳ እይታ" : "Fade Motion"}
            </button>
          </div>

          {/* Autoplay Play/Pause */}
          <button
            onClick={() => setIsPlaying(!isPlaying)}
            className="px-3 py-1.5 border-2 border-black bg-zinc-900 text-white hover:bg-[#FFC72C] transition-colors uppercase flex items-center gap-1.5"
          >
            {isPlaying ? (
              <>
                <Pause className="w-3.5 h-3.5" /> {isAmharic ? "አቁም" : "Pause"}
              </>
            ) : (
              <>
                <Play className="w-3.5 h-3.5" /> {isAmharic ? "አጫውት" : "Auto-Slide"}
              </>
            )}
          </button>

          {/* Arrows */}
          <div className="flex gap-1.5">
            <button
              onClick={handlePrev}
              className="p-1.5 bg-[#FFC72C] text-black border-2 border-black shadow-[3px_3px_0px_#FFFFFF] hover:bg-amber-400 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all"
              aria-label="Previous Slide"
            >
              <ChevronLeft className="w-5 h-5" />
            </button>
            <button
              onClick={handleNext}
              className="p-1.5 bg-[#FFC72C] text-black border-2 border-black shadow-[3px_3px_0px_#FFFFFF] hover:bg-amber-400 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all"
              aria-label="Next Slide"
            >
              <ChevronRight className="w-5 h-5" />
            </button>
          </div>
        </div>
      </div>

      {/* Progress Bar */}
      {isPlaying && (
        <div className="h-1.5 bg-zinc-800 border-2 border-black w-full mb-6 overflow-hidden">
          <div
            className="h-full bg-[#FFC72C] transition-all duration-75"
            style={{ width: `${progress}%` }}
          />
        </div>
      )}

      {/* Main Stage: Two Columns (Image Stage + Detailed Intel Card) */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-stretch">
        {/* Left: Viewport (7 Cols) */}
        <div className="lg:col-span-7 relative border-4 border-black bg-black shadow-[10px_10px_0px_#000000] overflow-hidden min-h-[380px] sm:min-h-[460px] flex items-center justify-center">
          <AnimatePresence initial={false} custom={direction} mode="wait">
            <motion.div
              key={currentSlide.id + animMode}
              custom={direction}
              variants={animMode === "slide" ? slideVariants : fadeVariants}
              initial="enter"
              animate="center"
              exit="exit"
              className="absolute inset-0 w-full h-full"
            >
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img
                src={currentSlide.src}
                alt={currentSlide.alt}
                className="w-full h-full object-cover filter contrast-105"
              />
              <div className="absolute inset-0 bg-gradient-to-t from-black/80 via-transparent to-black/30 pointer-events-none" />
            </motion.div>
          </AnimatePresence>

          {/* Floating Category Stamp */}
          <div className="absolute top-4 left-4 z-20 flex flex-col gap-2 pointer-events-none">
            <span className="inline-block bg-black text-[#FFC72C] border-2 border-black px-3 py-1 font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#FFC72C]">
              {currentSlide.category}
            </span>
            <span className="inline-block bg-[#FFC72C] text-black border-2 border-black px-2.5 py-0.5 font-mono font-black text-[11px] uppercase shadow-[2px_2px_0px_#000000]">
              {currentSlide.tag}
            </span>
          </div>

          {/* Floating Slide Counter Stamp */}
          <div className="absolute top-4 right-4 z-20 pointer-events-none">
            <span className="inline-block bg-black text-white border-2 border-black px-3 py-1 font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#FFFFFF]">
              SLIDE 0{currentIndex + 1} / 06
            </span>
          </div>

          {/* On-Stage Arrow Overlays */}
          <button
            onClick={handlePrev}
            className="absolute left-3 top-1/2 -translate-y-1/2 z-30 p-2.5 bg-black/85 hover:bg-[#FFC72C] text-black border-2 border-black shadow-[3px_3px_0px_#FFFFFF] active:translate-x-0.5 active:translate-y-0.5 transition-all"
            aria-label="Previous Slide"
          >
            <ChevronLeft className="w-6 h-6" />
          </button>
          <button
            onClick={handleNext}
            className="absolute right-3 top-1/2 -translate-y-1/2 z-30 p-2.5 bg-black/85 hover:bg-[#FFC72C] text-black border-2 border-black shadow-[3px_3px_0px_#FFFFFF] active:translate-x-0.5 active:translate-y-0.5 transition-all"
            aria-label="Next Slide"
          >
            <ChevronRight className="w-6 h-6" />
          </button>
        </div>

        {/* Right: Intel Card & Telemetry Details (5 Cols) */}
        <div
          className={`lg:col-span-5 border-4 border-black p-6 sm:p-8 shadow-[10px_10px_0px_#FFC72C] flex flex-col justify-between ${
            isDarkMode ? "bg-zinc-950 text-white" : "bg-white text-black"
          }`}
        >
          <div className="space-y-4">
            <div className="flex items-center justify-between border-b-2 border-dashed border-zinc-700 pb-3 font-mono text-xs">
              <span className="text-[#FFC72C] font-black uppercase flex items-center gap-1.5">
                <MapPin className="w-3.5 h-3.5" /> {currentSlide.kebele}
              </span>
              <span className="bg-emerald-500/10 text-emerald-400 border border-emerald-500 px-2 py-0.5 font-bold uppercase">
                Active Telemetry
              </span>
            </div>

            <div>
              <h3 className="text-2xl sm:text-3xl font-black uppercase tracking-tight">
                {isAmharic ? currentSlide.titleAm : currentSlide.title}
              </h3>
              <p className="font-bold text-base text-[#FFC72C] mt-1">
                {isAmharic ? currentSlide.title : currentSlide.titleAm}
              </p>
            </div>

            <p
              className={`text-sm sm:text-base font-medium leading-relaxed ${
                isDarkMode ? "text-zinc-300" : "text-zinc-700"
              }`}
            >
              {currentSlide.description}
            </p>

            {/* Metric Pills */}
            <div className="grid grid-cols-2 gap-3 pt-2 font-mono">
              <div className="p-3 border-2 border-black bg-zinc-900 text-white shadow-[3px_3px_0px_#FFFFFF]">
                <span className="text-[10px] text-zinc-400 uppercase block font-bold">
                  {isAmharic ? "ዋና መረጃ" : currentSlide.statLabel}
                </span>
                <span className="text-lg font-black text-[#FFC72C]">
                  {currentSlide.statValue}
                </span>
              </div>
              <div className="p-3 border-2 border-black bg-[#FFC72C] text-black shadow-[3px_3px_0px_#000000]">
                <span className="text-[10px] text-zinc-900 uppercase block font-bold">
                  {isAmharic ? "የአኒሜሽን ስልት" : "Animation Style"}
                </span>
                <span className="text-lg font-black uppercase">
                  {animMode === "slide"
                    ? isAmharic
                      ? "ወደ ጎን"
                      : "Side Slide"
                    : isAmharic
                    ? "ለስላሳ"
                    : "Cross-Fade"}
                </span>
              </div>
            </div>
          </div>

          {/* Quick Navigation Buttons */}
          <div className="pt-6 border-t-2 border-zinc-700/60 flex items-center justify-between gap-3">
            <button
              onClick={handlePrev}
              className="flex-1 py-3 px-4 border-2 border-black bg-zinc-900 text-white font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#FFFFFF] hover:bg-zinc-800 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center justify-center gap-2"
            >
              <ChevronLeft className="w-4 h-4" /> {isAmharic ? "ቀዳሚ ምስል" : "Prev Slide"}
            </button>
            <button
              onClick={handleNext}
              className="flex-1 py-3 px-4 border-2 border-black bg-[#FFC72C] text-black font-mono font-black text-xs uppercase shadow-[3px_3px_0px_#FFFFFF] hover:bg-amber-400 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center justify-center gap-2"
            >
              {isAmharic ? "ቀጣይ ምስል" : "Next Slide"} <ChevronRight className="w-4 h-4" />
            </button>
          </div>
        </div>
      </div>

      {/* Bottom Thumbnail Strip */}
      <div className="mt-8">
        <div className="font-mono text-xs font-black uppercase text-zinc-400 mb-3 flex items-center justify-between">
          <span>
            {isAmharic
              ? "ማንኛውንም ምስል በመንካት ይመልከቱ (6 ምስሎች)"
              : "Click Any Image To Jump (6 Gallery Frames)"}
          </span>
          <span className="text-[#FFC72C]">
            {isAmharic
              ? `ምስል 0${currentIndex + 1} ከ 06`
              : `Frame 0${currentIndex + 1} of 06`}
          </span>
        </div>

        <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3">
          {GALLERY_SLIDES.map((slide, idx) => (
            <button
              key={slide.id}
              onClick={() => goToSlide(idx)}
              className={`group relative text-left border-3 border-black overflow-hidden transition-all ${
                currentIndex === idx
                  ? "shadow-[5px_5px_0px_#FFC72C] -translate-y-1 bg-zinc-900"
                  : "shadow-[3px_3px_0px_#000000] hover:-translate-y-0.5 hover:shadow-[4px_4px_0px_#FFC72C] opacity-75 hover:opacity-100 bg-zinc-950"
              }`}
            >
              <div className="h-20 w-full overflow-hidden bg-black relative">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src={slide.src}
                  alt={slide.alt}
                  className="w-full h-full object-cover group-hover:scale-110 transition-transform duration-300"
                />
                {currentIndex === idx && (
                  <div className="absolute inset-0 border-2 border-[#FFC72C] bg-[#FFC72C]/20 pointer-events-none" />
                )}
                <span className="absolute bottom-1 right-1 bg-black text-white px-1 font-mono text-[9px] font-black border border-black">
                  0{idx + 1}
                </span>
              </div>
              <div className="p-2 border-t-2 border-black bg-black text-white font-mono">
                <span className="text-[10px] font-black uppercase block truncate text-[#FFC72C]">
                  {slide.title}
                </span>
                <span className="text-[9px] text-zinc-400 block truncate">
                  {slide.tag}
                </span>
              </div>
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}
