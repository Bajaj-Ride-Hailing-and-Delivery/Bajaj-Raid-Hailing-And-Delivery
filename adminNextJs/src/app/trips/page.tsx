"use client";

import { useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";
import { Compass, Search, Package, Car, Filter } from "lucide-react";

export default function TripsPage() {
  const [trips, setTrips] = useState<any[]>([]);
  const [statusFilter, setStatusFilter] = useState("ALL");
  const [searchQuery, setSearchQuery] = useState("");
  const [loading, setLoading] = useState(true);

  const fetchTrips = async () => {
    try {
      setLoading(true);
      const filterArg = statusFilter === "ALL" ? undefined : statusFilter.toLowerCase();
      const data = await djangoApi.getTripLogs(filterArg, searchQuery);
      if (Array.isArray(data)) {
        setTrips(data);
      } else {
        setTrips([]);
      }
    } catch (err) {
      console.error("Failed to fetch trip logs from Django", err);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchTrips();
  }, [statusFilter, searchQuery]);

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        {/* Header */}
        <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
              MUNICIPAL TRANSPORT RECORDS
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-1">
              Master Trip & Parcel Log
            </h1>
            <p className="text-xs font-mono text-zinc-400">
              Audit recorded Bajaj rides, parcel deliveries, fares in ETB, and delivery PIN verification logs.
            </p>
          </div>
          <div className="flex items-center gap-2 bg-black px-4 py-2 border-2 border-black">
            <Compass className="w-5 h-5 text-[#FFC72C]" />
            <span className="font-mono text-xs font-bold text-white">
              {trips.length} Recorded Trips
            </span>
          </div>
        </div>

        {/* Filter & Search Bar */}
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 border-3 border-black bg-zinc-900 p-4 shadow-[6px_6px_0px_#000000]">
          <div className="sm:col-span-2 flex items-center gap-3">
            <Search className="w-5 h-5 text-zinc-400" />
            <input
              type="text"
              placeholder="Search by passenger, driver, or landmark..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="flex-1 bg-transparent border-none text-sm text-white placeholder-zinc-500 focus:outline-none font-mono"
            />
          </div>

          <div className="flex items-center gap-2 border-t sm:border-t-0 sm:border-l border-black pt-3 sm:pt-0 sm:pl-4">
            <Filter className="w-4 h-4 text-zinc-400" />
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="bg-black border border-black text-xs text-white font-mono p-2 rounded focus:outline-none w-full"
            >
              <option value="ALL">All Statuses</option>
              <option value="completed">Completed</option>
              <option value="requested">Requested</option>
              <option value="accepted">Accepted</option>
              <option value="started">Started</option>
              <option value="cancelled">Cancelled</option>
            </select>
          </div>
        </div>

        {/* Trips Table */}
        {loading ? (
          <div className="p-8 text-center font-mono text-sm text-zinc-400 border-3 border-black bg-zinc-900">
            Fetching master trip logs from Django PostgreSQL backend...
          </div>
        ) : trips.length === 0 ? (
          <div className="p-8 text-center font-mono text-sm text-zinc-400 border-3 border-black bg-zinc-900">
            No trip records found matching your search query.
          </div>
        ) : (
          <div className="border-4 border-black bg-zinc-900 shadow-[8px_8px_0px_#000000] overflow-x-auto">
            <table className="w-full text-left border-collapse font-mono text-xs">
              <thead>
                <tr className="bg-black text-[#FFC72C] border-b-2 border-black uppercase font-black">
                  <th className="p-4">Type</th>
                  <th className="p-4">Status</th>
                  <th className="p-4">Passenger</th>
                  <th className="p-4">Driver</th>
                  <th className="p-4">Pickup ➔ Dropoff</th>
                  <th className="p-4">Distance</th>
                  <th className="p-4 text-right">Fare (ETB)</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-zinc-800">
                {trips.map((t) => (
                  <tr key={t.id} className="hover:bg-zinc-800/50 transition-colors">
                    <td className="p-4 font-bold flex items-center gap-2">
                      {t.trip_type === 'delivery' ? (
                        <Package className="w-4 h-4 text-amber-400" />
                      ) : (
                        <Car className="w-4 h-4 text-emerald-400" />
                      )}
                      <span className="uppercase">{t.trip_type}</span>
                    </td>
                    <td className="p-4">
                      <span className={`px-2 py-0.5 border text-[10px] font-bold uppercase ${
                        t.status === 'completed' ? 'bg-emerald-950 text-emerald-400 border-emerald-500' :
                        t.status === 'cancelled' ? 'bg-rose-950 text-rose-400 border-rose-500' :
                        'bg-amber-950 text-amber-400 border-amber-500'
                      }`}>
                        {t.status}
                      </span>
                    </td>
                    <td className="p-4 font-bold text-white">
                      {t.passenger_details?.full_name || t.passenger_details?.username || 'Commuter'}
                    </td>
                    <td className="p-4 text-zinc-300">
                      {t.driver_details?.full_name || 'Unassigned'}
                    </td>
                    <td className="p-4 text-zinc-300">
                      <span className="text-white font-bold">{t.pickup_landmark_name}</span>
                      <span className="text-zinc-500 mx-1">➔</span>
                      <span className="text-white font-bold">{t.dropoff_landmark_name}</span>
                    </td>
                    <td className="p-4 text-zinc-400">{t.distance_km} km</td>
                    <td className="p-4 text-right font-bold text-[#FFC72C]">
                      ETB {t.fare_amount_etb}
                    </td>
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
