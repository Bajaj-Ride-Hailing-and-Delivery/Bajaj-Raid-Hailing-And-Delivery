"use client";

import { useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";

type DriverPerformance = {
  driver_id: string;
  driver_name: string;
  vehicle_plate: string;
  online: boolean;
  completed_trips: number;
  cancelled_trips: number;
  assigned_trips: number;
  completion_rate_percent: number;
  average_rating: number | null;
  wallet_balance_etb: number;
  commission_paid_etb: number;
};

export default function DriverPerformancePage() {
  const [drivers, setDrivers] = useState<DriverPerformance[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    djangoApi.getAdminDriverPerformance()
      .then((data: DriverPerformance[]) => {
        if (active) setDrivers(data);
      })
      .catch((reason: unknown) => {
        if (active) setError(reason instanceof Error ? reason.message : String(reason));
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, []);

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] font-sans text-zinc-100">
      <Sidebar />
      <main className="flex-1 space-y-6 overflow-y-auto p-6 lg:p-8">
        <header className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
          <span className="border-2 border-black bg-[#FFC72C] px-2.5 py-0.5 font-mono text-xs font-black uppercase text-black">
            MUNICIPAL FLEET
          </span>
          <h1 className="mt-2 text-2xl font-black uppercase tracking-tight sm:text-3xl">
            Driver Performance
          </h1>
          <p className="mt-1 text-xs text-zinc-400">
            Completed and cancelled assigned trips, completion rate, passenger ratings, and recorded driver wallet totals.
          </p>
        </header>

        {error && (
          <div role="alert" className="border-2 border-rose-700 bg-rose-950 p-4 text-sm text-rose-200">
            {error}
          </div>
        )}

        {loading ? (
          <div className="border-2 border-black bg-zinc-900 p-8 text-center font-mono text-sm text-zinc-400">
            Loading driver performance…
          </div>
        ) : drivers.length === 0 ? (
          <div className="border-2 border-black bg-zinc-900 p-8 text-center font-mono text-sm text-zinc-400">
            No approved drivers found.
          </div>
        ) : (
          <div className="overflow-x-auto border-4 border-black bg-zinc-900 shadow-[8px_8px_0px_#000000]">
            <table className="w-full min-w-[900px] text-left font-mono text-xs">
              <thead className="border-b-2 border-black bg-black text-[#FFC72C]">
                <tr>
                  <th className="p-4">Driver</th>
                  <th className="p-4">Status</th>
                  <th className="p-4 text-right">Completed</th>
                  <th className="p-4 text-right">Cancelled</th>
                  <th className="p-4 text-right">Completion</th>
                  <th className="p-4 text-right">Rating</th>
                  <th className="p-4 text-right">Wallet (ETB)</th>
                  <th className="p-4 text-right">Commission (ETB)</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-zinc-800">
                {drivers.map((driver) => (
                  <tr key={driver.driver_id}>
                    <td className="p-4">
                      <p className="font-bold text-white">{driver.driver_name}</p>
                      <p className="mt-1 text-zinc-500">{driver.vehicle_plate}</p>
                    </td>
                    <td className="p-4">
                      <span className={driver.online ? "text-emerald-300" : "text-zinc-400"}>
                        {driver.online ? "Online" : "Offline"}
                      </span>
                    </td>
                    <td className="p-4 text-right">{driver.completed_trips}</td>
                    <td className="p-4 text-right">{driver.cancelled_trips}</td>
                    <td className="p-4 text-right">{driver.completion_rate_percent.toFixed(1)}%</td>
                    <td className="p-4 text-right">{driver.average_rating?.toFixed(2) ?? "—"}</td>
                    <td className="p-4 text-right">{driver.wallet_balance_etb.toFixed(2)}</td>
                    <td className="p-4 text-right">{driver.commission_paid_etb.toFixed(2)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </main>
    </div>
  );
}
