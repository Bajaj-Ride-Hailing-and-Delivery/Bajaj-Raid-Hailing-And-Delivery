"use client";

import { useEffect, useRef, useState } from "react";
import L from "leaflet";
import "leaflet/dist/leaflet.css";
import { onValue, ref } from "firebase/database";
import { rtdb } from "@/lib/firebase";
import { Flame, Layers } from "lucide-react";

interface Hotspot {
  id: string;
  name: string;
  nameAm: string;
  category: string;
  lat: number;
  lng: number;
  intensity: number; // 0.0 - 1.0
  hourlyTrips: number;
  avgWaitMins: number;
  recommendedFleet: number;
}

const DEBRE_MARKOS_CENTER: [number, number] = [10.3362, 37.7292];

const DEFAULT_HOTSPOTS: Hotspot[] = [
  {
    id: "piassa",
    name: "Piassa Commercial Core",
    nameAm: "ፒያሳ ማዕከል",
    category: "Commercial",
    lat: 10.3362,
    lng: 37.7292,
    intensity: 0.95,
    hourlyTrips: 96,
    avgWaitMins: 2.5,
    recommendedFleet: 12,
  },
  {
    id: "menhariya",
    name: "Central Bus Station (Menhariya)",
    nameAm: "መናኸሪያ አውቶቡስ ተርሚናል",
    category: "Transit",
    lat: 10.3385,
    lng: 37.7225,
    intensity: 0.92,
    hourlyTrips: 91,
    avgWaitMins: 2.8,
    recommendedFleet: 14,
  },
  {
    id: "shewa_ber",
    name: "Shewa Ber Transport Hub",
    nameAm: "ሸዋ በር መናኸሪያ",
    category: "Transit",
    lat: 10.3340,
    lng: 37.7280,
    intensity: 0.88,
    hourlyTrips: 84,
    avgWaitMins: 3.1,
    recommendedFleet: 10,
  },
  {
    id: "dmu_main",
    name: "DMU Main Campus Gate",
    nameAm: "ደብረ ማርቆስ ዩኒቨርሲቲ ዋና ግቢ",
    category: "Education",
    lat: 10.3245,
    lng: 37.7420,
    intensity: 0.78,
    hourlyTrips: 76,
    avgWaitMins: 4.2,
    recommendedFleet: 8,
  },
  {
    id: "hospital",
    name: "DM Referral Hospital",
    nameAm: "ሪፈራል ሆስፒታል",
    category: "Healthcare",
    lat: 10.3410,
    lng: 37.7315,
    intensity: 0.82,
    hourlyTrips: 68,
    avgWaitMins: 3.0,
    recommendedFleet: 9,
  },
  {
    id: "robit_gebeya",
    name: "Robit Market Area",
    nameAm: "ሮቢት ገበያ",
    category: "Commercial",
    lat: 10.3290,
    lng: 37.7340,
    intensity: 0.68,
    hourlyTrips: 58,
    avgWaitMins: 4.0,
    recommendedFleet: 6,
  },
  {
    id: "dmu_haddis",
    name: "DMU Haddis Alemayehu Campus",
    nameAm: "ሀዲስ አለማየሁ ግቢ",
    category: "Education",
    lat: 10.3520,
    lng: 37.7180,
    intensity: 0.60,
    hourlyTrips: 42,
    avgWaitMins: 5.1,
    recommendedFleet: 5,
  },
  {
    id: "poly_technic",
    name: "Polytechnic College",
    nameAm: "ፖሊቴክኒክ ኮሌጅ",
    category: "Education",
    lat: 10.3310,
    lng: 37.7400,
    intensity: 0.55,
    hourlyTrips: 45,
    avgWaitMins: 4.8,
    recommendedFleet: 4,
  },
  {
    id: "bahir_dar_exit",
    name: "Bahir Dar Exit Checkpoint",
    nameAm: "ባህር ዳር መውጫ",
    category: "Checkpoint",
    lat: 10.3490,
    lng: 37.7350,
    intensity: 0.48,
    hourlyTrips: 36,
    avgWaitMins: 5.5,
    recommendedFleet: 3,
  },
];

export default function HeatmapMap() {
  const mapRef = useRef<HTMLDivElement>(null);
  const mapInstanceRef = useRef<L.Map | null>(null);
  const satelliteBaseRef = useRef<L.TileLayer | null>(null);
  const satelliteRoadsRef = useRef<L.TileLayer | null>(null);
  const streetLayerRef = useRef<L.TileLayer | null>(null);
  const heatLayerRef = useRef<L.LayerGroup | null>(null);

  const [isSatellite, setIsSatellite] = useState(true);
  const [radiusMultiplier, setRadiusMultiplier] = useState(1.0);
  const [minIntensity, setMinIntensity] = useState(0.4);
  const [selectedHotspot, setSelectedHotspot] = useState<Hotspot | null>(null);
  const [liveTripCount, setLiveTripCount] = useState<number>(0);

  // Initialize Map
  useEffect(() => {
    if (!mapRef.current || mapInstanceRef.current) return;

    const map = L.map(mapRef.current, {
      center: DEBRE_MARKOS_CENTER,
      zoom: 14,
      zoomControl: false,
    });
    mapInstanceRef.current = map;

    L.control.zoom({ position: "topright" }).addTo(map);

    // Photorealistic Satellite Base
    const satBase = L.tileLayer(
      "https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
      { maxZoom: 19, attribution: "Tiles &copy; Esri World Imagery" }
    );
    satelliteBaseRef.current = satBase;

    // Roads Overlay
    const satRoads = L.tileLayer(
      "https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}",
      { maxZoom: 19 }
    );
    satelliteRoadsRef.current = satRoads;

    // Street Layer
    const streetLayer = L.tileLayer(
      "https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png",
      {
        subdomains: ["a", "b", "c"],
        maxZoom: 19,
        attribution: "&copy; OpenStreetMap contributors",
      }
    );
    streetLayerRef.current = streetLayer;

    // Heat layer group
    const heatGroup = L.layerGroup().addTo(map);
    heatLayerRef.current = heatGroup;

    // Default to Satellite
    satBase.addTo(map);
    satRoads.addTo(map);

    return () => {
      map.remove();
      mapInstanceRef.current = null;
    };
  }, []);

  // Handle Layer Toggle
  useEffect(() => {
    const map = mapInstanceRef.current;
    if (!map || !satelliteBaseRef.current || !satelliteRoadsRef.current || !streetLayerRef.current) return;

    if (isSatellite) {
      if (map.hasLayer(streetLayerRef.current)) map.removeLayer(streetLayerRef.current);
      if (!map.hasLayer(satelliteBaseRef.current)) satelliteBaseRef.current.addTo(map);
      if (!map.hasLayer(satelliteRoadsRef.current)) satelliteRoadsRef.current.addTo(map);
    } else {
      if (map.hasLayer(satelliteBaseRef.current)) map.removeLayer(satelliteBaseRef.current);
      if (map.hasLayer(satelliteRoadsRef.current)) map.removeLayer(satelliteRoadsRef.current);
      if (!map.hasLayer(streetLayerRef.current)) streetLayerRef.current.addTo(map);
    }
  }, [isSatellite]);

  // Read Firebase Trips to count live requests
  useEffect(() => {
    const tripsRef = ref(rtdb, "tripRequest");
    const unsub = onValue(tripsRef, (snap) => {
      if (snap.exists()) {
        setLiveTripCount(Object.keys(snap.val()).length);
      }
    });
    return () => unsub();
  }, []);

  // Redraw Heatmap Rings and Gradients
  useEffect(() => {
    if (!heatLayerRef.current || !mapInstanceRef.current) return;
    const group = heatLayerRef.current;
    group.clearLayers();

    const filtered = DEFAULT_HOTSPOTS.filter((h) => h.intensity >= minIntensity);

    filtered.forEach((h) => {
      const baseRadius = 260 * radiusMultiplier * (0.6 + h.intensity * 0.7);

      // Color based on intensity
      let outerColor = "#f59e0b"; // Amber
      let innerColor = "#ef4444"; // Red
      if (h.intensity >= 0.85) {
        outerColor = "#ef4444";
        innerColor = "#dc2626";
      } else if (h.intensity < 0.65) {
        outerColor = "#3b82f6";
        innerColor = "#10b981";
      }

      // Outer Heat Halo (Broad dispersion)
      const outerCircle = L.circle([h.lat, h.lng], {
        radius: baseRadius * 1.5,
        fillColor: outerColor,
        fillOpacity: 0.18,
        stroke: false,
      });
      group.addLayer(outerCircle);

      // Mid Heat Ring
      const midCircle = L.circle([h.lat, h.lng], {
        radius: baseRadius,
        fillColor: innerColor,
        fillOpacity: 0.35,
        color: innerColor,
        weight: 1.5,
        opacity: 0.6,
      });
      group.addLayer(midCircle);

      // Core Hotspot Marker
      const coreIcon = L.divIcon({
        className: "custom-heat-pin",
        html: `
          <div style="position:relative; width:44px; height:44px; display:flex; align-items:center; justify-content:center; cursor:pointer;">
            <div style="position:absolute; width:100%; height:100%; border-radius:50%; background:${innerColor}; opacity:0.4; animation: ping 2s cubic-bezier(0, 0, 0.2, 1) infinite;"></div>
            <div style="position:relative; width:30px; height:30px; border-radius:50%; background:${innerColor}; border:2.5px solid #ffffff; box-shadow:0 4px 12px rgba(0,0,0,0.4); display:flex; flex-direction:column; align-items:center; justify-content:center; color:#ffffff; font-size:10px; font-weight:800;">
              ${Math.round(h.intensity * 100)}%
            </div>
          </div>
        `,
        iconSize: [44, 44],
        iconAnchor: [22, 22],
      });

      const marker = L.marker([h.lat, h.lng], { icon: coreIcon });
      marker.on("click", () => {
        setSelectedHotspot(h);
      });
      group.addLayer(marker);
    });
  }, [radiusMultiplier, minIntensity]);

  return (
    <div className="relative w-full h-full flex overflow-hidden">
      {/* Map Container */}
      <div ref={mapRef} className="w-full h-full z-0 bg-[#0A0A0A]" />

      {/* Floating Control Bar (Top Left) */}
      <div className="absolute top-4 left-4 z-10 bg-[#0A0A0A]/95 backdrop-blur-md p-4 rounded-2xl border border-[#262626] shadow-2xl w-80 space-y-3.5">
        <div className="flex items-center justify-between border-b border-[#262626] pb-2.5">
          <div className="flex items-center gap-2">
            <div className="p-1.5 rounded-xl bg-red-500/10 text-red-400 border border-red-500/20">
              <Flame className="w-5 h-5" />
            </div>
            <div>
              <h3 className="text-xs font-bold text-white tracking-wide">Demand Heatmap</h3>
              <p className="text-[10px] text-zinc-400">የተሳፋሪ ፍላጎት ካርታ</p>
            </div>
          </div>
          <span className="text-[10px] px-2 py-0.5 rounded-full bg-emerald-500/10 text-emerald-400 font-bold border border-emerald-500/20">
            {liveTripCount > 0 ? `${liveTripCount} Live Trips` : "Live Sensors"}
          </span>
        </div>

        {/* Heatmap Radius Slider */}
        <div className="space-y-1">
          <div className="flex justify-between text-[11px] font-semibold text-zinc-300">
            <span>Cluster Radius (ስፋት):</span>
            <span className="text-[#FFC72C] font-bold">{Math.round(radiusMultiplier * 300)}m</span>
          </div>
          <input
            type="range"
            min="0.5"
            max="2.0"
            step="0.1"
            value={radiusMultiplier}
            onChange={(e) => setRadiusMultiplier(parseFloat(e.target.value))}
            className="w-full h-1.5 bg-[#262626] rounded-lg appearance-none cursor-pointer accent-[#FFC72C]"
          />
        </div>

        {/* Min Intensity Filter */}
        <div className="space-y-1">
          <div className="flex justify-between text-[11px] font-semibold text-zinc-300">
            <span>Filter Threshold:</span>
            <span className="text-[#FFC72C] font-bold">&ge; {Math.round(minIntensity * 100)}% Demand</span>
          </div>
          <input
            type="range"
            min="0.3"
            max="0.85"
            step="0.05"
            value={minIntensity}
            onChange={(e) => setMinIntensity(parseFloat(e.target.value))}
            className="w-full h-1.5 bg-[#262626] rounded-lg appearance-none cursor-pointer accent-[#FFC72C]"
          />
        </div>

        {/* Satellite vs Street Toggle */}
        <div className="flex items-center justify-between pt-2 border-t-2 border-black">
          <span className="text-xs font-mono font-black uppercase text-zinc-300 flex items-center gap-1.5">
            <Layers className="w-3.5 h-3.5 text-[#FFC72C]" />
            Map View
          </span>
          <div className="flex bg-black p-1 border-2 border-black">
            <button
              onClick={() => setIsSatellite(true)}
              className={`px-2.5 py-1 text-[10px] font-mono font-black uppercase transition-all ${
                isSatellite ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]" : "text-zinc-400 hover:text-white"
              }`}
            >
              Satellite
            </button>
            <button
              onClick={() => setIsSatellite(false)}
              className={`px-2.5 py-1 text-[10px] font-mono font-black uppercase transition-all ${
                !isSatellite ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]" : "text-zinc-400 hover:text-white"
              }`}
            >
              Street
            </button>
          </div>
        </div>
      </div>

      {/* Selected Hotspot Detail Drawer */}
      {selectedHotspot && (
        <div className="absolute bottom-6 left-4 z-10 bg-black p-5 border-3 border-black shadow-[8px_8px_0px_#FFC72C] w-88 max-w-[calc(100vw-2rem)] text-zinc-200">
          <div className="flex items-start justify-between">
            <div>
              <div className="flex items-center gap-2">
                <h4 className="text-sm font-black uppercase text-white tracking-tight">{selectedHotspot.name}</h4>
                <span className="text-[10px] px-2 py-0.5 bg-[#FFC72C] text-black font-black uppercase border border-black font-mono">
                  {selectedHotspot.category}
                </span>
              </div>
              <p className="text-xs text-[#FFC72C] font-bold font-mono mt-0.5">{selectedHotspot.nameAm}</p>
            </div>
            <button
              onClick={() => setSelectedHotspot(null)}
              className="text-black bg-[#FFC72C] border border-black font-mono font-black text-xs px-1.5 hover:bg-amber-400"
            >
              &times;
            </button>
          </div>

          <div className="grid grid-cols-3 gap-2 mt-3 pt-3 border-t-2 border-zinc-800 text-center font-mono">
            <div className="bg-zinc-900 p-2 border-2 border-black">
              <span className="text-[10px] text-zinc-400 block uppercase">Demand</span>
              <span className="text-sm font-black text-red-400">{selectedHotspot.hourlyTrips}/hr</span>
            </div>
            <div className="bg-zinc-900 p-2 border-2 border-black">
              <span className="text-[10px] text-zinc-400 block uppercase">Wait</span>
              <span className="text-sm font-black text-[#FFC72C]">{selectedHotspot.avgWaitMins}m</span>
            </div>
            <div className="bg-zinc-900 p-2 border-2 border-black">
              <span className="text-[10px] text-zinc-400 block uppercase">Suggested</span>
              <span className="text-sm font-black text-emerald-400">+{selectedHotspot.recommendedFleet}</span>
            </div>
          </div>

          <div className="mt-3 p-2 bg-zinc-900 border-2 border-black flex items-center justify-between">
            <span className="text-[11px] font-mono text-zinc-300">Rebalance fleet to this zone:</span>
            <button
              onClick={() => {
                alert(`Dispatch notification broadcasted to ${selectedHotspot.recommendedFleet} Bajaj drivers near ${selectedHotspot.nameAm}!`);
              }}
              className="px-3 py-1.5 bg-[#FFC72C] hover:bg-amber-400 text-black text-[11px] font-mono font-black uppercase border border-black shadow-[2px_2px_0px_#FFFFFF] active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all"
            >
              Broadcast Alert
            </button>
          </div>
        </div>
      )}

      {/* Legend Card (Bottom Right) */}
      <div className="absolute bottom-6 right-6 z-10 bg-black px-4 py-3 border-3 border-black shadow-[5px_5px_0px_#FFFFFF] text-xs font-mono space-y-2 select-none">
        <span className="text-[10px] font-black uppercase tracking-wider text-[#FFC72C] block">Demand Scale</span>
        <div className="flex items-center gap-2 text-[11px]">
          <span className="w-3.5 h-3.5 bg-red-600 border border-black"></span>
          <span className="text-white font-bold">Critical / High (&gt;80%)</span>
        </div>
        <div className="flex items-center gap-2 text-[11px]">
          <span className="w-3.5 h-3.5 bg-amber-500 border border-black"></span>
          <span className="text-white font-bold">Moderate (60% - 80%)</span>
        </div>
        <div className="flex items-center gap-2 text-[11px]">
          <span className="w-3.5 h-3.5 bg-emerald-500 border border-black"></span>
          <span className="text-white font-bold">Normal (&lt;60%)</span>
        </div>
      </div>
    </div>
  );
}
