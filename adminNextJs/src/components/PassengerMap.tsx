"use client";

import { useEffect, useRef } from "react";
import L from "leaflet";
import "leaflet/dist/leaflet.css";

interface PassengerMapProps {
  pickupLat?: number;
  pickupLng?: number;
  dropoffLat?: number;
  dropoffLng?: number;
  driverLat?: number;
  driverLng?: number;
  nearbyDrivers?: Array<{ id: string; lat: number; lng: number; name?: string; plate?: string }>;
  isSatellite?: boolean;
}

export default function PassengerMap({
  pickupLat,
  pickupLng,
  dropoffLat,
  dropoffLng,
  driverLat,
  driverLng,
  nearbyDrivers = [],
  isSatellite = true,
}: PassengerMapProps) {
  const mapContainerRef = useRef<HTMLDivElement>(null);
  const mapInstanceRef = useRef<L.Map | null>(null);
  const layerGroupRef = useRef<L.LayerGroup | null>(null);
  const tileLayerRef = useRef<L.TileLayer | null>(null);

  useEffect(() => {
    if (!mapContainerRef.current) return;

    if ((mapContainerRef.current as any)._leaflet_id) {
      delete (mapContainerRef.current as any)._leaflet_id;
    }

    if (mapInstanceRef.current) {
      try {
        mapInstanceRef.current.remove();
      } catch (e) {
        // ignore
      }
      mapInstanceRef.current = null;
    }

    // Initialize Map centered on Debre Markos Piassa
    const map = L.map(mapContainerRef.current, {
      center: [10.3362, 37.7292],
      zoom: 15,
      zoomControl: true,
    });
    mapInstanceRef.current = map;

    const layerGroup = L.layerGroup().addTo(map);
    layerGroupRef.current = layerGroup;

    return () => {
      try {
        map.remove();
      } catch (e) {
        // ignore
      }
      mapInstanceRef.current = null;
    };
  }, []);

  // Handle Tile Layer switch (Satellite vs Street)
  useEffect(() => {
    const map = mapInstanceRef.current;
    if (!map) return;

    if (tileLayerRef.current) {
      map.removeLayer(tileLayerRef.current);
    }

    if (isSatellite) {
      tileLayerRef.current = L.tileLayer(
        "https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
        {
          attribution: "ESRI Photorealistic Satellite & OSM",
          maxZoom: 19,
        }
      ).addTo(map);
    } else {
      tileLayerRef.current = L.tileLayer(
        "https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png",
        {
          attribution: "OpenStreetMap Humanitarian Data",
          maxZoom: 19,
        }
      ).addTo(map);
    }
  }, [isSatellite]);

  // Update Markers & Routes
  useEffect(() => {
    const map = mapInstanceRef.current;
    const layerGroup = layerGroupRef.current;
    if (!map || !layerGroup) return;

    layerGroup.clearLayers();

    const bounds: L.LatLngExpression[] = [];

    // 1. Pickup Marker (Emerald Green Pin)
    if (pickupLat && pickupLng) {
      const pickupIcon = L.divIcon({
        className: "custom-pin",
        html: `
          <div style="background:#10B981; border:3px solid #000000; box-shadow:3px 3px 0px #000000; width:34px; height:34px; display:flex; align-items:center; justify-content:center; color:#ffffff; font-weight:900; font-family:monospace; font-size:12px;">
            PICK
          </div>
        `,
        iconSize: [34, 34],
        iconAnchor: [17, 17],
      });

      const marker = L.marker([pickupLat, pickupLng], { icon: pickupIcon }).addTo(layerGroup);
      marker.bindPopup("<b>Pickup Landmark (መነሻ)</b>");
      bounds.push([pickupLat, pickupLng]);
    }

    // 2. Dropoff Marker (Royal Blue Pin)
    if (dropoffLat && dropoffLng) {
      const dropoffIcon = L.divIcon({
        className: "custom-pin",
        html: `
          <div style="background:#FFC72C; border:3px solid #000000; box-shadow:3px 3px 0px #000000; width:34px; height:34px; display:flex; align-items:center; justify-content:center; color:#000000; font-weight:900; font-family:monospace; font-size:12px;">
            DEST
          </div>
        `,
        iconSize: [34, 34],
        iconAnchor: [17, 17],
      });

      const marker = L.marker([dropoffLat, dropoffLng], { icon: dropoffIcon }).addTo(layerGroup);
      marker.bindPopup("<b>Destination (መድረሻ)</b>");
      bounds.push([dropoffLat, dropoffLng]);
    }

    // 3. Connect Route Line
    if (pickupLat && pickupLng && dropoffLat && dropoffLng) {
      const routeLine = L.polyline(
        [
          [pickupLat, pickupLng],
          [dropoffLat, dropoffLng],
        ],
        {
          color: "#FFC72C",
          weight: 5,
          opacity: 0.9,
          dashArray: "8, 8",
        }
      ).addTo(layerGroup);
    }

    // 4. Assigned Driver Live Marker
    if (driverLat && driverLng) {
      const driverIcon = L.divIcon({
        className: "driver-pin",
        html: `
          <div style="background:#F59E0B; border:3px solid #000000; box-shadow:4px 4px 0px #000000; width:40px; height:40px; display:flex; align-items:center; justify-content:center; font-size:18px;">
            🛺
          </div>
        `,
        iconSize: [40, 40],
        iconAnchor: [20, 20],
      });

      const marker = L.marker([driverLat, driverLng], { icon: driverIcon }).addTo(layerGroup);
      marker.bindPopup("<b>Your Assigned Bajaj Driver</b>");
      bounds.push([driverLat, driverLng]);
    }

    // 5. Nearby Online Bajajs
    nearbyDrivers.forEach((d) => {
      const bajajIcon = L.divIcon({
        className: "nearby-pin",
        html: `
          <div style="background:#10B981; border:2px solid #000000; box-shadow:2px 2px 0px #000000; width:28px; height:28px; display:flex; align-items:center; justify-content:center; font-size:13px;">
            🛺
          </div>
        `,
        iconSize: [28, 28],
        iconAnchor: [14, 14],
      });

      L.marker([d.lat, d.lng], { icon: bajajIcon })
        .addTo(layerGroup)
        .bindPopup(`<b>${d.name || "Active Bajaj Taxi"}</b><br/>Plate: ${d.plate || "3-AM"}`);
    });

    if (bounds.length > 0) {
      map.fitBounds(bounds as any, { padding: [60, 60], maxZoom: 16 });
    }
  }, [pickupLat, pickupLng, dropoffLat, dropoffLng, driverLat, driverLng, nearbyDrivers]);

  return <div ref={mapContainerRef} className="w-full h-full min-h-[420px]" />;
}
