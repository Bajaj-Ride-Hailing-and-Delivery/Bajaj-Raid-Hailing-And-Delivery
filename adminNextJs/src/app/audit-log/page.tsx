"use client";

import { useCallback, useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";

type AuditEntry = {
  id: string;
  actor_id: string | null;
  actor_role: string;
  action: string;
  object_type: string;
  object_id: string;
  metadata: Record<string, unknown>;
  created_at: string;
};

export default function AuditLogPage() {
  const [entries, setEntries] = useState<AuditEntry[]>([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [action, setAction] = useState("");
  const [objectType, setObjectType] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  const loadLogs = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const result = await djangoApi.getActivityAuditLogs({
        action: action.trim(),
        object_type: objectType.trim(),
        limit: 100,
        offset,
      });
      setEntries(Array.isArray(result.results) ? result.results : []);
      setTotal(Number(result.count) || 0);
    } catch (loadError) {
      setError(
        loadError instanceof Error ? loadError.message : "Could not load audit log.",
      );
    } finally {
      setLoading(false);
    }
  }, [action, objectType, offset]);

  useEffect(() => {
    void loadLogs();
  }, [loadLogs]);

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] font-sans text-zinc-100">
      <Sidebar />
      <main className="flex-1 space-y-6 overflow-y-auto p-6 lg:p-8">
        <header className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
          <span className="border-2 border-black bg-[#FFC72C] px-2.5 py-0.5 font-mono text-xs font-black uppercase text-black">
            Administrative oversight
          </span>
          <h1 className="mt-2 text-3xl font-black uppercase tracking-tight">Activity audit log</h1>
          <p className="mt-1 text-sm text-zinc-400">
            Append-only records of important actions. Sensitive request bodies and contact details are not stored here.
          </p>
        </header>

        {error && (
          <div role="alert" className="border-2 border-red-500 bg-red-950 p-4 text-sm text-red-100">
            {error}
          </div>
        )}

        <section className="grid gap-3 border-4 border-black bg-zinc-900 p-4 sm:grid-cols-[1fr_1fr_auto]">
          <input
            aria-label="Filter by action"
            className="border-2 border-black bg-black p-3 font-mono text-sm text-white"
            placeholder="Action (e.g. driver.approved)"
            value={action}
            onChange={(event) => {
              setOffset(0);
              setAction(event.target.value);
            }}
          />
          <input
            aria-label="Filter by record type"
            className="border-2 border-black bg-black p-3 font-mono text-sm text-white"
            placeholder="Record type"
            value={objectType}
            onChange={(event) => {
              setOffset(0);
              setObjectType(event.target.value);
            }}
          />
          <button
            type="button"
            onClick={() => void loadLogs()}
            className="border-2 border-black bg-[#FFC72C] px-5 py-3 text-xs font-black uppercase text-black"
          >
            Refresh ({total})
          </button>
        </section>

        <section className="overflow-x-auto border-4 border-black bg-zinc-900 shadow-[8px_8px_0px_#000000]">
          {loading ? (
            <p className="p-6 text-sm text-zinc-400">Loading audit records…</p>
          ) : entries.length === 0 ? (
            <p className="p-6 text-sm text-zinc-400">No audit records match these filters.</p>
          ) : (
            <table className="w-full min-w-[850px] text-left font-mono text-xs">
              <thead className="bg-black text-[#FFC72C]">
                <tr>
                  <th className="p-3">Timestamp</th>
                  <th className="p-3">Actor</th>
                  <th className="p-3">Action</th>
                  <th className="p-3">Object</th>
                  <th className="p-3">Metadata</th>
                </tr>
              </thead>
              <tbody>
                {entries.map((entry) => (
                  <tr key={entry.id} className="border-t border-zinc-700 align-top">
                    <td className="p-3">{new Date(entry.created_at).toLocaleString()}</td>
                    <td className="p-3">
                      {entry.actor_role || "system"}
                      <div className="mt-1 text-[10px] text-zinc-500">{entry.actor_id || "—"}</div>
                    </td>
                    <td className="p-3 font-bold">{entry.action}</td>
                    <td className="p-3">
                      {entry.object_type}
                      {entry.object_id && <div className="mt-1 text-zinc-500">{entry.object_id}</div>}
                    </td>
                    <td className="max-w-sm whitespace-pre-wrap break-words p-3 text-zinc-400">
                      {JSON.stringify(entry.metadata)}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </section>

        <div className="flex items-center justify-between text-xs text-zinc-400">
          <span>{total} matching records</span>
          <div className="flex gap-2">
            <button
              type="button"
              disabled={offset === 0 || loading}
              onClick={() => setOffset((current) => Math.max(0, current - 100))}
              className="border border-zinc-600 px-3 py-2 disabled:opacity-40"
            >
              Previous
            </button>
            <button
              type="button"
              disabled={offset + entries.length >= total || loading}
              onClick={() => setOffset((current) => current + 100)}
              className="border border-zinc-600 px-3 py-2 disabled:opacity-40"
            >
              Next
            </button>
          </div>
        </div>
      </main>
    </div>
  );
}
