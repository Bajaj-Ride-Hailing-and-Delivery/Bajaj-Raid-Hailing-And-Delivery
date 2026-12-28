/**
 * Django REST API Client for Smart Bajaj Next.js Admin Dashboard
 * Connects directly to Live Render Cloud Backend at https://bajaj-raid-hailing-and-delivery.onrender.com/api
 */

const API_BASE_URL = process.env.NEXT_PUBLIC_API_URL || 'https://bajaj-raid-hailing-and-delivery.onrender.com/api';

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

export const djangoApi = {
  // Authentication & Login
  async login(username: string, password: string) {
    const res = await fetch(`${API_BASE_URL}/auth/login/`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username, password })
    });
    const data = await res.json();
    if (res.ok && data.tokens) {
      localStorage.setItem('django_access_token', data.tokens.access);
      localStorage.setItem('django_refresh_token', data.tokens.refresh);
    }
    return { ok: res.ok, data };
  },

  // Admin KPI Overview
  async getAdminKpiOverview() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/kpi-overview/`, { headers });
    return res.json();
  },

  // Pending Driver Registrations
  async getPendingDrivers() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/auth/admin/pending-drivers/`, { headers });
    const data = await res.json();
    return data.pending_drivers ?? [];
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
  async getDemandHeatmap() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/demand-heatmap/`, { headers });
    return res.json();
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
    return res.json();
  }
};
