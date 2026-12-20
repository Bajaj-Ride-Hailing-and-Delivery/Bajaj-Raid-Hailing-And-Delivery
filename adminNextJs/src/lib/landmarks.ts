import rawLandmarks from "@/data/landmarks.json";

export interface LandmarkItem {
  id: string;
  name: string;
  name_am: string;
  category: string;
  type: string;
  kebele: string;
  latitude: number;
  longitude: number;
  nearby_landmark?: string;
  keywords?: string[];
}

export const ALL_LANDMARKS: LandmarkItem[] = rawLandmarks.map((lm: any) => ({
  id: lm.id,
  name: lm.name,
  name_am: lm.name_am || lm.nameAm || lm.name,
  category: lm.category || lm.cat || "General",
  type: lm.type || "Landmark",
  kebele: lm.kebele || "Kebele 01",
  latitude: Number(lm.latitude || lm.lat || 10.3362),
  longitude: Number(lm.longitude || lm.lng || 37.7292),
  nearby_landmark: lm.nearby_landmark || "",
  keywords: lm.keywords || [],
}));

export const DEBRE_MARKOS_CENTER: [number, number] = [10.3362, 37.7292]; // Piassa Core

// Haversine formula to compute distance in km
export function calculateDistanceKm(
  lat1: number,
  lon1: number,
  lat2: number,
  lon2: number
): number {
  const R = 6371; // Earth radius in km
  const dLat = ((lat2 - lat1) * Math.PI) / 180;
  const dLon = ((lon2 - lon1) * Math.PI) / 180;
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos((lat1 * Math.PI) / 180) *
      Math.cos((lat2 * Math.PI) / 180) *
      Math.sin(dLon / 2) *
      Math.sin(dLon / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  const d = R * c;
  return Number(d.toFixed(2));
}

// Calibrate Municipal Fare according to official formula
export function calculateCalibratedFare(
  distanceKm: number,
  serviceType: "ride" | "delivery" = "ride",
  isNight: boolean = false
) {
  // Official Debre Markos Tariff Parameters:
  // Ride: 30 ETB base + 15 ETB/km + 1.0 ETB/min
  // Delivery: 40 ETB base + 18 ETB/km + 1.5 ETB/min
  const baseFare = serviceType === "ride" ? 30 : 40;
  const perKmRate = serviceType === "ride" ? 15 : 18;
  const perMinuteRate = serviceType === "ride" ? 1.0 : 1.5;

  // Approximate travel time assuming average city Bajaj speed of 22 km/h + 2 min pickup buffer
  const travelTimeMins = Math.max(3, Math.round((distanceKm / 22) * 60) + 2);

  const distanceFare = Number((distanceKm * perKmRate).toFixed(2));
  const timeFare = Number((travelTimeMins * perMinuteRate).toFixed(2));

  let subtotal = baseFare + distanceFare + timeFare;
  let nightSurcharge = 0;

  if (isNight) {
    nightSurcharge = Number((subtotal * 0.25).toFixed(2));
    subtotal += nightSurcharge;
  }

  const totalFare = Math.round(subtotal);

  return {
    baseFare,
    distanceFare,
    timeFare,
    nightSurcharge,
    travelTimeMins,
    totalFare,
    distanceKm: Number(distanceKm.toFixed(2)),
  };
}
