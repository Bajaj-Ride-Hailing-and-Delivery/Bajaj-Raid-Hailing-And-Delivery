"use client";

import { useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";
import { Activity, MapPin, Compass } from "lucide-react";

export default function HeatmapPage() {
  const [heatmapData, setHeatmapData] = useState<any>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    async function fetchHeatmap() {
      try {
        setLoading(true);
        const data = await djangoApi.getDemandHeatmap();
        setHeatmapData(data);
      } catch (err) {
        console.error("Failed to load demand heatmap data", err);
      } finally {
        setLoading(false);
      }
    }
    fetchHeatmap();
  }, []);

  const kebeles = heatmapData?.kebeles_demand_summary || [];

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        {/* Header */}
        <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
              MUNICIPAL TRAFFIC CONTROL
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-1">
              Kebele Passenger Demand Heatmap
            </h1>
            <p className="text-xs font-mono text-zinc-400">
              Spatial demand density analysis across Debre Markos Kebeles to optimize vehicle fleet allocation.
            </p>
          </div>
          <div className="flex items-center gap-2 bg-black px-4 py-2 border-2 border-black">
            <Activity className="w-5 h-5 text-emerald-400" />
            <span className="font-mono text-xs font-bold text-white">
              {heatmapData?.total_kebeles_covered || 10} Kebeles Monitored
            </span>
          </div>
        </div>

        {loading ? (
          <div className="p-8 text-center font-mono text-sm text-zinc-400 border-3 border-black bg-zinc-900">
            Analyzing Kebele demand spatial telemetry from Django PostgreSQL backend...
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
            {kebeles.map((k: any) => (
              <div key={k.kebele} className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] space-y-4">
                <div className="flex items-center justify-between border-b-2 border-black pb-3">
                  <div className="flex items-center gap-2">
                    <MapPin className="w-5 h-5 text-[#FFC72C]" />
                    <h3 className="font-black text-lg text-white uppercase">{k.kebele}</h3>
                  </div>
                  <span className={`font-mono font-black text-xs px-2 py-0.5 uppercase border border-black ${
                    k.demand_level === 'High' ? 'bg-rose-500 text-white' :
                    k.demand_level === 'Moderate' ? 'bg-[#FFC72C] text-black' :
                    'bg-zinc-800 text-zinc-300'
                  }`}>
                    {k.demand_level} Demand
                  </span>
                </div>

                <div className="space-y-2 font-mono text-xs">
                  <div className="flex items-center justify-between text-zinc-400">
                    <span>Registered Landmarks:</span>
                    <span className="text-white font-bold">{k.landmarks_registered}</span>
                  </div>
                  <div className="flex items-center justify-between text-zinc-400">
                    <span>Total Trip Requests:</span>
                    <span className="text-[#FFC72C] font-bold text-sm">{k.total_trip_requests}</span>
                  </div>
                </div>
              </div>
            ))}
          </div>
        )}
      </main>
    </div>
  );
}
