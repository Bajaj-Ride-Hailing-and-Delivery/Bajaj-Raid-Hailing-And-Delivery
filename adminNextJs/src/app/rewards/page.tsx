"use client";

import { FormEvent, useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";

type RewardSettings = {
  loyalty_enabled: boolean;
  loyalty_rate_percent: string;
  loyalty_max_per_trip_etb: string;
  loyalty_monthly_cap_etb: string;
  incentive_enabled: boolean;
  incentive_weekly_trip_target: number;
  incentive_bonus_etb: string;
  incentive_weekly_budget_etb: string;
};

type PromoCode = {
  id: string;
  code: string;
  discount_type: "percent";
  discount_value: string;
  max_discount_etb: string | null;
  trip_type: "all" | "ride" | "delivery";
  starts_at: string;
  expires_at: string;
  max_redemptions: number;
  max_per_passenger: number;
  is_active: boolean;
  redeemed_count: number;
  reserved_count: number;
};

const EMPTY_SETTINGS: RewardSettings = {
  loyalty_enabled: false,
  loyalty_rate_percent: "0",
  loyalty_max_per_trip_etb: "0",
  loyalty_monthly_cap_etb: "0",
  incentive_enabled: false,
  incentive_weekly_trip_target: 0,
  incentive_bonus_etb: "0",
  incentive_weekly_budget_etb: "0",
};

function localDateTimeValue(date: Date) {
  const local = new Date(date.getTime() - date.getTimezoneOffset() * 60_000);
  return local.toISOString().slice(0, 16);
}

export default function RewardsPage() {
  const [settings, setSettings] = useState<RewardSettings>(EMPTY_SETTINGS);
  const [spentThisWeek, setSpentThisWeek] = useState("0.00");
  const [promos, setPromos] = useState<PromoCode[]>([]);
  const [loading, setLoading] = useState(true);
  const [savingSettings, setSavingSettings] = useState(false);
  const [creatingPromo, setCreatingPromo] = useState(false);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [promoForm, setPromoForm] = useState({
    code: "",
    discount_value: "10",
    max_discount_etb: "50",
    trip_type: "all" as "all" | "ride" | "delivery",
    starts_at: localDateTimeValue(new Date()),
    expires_at: localDateTimeValue(new Date(Date.now() + 30 * 24 * 60 * 60 * 1000)),
    max_redemptions: "100",
    max_per_passenger: "1",
    is_active: false,
  });

  async function loadData() {
    setLoading(true);
    setError("");
    try {
      const [nextSettings, nextPromos] = await Promise.all([
        djangoApi.getRewardSettings(),
        djangoApi.getPromoCodes(),
      ]);
      setSettings({
        ...EMPTY_SETTINGS,
        ...nextSettings,
      });
      setSpentThisWeek(nextSettings.incentive_spent_this_week_etb ?? "0.00");
      setPromos(Array.isArray(nextPromos) ? nextPromos : []);
    } catch (loadError) {
      setError(loadError instanceof Error ? loadError.message : "Could not load reward settings.");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void loadData();
  }, []);

  function updateSetting<Key extends keyof RewardSettings>(
    key: Key,
    value: RewardSettings[Key],
  ) {
    setSettings((current) => ({ ...current, [key]: value }));
  }

  async function saveSettings(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSavingSettings(true);
    setError("");
    setMessage("");
    try {
      const saved = await djangoApi.updateRewardSettings(settings);
      setSettings({ ...EMPTY_SETTINGS, ...saved });
      setSpentThisWeek(saved.incentive_spent_this_week_etb ?? spentThisWeek);
      setMessage("Reward rules saved. Programs only issue rewards when enabled.");
    } catch (saveError) {
      setError(saveError instanceof Error ? saveError.message : "Could not save reward rules.");
    } finally {
      setSavingSettings(false);
    }
  }

  async function createPromo(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setCreatingPromo(true);
    setError("");
    setMessage("");
    try {
      await djangoApi.createPromoCode({
        ...promoForm,
        code: promoForm.code.trim().toUpperCase(),
        discount_type: "percent",
        discount_value: Number(promoForm.discount_value),
        max_discount_etb: Number(promoForm.max_discount_etb),
        starts_at: new Date(promoForm.starts_at).toISOString(),
        expires_at: new Date(promoForm.expires_at).toISOString(),
        max_redemptions: Number(promoForm.max_redemptions),
        max_per_passenger: Number(promoForm.max_per_passenger),
      });
      setPromoForm((current) => ({ ...current, code: "", is_active: false }));
      setMessage("Promo code created.");
      await loadData();
    } catch (createError) {
      setError(createError instanceof Error ? createError.message : "Could not create promo code.");
    } finally {
      setCreatingPromo(false);
    }
  }

  async function deactivatePromo(promoId: string) {
    setError("");
    setMessage("");
    try {
      await djangoApi.deactivatePromoCode(promoId);
      setMessage("Promo code deactivated.");
      await loadData();
    } catch (deactivateError) {
      setError(deactivateError instanceof Error ? deactivateError.message : "Could not deactivate promo code.");
    }
  }

  const inputClass =
    "w-full border-2 border-black bg-black p-3 font-mono text-sm text-white focus:border-[#FFC72C] focus:outline-none";

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] font-sans text-zinc-100">
      <Sidebar />
      <main className="flex-1 space-y-6 overflow-y-auto p-6 lg:p-8">
        <header className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
          <span className="border-2 border-black bg-[#FFC72C] px-2.5 py-0.5 font-mono text-xs font-black uppercase text-black">
            Passenger & Driver Programs
          </span>
          <h1 className="mt-2 text-3xl font-black uppercase tracking-tight">Promos & Rewards</h1>
          <p className="mt-1 text-sm text-zinc-400">
            Configure capped discounts, weekly driver milestones, and passenger wallet rewards.
          </p>
        </header>

        {error && <div role="alert" className="border-2 border-red-500 bg-red-950 p-4 text-sm text-red-100">{error}</div>}
        {message && <div role="status" className="border-2 border-emerald-500 bg-emerald-950 p-4 text-sm text-emerald-100">{message}</div>}
        {loading ? (
          <p className="p-6 text-zinc-300">Loading reward programs…</p>
        ) : (
          <>
            <form onSubmit={saveSettings} className="grid gap-6 xl:grid-cols-2">
              <section className="space-y-4 border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
                <h2 className="text-xl font-black uppercase">Passenger loyalty</h2>
                <label className="flex items-center gap-3 text-sm">
                  <input
                    type="checkbox"
                    checked={settings.loyalty_enabled}
                    onChange={(event) => updateSetting("loyalty_enabled", event.target.checked)}
                  />
                  Enable wallet credit for eligible paid trips
                </label>
                <label className="block text-xs font-bold uppercase text-zinc-400">
                  Credit rate (% of passenger amount paid)
                  <input
                    className={inputClass}
                    type="number"
                    min="0"
                    max="5"
                    step="0.01"
                    value={settings.loyalty_rate_percent}
                    onChange={(event) => updateSetting("loyalty_rate_percent", event.target.value)}
                  />
                </label>
                <label className="block text-xs font-bold uppercase text-zinc-400">
                  Maximum credit per trip (ETB)
                  <input
                    className={inputClass}
                    type="number"
                    min="0"
                    max="100"
                    step="0.01"
                    value={settings.loyalty_max_per_trip_etb}
                    onChange={(event) => updateSetting("loyalty_max_per_trip_etb", event.target.value)}
                  />
                </label>
                <label className="block text-xs font-bold uppercase text-zinc-400">
                  Maximum credit per passenger per month (ETB)
                  <input
                    className={inputClass}
                    type="number"
                    min="0"
                    max="500"
                    step="0.01"
                    value={settings.loyalty_monthly_cap_etb}
                    onChange={(event) => updateSetting("loyalty_monthly_cap_etb", event.target.value)}
                  />
                </label>
                <p className="text-xs text-zinc-500">Hard limits: 5% rate, 100 ETB per trip, 500 ETB monthly.</p>
              </section>

              <section className="space-y-4 border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
                <h2 className="text-xl font-black uppercase">Weekly driver incentive</h2>
                <label className="flex items-center gap-3 text-sm">
                  <input
                    type="checkbox"
                    checked={settings.incentive_enabled}
                    onChange={(event) => updateSetting("incentive_enabled", event.target.checked)}
                  />
                  Enable a one-time weekly completed-trip milestone
                </label>
                <label className="block text-xs font-bold uppercase text-zinc-400">
                  Paid completed trips required
                  <input
                    className={inputClass}
                    type="number"
                    min="0"
                    max="100"
                    value={settings.incentive_weekly_trip_target}
                    onChange={(event) => updateSetting("incentive_weekly_trip_target", Number(event.target.value))}
                  />
                </label>
                <label className="block text-xs font-bold uppercase text-zinc-400">
                  Bonus per eligible driver (ETB)
                  <input
                    className={inputClass}
                    type="number"
                    min="0"
                    max="1000"
                    step="0.01"
                    value={settings.incentive_bonus_etb}
                    onChange={(event) => updateSetting("incentive_bonus_etb", event.target.value)}
                  />
                </label>
                <label className="block text-xs font-bold uppercase text-zinc-400">
                  Total weekly payout budget (ETB)
                  <input
                    className={inputClass}
                    type="number"
                    min="0"
                    max="100000"
                    step="0.01"
                    value={settings.incentive_weekly_budget_etb}
                    onChange={(event) => updateSetting("incentive_weekly_budget_etb", event.target.value)}
                  />
                </label>
                <p className="text-xs text-zinc-500">
                  Spent this week: ETB {spentThisWeek}. Hard limits: 1,000 ETB per driver and 100,000 ETB total per week.
                </p>
              </section>
              <button
                type="submit"
                disabled={savingSettings}
                className="border-3 border-black bg-[#FFC72C] px-6 py-3 text-sm font-black uppercase text-black disabled:opacity-60 xl:col-span-2"
              >
                {savingSettings ? "Saving…" : "Save reward settings"}
              </button>
            </form>

            <section className="space-y-4 border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
              <h2 className="text-xl font-black uppercase">Create promo code</h2>
              <p className="text-xs text-zinc-400">
                A code is inactive by default. Percentage discounts are capped at 50% and 500 ETB per trip. Every code requires an expiry and usage limits.
              </p>
              <form onSubmit={createPromo} className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
                <label className="text-xs font-bold uppercase text-zinc-400">
                  Code
                  <input className={inputClass} required maxLength={32} value={promoForm.code} onChange={(event) => setPromoForm({ ...promoForm, code: event.target.value.toUpperCase() })} />
                </label>
                <label className="text-xs font-bold uppercase text-zinc-400">
                  Discount percent (max 50)
                  <input className={inputClass} required type="number" min="0.01" max="50" step="0.01" value={promoForm.discount_value} onChange={(event) => setPromoForm({ ...promoForm, discount_value: event.target.value })} />
                </label>
                <label className="text-xs font-bold uppercase text-zinc-400">
                  Maximum discount per trip (ETB, max 500)
                  <input className={inputClass} required type="number" min="0.01" max="500" step="0.01" value={promoForm.max_discount_etb} onChange={(event) => setPromoForm({ ...promoForm, max_discount_etb: event.target.value })} />
                </label>
                <label className="text-xs font-bold uppercase text-zinc-400">
                  Applies to
                  <select className={inputClass} value={promoForm.trip_type} onChange={(event) => setPromoForm({ ...promoForm, trip_type: event.target.value as PromoCode["trip_type"] })}>
                    <option value="all">All trips</option>
                    <option value="ride">Rides</option>
                    <option value="delivery">Deliveries</option>
                  </select>
                </label>
                <label className="text-xs font-bold uppercase text-zinc-400">
                  Starts
                  <input className={inputClass} required type="datetime-local" value={promoForm.starts_at} onChange={(event) => setPromoForm({ ...promoForm, starts_at: event.target.value })} />
                </label>
                <label className="text-xs font-bold uppercase text-zinc-400">
                  Expires
                  <input className={inputClass} required type="datetime-local" value={promoForm.expires_at} onChange={(event) => setPromoForm({ ...promoForm, expires_at: event.target.value })} />
                </label>
                <label className="text-xs font-bold uppercase text-zinc-400">
                  Total redemptions (max 10,000)
                  <input className={inputClass} required type="number" min="1" max="10000" value={promoForm.max_redemptions} onChange={(event) => setPromoForm({ ...promoForm, max_redemptions: event.target.value })} />
                </label>
                <label className="text-xs font-bold uppercase text-zinc-400">
                  Redemptions per passenger (max 10)
                  <input className={inputClass} required type="number" min="1" max="10" value={promoForm.max_per_passenger} onChange={(event) => setPromoForm({ ...promoForm, max_per_passenger: event.target.value })} />
                </label>
                <label className="flex items-center gap-3 text-sm">
                  <input type="checkbox" checked={promoForm.is_active} onChange={(event) => setPromoForm({ ...promoForm, is_active: event.target.checked })} />
                  Activate when created
                </label>
                <button type="submit" disabled={creatingPromo} className="border-3 border-black bg-[#FFC72C] px-6 py-3 text-sm font-black uppercase text-black disabled:opacity-60">
                  {creatingPromo ? "Creating…" : "Create promo code"}
                </button>
              </form>
            </section>

            <section className="space-y-3 border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
              <h2 className="text-xl font-black uppercase">Promo codes</h2>
              {promos.length === 0 ? (
                <p className="text-sm text-zinc-400">No promo codes created yet.</p>
              ) : (
                <div className="overflow-x-auto">
                  <table className="w-full min-w-[850px] text-left text-xs">
                    <thead className="text-zinc-400">
                      <tr>
                        <th className="p-2">Code</th><th className="p-2">Discount</th><th className="p-2">Valid until</th><th className="p-2">Used / limit</th><th className="p-2">Status</th><th className="p-2">Action</th>
                      </tr>
                    </thead>
                    <tbody>
                      {promos.map((promo) => (
                        <tr key={promo.id} className="border-t border-zinc-700">
                          <td className="p-2 font-bold">{promo.code}</td>
                          <td className="p-2">{promo.discount_value}% (cap ETB {promo.max_discount_etb})</td>
                          <td className="p-2">{new Date(promo.expires_at).toLocaleString()}</td>
                          <td className="p-2">{promo.redeemed_count} / {promo.max_redemptions} <span className="text-zinc-500">(+{promo.reserved_count} pending)</span></td>
                          <td className="p-2">{promo.is_active ? "Active" : "Inactive"}</td>
                          <td className="p-2">
                            {promo.is_active && <button type="button" onClick={() => void deactivatePromo(promo.id)} className="border border-red-500 px-2 py-1 text-red-300">Deactivate</button>}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </section>
          </>
        )}
      </main>
    </div>
  );
}
