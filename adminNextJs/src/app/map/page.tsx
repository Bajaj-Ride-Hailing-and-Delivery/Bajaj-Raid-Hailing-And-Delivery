"use client";

import dynamic from "next/dynamic";
import Sidebar from "@/components/Sidebar";

const CityMap = dynamic(() => import("@/components/CityMap"), {
  ssr: false,
  loading: () => (
    <div className="w-full h-full flex flex-col items-center justify-center bg-[#0A0A0A] text-zinc-400 gap-3">
      <div className="w-8 h-8 border-2 border-[#FFB300] border-t-transparent rounded-full animate-spin"></div>
      <p className="text-sm font-bold text-zinc-200">Loading Debre Markos High-Resolution Satellite Map...</p>
    </div>
  ),
});

export default function MapPage() {
  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100">
      <Sidebar />
      <main className="flex-1 h-full relative overflow-hidden">
        <CityMap />
      </main>
    </div>
  );
}
