"use client";

import { useEffect, useRef, useState } from "react";
import L from "leaflet";
import "leaflet/dist/leaflet.css";
import { Layers, MapPin } from "lucide-react";
import type { DemandPrediction } from "@/lib/djangoApi";

type ForecastHotspot = DemandPrediction["hotspots"][number];

const DEBRE_MARKOS_CENTER: [number, number] = [10.3362, 37.7292];

function demandColor(level: ForecastHotspot["demand_level"]) {
  if (level === "High") return "#e11d48";
  if (level === "Moderate") return "#f59e0b";
  return "#10b981";
}

export default function HeatmapMap({
  hotspots,
}: {
  hotspots: ForecastHotspot[];
}) {
  const mapRef = useRef<HTMLDivElement>(null);
  const mapInstanceRef = useRef<L.Map | null>(null);
  const satelliteBaseRef = useRef<L.TileLayer | null>(null);
  const satelliteRoadsRef = useRef<L.TileLayer | null>(null);
  const streetLayerRef = useRef<L.TileLayer | null>(null);
  const hotspotLayerRef = useRef<L.LayerGroup | null>(null);
  const [isSatellite, setIsSatellite] = useState(false);
  const [selectedHotspot, setSelectedHotspot] =
    useState<ForecastHotspot | null>(null);

  useEffect(() => {
    if (!mapRef.current || mapInstanceRef.current) return;

    const map = L.map(mapRef.current, {
      center: DEBRE_MARKOS_CENTER,
      zoom: 14,
      zoomControl: false,
    });
    mapInstanceRef.current = map;
    L.control.zoom({ position: "topright" }).addTo(map);

    const satelliteBase = L.tileLayer(
      "https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
      { maxZoom: 19, attribution: "Tiles &copy; Esri World Imagery" },
    );
    const satelliteRoads = L.tileLayer(
      "https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}",
      { maxZoom: 19 },
    );
    const streetLayer = L.tileLayer(
      "https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png",
      {
        subdomains: ["a", "b", "c"],
        maxZoom: 19,
        attribution: "&copy; OpenStreetMap contributors",
      },
    );

    satelliteBaseRef.current = satelliteBase;
    satelliteRoadsRef.current = satelliteRoads;
    streetLayerRef.current = streetLayer;
    hotspotLayerRef.current = L.layerGroup().addTo(map);
    streetLayer.addTo(map);

    return () => {
      map.remove();
      mapInstanceRef.current = null;
      hotspotLayerRef.current = null;
    };
  }, []);

  useEffect(() => {
    const map = mapInstanceRef.current;
    const satelliteBase = satelliteBaseRef.current;
    const satelliteRoads = satelliteRoadsRef.current;
    const streetLayer = streetLayerRef.current;
    if (!map || !satelliteBase || !satelliteRoads || !streetLayer) return;

    if (isSatellite) {
      streetLayer.remove();
      satelliteBase.addTo(map);
      satelliteRoads.addTo(map);
    } else {
      satelliteBase.remove();
      satelliteRoads.remove();
      streetLayer.addTo(map);
    }
  }, [isSatellite]);

  useEffect(() => {
    const layer = hotspotLayerRef.current;
    const map = mapInstanceRef.current;
    if (!layer || !map) return;

    layer.clearLayers();
    if (hotspots.length === 0) return;

    const bounds = L.latLngBounds([]);
    hotspots.forEach((hotspot) => {
      const color = demandColor(hotspot.demand_level);
      const center: L.LatLngExpression = [hotspot.lat, hotspot.lng];
      bounds.extend(center);

      layer.addLayer(
        L.circle(center, {
          radius: 260,
          color,
          fillColor: color,
          fillOpacity: 0.3,
          weight: 2,
        }),
      );

      const marker = L.circleMarker(center, {
        radius: 10,
        color: "#ffffff",
        weight: 2,
        fillColor: color,
        fillOpacity: 1,
      });
      marker.bindPopup(
        `<strong>${hotspot.predicted_requests.toFixed(1)} expected requests</strong><br />` +
          `${hotspot.demand_level} demand<br />` +
          `${hotspot.historical_request_count} requests in matching historical hours`,
      );
      marker.on("click", () => setSelectedHotspot(hotspot));
      layer.addLayer(marker);
    });

    if (bounds.isValid()) {
      map.fitBounds(bounds.pad(0.2), { maxZoom: 15 });
    }
  }, [hotspots]);

  return (
    <div className="relative h-[480px] w-full overflow-hidden border-2 border-black bg-[#0A0A0A]">
      <div ref={mapRef} className="z-0 h-full w-full" />

      <div className="absolute left-4 top-4 z-[1000] w-72 space-y-3 border border-zinc-700 bg-[#0A0A0A]/95 p-4 shadow-xl">
        <div className="flex items-center gap-2">
          <MapPin className="h-5 w-5 text-[#FFC72C]" />
          <div>
            <h3 className="text-xs font-bold uppercase text-white">
              Next-hour pickup forecast
            </h3>
            <p className="text-[10px] text-zinc-400">
              Historical average · approximate 500 m areas
            </p>
          </div>
        </div>

        <div className="flex items-center justify-between border-t border-zinc-800 pt-2">
          <span className="flex items-center gap-1.5 text-xs text-zinc-300">
            <Layers className="h-3.5 w-3.5 text-[#FFC72C]" />
            Map view
          </span>
          <div className="flex gap-1">
            <button
              type="button"
              aria-pressed={!isSatellite}
              onClick={() => setIsSatellite(false)}
              className={`px-2 py-1 text-[10px] font-bold uppercase ${
                !isSatellite ? "bg-[#FFC72C] text-black" : "text-zinc-400"
              }`}
            >
              Street
            </button>
            <button
              type="button"
              aria-pressed={isSatellite}
              onClick={() => setIsSatellite(true)}
              className={`px-2 py-1 text-[10px] font-bold uppercase ${
                isSatellite ? "bg-[#FFC72C] text-black" : "text-zinc-400"
              }`}
            >
              Satellite
            </button>
          </div>
        </div>
      </div>

      {selectedHotspot && (
        <div className="absolute bottom-5 left-4 z-[1000] border-2 border-black bg-black p-4 text-zinc-200 shadow-[5px_5px_0px_#FFC72C]">
          <div className="flex items-center justify-between gap-6">
            <strong className="text-sm text-white">
              {selectedHotspot.demand_level} demand
            </strong>
            <button
              type="button"
              onClick={() => setSelectedHotspot(null)}
              aria-label="Close forecast details"
              className="bg-[#FFC72C] px-2 font-bold text-black"
            >
              ×
            </button>
          </div>
          <p className="mt-2 text-sm text-[#FFC72C]">
            {selectedHotspot.predicted_requests.toFixed(1)} expected requests
          </p>
          <p className="mt-1 text-xs text-zinc-400">
            {selectedHotspot.historical_request_count} requests in matching
            historical hours
          </p>
          <p className="mt-1 text-xs text-zinc-500">
            Area center: {selectedHotspot.lat.toFixed(4)},{" "}
            {selectedHotspot.lng.toFixed(4)}
          </p>
        </div>
      )}

      <div className="absolute bottom-4 right-4 z-[1000] space-y-1 border border-zinc-700 bg-black/90 p-3 text-[11px] text-white">
        <strong className="mb-1 block uppercase text-[#FFC72C]">
          Forecast level
        </strong>
        {(["High", "Moderate", "Low"] as const).map((level) => (
          <div key={level} className="flex items-center gap-2">
            <span
              className="h-3 w-3 rounded-full"
              style={{ backgroundColor: demandColor(level) }}
            />
            {level}
          </div>
        ))}
      </div>
    </div>
  );
}
