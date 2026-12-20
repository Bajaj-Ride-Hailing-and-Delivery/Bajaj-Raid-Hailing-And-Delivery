"use client";

import { useEffect, useRef, useState } from "react";
import L from "leaflet";
import "leaflet/dist/leaflet.css";
import { onValue, ref } from "firebase/database";
import { rtdb } from "@/lib/firebase";
import { Layers, MapPin, Navigation, Car, Search } from "lucide-react";

interface Landmark {
  id: string;
  name: string;
  name_am?: string;
  category: string;
  latitude: number;
  longitude: number;
  nearby_landmark?: string;
}

interface DriverTelemetry {
  id: string;
  latitude: number;
  longitude: number;
  name?: string;
  phone?: string;
  car_details?: string;
}

function parseCarDetails(d: any): string {
  if (!d) return "Bajaj RE 205 (Blue)";
  if (typeof d.car_details === "string" && d.car_details.trim()) {
    return d.car_details;
  }
  if (d.car_details && typeof d.car_details === "object") {
    const model = d.car_details.carModel || d.car_details.model || d.car_details.brand || "Bajaj";
    const color = d.car_details.carColor || d.car_details.color || "";
    return color ? `${model} (${color})` : `${model}`;
  }
  if (d.vehicleInfo && typeof d.vehicleInfo === "object") {
    const brand = d.vehicleInfo.brand || d.vehicleInfo.model || "Bajaj";
    const color = d.vehicleInfo.color || "";
    return color ? `${brand} (${color})` : `${brand}`;
  }
  if (typeof d.car_model === "string" && d.car_model.trim()) {
    return d.car_model;
  }
  return "Bajaj RE 205 (Blue)";
}

function parseDriverName(d: any, fallbackId: string): string {
  if (!d) return `Bajaj Driver #${fallbackId.slice(-4)}`;
  if (typeof d.name === "string" && d.name.trim()) return d.name;
  if (typeof d.driver_name === "string" && d.driver_name.trim()) return d.driver_name;
  if (typeof d.firstName === "string" && d.firstName.trim()) {
    return `${d.firstName} ${d.secondName || ""}`.trim();
  }
  return `Bajaj Driver #${fallbackId.slice(-4)}`;
}

function parsePhoneNumber(d: any): string {
  if (!d) return "+251 9XX XXX XXX";
  if (typeof d.phone === "string" && d.phone.trim()) return d.phone;
  if (typeof d.phoneNumber === "string" && d.phoneNumber.trim()) return d.phoneNumber;
  if (typeof d.driverPhone === "string" && d.driverPhone.trim()) return d.driverPhone;
  return "+251 9XX XXX XXX";
}

const DEBRE_MARKOS_CENTER: [number, number] = [10.3362, 37.7292]; // Piassa Core

export default function CityMap() {
  const mapRef = useRef<HTMLDivElement>(null);
  const mapInstanceRef = useRef<L.Map | null>(null);
  const streetLayerRef = useRef<L.TileLayer | null>(null);
  const satelliteBaseRef = useRef<L.TileLayer | null>(null);
  const satelliteRoadsRef = useRef<L.TileLayer | null>(null);
  const fleetLayerRef = useRef<L.LayerGroup | null>(null);
  const landmarkLayerRef = useRef<L.LayerGroup | null>(null);

  const [isSatellite, setIsSatellite] = useState(true); // Default to real satellite houses & roads
  const [showFleet, setShowFleet] = useState(true);
  const [showLandmarks, setShowLandmarks] = useState(true);
  const [selectedCategory, setSelectedCategory] = useState("All");
  const [searchQuery, setSearchQuery] = useState("");
  const [landmarks, setLandmarks] = useState<Landmark[]>([]);
  const [activeDrivers, setActiveDrivers] = useState<DriverTelemetry[]>([]);
  const [selectedEntity, setSelectedEntity] = useState<any | null>(null);

  // Initialize Leaflet Map
  useEffect(() => {
    if (!mapRef.current || mapInstanceRef.current) return;

    // Create Map
    const map = L.map(mapRef.current, {
      center: DEBRE_MARKOS_CENTER,
      zoom: 15,
      zoomControl: false,
    });
    mapInstanceRef.current = map;

    // Add zoom control top-right
    L.control.zoom({ position: "topright" }).addTo(map);

    // 1. Photorealistic Satellite Base Layer (ESRI World Imagery)
    const satBase = L.tileLayer(
      "https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
      { maxZoom: 19, attribution: "Tiles &copy; Esri World Imagery" }
    );
    satelliteBaseRef.current = satBase;

    // 2. High-Contrast Transparent Roads & Streets Overlay
    const satRoads = L.tileLayer(
      "https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}",
      { maxZoom: 19 }
    );
    satelliteRoadsRef.current = satRoads;

    // 3. OpenStreetMap Humanitarian Street Layer
    const streetLayer = L.tileLayer(
      "https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png",
      {
        subdomains: ["a", "b", "c"],
        maxZoom: 19,
        attribution: "&copy; OpenStreetMap contributors, Humanitarian Team",
      }
    );
    streetLayerRef.current = streetLayer;

    // Layer groups for markers
    const fleetGroup = L.layerGroup().addTo(map);
    fleetLayerRef.current = fleetGroup;

    const landmarkGroup = L.layerGroup().addTo(map);
    landmarkLayerRef.current = landmarkGroup;

    // Default to Satellite View
    satBase.addTo(map);
    satRoads.addTo(map);

    return () => {
      map.remove();
      mapInstanceRef.current = null;
    };
  }, []);

  // Handle Layer Toggle (Satellite vs Street)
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

  // Load Landmarks JSON
  useEffect(() => {
    fetch("/data/debre_markos_landmarks.json")
      .then((res) => res.json())
      .then((data) => {
        setLandmarks(data);
      })
      .catch((err) => console.error("Error loading landmarks:", err));
  }, []);

  // Subscribe to Firebase Realtime Fleet Telemetry
  useEffect(() => {
    const availableRef = ref(rtdb, "driversAvailable");
    const driversRef = ref(rtdb, "drivers");

    let driversMetadata: Record<string, any> = {};

    const unsubDrivers = onValue(driversRef, (snap) => {
      if (snap.exists()) {
        driversMetadata = snap.val();
      }
    });

    const unsubAvailable = onValue(availableRef, (snap) => {
      if (snap.exists()) {
        const val = snap.val();
        const list: DriverTelemetry[] = [];
        Object.entries(val).forEach(([id, loc]: [string, any]) => {
          const meta = driversMetadata[id] || {};
          const lat = parseFloat(loc.latitude || loc.lat);
          const lng = parseFloat(loc.longitude || loc.lng);
          if (isNaN(lat) || isNaN(lng)) return;

          list.push({
            id,
            latitude: lat,
            longitude: lng,
            name: parseDriverName(meta, id),
            phone: parsePhoneNumber(meta),
            car_details: parseCarDetails(meta),
          });
        });
        setActiveDrivers(list);
      } else {
        setActiveDrivers([]);
      }
    });

    return () => {
      unsubDrivers();
      unsubAvailable();
    };
  }, []);

  // Render Fleet Markers on Map
  useEffect(() => {
    const group = fleetLayerRef.current;
    if (!group) return;

    group.clearLayers();
    if (!showFleet) return;

    activeDrivers.forEach((driver) => {
      if (!driver.latitude || !driver.longitude) return;

      const icon = L.divIcon({
        className: "custom-bajaj-icon",
        html: `
          <div class="relative flex items-center justify-center w-8 h-8 rounded-full bg-[#FFC72C] border-2 border-black shadow-xl text-white transform hover:scale-125 transition-transform cursor-pointer">
            <span class="text-xs">🛺</span>
            <span class="absolute -top-1 -right-1 w-2.5 h-2.5 bg-emerald-400 border border-black rounded-full"></span>
          </div>
        `,
        iconSize: [32, 32],
        iconAnchor: [16, 16],
      });

      const marker = L.marker([driver.latitude, driver.longitude], { icon });
      marker.on("click", () => {
        setSelectedEntity({ type: "driver", data: driver });
      });
      group.addLayer(marker);
    });
  }, [activeDrivers, showFleet]);

  // Render Landmark Markers on Map
  useEffect(() => {
    const group = landmarkLayerRef.current;
    if (!group) return;

    group.clearLayers();
    if (!showLandmarks) return;

    const filtered = landmarks.filter((lm) => {
      const matchCat = selectedCategory === "All" || lm.category === selectedCategory;
      const matchQuery =
        searchQuery === "" ||
        lm.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
        (lm.name_am && lm.name_am.includes(searchQuery));
      return matchCat && matchQuery;
    });

    filtered.forEach((lm) => {
      const icon = L.divIcon({
        className: "custom-landmark-icon",
        html: `
          <div class="flex items-center justify-center w-6 h-6 rounded-full bg-amber-500/90 border border-amber-200 text-slate-900 shadow-md cursor-pointer hover:scale-110 transition-transform">
            <span class="text-[10px] font-bold">📍</span>
          </div>
        `,
        iconSize: [24, 24],
        iconAnchor: [12, 12],
      });

      const marker = L.marker([lm.latitude, lm.longitude], { icon });
      marker.on("click", () => {
        setSelectedEntity({ type: "landmark", data: lm });
      });
      group.addLayer(marker);
    });
  }, [landmarks, showLandmarks, selectedCategory, searchQuery]);

  return (
    <div className="relative w-full h-full flex flex-col font-sans">
      {/* Top Floating Controls Bar */}
      <div className="absolute top-4 left-4 right-4 z-[1000] flex flex-wrap items-center justify-between gap-3 bg-zinc-950/95 border-3 border-black px-4 py-3 shadow-[6px_6px_0px_#000000]">
        <div className="flex items-center gap-3">
          {/* Layer Toggle Button */}
          <div className="flex bg-black p-1 border-2 border-black">
            <button
              onClick={() => setIsSatellite(true)}
              className={`flex items-center gap-1.5 px-3 py-1.5 font-mono text-xs font-black uppercase transition-all ${
                isSatellite
                  ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]"
                  : "text-zinc-400 hover:text-white"
              }`}
            >
              <Layers className="w-3.5 h-3.5" />
              <span>🛰️ Satellite</span>
            </button>
            <button
              onClick={() => setIsSatellite(false)}
              className={`flex items-center gap-1.5 px-3 py-1.5 font-mono text-xs font-black uppercase transition-all ${
                !isSatellite
                  ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]"
                  : "text-zinc-400 hover:text-white"
              }`}
            >
              <span>🗺️ Street</span>
            </button>
          </div>

          {/* Landmarks Toggle */}
          <button
            onClick={() => setShowLandmarks(!showLandmarks)}
            className={`flex items-center gap-1.5 px-3 py-1.5 border-2 border-black font-mono text-xs font-black uppercase transition-all ${
              showLandmarks
                ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#FFFFFF]"
                : "bg-black text-zinc-400 hover:text-white"
            }`}
          >
            <MapPin className="w-3.5 h-3.5" />
            <span>Landmarks ({landmarks.length})</span>
          </button>

          {/* Fleet Toggle */}
          <button
            onClick={() => setShowFleet(!showFleet)}
            className={`flex items-center gap-1.5 px-3 py-1.5 border-2 border-black font-mono text-xs font-black uppercase transition-all ${
              showFleet
                ? "bg-emerald-400 text-black shadow-[2px_2px_0px_#FFFFFF]"
                : "bg-black text-zinc-400 hover:text-white"
            }`}
          >
            <Car className="w-3.5 h-3.5" />
            <span>Online Bajaj ({activeDrivers.length})</span>
          </button>
        </div>

        {/* Search & Filter */}
        <div className="flex items-center gap-2">
          <select
            value={selectedCategory}
            onChange={(e) => setSelectedCategory(e.target.value)}
            className="bg-black border-2 border-black px-2.5 py-1.5 font-mono text-xs text-white focus:outline-none"
          >
            <option value="All">All Categories</option>
            <option value="Commercial">Commercial / ገበያ</option>
            <option value="Education">Education / ትምህርት</option>
            <option value="Healthcare">Healthcare / ጤና</option>
            <option value="Transit">Transit / መናኸሪያ</option>
            <option value="Bank">Bank / ባንክ</option>
            <option value="Government">Government / የመንግስት</option>
            <option value="Religious">Religious / ሃይማኖታዊ</option>
          </select>

          <div className="relative">
            <Search className="w-3.5 h-3.5 text-[#FFC72C] absolute left-2.5 top-2.5" />
            <input
              type="text"
              placeholder="Search Shewa Ber, DMU, Piassa..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="bg-black border-2 border-black pl-8 pr-3 py-1.5 font-mono text-xs text-white placeholder-zinc-500 focus:outline-none w-52"
            />
          </div>

          <button
            onClick={() => {
              mapInstanceRef.current?.setView(DEBRE_MARKOS_CENTER, 15);
            }}
            className="flex items-center gap-1.5 px-3 py-1.5 bg-[#FFC72C] text-black border-2 border-black font-mono text-xs font-black uppercase shadow-[2px_2px_0px_#FFFFFF] active:translate-x-0.5 active:translate-y-0.5 active:shadow-none transition-all"
          >
            <Navigation className="w-3.5 h-3.5" />
            <span>Recenter</span>
          </button>
        </div>
      </div>

      {/* Leaflet Map Canvas */}
      <div ref={mapRef} className="w-full h-full flex-1 z-0" />

      {/* Selected Entity Card Overlay */}
      {selectedEntity && (
        <div className="absolute bottom-6 left-6 z-[1000] w-80 bg-black border-3 border-black p-4 shadow-[8px_8px_0px_#FFC72C] text-zinc-200">
          <div className="flex items-center justify-between pb-2 mb-2 border-b-2 border-zinc-800">
            <div className="flex items-center gap-2">
              <span className="text-base">{selectedEntity.type === "driver" ? "🛺" : "📍"}</span>
              <h3 className="font-black text-sm uppercase text-white">
                {selectedEntity.type === "driver" ? selectedEntity.data.name : selectedEntity.data.name}
              </h3>
            </div>
            <button
              onClick={() => setSelectedEntity(null)}
              className="text-black bg-[#FFC72C] border border-black font-mono font-black text-xs px-1.5 hover:bg-amber-400"
            >
              ✕
            </button>
          </div>

          {selectedEntity.type === "driver" ? (
            <div className="space-y-1.5 text-xs font-mono">
              <p className="text-zinc-400">Phone: <span className="text-white font-bold">{selectedEntity.data.phone}</span></p>
              <p className="text-zinc-400">Vehicle: <span className="text-[#FFC72C] font-bold">{selectedEntity.data.car_details}</span></p>
              <p className="text-zinc-400">Status: <span className="text-emerald-400 font-black">ACTIVE DISPATCH</span></p>
              <p className="text-[11px] text-zinc-500">GPS: {selectedEntity.data.latitude.toFixed(4)}, {selectedEntity.data.longitude.toFixed(4)}</p>
            </div>
          ) : (
            <div className="space-y-1.5 text-xs font-mono">
              {selectedEntity.data.name_am && (
                <p className="text-[#FFC72C] font-bold">{selectedEntity.data.name_am}</p>
              )}
              <p className="text-zinc-400">Category: <span className="text-white font-bold">{selectedEntity.data.category}</span></p>
              {selectedEntity.data.nearby_landmark && (
                <p className="text-zinc-400">Ref: <span className="text-zinc-300">{selectedEntity.data.nearby_landmark}</span></p>
              )}
              <p className="text-[11px] text-zinc-500">GPS: {selectedEntity.data.latitude.toFixed(5)}, {selectedEntity.data.longitude.toFixed(5)}</p>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
