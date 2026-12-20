"use client";

import { useState } from "react";
import UnifiedAuthModal from "@/components/UnifiedAuthModal";
import Link from "next/link";
import { ArrowLeft, Sparkles } from "lucide-react";

export default function LoginPage() {
  const [isOpen, setIsOpen] = useState(true);

  return (
    <div className="min-h-screen w-screen bg-[#0A0A0A] flex items-center justify-center p-4 relative overflow-hidden select-none font-sans selection:bg-[#FFC72C] selection:text-black">
      <div className="fixed top-6 left-6 z-20">
        <Link
          href="/"
          className="inline-flex items-center gap-2 bg-black text-white font-mono font-black text-xs px-3.5 py-2 border-2 border-black shadow-[3px_3px_0px_#FFC72C] hover:bg-zinc-900 transition-all uppercase"
        >
          <ArrowLeft className="w-4 h-4 text-[#FFC72C]" />
          <span>Back to Home / ወደ ዋናው ገጽ</span>
        </Link>
      </div>

      <UnifiedAuthModal
        isOpen={isOpen}
        onClose={() => {
          // Keep open or go home
          window.location.href = "/";
        }}
        defaultRole="passenger"
        defaultTab="signin"
      />
    </div>
  );
}
