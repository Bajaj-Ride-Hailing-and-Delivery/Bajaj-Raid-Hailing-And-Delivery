"use client";

import { useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";
import { Car, Search, ShieldCheck, AlertOctagon, CheckCircle2, XCircle } from "lucide-react";

export default function DriversPage() {
  const [drivers, setDrivers] = useState<any[]>([]);
  const [searchQuery, setSearchQuery] = useState("");
  const [loading, setLoading] = useState(true);
  const [actionLoading, setActionLoading] = useState<string | null>(null);

  const fetchPendingDrivers = async () => {
    try {
      setLoading(true);
      const data = await djangoApi.getPendingDrivers();
      if (Array.isArray(data)) {
        setDrivers(data);
      } else {
        setDrivers([]);
      }
    } catch (err) {
      console.error("Failed to load pending drivers from Django", err);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchPendingDrivers();
  }, []);

  const handleApprove = async (driverId: string) => {
    setActionLoading(driverId);
    try {
      await djangoApi.approveDriver(driverId, 'approve');
      await fetchPendingDrivers();
    } catch (err) {
      console.error("Failed to approve driver", err);
    } finally {
      setActionLoading(null);
    }
  };

  const handleReject = async (driverId: string) => {
    const reason = prompt("Enter rejection reason for driver:") || "Dossier rejected by transport authority.";
    setActionLoading(driverId);
    try {
      await djangoApi.approveDriver(driverId, 'reject', reason);
      await fetchPendingDrivers();
    } catch (err) {
      console.error("Failed to reject driver", err);
    } finally {
      setActionLoading(null);
    }
  };

  const filteredDrivers = drivers.filter((d) => {
    const search = searchQuery.toLowerCase();
    const nameMatch = d.full_name?.toLowerCase().includes(search);
    const plateMatch = d.vehicle_plate?.toLowerCase().includes(search);
    const phoneMatch = d.phone_number?.toLowerCase().includes(search);
    return nameMatch || plateMatch || phoneMatch;
  });

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        {/* Header */}
        <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
              MUNICIPAL TRANSPORT BUREAU
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-1">
              Driver Dossier Approval Queue
            </h1>
            <p className="text-xs font-mono text-zinc-400">
              Review driver licensing, Kebele ID, vehicle libre ownership, and approve Bajaj operating permits.
            </p>
          </div>
          <div className="flex items-center gap-2 bg-black px-4 py-2 border-2 border-black">
            <ShieldCheck className="w-5 h-5 text-[#FFC72C]" />
            <span className="font-mono text-xs font-bold text-white">
              {drivers.length} Pending Approvals
            </span>
          </div>
        </div>

        {/* Search Bar */}
        <div className="border-3 border-black bg-zinc-900 p-4 shadow-[6px_6px_0px_#000000] flex items-center gap-3">
          <Search className="w-5 h-5 text-zinc-400" />
          <input
            type="text"
            placeholder="Search by driver name, plate number, or phone..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="flex-1 bg-transparent border-none text-sm text-white placeholder-zinc-500 focus:outline-none font-mono"
          />
        </div>

        {/* Drivers List */}
        {loading ? (
          <div className="p-8 text-center font-mono text-sm text-zinc-400 border-3 border-black bg-zinc-900">
            Loading driver dossiers from Django PostgreSQL backend...
          </div>
        ) : filteredDrivers.length === 0 ? (
          <div className="p-8 text-center font-mono text-sm text-emerald-400 border-3 border-black bg-zinc-900">
            ✓ All driver registration dossiers have been reviewed and processed!
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            {filteredDrivers.map((driver) => (
              <div key={driver.id} className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] space-y-4">
                <div className="flex items-start justify-between border-b-2 border-black pb-3">
                  <div>
                    <h3 className="font-black text-lg text-white uppercase">{driver.full_name}</h3>
                    <p className="font-mono text-xs text-[#FFC72C]">{driver.phone_number}</p>
                  </div>
                  <span className="font-mono font-black text-xs text-black bg-[#FFC72C] px-2 py-1 uppercase border border-black">
                    {driver.status}
                  </span>
                </div>

                <div className="grid grid-cols-2 gap-3 text-xs font-mono">
                  <div>
                    <span className="text-zinc-500 block">Vehicle Plate:</span>
                    <span className="text-white font-bold">{driver.vehicle_plate}</span>
                  </div>
                  <div>
                    <span className="text-zinc-500 block">Bajaj Model:</span>
                    <span className="text-white font-bold">{driver.bajaj_model}</span>
                  </div>
                  <div>
                    <span className="text-zinc-500 block">Driving Licence:</span>
                    <span className="text-white font-bold">{driver.license_number}</span>
                  </div>
                  <div>
                    <span className="text-zinc-500 block">Kebele ID:</span>
                    <span className="text-white font-bold">{driver.kebele_id_number}</span>
                  </div>
                </div>

                {/* 1-Click Action Buttons */}
                <div className="flex items-center gap-3 pt-3 border-t-2 border-black">
                  <button
                    onClick={() => handleApprove(driver.id)}
                    disabled={actionLoading === driver.id}
                    className="flex-1 bg-emerald-400 text-black font-black text-xs py-3 border-2 border-black shadow-[4px_4px_0px_#000000] hover:bg-emerald-300 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center justify-center gap-2 uppercase"
                  >
                    <CheckCircle2 className="w-4 h-4" />
                    <span>Approve Driver</span>
                  </button>
                  <button
                    onClick={() => handleReject(driver.id)}
                    disabled={actionLoading === driver.id}
                    className="flex-1 bg-rose-500 text-white font-black text-xs py-3 border-2 border-black shadow-[4px_4px_0px_#000000] hover:bg-rose-600 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center justify-center gap-2 uppercase"
                  >
                    <XCircle className="w-4 h-4" />
                    <span>Reject Dossier</span>
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </main>
    </div>
  );
}
