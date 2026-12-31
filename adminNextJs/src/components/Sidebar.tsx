"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useLanguage } from "@/context/LanguageContext";
import LanguageSwitcher from "@/components/LanguageSwitcher";
import {
  LayoutDashboard,
  Map,
  Car,
  Users,
  Compass,
  Flame,
  BadgeDollarSign,
  LogOut,
  Phone,
  Globe,
  TrendingUp,
  Settings,
  Bell,
  ClipboardCheck,
  Gift,
  FileDown,
  ScrollText,
  ShieldAlert,
  Gauge,
  PackageSearch,
} from "lucide-react";

const NAV_ITEMS = [
  { name: "Overview", am: "ዳሽቦርድ", href: "/dashboard", icon: LayoutDashboard },
  { name: "Analytics", am: "ትንታኔ", href: "/analytics", icon: TrendingUp },
  { name: "Notifications", am: "ማሳወቂያዎች", href: "/notifications", icon: Bell },
  { name: "Live City Map", am: "የከተማ ካርታ", href: "/map", icon: Map },
  { name: "Drivers & Fleet", am: "አሽከርካሪዎች", href: "/drivers", icon: Car },
  { name: "Vehicle Types", am: "የተሽከርካሪ ዓይነቶች", href: "/vehicle-types", icon: Car },
  { name: "Driver Performance", am: "የአሽከርካሪ አፈጻጸም", href: "/driver-performance", icon: Gauge },
  { name: "Cancellation Reviews", am: "የስረዛ ግምገማ", href: "/cancellation-reviews", icon: ClipboardCheck },
  { name: "Safety Alerts", am: "የደህንነት ማንቂያዎች", href: "/safety", icon: ShieldAlert },
  { name: "Lost & Found", am: "የጠፋ እቃ", href: "/lost-and-found", icon: PackageSearch },
  { name: "Passengers", am: "ተሳፋሪዎች", href: "/passengers", icon: Users },
  { name: "Trips & Deliveries", am: "የጉዞ መዝገብ", href: "/trips", icon: Compass },
  { name: "Reports", am: "ሪፖርቶች", href: "/reports", icon: FileDown },
  { name: "Activity Audit", am: "የእንቅስቃሴ መዝገብ", href: "/audit-log", icon: ScrollText },
  { name: "Demand Heatmap", am: "የፍላጎት ካርታ", href: "/heatmap", icon: Flame },
  { name: "Tariff Calibration", am: "የታሪፍ ማስተካከያ", href: "/tariff", icon: BadgeDollarSign },
  { name: "Promos & Rewards", am: "ሽልማቶች", href: "/rewards", icon: Gift },
  { name: "Settings", am: "ቅንብሮች", href: "/settings", icon: Settings },
  { name: "Public Portal", am: "የመግቢያ ገጽ", href: "/", icon: Globe },
];

export default function Sidebar() {
  const pathname = usePathname();
  const { isAmharic } = useLanguage();

  return (
    <aside className="w-64 bg-black border-r-4 border-black flex flex-col flex-shrink-0 text-zinc-200 select-none">
      {/* Brand Header */}
      <div className="p-4 border-b-4 border-black bg-zinc-950 flex items-center justify-between">
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 bg-[#FFC72C] border-2 border-black shadow-[3px_3px_0px_#000000] flex items-center justify-center font-black text-black text-lg">
            DM
          </div>
          <div>
            <h1 className="text-sm font-black tracking-tight text-white flex items-center gap-1.5 uppercase">
              {isAmharic ? "ደብረ ማርቆስ" : "DM TAXI"}
              <span className="text-[10px] px-1.5 py-0.5 bg-[#FFC72C] text-black font-black border border-black font-mono">
                {isAmharic ? "ማዘጋጃ" : "MUNICIPAL"}
              </span>
            </h1>
            <p className="text-[11px] text-zinc-400 font-mono">ደብረ ማርቆስ • v2.0</p>
          </div>
        </div>
      </div>

      {/* Language Changer Pill & Live System Badge */}
      <div className="px-3 pt-3 space-y-2">
        <div className="flex justify-between items-center bg-zinc-900 border-2 border-black p-1.5 shadow-[2px_2px_0px_#FFC72C]">
          <span className="text-[10px] font-mono font-bold text-zinc-400 uppercase">
            {isAmharic ? "ቋንቋ / Lang:" : "Language:"}
          </span>
          <LanguageSwitcher variant="compact" />
        </div>

        <div className="p-2 bg-zinc-900 border-2 border-black flex items-center justify-between">
          <div className="flex items-center gap-2">
            <span className="relative flex h-2.5 w-2.5">
              <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
              <span className="relative inline-flex rounded-full h-2.5 w-2.5 bg-emerald-500"></span>
            </span>
            <span className="text-[11px] font-mono font-black text-emerald-400 uppercase">
              {isAmharic ? "ቀጥታ ስምሪት" : "Live Dispatch"}
            </span>
          </div>
          <span className="text-[10px] font-mono text-zinc-400">RTDB</span>
        </div>
      </div>

      {/* Navigation List */}
      <nav className="flex-1 px-3 space-y-1.5 overflow-y-auto pt-2">
        <div className="px-1 py-1 text-[10px] font-mono font-black text-[#FFC72C] uppercase tracking-widest">
          Main Console
        </div>
        {NAV_ITEMS.map((item) => {
          const Icon = item.icon;
          const isActive = pathname === item.href;
          return (
            <Link
              key={item.href}
              href={item.href}
              className={`group flex items-center justify-between px-3 py-2.5 text-xs font-black uppercase tracking-wider transition-all border-2 border-black ${
                isActive
                  ? "bg-[#FFC72C] text-black shadow-[3px_3px_0px_#FFFFFF] translate-x-1"
                  : "bg-zinc-900 text-zinc-300 hover:text-white hover:bg-zinc-800 hover:shadow-[2px_2px_0px_#FFC72C]"
              }`}
            >
              <div className="flex items-center gap-2.5">
                <Icon className={`w-4 h-4 ${isActive ? "text-white" : "text-[#FFC72C]"}`} />
                <span>{isAmharic ? item.am : item.name}</span>
              </div>
              <span className={`text-[10px] font-mono ${isActive ? "text-white font-black" : "text-zinc-500"}`}>
                {isAmharic ? item.name : item.am}
              </span>
            </Link>
          );
        })}
      </nav>

      {/* Footer / Support */}
      <div className="p-3 border-t-4 border-black bg-zinc-950 space-y-2">
        <div className="px-2.5 py-2 text-[11px] font-mono font-bold text-zinc-300 flex items-center gap-2 bg-zinc-900 border-2 border-black">
          <Phone className="w-3.5 h-3.5 text-[#FFC72C]" />
          <span>Dispatch: +251 58 771 1234</span>
        </div>
        <button
          onClick={() => {
            if (typeof window !== "undefined") {
              localStorage.removeItem("admin_token");
              localStorage.removeItem("dm_admin_logged");
              window.location.href = "/";
            }
          }}
          className="w-full flex items-center justify-center gap-2 px-3 py-2 text-xs font-black uppercase tracking-wider text-white bg-red-600 border-2 border-black shadow-[2px_2px_0px_#FFFFFF] hover:bg-red-500 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all"
        >
          <LogOut className="w-4 h-4" />
          <span>Sign Out / ውጣ</span>
        </button>
      </div>
    </aside>
  );
}
