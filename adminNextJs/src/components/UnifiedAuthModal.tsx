"use client";

import React, { useState } from "react";
import { useAuth, UserRole } from "@/context/AuthContext";
import { useLanguage } from "@/context/LanguageContext";
import {
  X,
  Car,
  User,
  ShieldCheck,
  Zap,
  Lock,
  Mail,
  Phone,
  ArrowRight,
  AlertCircle,
  CheckCircle2,
  Sparkles,
} from "lucide-react";

interface UnifiedAuthModalProps {
  isOpen: boolean;
  onClose: () => void;
  defaultRole?: UserRole;
  defaultTab?: "signin" | "signup";
}

export default function UnifiedAuthModal({
  isOpen,
  onClose,
  defaultRole = "passenger",
  defaultTab = "signin",
}: UnifiedAuthModalProps) {
  const { demoLogin, login, signup } = useAuth();
  const { isAmharic } = useLanguage();

  const [activeTab, setActiveTab] = useState<"signin" | "signup">(defaultTab);
  const [selectedRole, setSelectedRole] = useState<UserRole>(defaultRole);

  // Form states
  const [identifier, setIdentifier] = useState("");
  const [password, setPassword] = useState("");
  const [name, setName] = useState("");
  const [phone, setPhone] = useState("");
  const [email, setEmail] = useState("");
  const [kebele, setKebele] = useState("Kebele 01");
  const [plateNumber, setPlateNumber] = useState("");
  const [carColor, setCarColor] = useState("Blue");
  const [carModel, setCarModel] = useState("Bajaj RE 4-Stroke");

  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);
  const [demoLoading, setDemoLoading] = useState<string | null>(null);

  if (!isOpen) return null;

  const handleDemo = async (role: UserRole) => {
    setError("");
    setDemoLoading(role);
    try {
      await demoLogin(role);
      onClose();
    } catch (e: any) {
      setError(e.message || "Demo login failed");
    } finally {
      setDemoLoading(null);
    }
  };

  const handleSignInSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError("");
    setLoading(true);

    try {
      const res = await login(selectedRole, identifier, password);
      if (!res.success) {
        setError(res.error || "Authentication failed");
      } else {
        onClose();
      }
    } catch (e: any) {
      setError(e.message || "Failed to sign in");
    } finally {
      setLoading(false);
    }
  };

  const handleSignUpSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError("");
    setLoading(true);

    try {
      const res = await signup({
        role: selectedRole,
        name,
        phone,
        email,
        password,
        kebele,
        plateNumber: plateNumber || "3-AA-1234",
        carColor,
        carModel,
      });

      if (!res.success) {
        setError(res.error || "Registration failed");
      } else {
        onClose();
      }
    } catch (e: any) {
      setError(e.message || "Failed to sign up");
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/80 backdrop-blur-sm animate-fade-in overflow-y-auto">
      <div className="relative w-full max-w-xl border-4 border-black bg-black text-white p-6 sm:p-8 shadow-[12px_12px_0px_#FFC72C] my-8">
        {/* Close Button */}
        <button
          onClick={onClose}
          className="absolute top-4 right-4 p-1.5 border-2 border-black bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF] hover:bg-amber-400 transition-all"
        >
          <X className="w-5 h-5" />
        </button>

        {/* Modal Header */}
        <div className="text-center mb-6">
          <div className="inline-flex items-center gap-2 bg-[#FFC72C] text-black font-mono font-black text-xs px-3 py-1 uppercase mb-2 border border-black shadow-[2px_2px_0px_#FFFFFF]">
            <Sparkles className="w-3.5 h-3.5" />
            {isAmharic ? "ደብረ ማርቆስ ስማርት ትራንስፖርት" : "DEBRE MARKOS MUNICIPAL TRANSIT"}
          </div>
          <h2 className="text-2xl sm:text-3xl font-black uppercase tracking-tight text-white">
            {isAmharic ? "ወደ ሲስተሙ ይግቡ / ይመዝገቡ" : "Access The Portal"}
          </h2>
          <p className="text-zinc-400 text-xs mt-1">
            {isAmharic
              ? "የተሳፋሪ፣ የባጃጅ አሽከርካሪ ወይም የማዘጋጃ ቤት መቆጣጠሪያ መለያዎን ይምረጡ"
              : "Sign in or register as a Passenger, Bajaj Driver, or Municipal Admin."}
          </p>
        </div>

        {/* 1-Click Instant Demo Bar */}
        <div className="mb-6 p-4 border-3 border-black bg-zinc-950 shadow-[4px_4px_0px_#FFFFFF]">
          <div className="flex items-center gap-1.5 text-xs font-mono font-black text-[#FFC72C] uppercase mb-2.5">
            <Zap className="w-4 h-4 text-amber-400 fill-amber-400" />
            <span>{isAmharic ? "ፈጣን የሙከራ መግቢያ (1-Click Demo Access):" : "Instant 1-Click Demo Profiles:"}</span>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
            <button
              type="button"
              onClick={() => handleDemo("passenger")}
              disabled={demoLoading !== null}
              className="py-2.5 px-3 bg-[#FFC72C] text-black font-black text-xs border-2 border-black shadow-[2px_2px_0px_#FFFFFF] hover:bg-amber-400 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center justify-center gap-1.5 uppercase"
            >
              <User className="w-3.5 h-3.5" />
              <span>{demoLoading === "passenger" ? "..." : isAmharic ? "⚡ ተሳፋሪ (Demo)" : "⚡ Passenger"}</span>
            </button>

            <button
              type="button"
              onClick={() => handleDemo("driver")}
              disabled={demoLoading !== null}
              className="py-2.5 px-3 bg-[#10B981] text-black font-black text-xs border-2 border-black shadow-[2px_2px_0px_#FFFFFF] hover:bg-emerald-400 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center justify-center gap-1.5 uppercase"
            >
              <Car className="w-3.5 h-3.5" />
              <span>{demoLoading === "driver" ? "..." : isAmharic ? "⚡ አሽከርካሪ (Demo)" : "⚡ Bajaj Driver"}</span>
            </button>

            <button
              type="button"
              onClick={() => handleDemo("admin")}
              disabled={demoLoading !== null}
              className="py-2.5 px-3 bg-zinc-800 text-white font-black text-xs border-2 border-black shadow-[2px_2px_0px_#FFFFFF] hover:bg-zinc-700 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center justify-center gap-1.5 uppercase"
            >
              <ShieldCheck className="w-3.5 h-3.5 text-[#FFC72C]" />
              <span>{demoLoading === "admin" ? "..." : isAmharic ? "⚡ ማዘጋጃ ቤት" : "⚡ Admin"}</span>
            </button>
          </div>
        </div>

        {/* Tab Switcher: Sign In vs Sign Up */}
        <div className="flex border-3 border-black p-1 bg-zinc-900 mb-6 shadow-[3px_3px_0px_#000000]">
          <button
            type="button"
            onClick={() => setActiveTab("signin")}
            className={`flex-1 py-2 font-black text-xs uppercase tracking-wider transition-all ${
              activeTab === "signin"
                ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]"
                : "text-zinc-400 hover:text-white"
            }`}
          >
            {isAmharic ? "መግቢያ (Sign In)" : "Sign In"}
          </button>
          <button
            type="button"
            onClick={() => setActiveTab("signup")}
            className={`flex-1 py-2 font-black text-xs uppercase tracking-wider transition-all ${
              activeTab === "signup"
                ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]"
                : "text-zinc-400 hover:text-white"
            }`}
          >
            {isAmharic ? "አዲስ ምዝገባ (Sign Up)" : "Sign Up"}
          </button>
        </div>

        {/* Role Selector Pills */}
        <div className="mb-6">
          <label className="block text-xs font-mono font-bold uppercase text-zinc-400 mb-2">
            {isAmharic ? "የመለያ ዘርፍ ይምረጡ / Select Portal Role:" : "Select Account Role:"}
          </label>
          <div className="grid grid-cols-3 gap-2">
            <button
              type="button"
              onClick={() => setSelectedRole("passenger")}
              className={`p-2.5 border-2 border-black font-black text-xs uppercase flex flex-col items-center gap-1 transition-all ${
                selectedRole === "passenger"
                  ? "bg-[#FFC72C] text-black shadow-[3px_3px_0px_#FFFFFF] -translate-x-0.5 -translate-y-0.5"
                  : "bg-zinc-900 text-zinc-400 hover:text-white hover:bg-zinc-800"
              }`}
            >
              <User className="w-4 h-4" />
              <span>{isAmharic ? "ተሳፋሪ" : "Passenger"}</span>
            </button>

            <button
              type="button"
              onClick={() => setSelectedRole("driver")}
              className={`p-2.5 border-2 border-black font-black text-xs uppercase flex flex-col items-center gap-1 transition-all ${
                selectedRole === "driver"
                  ? "bg-[#10B981] text-black shadow-[3px_3px_0px_#FFFFFF] -translate-x-0.5 -translate-y-0.5"
                  : "bg-zinc-900 text-zinc-400 hover:text-white hover:bg-zinc-800"
              }`}
            >
              <Car className="w-4 h-4" />
              <span>{isAmharic ? "አሽከርካሪ" : "Driver"}</span>
            </button>

            <button
              type="button"
              onClick={() => setSelectedRole("admin")}
              className={`p-2.5 border-2 border-black font-black text-xs uppercase flex flex-col items-center gap-1 transition-all ${
                selectedRole === "admin"
                  ? "bg-amber-400 text-black shadow-[3px_3px_0px_#FFFFFF] -translate-x-0.5 -translate-y-0.5"
                  : "bg-zinc-900 text-zinc-400 hover:text-white hover:bg-zinc-800"
              }`}
            >
              <ShieldCheck className="w-4 h-4" />
              <span>{isAmharic ? "ማዘጋጃ" : "Admin"}</span>
            </button>
          </div>
        </div>

        {/* Error Alert */}
        {error && (
          <div className="p-3 bg-red-600 border-2 border-black font-mono text-white text-xs font-bold flex items-center gap-2 mb-4">
            <AlertCircle className="w-4 h-4 shrink-0" />
            <span>{error}</span>
          </div>
        )}

        {/* Sign In Form */}
        {activeTab === "signin" && (
          <form onSubmit={handleSignInSubmit} className="space-y-4">
            <div>
              <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                {selectedRole === "admin"
                  ? isAmharic ? "የማዘጋጃ ቤት የሥራ ኢሜይል" : "Admin Email"
                  : isAmharic ? "ስልክ ቁጥር ወይም ኢሜይል" : "Phone Number or Email"}
              </label>
              <div className="relative">
                <input
                  type="text"
                  required
                  placeholder={
                    selectedRole === "admin"
                      ? "admin@debremarkos.gov.et"
                      : "+251 91 123 4567"
                  }
                  value={identifier}
                  onChange={(e) => setIdentifier(e.target.value)}
                  className="w-full p-3 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none focus:bg-zinc-800"
                />
              </div>
            </div>

            <div>
              <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                {isAmharic ? "የይለፍ ቃል (Password)" : "Password"}
              </label>
              <input
                type="password"
                required
                placeholder="••••••••"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className="w-full p-3 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none focus:bg-zinc-800"
              />
            </div>

            <button
              type="submit"
              disabled={loading}
              className={`w-full py-3.5 font-black text-sm uppercase tracking-wider border-2 border-black shadow-[3px_3px_0px_#FFFFFF] active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all flex items-center justify-center gap-2 ${
                selectedRole === "passenger"
                  ? "bg-[#FFC72C] text-black hover:bg-amber-400"
                  : selectedRole === "driver"
                  ? "bg-[#10B981] text-black hover:bg-emerald-400"
                  : "bg-amber-400 text-black hover:bg-amber-300"
              }`}
            >
              <span>{loading ? (isAmharic ? "በማጣራት ላይ..." : "Signing in...") : isAmharic ? `ወደ ${selectedRole === "passenger" ? "ተሳፋሪ" : selectedRole === "driver" ? "አሽከርካሪ" : "ማዘጋጃ ቤት"} ግባ` : `Enter as ${selectedRole.toUpperCase()}`}</span>
              <ArrowRight className="w-4 h-4" />
            </button>
          </form>
        )}

        {/* Sign Up Form */}
        {activeTab === "signup" && (
          <form onSubmit={handleSignUpSubmit} className="space-y-3.5">
            <div>
              <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                {isAmharic ? "ሙሉ ስም (Full Name)" : "Full Name"}
              </label>
              <input
                type="text"
                required
                placeholder={isAmharic ? "ሙሉ ስምዎን ያስገቡ" : "e.g., Yohannes Tadesse"}
                value={name}
                onChange={(e) => setName(e.target.value)}
                className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
              />
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                  {isAmharic ? "ስልክ ቁጥር" : "Phone"}
                </label>
                <input
                  type="tel"
                  required
                  placeholder="+251 9XX XXX XXX"
                  value={phone}
                  onChange={(e) => setPhone(e.target.value)}
                  className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                />
              </div>

              <div>
                <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                  {isAmharic ? "ኢሜይል (አማራጭ)" : "Email (Optional)"}
                </label>
                <input
                  type="email"
                  placeholder="user@debremarkos.et"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                />
              </div>
            </div>

            {/* Extra fields if Driver */}
            {selectedRole === "driver" && (
              <>
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block font-mono text-xs uppercase mb-1 text-emerald-400 font-bold">
                      {isAmharic ? "የቀበሌ መኖሪያ" : "Kebele Resident"}
                    </label>
                    <select
                      value={kebele}
                      onChange={(e) => setKebele(e.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                    >
                      {["Kebele 01", "Kebele 02", "Kebele 03", "Kebele 04", "Kebele 05", "Kebele 06", "Kebele 07", "Kebele 08"].map((k) => (
                        <option key={k} value={k}>{k}</option>
                      ))}
                    </select>
                  </div>

                  <div>
                    <label className="block font-mono text-xs uppercase mb-1 text-emerald-400 font-bold">
                      {isAmharic ? "የባጃጅ ታርጋ ቁጥር" : "Plate Number"}
                    </label>
                    <input
                      type="text"
                      required
                      placeholder="3-12890 AM"
                      value={plateNumber}
                      onChange={(e) => setPlateNumber(e.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                      {isAmharic ? "የባጃጅ ቀለም" : "Vehicle Color"}
                    </label>
                    <select
                      value={carColor}
                      onChange={(e) => setCarColor(e.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                    >
                      {["Blue", "Forest Green", "Red", "Yellow", "White"].map((c) => (
                        <option key={c} value={c}>{c}</option>
                      ))}
                    </select>
                  </div>
                  <div>
                    <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                      {isAmharic ? "የባጃጅ ሞዴል" : "Bajaj Model"}
                    </label>
                    <input
                      type="text"
                      value={carModel}
                      onChange={(e) => setCarModel(e.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                    />
                  </div>
                </div>
              </>
            )}

            <div>
              <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                {isAmharic ? "የይለፍ ቃል (Password)" : "Set Password"}
              </label>
              <input
                type="password"
                required
                placeholder="••••••••"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
              />
            </div>

            <button
              type="submit"
              disabled={loading}
              className="w-full py-3.5 bg-[#10B981] text-black font-black text-sm uppercase tracking-wider border-2 border-black shadow-[3px_3px_0px_#FFFFFF] hover:bg-emerald-400 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all flex items-center justify-center gap-2"
            >
              <span>{loading ? (isAmharic ? "በመመዝገብ ላይ..." : "Registering...") : isAmharic ? `እንደ ${selectedRole === "passenger" ? "ተሳፋሪ" : "አሽከርካሪ"} ተመዝገብ` : `Create ${selectedRole.toUpperCase()} Account`}</span>
              <ArrowRight className="w-4 h-4" />
            </button>
          </form>
        )}
      </div>
    </div>
  );
}
