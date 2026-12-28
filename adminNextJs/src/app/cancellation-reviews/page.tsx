"use client";

import { useCallback, useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";

type Cancellation = {
  trip_id: string;
  role: string;
  reason: string;
  timestamp: string;
};

type Review = {
  user_id: string;
  full_name: string;
  phone_number: string;
  role: string;
  cancellations_at_review_trigger: number;
  cancellations: Cancellation[];
};

export default function CancellationReviewsPage() {
  const [reviews, setReviews] = useState<Review[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [savingUserId, setSavingUserId] = useState<string | null>(null);

  const refresh = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setReviews(await djangoApi.getCancellationReviews());
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : String(reason));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void refresh();
  }, [refresh]);

  const resolve = async (review: Review, action: "clear" | "suspend") => {
    const note = window.prompt(
      action === "suspend"
        ? `Reason to suspend ${review.full_name}:`
        : `Review note for ${review.full_name}:`,
    )?.trim();
    if (!note) return;
    if (note.length < 3) {
      setError("Enter a review note with at least 3 characters.");
      return;
    }
    setSavingUserId(review.user_id);
    setError(null);
    try {
      await djangoApi.resolveCancellationReview(review.user_id, action, note);
      await refresh();
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : String(reason));
    } finally {
      setSavingUserId(null);
    }
  };

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        <header className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
          <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
            MUNICIPAL REVIEW
          </span>
          <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-2">
            Trip Cancellation Reviews
          </h1>
          <p className="text-xs font-mono text-zinc-400 mt-1">
            Review accounts with five or more trip cancellations during the last seven days.
          </p>
        </header>

        {error && (
          <div role="alert" className="border-2 border-rose-700 bg-rose-950 p-4 text-sm text-rose-200">
            {error}
          </div>
        )}

        {loading ? (
          <div className="border-2 border-black bg-zinc-900 p-8 text-center font-mono text-sm text-zinc-400">
            Loading cancellation review queue…
          </div>
        ) : reviews.length === 0 ? (
          <div className="border-2 border-black bg-zinc-900 p-8 text-center font-mono text-sm text-emerald-300">
            No accounts currently require review.
          </div>
        ) : (
          <div className="space-y-5">
            {reviews.map((review) => (
              <article
                key={review.user_id}
                className="border-4 border-black bg-zinc-900 p-5 shadow-[6px_6px_0px_#000000] space-y-4"
              >
                <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
                  <div>
                    <h2 className="text-lg font-black uppercase">{review.full_name}</h2>
                    <p className="font-mono text-xs text-zinc-400">
                      {review.role} · {review.phone_number || "No phone on record"}
                    </p>
                  </div>
                  <span className="w-fit border-2 border-rose-800 bg-rose-950 px-3 py-1 font-mono text-xs font-bold text-rose-200">
                    {review.cancellations_at_review_trigger} cancellations at trigger
                  </span>
                </div>

                <ul className="divide-y divide-zinc-700 border-y border-zinc-700">
                  {review.cancellations.map((item) => (
                    <li key={`${item.trip_id}-${item.timestamp}`} className="py-3 text-sm">
                      <p className="text-zinc-200">{item.reason}</p>
                      <p className="mt-1 font-mono text-xs text-zinc-500">
                        {item.role} · Trip {item.trip_id} ·{" "}
                        {new Date(item.timestamp).toLocaleString()}
                      </p>
                    </li>
                  ))}
                </ul>

                <div className="flex flex-wrap gap-3">
                  <button
                    disabled={savingUserId === review.user_id}
                    onClick={() => void resolve(review, "clear")}
                    className="border-2 border-black bg-emerald-400 px-4 py-2 text-xs font-black uppercase text-black disabled:opacity-50"
                  >
                    Mark reviewed
                  </button>
                  <button
                    disabled={savingUserId === review.user_id}
                    onClick={() => void resolve(review, "suspend")}
                    className="border-2 border-black bg-rose-600 px-4 py-2 text-xs font-black uppercase text-white disabled:opacity-50"
                  >
                    Suspend account
                  </button>
                </div>
              </article>
            ))}
          </div>
        )}
      </main>
    </div>
  );
}
