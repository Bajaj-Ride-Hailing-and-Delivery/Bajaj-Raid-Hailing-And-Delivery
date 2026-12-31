"use client";

import { useEffect, useState } from "react";
import dynamic from "next/dynamic";
import Sidebar from "@/components/Sidebar";
import { djangoApi, type DemandHeatmap, type DemandPrediction } from "@/lib/djangoApi";
import { Activity, MapPin, TrendingUp } from "lucide-react";

const DemandForecastMap = dynamic(() => import("@/components/HeatmapMap"), {
  ssr: false,
});

export default function HeatmapPage() {
  const [heatmapData, setHeatmapData] = useState<DemandHeatmap | null>(null);
  const [prediction, setPrediction] = useState<DemandPrediction | null>(null);
  const [heatmapError, setHeatmapError] = useState<string | null>(null);
  const [predictionError, setPredictionError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    async function fetchHeatmap() {
      try {
        setLoading(true);
        const [heatmapResult, predictionResult] = await Promise.allSettled([
          djangoApi.getDemandHeatmap(),
          djangoApi.getDemandPrediction(),
        ]);
        if (heatmapResult.status === "fulfilled") {
          setHeatmapData(heatmapResult.value);
          setHeatmapError(null);
        } else {
          setHeatmapError(
            heatmapResult.reason instanceof Error
              ? heatmapResult.reason.message
              : "Could not load demand heatmap."
          );
        }
        if (predictionResult.status === "fulfilled") {
          setPrediction(predictionResult.value);
          setPredictionError(null);
        } else {
          setPredictionError(
            predictionResult.reason instanceof Error
              ? predictionResult.reason.message
              : "Could not load demand prediction."
          );
        }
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
              HISTORICAL DEMAND ANALYSIS
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-1">
              Kebele Passenger Demand Heatmap
            </h1>
            <p className="text-xs font-mono text-zinc-400">
              Recorded trip requests and same-weekday/hour historical-average pickup forecasts across Debre Markos Kebeles.
            </p>
          </div>
          <div className="flex items-center gap-2 bg-black px-4 py-2 border-2 border-black">
            <Activity className="w-5 h-5 text-emerald-400" />
            <span className="font-mono text-xs font-bold text-white">
              {heatmapData?.total_kebeles_covered ?? 0} Kebeles Covered
            </span>
          </div>
        </div>

        {loading ? (
          <div className="p-8 text-center font-mono text-sm text-zinc-400 border-3 border-black bg-zinc-900">
            Loading recorded demand summaries and historical forecasts...
          </div>
        ) : (
          <div className="space-y-6">
            <section className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] space-y-5">
              <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
                <div>
                  <div className="flex items-center gap-2">
                    <TrendingUp className="h-5 w-5 text-emerald-400" />
                    <h2 className="text-lg font-black uppercase text-white">
                      Next-hour demand forecast
                    </h2>
                  </div>
                  <p className="mt-1 text-xs font-mono text-zinc-400">
                    Same weekday/hour average from recorded history, grouped into approximate 500 m pickup areas.
                  </p>
                </div>
                {prediction && (
                  <div className="border-2 border-emerald-900 bg-black px-4 py-3 text-right">
                    <div className="text-xs font-mono uppercase text-zinc-400">
                      Expected requests
                    </div>
                    <div className="text-2xl font-black text-emerald-400">
                      {prediction.predicted_total_requests}
                    </div>
                  </div>
                )}
              </div>

              {predictionError ? (
                <p role="alert" className="border border-rose-900 bg-rose-950/40 p-3 text-sm text-rose-200">
                  Demand forecast unavailable: {predictionError}
                </p>
              ) : prediction ? (
                <>
                  <p className="text-xs font-mono text-zinc-400">
                    Forecast window: {new Date(prediction.forecast_period.start).toLocaleString()} – {new Date(prediction.forecast_period.end).toLocaleTimeString()}
                    {" · "}{prediction.history_periods_available} of {prediction.history_weeks} matching weeks available; {prediction.history_periods_with_requests} had requests.
                  </p>
                  {prediction.hotspots.length > 0 ? (
                    <>
                      <div className="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-3">
                        {prediction.hotspots.slice(0, 9).map((hotspot) => (
                          <div
                            key={`${hotspot.lat}-${hotspot.lng}`}
                            className="border-2 border-black bg-black/50 p-4"
                          >
                            <div className="flex items-center justify-between gap-3">
                              <div className="flex items-center gap-2">
                                <MapPin className="h-4 w-4 text-[#FFC72C]" />
                                <span className="font-mono text-xs text-zinc-300">
                                  Area {hotspot.lat.toFixed(3)}, {hotspot.lng.toFixed(3)}
                                </span>
                              </div>
                              <span className="font-mono text-xs font-bold text-zinc-300">
                                {hotspot.demand_level}
                              </span>
                            </div>
                            <p className="mt-3 text-xl font-black text-[#FFC72C]">
                              {hotspot.predicted_requests} expected
                            </p>
                            <p className="mt-1 text-xs font-mono text-zinc-500">
                              {hotspot.historical_request_count} requests in matching past hours
                            </p>
                          </div>
                        ))}
                      </div>
                      <DemandForecastMap hotspots={prediction.hotspots} />
                    </>
                  ) : (
                    <p className="border border-amber-900 bg-amber-950/30 p-3 text-sm text-amber-200">
                      No requests were recorded in the available matching historical hours, so no hotspot forecast is available yet.
                    </p>
                  )}
                  <p className="text-xs text-zinc-500">{prediction.notice}</p>
                </>
              ) : null}
            </section>

            {heatmapError ? (
              <p role="alert" className="border border-rose-900 bg-rose-950/40 p-3 text-sm text-rose-200">
                Historical demand summary unavailable: {heatmapError}
              </p>
            ) : null}

            <div className="grid grid-cols-1 gap-6 md:grid-cols-2 lg:grid-cols-3">
              {kebeles.map((k) => (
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
          </div>
        )}
      </main>
    </div>
  );
}
