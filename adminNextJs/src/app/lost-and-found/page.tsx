"use client";

import { useCallback, useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";

type LostAndFoundReport = {
  report_id: string;
  trip_id: string;
  category: string;
  description: string;
  status: "open" | "in_progress" | "resolved" | "closed";
  staff_note: string;
  reported_by: string;
  reported_by_role: string;
  pickup: string;
  dropoff: string;
  created_at: string;
};

const STATUSES: LostAndFoundReport["status"][] = [
  "open",
  "in_progress",
  "resolved",
  "closed",
];

export default function LostAndFoundPage() {
  const [reports, setReports] = useState<LostAndFoundReport[]>([]);
  const [filter, setFilter] = useState("");
  const [loading, setLoading] = useState(true);
  const [savingId, setSavingId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const refresh = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setReports(await djangoApi.getAdminLostAndFoundReports(filter));
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : String(reason));
    } finally {
      setLoading(false);
    }
  }, [filter]);

  useEffect(() => {
    void refresh();
  }, [refresh]);

  const updateReport = async (report: LostAndFoundReport, status: LostAndFoundReport["status"]) => {
    const staffNote = window.prompt(
      "Optional internal support note (not shown to the passenger or driver):",
      report.staff_note,
    );
    if (staffNote === null) return;
    setSavingId(report.report_id);
    setError(null);
    try {
      await djangoApi.updateLostAndFoundReport(report.report_id, status, staffNote.trim());
      await refresh();
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : String(reason));
    } finally {
      setSavingId(null);
    }
  };

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] font-sans text-zinc-100">
      <Sidebar />
      <main className="flex-1 space-y-6 overflow-y-auto p-6 lg:p-8">
        <header className="flex flex-col gap-4 border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] sm:flex-row sm:items-end sm:justify-between">
          <div>
            <span className="border-2 border-black bg-[#FFC72C] px-2.5 py-0.5 font-mono text-xs font-black uppercase text-black">
              SUPPORT-MEDIATED
            </span>
            <h1 className="mt-2 text-2xl font-black uppercase tracking-tight sm:text-3xl">
              Lost &amp; Found Reports
            </h1>
            <p className="mt-1 text-xs text-zinc-400">
              Contact participants through approved support channels; personal contact details are not exposed in this queue.
            </p>
          </div>
          <select
            aria-label="Filter report status"
            value={filter}
            onChange={(event) => setFilter(event.target.value)}
            className="border-2 border-black bg-black px-3 py-2 text-sm text-white"
          >
            <option value="">All statuses</option>
            {STATUSES.map((status) => (
              <option key={status} value={status}>{status.replace("_", " ")}</option>
            ))}
          </select>
        </header>

        {error && (
          <div role="alert" className="border-2 border-rose-700 bg-rose-950 p-4 text-sm text-rose-200">
            {error}
          </div>
        )}

        {loading ? (
          <div className="border-2 border-black bg-zinc-900 p-8 text-center font-mono text-sm text-zinc-400">
            Loading support reports…
          </div>
        ) : reports.length === 0 ? (
          <div className="border-2 border-black bg-zinc-900 p-8 text-center font-mono text-sm text-zinc-400">
            No matching lost-and-found reports.
          </div>
        ) : (
          <div className="space-y-4">
            {reports.map((report) => (
              <article
                key={report.report_id}
                className="space-y-4 border-4 border-black bg-zinc-900 p-5 shadow-[6px_6px_0px_#000000]"
              >
                <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
                  <div>
                    <h2 className="text-lg font-black uppercase">{report.category}</h2>
                    <p className="mt-1 text-sm text-zinc-200">{report.description}</p>
                    <p className="mt-2 font-mono text-xs text-zinc-400">
                      {report.reported_by} ({report.reported_by_role}) · Trip {report.trip_id}
                    </p>
                    <p className="font-mono text-xs text-zinc-500">
                      {report.pickup} → {report.dropoff} · {new Date(report.created_at).toLocaleString()}
                    </p>
                  </div>
                  <span className="w-fit border-2 border-black bg-zinc-800 px-3 py-1 font-mono text-xs font-bold uppercase">
                    {report.status.replace("_", " ")}
                  </span>
                </div>
                {report.staff_note && (
                  <p className="border-l-2 border-[#FFC72C] pl-3 text-xs text-zinc-400">
                    Internal note: {report.staff_note}
                  </p>
                )}
                <div className="flex flex-wrap gap-2">
                  {STATUSES.filter((status) => status !== report.status).map((status) => (
                    <button
                      key={status}
                      disabled={savingId === report.report_id}
                      onClick={() => void updateReport(report, status)}
                      className="border-2 border-black bg-[#FFC72C] px-3 py-2 text-xs font-black uppercase text-black disabled:opacity-50"
                    >
                      Set {status.replace("_", " ")}
                    </button>
                  ))}
                </div>
              </article>
            ))}
          </div>
        )}
      </main>
    </div>
  );
}
