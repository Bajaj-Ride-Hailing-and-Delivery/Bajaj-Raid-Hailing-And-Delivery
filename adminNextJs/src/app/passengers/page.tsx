"use client";

import { useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";
import { Users, Search, ShieldCheck } from "lucide-react";

export default function PassengersPage() {
  const [passengers, setPassengers] = useState<any[]>([]);
  const [searchQuery, setSearchQuery] = useState("");
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    async function fetchPassengers() {
      try {
        setLoading(true);
        const logs = await djangoApi.getTripLogs();
        if (Array.isArray(logs)) {
          // Extract unique passenger accounts from trip logs
          const map = new Map();
          logs.forEach((t: any) => {
            if (t.passenger_details && !map.has(t.passenger_details.id)) {
              map.set(t.passenger_details.id, {
                id: t.passenger_details.id,
                name: t.passenger_details.full_name || t.passenger_details.username,
                phone: t.passenger_details.phone_number || "+251911XXXXXX",
                role: t.passenger_details.role,
                created_at: t.passenger_details.created_at,
                total_trips: logs.filter((l: any) => l.passenger_details?.id === t.passenger_details.id).length
              });
            }
          });
          setPassengers(Array.from(map.values()));
        } else {
          setPassengers([]);
        }
      } catch (err) {
        console.error("Failed to load passenger directory from Django", err);
      } finally {
        setLoading(false);
      }
    }
    fetchPassengers();
  }, []);

  const filtered = passengers.filter((p) => {
    const search = searchQuery.toLowerCase();
    return p.name?.toLowerCase().includes(search) || p.phone?.toLowerCase().includes(search);
  });

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        {/* Header */}
        <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
              MUNICIPAL PASSENGER DIRECTORY
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-1">
              Registered Debre Markos Commuters
            </h1>
            <p className="text-xs font-mono text-zinc-400">
              Audit registered passenger accounts, trip activity, and contact details.
            </p>
          </div>
          <div className="flex items-center gap-2 bg-black px-4 py-2 border-2 border-black">
            <Users className="w-5 h-5 text-sky-400" />
            <span className="font-mono text-xs font-bold text-white">
              {passengers.length} Active Commuters
            </span>
          </div>
        </div>

        {/* Search */}
        <div className="border-3 border-black bg-zinc-900 p-4 shadow-[6px_6px_0px_#000000] flex items-center gap-3">
          <Search className="w-5 h-5 text-zinc-400" />
          <input
            type="text"
            placeholder="Search passengers by name or phone..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="flex-1 bg-transparent border-none text-sm text-white placeholder-zinc-500 focus:outline-none font-mono"
          />
        </div>

        {/* Directory List */}
        {loading ? (
          <div className="p-8 text-center font-mono text-sm text-zinc-400 border-3 border-black bg-zinc-900">
            Fetching registered passengers from Django PostgreSQL backend...
          </div>
        ) : filtered.length === 0 ? (
          <div className="p-8 text-center font-mono text-sm text-zinc-400 border-3 border-black bg-zinc-900">
            No passenger records found.
          </div>
        ) : (
          <div className="border-4 border-black bg-zinc-900 shadow-[8px_8px_0px_#000000] overflow-x-auto">
            <table className="w-full text-left border-collapse font-mono text-xs">
              <thead>
                <tr className="bg-black text-[#FFC72C] border-b-2 border-black uppercase font-black">
                  <th className="p-4">Passenger Name</th>
                  <th className="p-4">Phone Number</th>
                  <th className="p-4">Account Type</th>
                  <th className="p-4 text-right">Trips Booked</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-zinc-800">
                {filtered.map((p) => (
                  <tr key={p.id} className="hover:bg-zinc-800/50 transition-colors">
                    <td className="p-4 font-bold text-white uppercase">{p.name}</td>
                    <td className="p-4 text-[#FFC72C] font-bold">{p.phone}</td>
                    <td className="p-4">
                      <span className="px-2 py-0.5 bg-sky-950 text-sky-400 border border-sky-500 text-[10px] font-bold uppercase">
                        {p.role}
                      </span>
                    </td>
                    <td className="p-4 text-right font-bold text-white">
                      {p.total_trips} Trips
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
