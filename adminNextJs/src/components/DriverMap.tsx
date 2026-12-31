"use client";

import { useEffect, useRef } from "react";
import L from "leaflet";
import "leaflet/dist/leaflet.css";

interface DriverMapProps {
  driverLat?: number;
  driverLng?: number;
  pickupLat?: number;
  pickupLng?: number;
  dropoffLat?: number;
  dropoffLng?: number;
  tripStatus?: string;
  isSatellite?: boolean;
}

export default function DriverMap({
  driverLat,
  driverLng,
  pickupLat,
  pickupLng,
  dropoffLat,
  dropoffLng,
  tripStatus,
  isSatellite = true,
}: DriverMapProps) {
  const mapContainerRef = useRef<HTMLDivElement>(null);
  const mapInstanceRef = useRef<L.Map | null>(null);
  const layerGroupRef = useRef<L.LayerGroup | null>(null);
  const tileLayerRef = useRef<L.TileLayer | null>(null);

  // Initialize Map safely
  useEffect(() => {
    if (!mapContainerRef.current) return;

    // Reset container _leaflet_id if remounted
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

    const validLat =
      typeof driverLat === "number" && Number.isFinite(driverLat)
        ? driverLat
        : 10.3362;
    const validLng =
      typeof driverLng === "number" && Number.isFinite(driverLng)
        ? driverLng
        : 37.7292;

    const map = L.map(mapContainerRef.current, {
      center: [validLat, validLng],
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

  // Tile layer switch
  useEffect(() => {
    const map = mapInstanceRef.current;
    if (!map) return;

    if (tileLayerRef.current) {
      try {
        map.removeLayer(tileLayerRef.current);
      } catch (e) {
        // ignore
      }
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

  // Update Driver Marker, Pickup, Dropoff, & Route
  useEffect(() => {
    const map = mapInstanceRef.current;
    const layerGroup = layerGroupRef.current;
    if (!map || !layerGroup) return;

    layerGroup.clearLayers();

    const bounds: L.LatLngExpression[] = [];

    const hasDriverLocation =
      typeof driverLat === "number" &&
      Number.isFinite(driverLat) &&
      typeof driverLng === "number" &&
      Number.isFinite(driverLng);
    const dLat =
      typeof driverLat === "number" && Number.isFinite(driverLat)
        ? driverLat
        : 10.3362;
    const dLng =
      typeof driverLng === "number" && Number.isFinite(driverLng)
        ? driverLng
        : 37.7292;

    if (hasDriverLocation) {
      const driverIcon = L.divIcon({
        className: "driver-current-pin",
        html: `
          <div style="background:#F59E0B; border:3px solid #000000; box-shadow:4px 4px 0px #000000; width:44px; height:44px; display:flex; align-items:center; justify-content:center; font-size:22px;">
            🛺
          </div>
        `,
        iconSize: [44, 44],
        iconAnchor: [22, 22],
      });

      L.marker([dLat, dLng], { icon: driverIcon })
        .addTo(layerGroup)
        .bindPopup("<b>Your Bajaj (የእርስዎ ባጃጅ)</b><br/>Current Telemetry");
      bounds.push([dLat, dLng]);
    }

    const pLat = Number(pickupLat);
    const pLng = Number(pickupLng);
    const hasPickup = !isNaN(pLat) && !isNaN(pLng) && pLat !== 0 && pLng !== 0;

    const dOffLat = Number(dropoffLat);
    const dOffLng = Number(dropoffLng);
    const hasDropoff = !isNaN(dOffLat) && !isNaN(dOffLng) && dOffLat !== 0 && dOffLng !== 0;

    // 2. Pickup Marker
    if (hasPickup) {
      const pickupIcon = L.divIcon({
        className: "pickup-pin",
        html: `
          <div style="background:#10B981; border:3px solid #000000; box-shadow:3px 3px 0px #000000; width:36px; height:36px; display:flex; align-items:center; justify-content:center; color:#ffffff; font-weight:900; font-family:monospace; font-size:11px;">
            PICK
          </div>
        `,
        iconSize: [36, 36],
        iconAnchor: [18, 18],
      });

      L.marker([pLat, pLng], { icon: pickupIcon })
        .addTo(layerGroup)
        .bindPopup("<b>Passenger Pickup Landmark (መነሻ ቦታ)</b>");
      bounds.push([pLat, pLng]);
    }

    // 3. Dropoff Marker
    if (hasDropoff) {
      const dropoffIcon = L.divIcon({
        className: "dropoff-pin",
        html: `
          <div style="background:#FFC72C; border:3px solid #000000; box-shadow:3px 3px 0px #000000; width:36px; height:36px; display:flex; align-items:center; justify-content:center; color:#ffffff; font-weight:900; font-family:monospace; font-size:11px;">
            DEST
          </div>
        `,
        iconSize: [36, 36],
        iconAnchor: [18, 18],
      });

      L.marker([dOffLat, dOffLng], { icon: dropoffIcon })
        .addTo(layerGroup)
        .bindPopup("<b>Dropoff Destination (መድረሻ ቦታ)</b>");
      bounds.push([dOffLat, dOffLng]);
    }

    // 4. Route Navigation Line
    if (hasDriverLocation && hasPickup && hasDropoff) {
      L.polyline(
        [
          [dLat, dLng],
          tripStatus === "accepted" ? [pLat, pLng] : [dOffLat, dOffLng],
        ],
        {
          color: "#10B981",
          weight: 6,
          opacity: 0.9,
          dashArray: "10, 10",
        }
      ).addTo(layerGroup);
    }

    if (bounds.length > 1) {
      try {
        map.fitBounds(bounds as any, { padding: [70, 70], maxZoom: 16 });
      } catch (e) {
        map.panTo([dLat, dLng]);
      }
    } else if (bounds.length === 1) {
      map.panTo(bounds[0]);
    } else {
      map.panTo([dLat, dLng]);
    }
  }, [driverLat, driverLng, pickupLat, pickupLng, dropoffLat, dropoffLng, tripStatus]);

  return <div ref={mapContainerRef} className="w-full h-full min-h-[420px]" />;
}
