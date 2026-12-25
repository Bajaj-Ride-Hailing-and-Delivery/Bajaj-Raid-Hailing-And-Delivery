"use client";

import { useState } from "react";
import Sidebar from "@/components/Sidebar";
import {
  Settings as SettingsIcon,
  Save,
  Bell,
  Shield,
  Database,
  MapPin,
  Zap,
  CheckCircle2
} from "lucide-react";

export default function SettingsPage() {
  const [saving, setSaving] = useState(false);
  const [saveSuccess, setSaveSuccess] = useState(false);

  // System Settings
  const [autoApproveDrivers, setAutoApproveDrivers] = useState(false);
  const [enableSosAlerts, setEnableSosAlerts] = useState(true);
  const [maxWaitTime, setMaxWaitTime] = useState(10);
  const [driverCommission, setDriverCommission] = useState(15);
  const [enableRealTimeTracking, setEnableRealTimeTracking] = useState(true);
  const [enablePushNotifications, setEnablePushNotifications] = useState(true);
  
  // Map Settings
  const [defaultMapCenter] = useState({ lat: 10.3362, lng: 37.7292 });
  const [mapZoomLevel, setMapZoomLevel] = useState(13);
  
  // Business Rules
  const [cancellationPenalty, setCancellationPenalty] = useState(5);
  const [maxCancellationsPerDay, setMaxCancellationsPerDay] = useState(3);
  const [enableRatings, setEnableRatings] = useState(true);

  const handleSave = async () => {
    setSaving(true);
    setSaveSuccess(false);
    
    // Simulate save to backend
    setTimeout(() => {
      setSaving(false);
      setSaveSuccess(true);
      setTimeout(() => setSaveSuccess(false), 4000);
    }, 1500);
  };

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        {/* Header */}
        <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
              SYSTEM CONFIGURATION
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-1">
              Admin Settings & Preferences
            </h1>
            <p className="text-xs font-mono text-zinc-400">
              Configure system behavior, business rules, notifications, and operational parameters.
            </p>
          </div>
          <button
            onClick={handleSave}
            disabled={saving}
            className="bg-[#FFC72C] text-black font-black text-xs px-6 py-3 border-3 border-black shadow-[4px_4px_0px_#FFFFFF] hover:shadow-[6px_6px_0px_#FFFFFF] active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center gap-2 uppercase shrink-0"
          >
            <Save className="w-4 h-4" />
            <span>{saving ? "Saving..." : "Save All Settings"}</span>
          </button>
        </div>

        {saveSuccess && (
          <div className="p-4 bg-emerald-400 text-black border-3 border-black font-mono text-xs font-bold flex items-center gap-2">
            <CheckCircle2 className="w-5 h-5" />
            <span>✓ Settings saved successfully! Changes will take effect immediately.</span>
          </div>
        )}

        {/* Settings Sections Grid */}
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
          
          {/* Driver Management Settings */}
          <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] space-y-6">
            <div className="flex items-center gap-3 border-b-2 border-black pb-3">
              <div className="w-10 h-10 bg-[#FFC72C] border-2 border-black flex items-center justify-center">
                <Shield className="w-5 h-5 text-black" />
              </div>
              <div>
                <h3 className="font-black text-base uppercase text-white">Driver Management</h3>
                <p className="text-xs font-mono text-zinc-400">Registration and approval settings</p>
              </div>
            </div>

            <div className="space-y-4">
              <SettingToggle
                label="Auto-Approve Driver Registrations"
                description="Automatically approve drivers without manual review"
                checked={autoApproveDrivers}
                onChange={setAutoApproveDrivers}
              />

              <SettingSlider
                label="Driver Commission Percentage"
                description="Platform commission per completed trip"
                value={driverCommission}
                onChange={setDriverCommission}
                min={5}
                max={30}
                suffix="%"
              />

              <SettingSlider
                label="Max Wait Time Before Auto-Cancel"
                description="Minutes before unaccepted requests expire"
                value={maxWaitTime}
                onChange={setMaxWaitTime}
                min={3}
                max={20}
                suffix=" min"
              />
            </div>
          </div>

          {/* Safety & Alerts */}
          <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] space-y-6">
            <div className="flex items-center gap-3 border-b-2 border-black pb-3">
              <div className="w-10 h-10 bg-rose-500 border-2 border-black flex items-center justify-center">
                <Bell className="w-5 h-5 text-white" />
              </div>
              <div>
                <h3 className="font-black text-base uppercase text-white">Safety & Alerts</h3>
                <p className="text-xs font-mono text-zinc-400">Emergency and notification settings</p>
              </div>
            </div>

            <div className="space-y-4">
              <SettingToggle
                label="Enable SOS Emergency Alerts"
                description="Allow passengers to trigger emergency alerts"
                checked={enableSosAlerts}
                onChange={setEnableSosAlerts}
              />

              <SettingToggle
                label="Real-Time GPS Tracking"
                description="Track all active trips on the map"
                checked={enableRealTimeTracking}
                onChange={setEnableRealTimeTracking}
              />

              <SettingToggle
                label="Push Notifications"
                description="Send mobile push notifications for trip updates"
                checked={enablePushNotifications}
                onChange={setEnablePushNotifications}
              />
            </div>
          </div>

          {/* Business Rules */}
          <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] space-y-6">
            <div className="flex items-center gap-3 border-b-2 border-black pb-3">
              <div className="w-10 h-10 bg-sky-400 border-2 border-black flex items-center justify-center">
                <Zap className="w-5 h-5 text-black" />
              </div>
              <div>
                <h3 className="font-black text-base uppercase text-white">Business Rules</h3>
                <p className="text-xs font-mono text-zinc-400">Trip and rating policies</p>
              </div>
            </div>

            <div className="space-y-4">
              <SettingToggle
                label="Enable Ratings & Reviews"
                description="Allow passengers and drivers to rate each other"
                checked={enableRatings}
                onChange={setEnableRatings}
              />

              <SettingSlider
                label="Cancellation Penalty (ETB)"
                description="Fee charged for passenger trip cancellations"
                value={cancellationPenalty}
                onChange={setCancellationPenalty}
                min={0}
                max={20}
                suffix=" ETB"
              />

              <SettingSlider
                label="Max Cancellations Per Day"
                description="Limit on passenger cancellations before suspension"
                value={maxCancellationsPerDay}
                onChange={setMaxCancellationsPerDay}
                min={1}
                max={10}
                suffix=" times"
              />
            </div>
          </div>

          {/* Map Configuration */}
          <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] space-y-6">
            <div className="flex items-center gap-3 border-b-2 border-black pb-3">
              <div className="w-10 h-10 bg-emerald-400 border-2 border-black flex items-center justify-center">
                <MapPin className="w-5 h-5 text-black" />
              </div>
              <div>
                <h3 className="font-black text-base uppercase text-white">Map Configuration</h3>
                <p className="text-xs font-mono text-zinc-400">Default map display settings</p>
              </div>
            </div>

            <div className="space-y-4">
              <div>
                <label className="block font-mono text-xs font-bold text-zinc-400 mb-2">
                  Default Map Center
                </label>
                <div className="p-3 bg-black border-2 border-black font-mono text-sm text-[#FFC72C]">
                  Lat: {defaultMapCenter.lat} • Lng: {defaultMapCenter.lng}
                  <div className="text-xs text-zinc-400 mt-1">Piassa Downtown, Debre Markos</div>
                </div>
              </div>

              <SettingSlider
                label="Default Zoom Level"
                description="Initial map zoom when dashboard loads"
                value={mapZoomLevel}
                onChange={setMapZoomLevel}
                min={10}
                max={18}
                suffix=""
              />
            </div>
          </div>
        </div>

        {/* System Info Panel */}
        <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000]">
          <div className="flex items-center gap-3 border-b-2 border-black pb-3 mb-4">
            <div className="w-10 h-10 bg-zinc-700 border-2 border-black flex items-center justify-center">
              <Database className="w-5 h-5 text-white" />
            </div>
            <div>
              <h3 className="font-black text-base uppercase text-white">System Information</h3>
              <p className="text-xs font-mono text-zinc-400">Platform status and connections</p>
            </div>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 font-mono text-xs">
            <InfoItem label="Backend API" value="https://bajaj-raid-hailing-and-delivery.onrender.com" status="online" />
            <InfoItem label="Firebase RTDB" value="Connected" status="online" />
            <InfoItem label="Map Provider" value="Leaflet + OpenStreetMap" status="online" />
            <InfoItem label="Total Landmarks" value="158 Locations" status="synced" />
            <InfoItem label="Road Segments" value="1,247 Routes" status="synced" />
            <InfoItem label="Active Sessions" value="14 Drivers • 23 Passengers" status="live" />
          </div>
        </div>
      </main>
    </div>
  );
}

// Reusable Components
function SettingToggle({
  label,
  description,
  checked,
  onChange,
}: {
  label: string;
  description: string;
  checked: boolean;
  onChange: (value: boolean) => void;
}) {
  return (
    <div className="flex items-start justify-between p-4 border-2 border-black bg-zinc-800">
      <div className="flex-1">
        <div className="font-bold text-sm text-white mb-1">{label}</div>
        <div className="text-xs text-zinc-400 font-mono">{description}</div>
      </div>
      <button
        onClick={() => onChange(!checked)}
        className={`ml-4 px-4 py-2 border-2 border-black font-mono font-black text-xs uppercase transition-all shrink-0 ${
          checked
            ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#000000]"
            : "bg-zinc-700 text-white"
        }`}
      >
        {checked ? "ON" : "OFF"}
      </button>
    </div>
  );
}

function SettingSlider({
  label,
  description,
  value,
  onChange,
  min,
  max,
  suffix,
}: {
  label: string;
  description: string;
  value: number;
  onChange: (value: number) => void;
  min: number;
  max: number;
  suffix: string;
}) {
  return (
    <div className="p-4 border-2 border-black bg-zinc-800">
      <div className="flex items-center justify-between mb-3">
        <div className="font-bold text-sm text-white">{label}</div>
        <div className="font-mono font-black text-lg text-[#FFC72C]">
          {value}{suffix}
        </div>
      </div>
      <div className="text-xs text-zinc-400 font-mono mb-3">{description}</div>
      <input
        type="range"
        min={min}
        max={max}
        value={value}
        onChange={(e) => onChange(parseInt(e.target.value))}
        className="w-full accent-[#FFC72C]"
      />
    </div>
  );
}

function InfoItem({
  label,
  value,
  status,
}: {
  label: string;
  value: string;
  status: "online" | "synced" | "live";
}) {
  const statusColors = {
    online: "bg-emerald-400",
    synced: "bg-[#FFC72C]",
    live: "bg-sky-400",
  };

  return (
    <div className="p-3 border-2 border-black bg-black">
      <div className="flex items-center gap-2 mb-2">
        <span className={`w-2 h-2 rounded-full ${statusColors[status]}`}></span>
        <span className="text-zinc-500 uppercase font-bold">{label}</span>
      </div>
      <div className="text-white font-bold break-all">{value}</div>
    </div>
  );
}
