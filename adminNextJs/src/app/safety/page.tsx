"use client";

import { useCallback, useEffect, useState } from "react";
import { ExternalLink, ShieldAlert } from "lucide-react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";

type EmergencyAlert = {
  alert_id: string;
  trip_id: string;
  triggered_by: string;
  role: string;
  latitude: number;
  longitude: number;
  timestamp: string;
};

export default function SafetyPage() {
  const [alerts, setAlerts] = useState<EmergencyAlert[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [resolvingId, setResolvingId] = useState<string | null>(null);

  const refresh = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setAlerts(await djangoApi.getSosAlerts());
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : String(reason));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void refresh();
  }, [refresh]);

  const resolve = async (alert: EmergencyAlert) => {
    const resolutionNote = window.prompt(
      "Optional: record the action taken to follow up this alert.",
    );
    if (resolutionNote === null) return;
    setResolvingId(alert.alert_id);
    setError(null);
    try {
      await djangoApi.resolveSosAlert(alert.alert_id, resolutionNote.trim());
      await refresh();
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : String(reason));
    } finally {
      setResolvingId(null);
    }
  };

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] font-sans text-zinc-100">
      <Sidebar />
      <main className="flex-1 space-y-6 overflow-y-auto p-6 lg:p-8">
        <header className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
          <span className="border-2 border-black bg-rose-500 px-2.5 py-0.5 font-mono text-xs font-black uppercase text-black">
            SAFETY MONITORING
          </span>
          <h1 className="mt-2 text-2xl font-black uppercase tracking-tight sm:text-3xl">
            Active SOS Alerts
          </h1>
          <p className="mt-1 text-xs text-zinc-400">
            Review the reported location and follow up through the app. This dashboard does not contact emergency services.
          </p>
        </header>

        {error && (
          <div role="alert" className="border-2 border-rose-700 bg-rose-950 p-4 text-sm text-rose-200">
            {error}
          </div>
        )}

        {loading ? (
          <div className="border-2 border-black bg-zinc-900 p-8 text-center font-mono text-sm text-zinc-400">
            Loading active safety alerts…
          </div>
        ) : alerts.length === 0 ? (
          <div className="border-2 border-black bg-zinc-900 p-8 text-center font-mono text-sm text-emerald-300">
            No active SOS alerts.
          </div>
        ) : (
          <div className="space-y-4">
            {alerts.map((alert) => (
              <article
                key={alert.alert_id}
                className="space-y-4 border-4 border-black bg-zinc-900 p-5 shadow-[6px_6px_0px_#000000]"
              >
                <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
                  <div>
                    <h2 className="flex items-center gap-2 text-lg font-black uppercase text-rose-300">
                      <ShieldAlert className="h-5 w-5" />
                      Emergency alert
                    </h2>
                    <p className="mt-1 font-mono text-xs text-zinc-400">
                      {alert.triggered_by} · {alert.role} · {new Date(alert.timestamp).toLocaleString()}
                    </p>
                    <p className="mt-1 font-mono text-xs text-zinc-500">
                      Alert {alert.alert_id} · Trip {alert.trip_id}
                    </p>
                  </div>
                  <a
                    href={`https://www.google.com/maps?q=${alert.latitude},${alert.longitude}`}
                    target="_blank"
                    rel="noreferrer"
                    className="inline-flex w-fit items-center gap-2 border-2 border-black bg-zinc-800 px-3 py-2 text-xs font-bold text-white hover:bg-zinc-700"
                  >
                    {alert.latitude.toFixed(5)}, {alert.longitude.toFixed(5)}
                    <ExternalLink className="h-3.5 w-3.5" />
                  </a>
                </div>
                <button
                  disabled={resolvingId === alert.alert_id}
                  onClick={() => void resolve(alert)}
                  className="border-2 border-black bg-emerald-400 px-4 py-2 text-xs font-black uppercase text-black disabled:opacity-50"
                >
                  {resolvingId === alert.alert_id ? "Resolving…" : "Mark resolved"}
                </button>
              </article>
            ))}
          </div>
        )}
      </main>
    </div>
  );
}
