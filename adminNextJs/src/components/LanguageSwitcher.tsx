"use client";

import React from "react";
import { useLanguage } from "@/context/LanguageContext";
import { Globe } from "lucide-react";

interface LanguageSwitcherProps {
  variant?: "header" | "compact" | "footer";
  className?: string;
}

export default function LanguageSwitcher({
  variant = "header",
  className = "",
}: LanguageSwitcherProps) {
  const { language, setLanguage } = useLanguage();

  if (variant === "compact") {
    return (
      <div
        className={`inline-flex border-2 border-black bg-black p-0.5 shadow-[2px_2px_0px_#FFC72C] font-mono text-[11px] font-black ${className}`}
      >
        <button
          onClick={() => setLanguage("am")}
          title="ወደ አማርኛ ቀይር"
          className={`px-2 py-1 transition-all flex items-center gap-1 uppercase ${
            language === "am"
              ? "bg-[#FFC72C] text-black shadow-[1px_1px_0px_#FFFFFF]"
              : "text-zinc-400 hover:text-white"
          }`}
        >
          <span>🇪🇹</span>
          <span>አማ</span>
        </button>
        <button
          onClick={() => setLanguage("en")}
          title="Switch to English"
          className={`px-2 py-1 transition-all flex items-center gap-1 uppercase ${
            language === "en"
              ? "bg-[#FFC72C] text-black shadow-[1px_1px_0px_#FFFFFF]"
              : "text-zinc-400 hover:text-white"
          }`}
        >
          <span>🇬🇧</span>
          <span>EN</span>
        </button>
      </div>
    );
  }

  // Header Standard Variant
  return (
    <div
      className={`inline-flex items-center border-3 border-black bg-black p-1 shadow-[3px_3px_0px_#000000] font-mono text-xs font-black ${className}`}
    >
      <button
        onClick={() => setLanguage("am")}
        title="የአማርኛ ቋንቋ ምረጡ"
        className={`px-3 py-1.5 transition-all flex items-center gap-1.5 uppercase ${
          language === "am"
            ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]"
            : "text-zinc-400 hover:text-white"
        }`}
      >
        <span>🇪🇹</span>
        <span>አማርኛ</span>
      </button>

      <button
        onClick={() => setLanguage("en")}
        title="Switch to English"
        className={`px-3 py-1.5 transition-all flex items-center gap-1.5 uppercase ${
          language === "en"
            ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]"
            : "text-zinc-400 hover:text-white"
        }`}
      >
        <span>🇬🇧</span>
        <span>English</span>
      </button>
    </div>
  );
}
