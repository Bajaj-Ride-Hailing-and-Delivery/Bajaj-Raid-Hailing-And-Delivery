/**
 * Django REST API Client for Smart Bajaj Next.js Admin Dashboard
 * Connects directly to Live Render Cloud Backend at https://bajaj-raid-hailing-and-delivery.onrender.com/api
 */

const API_BASE_URL = process.env.NEXT_PUBLIC_API_URL || 'https://bajaj-raid-hailing-and-delivery.onrender.com/api';

export interface DemandPrediction {
  method: string;
  forecast_period: { start: string; end: string };
  history_weeks: number;
  history_periods_available: number;
  history_periods_with_requests: number;
  historical_requests: number;
  predicted_total_requests: number;
  hotspots: Array<{
    lat: number;
    lng: number;
    historical_request_count: number;
    predicted_requests: number;
    demand_level: 'High' | 'Moderate' | 'Low';
  }>;
  notice: string;
}

export interface DemandHeatmap {
  total_kebeles_covered?: number;
  kebeles_demand_summary?: Array<{
    kebele: string;
    landmarks_registered: number;
    total_trip_requests: number;
    demand_level: 'High' | 'Moderate' | 'Low';
  }>;
}

export type TripStatus =
  | "requested"
  | "accepted"
  | "arrived"
  | "started"
  | "completed"
  | "cancelled";

export interface DjangoTrip {
  id: string;
  passenger: string;
  driver: string | null;
  passenger_name?: string;
  passenger_phone?: string;
  trip_type: "ride" | "delivery";
  status: TripStatus;
  pickup_landmark_name: string;
  dropoff_landmark_name: string;
  pickup_latitude: number;
  pickup_longitude: number;
  dropoff_latitude: number;
  dropoff_longitude: number;
  distance_km: number;
  estimated_duration_minutes: number;
  fare_amount_etb: string | number;
  passenger_payable_etb: string | number;
  payment_method: "cash" | "telebirr" | "cbe_birr" | "wallet";
  payment_status: "pending" | "paid";
  recipient_name?: string | null;
  recipient_phone?: string | null;
  package_note?: string;
  delivery_code?: string | null;
  driver_name?: string | null;
  driver_phone?: string;
  driver_vehicle?: string;
  driver_plate?: string;
  driver_latitude?: number | null;
  driver_longitude?: number | null;
  created_at: string;
  updated_at: string;
}

export interface RouteFareEstimate {
  distance_km: number;
  duration_minutes: number;
  fare_etb: string | number;
  surge_multiplier: number;
  road_condition: string;
  routing_method: string;
}

export interface DriverEarningsSummary {
  today: { trips: number; earnings_etb: number };
  this_week: { trips: number; earnings_etb: number };
  all_time: {
    trips: number;
    wallet_balance_etb: number;
    commission_paid_etb: number;
  };
}

export interface AdminKpiOverview {
  total_registered_bajajs: number;
  online_bajajs: number;
  pending_driver_registrations: number;
  flagged_drivers_for_review: number;
  total_registered_passengers: number;
  total_trips_recorded: number;
  completed_trips: number;
  gross_platform_volume_etb: string | number;
  total_municipal_commission_earned_etb: string | number;
  landmarks_count: number;
  system_currency: string;
}

export interface NearbyDriver {
  id: string;
  name: string;
  latitude: number;
  longitude: number;
  plate_number: string;
}

export interface VehicleTypeOption {
  code: string;
  name: string;
  is_active: boolean;
  is_supported: boolean;
}

export type DriverDocumentField =
  | "profile_photo"
  | "kebele_id_front"
  | "kebele_id_back"
  | "selfie_with_kebele_id"
  | "driving_license_front"
  | "driving_license_back"
  | "vehicle_photo"
  | "vehicle_libre_front"
  | "vehicle_libre_back";

export interface DriverDocumentRecord {
  id: string;
  doc_type: string;
  document_file: string | null;
  document_url: string;
  document_label: string;
  uploaded_at: string;
}

export interface PendingDriverProfile {
  id: string;
  full_name: string;
  phone_number: string;
  vehicle_plate: string;
  bajaj_model: string;
  license_number: string;
  kebele_id_number: string;
  status: string;
  documents: DriverDocumentRecord[];
}

export interface DjangoAuthUser {
  id: string;
  username: string;
  email?: string;
  phone_number?: string;
  full_name: string;
  role: "admin" | "passenger" | "driver";
  is_approved: boolean;
  driver_profile?: {
    status: string;
    is_online: boolean;
    current_latitude: number | null;
    current_longitude: number | null;
    average_rating: number;
    vehicle_plate: string;
    bajaj_model: string;
    vehicle_type: VehicleTypeOption;
    kebele: string;
    license_number: string;
    kebele_id_number: string;
  };
}

interface DjangoAuthResponse {
  error?: string;
  user?: DjangoAuthUser;
  tokens?: { access: string; refresh: string };
}

export class ApiError extends Error {
  constructor(
    message: string,
    readonly status: number,
  ) {
    super(message);
    this.name = "ApiError";
  }
}

async function getHeaders() {
  let token = typeof window !== 'undefined' ? localStorage.getItem('django_access_token') : null;
  const refresh = typeof window !== 'undefined' ? localStorage.getItem('django_refresh_token') : null;
  if (token && refresh) {
    try {
      const payload = JSON.parse(atob(token.split('.')[1].replace(/-/g, '+').replace(/_/g, '/')));
      if (typeof payload.exp === 'number' && payload.exp <= Math.floor(Date.now() / 1000) + 60) {
        const response = await fetch(`${API_BASE_URL}/auth/token/refresh/`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ refresh })
        });
        if (response.ok) {
          const tokens = await response.json();
          token = tokens.access;
          localStorage.setItem('django_access_token', tokens.access);
          if (tokens.refresh) localStorage.setItem('django_refresh_token', tokens.refresh);
        } else {
          localStorage.removeItem('django_access_token');
          localStorage.removeItem('django_refresh_token');
          token = null;
        }
      }
    } catch (error) {
      if (error instanceof SyntaxError) {
        token = null;
      } else {
        throw error;
      }
    }
  }
  return {
    'Content-Type': 'application/json',
    ...(token ? { 'Authorization': `Bearer ${token}` } : {})
  };
}

async function requestJson<T>(
  path: string,
  init: RequestInit = {},
  authenticated = true,
): Promise<T> {
  const headers = authenticated
    ? await getHeaders()
    : { "Content-Type": "application/json" };
  const response = await fetch(`${API_BASE_URL}${path}`, {
    ...init,
    headers: { ...headers, ...init.headers },
  });
  const data: unknown = await response.json().catch(() => null);
  if (!response.ok) {
    const body =
      typeof data === "object" && data !== null
        ? (data as Record<string, unknown>)
        : null;
    const message =
      (typeof body?.error === "string" && body.error) ||
      (typeof body?.detail === "string" && body.detail) ||
      (data ? JSON.stringify(data) : `Request failed (${response.status}).`);
    throw new ApiError(message, response.status);
  }
  return data as T;
}

export const djangoApi = {
  async getVehicleTypes() {
    return requestJson<VehicleTypeOption[]>(
      "/auth/vehicle-types/",
      {},
      false,
    );
  },

  async getAdminVehicleTypes() {
    return requestJson<VehicleTypeOption[]>("/auth/admin/vehicle-types/");
  },

  async createAdminVehicleType(input: { code: string; name: string }) {
    return requestJson<VehicleTypeOption>("/auth/admin/vehicle-types/", {
      method: "POST",
      body: JSON.stringify(input),
    });
  },

  async updateAdminVehicleType(
    code: string,
    input: { name?: string; is_active?: boolean },
  ) {
    return requestJson<VehicleTypeOption>(
      `/auth/admin/vehicle-types/${encodeURIComponent(code)}/`,
      { method: "PATCH", body: JSON.stringify(input) },
    );
  },

  async deactivateAdminVehicleType(code: string) {
    return requestJson<{ message: string }>(
      `/auth/admin/vehicle-types/${encodeURIComponent(code)}/`,
      { method: "DELETE" },
    );
  },

  // Authentication & Login
  async login(username: string, password: string) {
    const res = await fetch(`${API_BASE_URL}/auth/login/`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username, password })
    });
    const data: DjangoAuthResponse = await res.json();
    if (res.ok && data.tokens) {
      localStorage.setItem('django_access_token', data.tokens.access);
      localStorage.setItem('django_refresh_token', data.tokens.refresh);
    }
    return { ok: res.ok, data };
  },

  async registerAccount(account: {
    username: string;
    full_name: string;
    phone_number: string;
    email?: string;
    password: string;
    role: "passenger" | "driver";
    kebele?: string;
    license_number?: string;
    kebele_id_number?: string;
    vehicle_plate?: string;
    bajaj_model?: string;
    vehicle_type?: string;
    vehicle_color?: string;
    vehicle_production_year?: number;
    driver_documents?: Record<DriverDocumentField, File>;
  }) {
    const { driver_documents: driverDocuments, ...accountFields } = account;
    const body = driverDocuments ? new FormData() : null;
    if (body && driverDocuments) {
      Object.entries(accountFields).forEach(([key, value]) => {
        if (value !== undefined) body.append(key, String(value));
      });
      Object.entries(driverDocuments).forEach(([key, file]) => {
        body.append(key, file);
      });
    }

    const res = await fetch(`${API_BASE_URL}/auth/register/`, {
      method: "POST",
      headers: body ? undefined : { "Content-Type": "application/json" },
      body: body || JSON.stringify(accountFields),
    });
    const data: DjangoAuthResponse = await res.json();
    if (res.ok && data.tokens) {
      localStorage.setItem("django_access_token", data.tokens.access);
      localStorage.setItem("django_refresh_token", data.tokens.refresh);
    }
    return { ok: res.ok, data };
  },

  async estimateRouteFare(input: {
    pickup_latitude: number;
    pickup_longitude: number;
    dropoff_latitude: number;
    dropoff_longitude: number;
    is_delivery: boolean;
  }) {
    return requestJson<RouteFareEstimate>(
      "/gis/estimate-fare/",
      { method: "POST", body: JSON.stringify(input) },
      false,
    );
  },

  async requestTrip(input: {
    trip_type: "ride" | "delivery";
    pickup_landmark_name: string;
    dropoff_landmark_name: string;
    pickup_latitude: number;
    pickup_longitude: number;
    dropoff_latitude: number;
    dropoff_longitude: number;
    recipient_phone?: string;
    package_note?: string;
    payment_method?: DjangoTrip["payment_method"];
  }) {
    return requestJson<{ trip: DjangoTrip }>("/trips/request/", {
      method: "POST",
      body: JSON.stringify(input),
    });
  },

  async getAvailableTrips() {
    return requestJson<DjangoTrip[]>("/trips/available/");
  },

  async getTrip(tripId: string) {
    return requestJson<DjangoTrip>(`/trips/${encodeURIComponent(tripId)}/`);
  },

  async getTripHistory() {
    return requestJson<DjangoTrip[]>("/trips/history/");
  },

  async acceptTrip(tripId: string) {
    return requestJson<{ trip: DjangoTrip }>(
      `/trips/${encodeURIComponent(tripId)}/accept/`,
      { method: "POST", body: JSON.stringify({}) },
    );
  },

  async updateTripStatus(
    tripId: string,
    status: Extract<TripStatus, "arrived" | "started" | "completed">,
  ) {
    return requestJson<{ trip: DjangoTrip }>(
      `/trips/${encodeURIComponent(tripId)}/status/`,
      { method: "POST", body: JSON.stringify({ status }) },
    );
  },

  async verifyDeliveryCode(tripId: string, deliveryCode: string) {
    return requestJson<{ verified: boolean }>(
      `/trips/${encodeURIComponent(tripId)}/verify-otp/`,
      {
        method: "POST",
        body: JSON.stringify({ delivery_code: deliveryCode }),
      },
    );
  },

  async cancelTrip(tripId: string, reason: string) {
    return requestJson<{ message: string }>(
      `/trips/${encodeURIComponent(tripId)}/cancel/`,
      { method: "POST", body: JSON.stringify({ reason }) },
    );
  },

  async confirmTripPayment(
    tripId: string,
    paymentMethod: DjangoTrip["payment_method"],
  ) {
    return requestJson<{ payment_status: "paid"; message: string }>(
      `/trips/${encodeURIComponent(tripId)}/payment/`,
      {
        method: "POST",
        body: JSON.stringify({ payment_method: paymentMethod }),
      },
    );
  },

  async rateTrip(tripId: string, score: number) {
    return requestJson<{ message: string }>(
      `/trips/${encodeURIComponent(tripId)}/rate/`,
      { method: "POST", body: JSON.stringify({ score }) },
    );
  },

  async getDriverEarnings() {
    return requestJson<DriverEarningsSummary>("/trips/earnings/");
  },

  async getNearbyDrivers() {
    return requestJson<NearbyDriver[]>("/auth/nearby-drivers/");
  },

  async sendDriverHeartbeat(latitude: number, longitude: number) {
    return requestJson<{ status: string }>("/auth/heartbeat/", {
      method: "POST",
      body: JSON.stringify({
        is_online: true,
        latitude,
        longitude,
      }),
    });
  },

  async updateDriverLocation(
    isOnline: boolean,
    latitude?: number,
    longitude?: number,
  ) {
    return requestJson<{ message: string }>("/auth/driver/update-location/", {
      method: "POST",
      body: JSON.stringify({
        is_online: isOnline,
        ...(latitude !== undefined ? { latitude } : {}),
        ...(longitude !== undefined ? { longitude } : {}),
      }),
    });
  },

  // Admin KPI Overview
  async getAdminKpiOverview() {
    return requestJson<AdminKpiOverview>("/trips/admin/kpi-overview/");
  },

  async getAdminDriverPerformance() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/driver-performance/`, { headers });
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to load driver performance');
    return data.drivers ?? [];
  },

  // Pending Driver Registrations
  async getPendingDrivers() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/auth/admin/pending-drivers/`, { headers });
    const data = await res.json();
    if (!res.ok) {
      throw new ApiError(data.error || "Failed to load pending drivers.", res.status);
    }
    return (data.pending_drivers ?? []) as PendingDriverProfile[];
  },

  async getDriverDocumentBlobUrl(fileUrl: string) {
    const apiBase = new URL(API_BASE_URL);
    const file = new URL(fileUrl, API_BASE_URL);
    const apiPath = apiBase.pathname.replace(/\/$/, "");
    if (
      file.origin !== apiBase.origin ||
      !file.pathname.startsWith(`${apiPath}/auth/driver/documents/`)
    ) {
      throw new Error("The driver document URL is not a trusted API URL.");
    }
    const response = await fetch(file, { headers: await getHeaders() });
    if (!response.ok) {
      throw new ApiError("Could not load the driver document.", response.status);
    }
    return URL.createObjectURL(await response.blob());
  },

  // Approve or Reject Driver
  async approveDriver(driverId: string, action: 'approve' | 'reject', reason?: string) {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/auth/admin/approve-driver/${driverId}/`, {
      method: 'POST',
      headers,
      body: JSON.stringify({ action, rejection_reason: reason })
    });
    return res.json();
  },

  async getCancellationReviews() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/cancellation-reviews/`, { headers });
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to load cancellation reviews');
    return data.reviews ?? [];
  },

  async resolveCancellationReview(userId: string, action: 'clear' | 'suspend', note: string) {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/cancellation-reviews/${userId}/resolve/`, {
      method: 'POST',
      headers,
      body: JSON.stringify({ action, note })
    });
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to resolve cancellation review');
    return data;
  },

  // Master Trip Logs
  async getTripLogs(statusFilter?: string, search?: string) {
    const headers = await getHeaders();
    const params = new URLSearchParams();
    if (statusFilter) params.append('status', statusFilter);
    if (search) params.append('search', search);
    const res = await fetch(`${API_BASE_URL}/trips/admin/trip-logs/?${params.toString()}`, { headers });
    return res.json();
  },

  async exportAdminReport(
    type: "trips" | "earnings" | "revenue",
    startDate?: string,
    endDate?: string,
  ) {
    const headers = await getHeaders();
    const params = new URLSearchParams({ type });
    if (startDate) params.set("start_date", startDate);
    if (endDate) params.set("end_date", endDate);
    const res = await fetch(
      `${API_BASE_URL}/trips/admin/reports/export/?${params.toString()}`,
      { headers },
    );
    if (!res.ok) {
      const data = await res.json().catch(() => null);
      throw new Error(
        data?.error || data?.detail || `Report export failed (${res.status}).`,
      );
    }
    return res.blob();
  },

  async getActivityAuditLogs(params: {
    action?: string;
    object_type?: string;
    start_date?: string;
    end_date?: string;
    limit?: number;
    offset?: number;
  } = {}) {
    const headers = await getHeaders();
    const query = new URLSearchParams();
    for (const [key, value] of Object.entries(params)) {
      if (value !== undefined && value !== "") query.set(key, String(value));
    }
    const res = await fetch(
      `${API_BASE_URL}/trips/admin/audit-logs/?${query.toString()}`,
      { headers },
    );
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || "Failed to load audit log");
    return data;
  },

  // Tariff Management
  async getTariff() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/tariff/`, { headers });
    return res.json();
  },

  async updateTariff(tariffData: any) {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/tariff/`, {
      method: 'POST',
      headers,
      body: JSON.stringify(tariffData)
    });
    return res.json();
  },

  async getPromoCodes() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/promo-codes/`, { headers });
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to load promo codes');
    return data;
  },

  async createPromoCode(promo: Record<string, unknown>) {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/promo-codes/`, {
      method: 'POST',
      headers,
      body: JSON.stringify(promo),
    });
    const data = await res.json();
    if (!res.ok) throw new Error(JSON.stringify(data));
    return data;
  },

  async deactivatePromoCode(promoId: string) {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/promo-codes/${promoId}/`, {
      method: 'DELETE',
      headers,
    });
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to deactivate promo code');
    return data;
  },

  async getRewardSettings() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/reward-settings/`, { headers });
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to load reward settings');
    return data;
  },

  async updateRewardSettings(settings: Record<string, unknown>) {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/reward-settings/`, {
      method: 'PUT',
      headers,
      body: JSON.stringify(settings),
    });
    const data = await res.json();
    if (!res.ok) throw new Error(JSON.stringify(data));
    return data;
  },

  // Road Segments & Condition Editor
  async getRoadSegments() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/gis/admin/road-segments/`, { headers });
    return res.json();
  },

  async updateRoadSegment(segmentId: string, data: { surface_type?: string; condition_index?: string; speed_limit_kmh?: number }) {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/gis/admin/road-segments/${segmentId}/update/`, {
      method: 'POST',
      headers,
      body: JSON.stringify(data)
    });
    return res.json();
  },

  // Kebele Demand Heatmap
  async getDemandHeatmap(): Promise<DemandHeatmap> {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/demand-heatmap/`, { headers });
    const data = await res.json();
    if (!res.ok) {
      throw new Error(data.detail || data.error || 'Could not load demand heatmap.');
    }
    return data as DemandHeatmap;
  },

  async getDemandPrediction(): Promise<DemandPrediction> {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/demand-prediction/`, { headers });
    const data = await res.json();
    if (!res.ok) {
      throw new Error(data.detail || data.error || 'Could not load demand prediction.');
    }
    return data as DemandPrediction;
  },

  async getCoordinateHeatmap(days = 7) {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/demand-heatmap/?days=${days}`, { headers });
    return res.json();
  },

  async compareRoutingAlgorithms(pickupLat: number, pickupLng: number, dropoffLat: number, dropoffLng: number) {
    const headers = await getHeaders();
    const params = new URLSearchParams({
      pickup_lat: String(pickupLat),
      pickup_lng: String(pickupLng),
      dropoff_lat: String(dropoffLat),
      dropoff_lng: String(dropoffLng),
    });
    const res = await fetch(`${API_BASE_URL}/gis/algorithm-comparison/?${params.toString()}`, { headers });
    return res.json();
  },

  // SOS Emergency Alerts
  async getSosAlerts() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/sos-alerts/`, { headers });
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to load emergency alerts');
    return data;
  },

  async resolveSosAlert(alertId: string, resolutionNote: string) {
    const headers = await getHeaders();
    const res = await fetch(
      `${API_BASE_URL}/trips/admin/sos-alerts/${alertId}/resolve/`,
      {
        method: 'POST',
        headers,
        body: JSON.stringify({ resolution_note: resolutionNote }),
      },
    );
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to resolve emergency alert');
    return data;
  },

  async getAdminLostAndFoundReports(status?: string) {
    const headers = await getHeaders();
    const params = new URLSearchParams();
    if (status) params.set('status', status);
    const res = await fetch(
      `${API_BASE_URL}/trips/admin/lost-and-found/?${params.toString()}`,
      { headers },
    );
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to load lost-and-found reports');
    return data;
  },

  async updateLostAndFoundReport(
    reportId: string,
    status: string,
    staffNote: string,
  ) {
    const headers = await getHeaders();
    const res = await fetch(
      `${API_BASE_URL}/trips/admin/lost-and-found/${reportId}/`,
      {
        method: 'PATCH',
        headers,
        body: JSON.stringify({ status, staff_note: staffNote }),
      },
    );
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || 'Failed to update lost-and-found report');
    return data;
  }
};
