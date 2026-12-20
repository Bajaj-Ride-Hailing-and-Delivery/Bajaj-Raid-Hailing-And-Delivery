/**
 * Django REST API Client for Smart Bajaj Next.js Admin Dashboard
 * Connects directly to Live Render Cloud Backend at https://bajaj-raid-hailing-and-delivery.onrender.com/api
 */

const API_BASE_URL = process.env.NEXT_PUBLIC_API_URL || 'https://bajaj-raid-hailing-and-delivery.onrender.com/api';

async function getHeaders() {
  const token = typeof window !== 'undefined' ? localStorage.getItem('django_access_token') : null;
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
    return res.json();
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

  // SOS Emergency Alerts
  async getSosAlerts() {
    const headers = await getHeaders();
    const res = await fetch(`${API_BASE_URL}/trips/admin/sos-alerts/`, { headers });
    return res.json();
  }
};
