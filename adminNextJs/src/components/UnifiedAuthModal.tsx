"use client";

import React, { useEffect, useState } from "react";
import { useAuth, UserRole } from "@/context/AuthContext";
import { useLanguage } from "@/context/LanguageContext";
import {
  djangoApi,
  type DriverDocumentField,
  type VehicleTypeOption,
} from "@/lib/djangoApi";
import {
  X,
  Car,
  User,
  ShieldCheck,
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

const DRIVER_DOCUMENT_FIELDS: Array<{
  key: DriverDocumentField;
  label: string;
  labelAm: string;
}> = [
  { key: "profile_photo", label: "Driver profile photo", labelAm: "የሹፌር ፎቶ" },
  { key: "kebele_id_front", label: "Kebele ID front", labelAm: "የቀበሌ መታወቂያ ፊት" },
  { key: "kebele_id_back", label: "Kebele ID back", labelAm: "የቀበሌ መታወቂያ ጀርባ" },
  {
    key: "selfie_with_kebele_id",
    label: "Selfie holding Kebele ID",
    labelAm: "መታወቂያውን ይዘው የተነሱት ፎቶ",
  },
  {
    key: "driving_license_front",
    label: "Driving license front",
    labelAm: "የመንጃ ፈቃድ ፊት",
  },
  {
    key: "driving_license_back",
    label: "Driving license back",
    labelAm: "የመንጃ ፈቃድ ጀርባ",
  },
  { key: "vehicle_photo", label: "Vehicle photo", labelAm: "የተሽከርካሪ ፎቶ" },
  {
    key: "vehicle_libre_front",
    label: "Vehicle registration front",
    labelAm: "የተሽከርካሪ ሊብሬ ፊት",
  },
  {
    key: "vehicle_libre_back",
    label: "Vehicle registration back",
    labelAm: "የተሽከርካሪ ሊብሬ ጀርባ",
  },
];

function hasAllDriverDocuments(
  documents: Partial<Record<DriverDocumentField, File>>,
): documents is Record<DriverDocumentField, File> {
  return DRIVER_DOCUMENT_FIELDS.every((field) => documents[field.key] instanceof File);
}

export default function UnifiedAuthModal({
  isOpen,
  onClose,
  defaultRole = "passenger",
  defaultTab = "signin",
}: UnifiedAuthModalProps) {
  const { login, signup } = useAuth();
  const { isAmharic } = useLanguage();

  const [activeTab, setActiveTab] = useState<"signin" | "signup">(defaultTab);
  const [selectedRole, setSelectedRole] = useState<UserRole>(defaultRole);

  // Form states
  const [identifier, setIdentifier] = useState("");
  const [password, setPassword] = useState("");
  const [name, setName] = useState("");
  const [phone, setPhone] = useState("");
  const [email, setEmail] = useState("");
  const [kebele, setKebele] = useState("");
  const [licenseNumber, setLicenseNumber] = useState("");
  const [kebeleIdNumber, setKebeleIdNumber] = useState("");
  const [plateNumber, setPlateNumber] = useState("");
  const [carColor, setCarColor] = useState("");
  const [carModel, setCarModel] = useState("");
  const [vehicleProductionYear, setVehicleProductionYear] = useState("");
  const [vehicleTypeCode, setVehicleTypeCode] = useState("bajaj");
  const [driverDocuments, setDriverDocuments] = useState<
    Partial<Record<DriverDocumentField, File>>
  >({});
  const [vehicleTypes, setVehicleTypes] = useState<VehicleTypeOption[]>([
    { code: "bajaj", name: "Bajaj", is_active: true, is_supported: true },
    { code: "car", name: "Car", is_active: true, is_supported: false },
    { code: "bike", name: "Bike", is_active: true, is_supported: false },
  ]);
  const [vehicleTypesLoadError, setVehicleTypesLoadError] = useState("");

  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (!isOpen) return;
    let active = true;
    djangoApi.getVehicleTypes()
      .then((types) => {
        if (active) {
          setVehicleTypes(types);
          setVehicleTypesLoadError("");
        }
      })
      .catch(() => {
        if (active) {
          setVehicleTypesLoadError(
            "Could not refresh vehicle options; using built-in options.",
          );
        }
      });
    return () => {
      active = false;
    };
  }, [isOpen]);

  if (!isOpen) return null;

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
    if (selectedRole === "driver") {
      const selectedVehicleType = vehicleTypes.find(
        (type) => type.code === vehicleTypeCode,
      );
      if (!selectedVehicleType?.is_supported) {
        setError("Future work—not available now. Please choose Bajaj.");
        return;
      }
      if (!hasAllDriverDocuments(driverDocuments)) {
        setError("Upload all required driver documents before registering.");
        return;
      }
    }
    setLoading(true);

    try {
      const res = await signup({
        role: selectedRole,
        name,
        phone,
        email,
        password,
        kebele,
        licenseNumber,
        kebeleIdNumber,
        plateNumber,
        vehicleType: vehicleTypeCode,
        carColor,
        carModel,
        vehicleProductionYear: Number(vehicleProductionYear),
        driverDocuments:
          selectedRole === "driver" && hasAllDriverDocuments(driverDocuments)
            ? driverDocuments
            : undefined,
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
                <div>
                  <label className="block font-mono text-xs uppercase mb-1 text-emerald-400 font-bold">
                    {isAmharic ? "የተሽከርካሪ አይነት" : "Vehicle Type"}
                  </label>
                  <select
                    required
                    value={vehicleTypeCode}
                    onChange={(event) => {
                      setVehicleTypeCode(event.target.value);
                      setError("");
                    }}
                    className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                  >
                    {vehicleTypes.filter((type) => type.is_active).map((type) => (
                      <option key={type.code} value={type.code}>
                        {type.name}
                      </option>
                    ))}
                  </select>
                  {vehicleTypes.find((type) => type.code === vehicleTypeCode)?.is_supported === false && (
                    <p className="mt-1 text-xs text-amber-300">
                      Future work—not available now. Choose Bajaj to register.
                    </p>
                  )}
                  {vehicleTypesLoadError && (
                    <p className="mt-1 text-xs text-amber-300" role="status">
                      {vehicleTypesLoadError}
                    </p>
                  )}
                </div>
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block font-mono text-xs uppercase mb-1 text-emerald-400 font-bold">
                      {isAmharic ? "የቀበሌ መኖሪያ" : "Kebele Resident"}
                    </label>
                    <select
                      required
                      value={kebele}
                      onChange={(e) => setKebele(e.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                    >
                      <option value="" disabled>Select kebele</option>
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
                      {isAmharic ? "የመንጃ ፈቃድ ቁጥር" : "Driving License Number"}
                    </label>
                    <input
                      type="text"
                      required
                      value={licenseNumber}
                      onChange={(event) => setLicenseNumber(event.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                    />
                  </div>
                  <div>
                    <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                      {isAmharic ? "የቀበሌ መታወቂያ ቁጥር" : "Kebele ID Number"}
                    </label>
                    <input
                      type="text"
                      required
                      value={kebeleIdNumber}
                      onChange={(event) => setKebeleIdNumber(event.target.value)}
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
                      required
                      value={carColor}
                      onChange={(e) => setCarColor(e.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                    >
                      <option value="" disabled>Select color</option>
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
                      required
                      placeholder="Bajaj RE 4-Stroke"
                      value={carModel}
                      onChange={(e) => setCarModel(e.target.value)}
                      className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                    />
                  </div>
                </div>
                <div>
                  <label className="block font-mono text-xs uppercase mb-1 text-zinc-300">
                    {isAmharic ? "የምርት ዓመት" : "Vehicle Production Year"}
                  </label>
                  <input
                    type="number"
                    required
                    min="1900"
                    max={new Date().getFullYear() + 1}
                    value={vehicleProductionYear}
                    onChange={(event) =>
                      setVehicleProductionYear(event.target.value)
                    }
                    className="w-full p-2.5 border-2 border-black bg-zinc-900 text-white font-mono text-xs shadow-[2px_2px_0px_#FFFFFF] focus:outline-none"
                  />
                </div>
                <div className="space-y-2 border-2 border-zinc-700 p-3">
                  <p className="font-mono text-xs font-bold uppercase text-emerald-400">
                    {isAmharic
                      ? "የሹፌር እና የተሽከርካሪ ሰነዶች"
                      : "Driver and vehicle documents"}
                  </p>
                  {DRIVER_DOCUMENT_FIELDS.map((field) => {
                    const selectedFile = driverDocuments[field.key];
                    return (
                      <label
                        key={field.key}
                        className="block font-mono text-xs text-zinc-300"
                      >
                        <span className="mb-1 block">
                          {isAmharic ? field.labelAm : field.label}
                        </span>
                        <input
                          type="file"
                          required
                          accept=".jpg,.jpeg,.png,.webp,image/jpeg,image/png,image/webp"
                          onChange={(event) => {
                            const file = event.target.files?.[0];
                            setDriverDocuments((current) => {
                              const next = { ...current };
                              if (file) next[field.key] = file;
                              else delete next[field.key];
                              return next;
                            });
                          }}
                          className="w-full text-xs file:mr-2 file:border-0 file:bg-emerald-500 file:px-2 file:py-1 file:font-bold file:text-black"
                        />
                        {selectedFile && (
                          <span className="mt-1 block truncate text-zinc-500">
                            {selectedFile.name}
                          </span>
                        )}
                      </label>
                    );
                  })}
                  <p className="text-[11px] text-zinc-500">
                    {isAmharic
                      ? "JPEG, PNG ወይም WebP፤ እያንዳንዱ እስከ 8 MB"
                      : "JPEG, PNG, or WebP; maximum 8 MB each."}
                  </p>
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
