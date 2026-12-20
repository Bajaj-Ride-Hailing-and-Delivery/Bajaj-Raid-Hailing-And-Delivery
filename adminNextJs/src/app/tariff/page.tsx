"use client";

import { useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";
import {
  BadgeDollarSign,
  Save,
  Calculator,
  ShieldCheck,
  PackageCheck,
  CheckCircle2
} from "lucide-react";

export default function TariffPage() {
  const [baseFare, setBaseFare] = useState<number>(20.0);
  const [deliveryBaseFare, setDeliveryBaseFare] = useState<number>(25.0);
  const [perKmRate, setPerKmRate] = useState<number>(10.0);
  const [minFare, setMinFare] = useState<number>(30.0);
  const [roadSurcharge, setRoadSurcharge] = useState<number>(5.0);

  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [saveSuccess, setSaveSuccess] = useState(false);

  // Live Simulator state
  const [simKm, setSimKm] = useState<number>(2.5);
  const [simIsDelivery, setSimIsDelivery] = useState<boolean>(false);
  const [simHasRoughRoad, setSimHasRoughRoad] = useState<boolean>(false);

  useEffect(() => {
    async function fetchTariff() {
      try {
        setLoading(true);
        const data = await djangoApi.getTariff();
        if (data) {
          setBaseFare(data.base_fare_etb ?? 20.0);
          setDeliveryBaseFare(data.delivery_base_fare_etb ?? 25.0);
          setPerKmRate(data.per_km_rate_etb ?? 10.0);
          setMinFare(data.min_fare_etb ?? 30.0);
          setRoadSurcharge(data.road_condition_surcharge_etb ?? 5.0);
        }
      } catch (err) {
        console.error("Failed to load tariff parameters", err);
      } finally {
        setLoading(false);
      }
    }
    fetchTariff();
  }, []);

  const handleSave = async () => {
    setSaving(true);
    setSaveSuccess(false);
    try {
      await djangoApi.updateTariff({
        base_fare_etb: baseFare,
        delivery_base_fare_etb: deliveryBaseFare,
        per_km_rate_etb: perKmRate,
        min_fare_etb: minFare,
        road_condition_surcharge_etb: roadSurcharge,
      });
      setSaveSuccess(true);
      setTimeout(() => setSaveSuccess(false), 4000);
    } catch (err) {
      console.error("Failed to update tariff", err);
    } finally {
      setSaving(false);
    }
  };

  // Live Simulated Fare
  const base = simIsDelivery ? deliveryBaseFare : baseFare;
  const distCost = simKm * perKmRate;
  const surcharge = simHasRoughRoad ? roadSurcharge : 0.0;
  const calculatedTotal = Math.max(minFare, base + distCost + surcharge);

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        {/* Header */}
        <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
              MUNICIPAL TARIFF BUREAU
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-1">
              ETB Bajaj & Delivery Tariff Calibration
            </h1>
            <p className="text-xs font-mono text-zinc-400">
              Regulate base fares, per-km rates, road condition surcharges, and minimum ETB fares synced live to mobile apps.
            </p>
          </div>
          <button
            onClick={handleSave}
            disabled={saving}
            className="bg-[#FFC72C] text-black font-black text-xs px-6 py-3 border-3 border-black shadow-[4px_4px_0px_#FFFFFF] hover:shadow-[6px_6px_0px_#FFFFFF] active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center gap-2 uppercase shrink-0"
          >
            <Save className="w-4 h-4" />
            <span>{saving ? "Saving Tariff..." : "Save Tariff Parameters"}</span>
          </button>
        </div>

        {saveSuccess && (
          <div className="p-4 bg-emerald-400 text-black border-3 border-black font-mono text-xs font-bold flex items-center gap-2">
            <CheckCircle2 className="w-5 h-5" />
            <span>✓ Tariff parameters saved successfully! Synced live to all passenger and driver mobile apps.</span>
          </div>
        )}

        {/* Form & Simulator Grid */}
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
          {/* Tariff Inputs */}
          <div className="lg:col-span-2 border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] space-y-6">
            <h3 className="font-black text-lg text-white uppercase border-b-2 border-black pb-3">
              Official ETB Tariff Parameters
            </h3>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label className="block font-mono text-xs font-bold text-zinc-400 mb-1">
                  Ride Base Fare (ETB):
                </label>
                <input
                  type="number"
                  value={baseFare}
                  onChange={(e) => setBaseFare(parseFloat(e.target.value) || 0)}
                  className="w-full bg-black border-2 border-black p-3 font-mono text-white text-lg font-bold focus:outline-none focus:border-[#FFC72C]"
                />
              </div>

              <div>
                <label className="block font-mono text-xs font-bold text-zinc-400 mb-1">
                  Delivery Base Fare (ETB):
                </label>
                <input
                  type="number"
                  value={deliveryBaseFare}
                  onChange={(e) => setDeliveryBaseFare(parseFloat(e.target.value) || 0)}
                  className="w-full bg-black border-2 border-black p-3 font-mono text-white text-lg font-bold focus:outline-none focus:border-[#FFC72C]"
                />
              </div>

              <div>
                <label className="block font-mono text-xs font-bold text-zinc-400 mb-1">
                  Per-KM Rate (ETB / km):
                </label>
                <input
                  type="number"
                  value={perKmRate}
                  onChange={(e) => setPerKmRate(parseFloat(e.target.value) || 0)}
                  className="w-full bg-black border-2 border-black p-3 font-mono text-white text-lg font-bold focus:outline-none focus:border-[#FFC72C]"
                />
              </div>

              <div>
                <label className="block font-mono text-xs font-bold text-zinc-400 mb-1">
                  Minimum Fare Threshold (ETB):
                </label>
                <input
                  type="number"
                  value={minFare}
                  onChange={(e) => setMinFare(parseFloat(e.target.value) || 0)}
                  className="w-full bg-black border-2 border-black p-3 font-mono text-white text-lg font-bold focus:outline-none focus:border-[#FFC72C]"
                />
              </div>

              <div className="sm:col-span-2">
                <label className="block font-mono text-xs font-bold text-zinc-400 mb-1">
                  Road Condition Surcharge (ETB for Cobblestone / Rough Roads):
                </label>
                <input
                  type="number"
                  value={roadSurcharge}
                  onChange={(e) => setRoadSurcharge(parseFloat(e.target.value) || 0)}
                  className="w-full bg-black border-2 border-black p-3 font-mono text-[#FFC72C] text-lg font-bold focus:outline-none focus:border-[#FFC72C]"
                />
              </div>
            </div>
          </div>

          {/* Live Fare Simulator */}
          <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] space-y-6 flex flex-col justify-between">
            <div>
              <h3 className="font-black text-lg text-white uppercase border-b-2 border-black pb-3 flex items-center gap-2">
                <Calculator className="w-5 h-5 text-[#FFC72C]" />
                <span>Live Fare Simulator</span>
              </h3>

              <div className="space-y-4 mt-4 font-mono text-xs">
                <div>
                  <span className="text-zinc-400 block mb-1">Distance (KM): {simKm} km</span>
                  <input
                    type="range"
                    min="0.5"
                    max="15.0"
                    step="0.5"
                    value={simKm}
                    onChange={(e) => setSimKm(parseFloat(e.target.value))}
                    className="w-full accent-[#FFC72C]"
                  />
                </div>

                <div className="flex items-center justify-between">
                  <span className="text-zinc-300">Parcel Delivery:</span>
                  <input
                    type="checkbox"
                    checked={simIsDelivery}
                    onChange={(e) => setSimIsDelivery(e.target.checked)}
                    className="w-4 h-4 accent-[#FFC72C]"
                  />
                </div>

                <div className="flex items-center justify-between">
                  <span className="text-zinc-300">Cobblestone / Rough Road:</span>
                  <input
                    type="checkbox"
                    checked={simHasRoughRoad}
                    onChange={(e) => setSimHasRoughRoad(e.target.checked)}
                    className="w-4 h-4 accent-[#FFC72C]"
                  />
                </div>
              </div>
            </div>

            <div className="p-4 bg-black border-2 border-black mt-6 space-y-2">
              <span className="font-mono text-xs text-zinc-400 uppercase block">Simulated Trip Fare:</span>
              <div className="text-3xl font-black text-[#FFC72C]">
                ETB {calculatedTotal.toFixed(2)}
              </div>
            </div>
          </div>
        </div>
      </main>
    </div>
  );
}
