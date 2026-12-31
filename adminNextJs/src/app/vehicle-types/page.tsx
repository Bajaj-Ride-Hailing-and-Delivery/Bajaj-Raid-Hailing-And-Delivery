"use client";

import { FormEvent, useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi, type VehicleTypeOption } from "@/lib/djangoApi";

export default function VehicleTypesPage() {
  const [vehicleTypes, setVehicleTypes] = useState<VehicleTypeOption[]>([]);
  const [code, setCode] = useState("");
  const [name, setName] = useState("");
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [busyCode, setBusyCode] = useState<string | null>(null);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");

  const loadVehicleTypes = async () => {
    try {
      setLoading(true);
      setError("");
      setVehicleTypes(await djangoApi.getAdminVehicleTypes());
    } catch (loadError) {
      setError(
        loadError instanceof Error
          ? loadError.message
          : "Could not load vehicle types.",
      );
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    void loadVehicleTypes();
  }, []);

  const handleCreate = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setSaving(true);
    setError("");
    setNotice("");
    try {
      const created = await djangoApi.createAdminVehicleType({
        code: code.trim().toLowerCase(),
        name: name.trim(),
      });
      setVehicleTypes((current) =>
        [...current, created].sort((a, b) => a.name.localeCompare(b.name)),
      );
      setCode("");
      setName("");
      setNotice(
        `${created.name} was added to the catalog. It remains unavailable until its service is implemented.`,
      );
    } catch (createError) {
      setError(
        createError instanceof Error
          ? createError.message
          : "Could not add vehicle type.",
      );
    } finally {
      setSaving(false);
    }
  };

  const toggleActive = async (vehicleType: VehicleTypeOption) => {
    setBusyCode(vehicleType.code);
    setError("");
    setNotice("");
    try {
      const updated = await djangoApi.updateAdminVehicleType(
        vehicleType.code,
        { is_active: !vehicleType.is_active },
      );
      setVehicleTypes((current) =>
        current.map((item) => item.code === updated.code ? updated : item),
      );
    } catch (updateError) {
      setError(
        updateError instanceof Error
          ? updateError.message
          : "Could not update vehicle type.",
      );
    } finally {
      setBusyCode(null);
    }
  };

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        <header className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
          <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
            Fleet configuration
          </span>
          <h1 className="mt-2 text-2xl sm:text-3xl font-black uppercase">
            Vehicle types
          </h1>
          <p className="mt-2 text-sm text-zinc-400">
            Bajaj is the only supported service. Other catalog entries are
            marked as future work; deactivation hides them from registration
            without removing historical driver records.
          </p>
        </header>

        {error && (
          <div role="alert" className="border-2 border-red-800 bg-red-950 p-3 text-sm text-red-200">
            {error}
          </div>
        )}
        {notice && (
          <div role="status" className="border-2 border-emerald-800 bg-emerald-950 p-3 text-sm text-emerald-200">
            {notice}
          </div>
        )}

        <form
          onSubmit={handleCreate}
          className="grid gap-3 border-3 border-black bg-zinc-900 p-4 shadow-[6px_6px_0px_#000000] sm:grid-cols-[1fr_1fr_auto]"
        >
          <label className="space-y-1 text-xs font-mono uppercase text-zinc-400">
            Code
            <input
              required
              pattern="[a-z0-9]+(?:-[a-z0-9]+)*"
              maxLength={32}
              value={code}
              onChange={(event) => setCode(event.target.value)}
              placeholder="electric-auto"
              className="w-full border-2 border-black bg-black p-3 text-sm normal-case text-white outline-none focus:border-[#FFC72C]"
            />
          </label>
          <label className="space-y-1 text-xs font-mono uppercase text-zinc-400">
            Display name
            <input
              required
              maxLength={50}
              value={name}
              onChange={(event) => setName(event.target.value)}
              placeholder="Electric Auto"
              className="w-full border-2 border-black bg-black p-3 text-sm normal-case text-white outline-none focus:border-[#FFC72C]"
            />
          </label>
          <button
            type="submit"
            disabled={saving}
            className="self-end border-2 border-black bg-[#FFC72C] px-5 py-3 text-xs font-black uppercase text-black disabled:opacity-50"
          >
            {saving ? "Adding…" : "Add catalog option"}
          </button>
        </form>

        {loading ? (
          <p className="border-3 border-black bg-zinc-900 p-6 text-zinc-400">
            Loading vehicle catalog…
          </p>
        ) : vehicleTypes.length === 0 ? (
          <p className="border-3 border-black bg-zinc-900 p-6 text-zinc-400">
            No vehicle types found.
          </p>
        ) : (
          <div className="overflow-x-auto border-3 border-black bg-zinc-900 shadow-[6px_6px_0px_#000000]">
            <table className="w-full min-w-[620px] text-left text-sm">
              <thead className="bg-black font-mono text-xs uppercase text-zinc-400">
                <tr>
                  <th className="p-4">Vehicle</th>
                  <th className="p-4">Code</th>
                  <th className="p-4">Service</th>
                  <th className="p-4">Registration</th>
                  <th className="p-4">Action</th>
                </tr>
              </thead>
              <tbody>
                {vehicleTypes.map((vehicleType) => (
                  <tr key={vehicleType.code} className="border-t border-zinc-800">
                    <td className="p-4 font-bold">{vehicleType.name}</td>
                    <td className="p-4 font-mono text-zinc-400">{vehicleType.code}</td>
                    <td className="p-4">
                      {vehicleType.is_supported ? (
                        <span className="text-emerald-300">Supported</span>
                      ) : (
                        <span className="text-amber-300">Future work—not available now</span>
                      )}
                    </td>
                    <td className="p-4">{vehicleType.is_active ? "Visible" : "Hidden"}</td>
                    <td className="p-4">
                      <button
                        type="button"
                        disabled={busyCode === vehicleType.code || vehicleType.code === "bajaj"}
                        onClick={() => void toggleActive(vehicleType)}
                        className="border border-zinc-600 px-3 py-1.5 text-xs font-bold uppercase disabled:cursor-not-allowed disabled:opacity-40"
                      >
                        {vehicleType.code === "bajaj"
                          ? "Required"
                          : vehicleType.is_active ? "Deactivate" : "Reactivate"}
                      </button>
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
