"use client";

import { useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";

const REPORTS = [
  {
    type: "trips",
    title: "Trip report",
    description: "Trip status, passenger/driver, route, fare, discounts, and payment status.",
  },
  {
    type: "earnings",
    title: "Driver earnings",
    description: "Completed trips and estimated gross, commission, and net earnings by driver.",
  },
  {
    type: "revenue",
    title: "Revenue report",
    description: "Completed, passenger-confirmed paid trips and municipal commission.",
  },
] as const;

export default function ReportsPage() {
  const [startDate, setStartDate] = useState("");
  const [endDate, setEndDate] = useState("");
  const [downloading, setDownloading] = useState<string | null>(null);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");

  async function downloadReport(type: (typeof REPORTS)[number]["type"]) {
    setDownloading(type);
    setError("");
    setMessage("");
    try {
      const blob = await djangoApi.exportAdminReport(type, startDate, endDate);
      const url = URL.createObjectURL(blob);
      const anchor = document.createElement("a");
      anchor.href = url;
      anchor.download = `${type}-report-${new Date().toISOString().slice(0, 10)}.csv`;
      document.body.appendChild(anchor);
      anchor.click();
      anchor.remove();
      URL.revokeObjectURL(url);
      setMessage(`${type} CSV downloaded.`);
    } catch (downloadError) {
      setError(
        downloadError instanceof Error
          ? downloadError.message
          : "Could not download report.",
      );
    } finally {
      setDownloading(null);
    }
  }

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] font-sans text-zinc-100">
      <Sidebar />
      <main className="flex-1 space-y-6 overflow-y-auto p-6 lg:p-8">
        <header className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
          <span className="border-2 border-black bg-[#FFC72C] px-2.5 py-0.5 font-mono text-xs font-black uppercase text-black">
            CSV downloads
          </span>
          <h1 className="mt-2 text-3xl font-black uppercase tracking-tight">Reports</h1>
          <p className="mt-1 text-sm text-zinc-400">
            Export operational reports for the selected date range. Dates use the backend&apos;s local calendar.
          </p>
        </header>

        {error && (
          <div role="alert" className="border-2 border-red-500 bg-red-950 p-4 text-sm text-red-100">
            {error}
          </div>
        )}
        {message && (
          <div role="status" className="border-2 border-emerald-500 bg-emerald-950 p-4 text-sm text-emerald-100">
            {message}
          </div>
        )}

        <section className="grid gap-4 border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] sm:grid-cols-2">
          <label className="space-y-2 text-xs font-bold uppercase text-zinc-400">
            Start date
            <input
              className="w-full border-2 border-black bg-black p-3 font-mono text-sm text-white focus:border-[#FFC72C] focus:outline-none"
              type="date"
              value={startDate}
              max={endDate || undefined}
              onChange={(event) => setStartDate(event.target.value)}
            />
          </label>
          <label className="space-y-2 text-xs font-bold uppercase text-zinc-400">
            End date
            <input
              className="w-full border-2 border-black bg-black p-3 font-mono text-sm text-white focus:border-[#FFC72C] focus:outline-none"
              type="date"
              value={endDate}
              min={startDate || undefined}
              onChange={(event) => setEndDate(event.target.value)}
            />
          </label>
          <p className="text-xs text-zinc-500 sm:col-span-2">
            Leave both dates blank to export the full available range. Revenue includes only completed trips marked paid; earnings use completed trips and the configured 10% commission estimate.
          </p>
        </section>

        <section className="grid gap-4 xl:grid-cols-3">
          {REPORTS.map((report) => (
            <article
              key={report.type}
              className="space-y-4 border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]"
            >
              <h2 className="text-lg font-black uppercase">{report.title}</h2>
              <p className="min-h-12 text-sm text-zinc-400">{report.description}</p>
              <button
                type="button"
                disabled={downloading !== null}
                onClick={() => void downloadReport(report.type)}
                className="w-full border-2 border-black bg-[#FFC72C] px-4 py-3 text-sm font-black uppercase text-black disabled:cursor-not-allowed disabled:opacity-60"
              >
                {downloading === report.type ? "Preparing…" : "Download CSV"}
              </button>
            </article>
          ))}
        </section>
      </main>
    </div>
  );
}
