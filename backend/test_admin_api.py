import os
import django
import json
import time

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
django.setup()

from django.test import RequestFactory
from rest_framework_simplejwt.tokens import RefreshToken
from users.models import User
from trips.views import admin_kpi_overview, admin_trip_logs, admin_tariff_management, admin_demand_heatmap, admin_sos_alerts
from users.views import admin_pending_drivers
from gis_routing.views import admin_list_road_segments

factory = RequestFactory()

def test_all_admin_endpoints():
    print("=" * 80)
    print("🚀 TESTING ALL MUNICIPAL ADMIN API ENDPOINTS")
    print("=" * 80)

    timestamp = str(int(time.time()))
    admin_username = f"admin_test_{timestamp[-4:]}"
    admin_user = User.objects.create_superuser(username=admin_username, email="admin@test.com", password="password123", role="admin", full_name="Super Admin")
    token = str(RefreshToken.for_user(admin_user).access_token)
    auth_header = f"Bearer {token}"

    endpoints = [
        ("Admin KPI Overview", '/api/trips/admin/kpi-overview/', admin_kpi_overview),
        ("Pending Drivers Queue", '/api/auth/admin/pending-drivers/', admin_pending_drivers),
        ("Master Trip Logs", '/api/trips/admin/trip-logs/', admin_trip_logs),
        ("Tariff Management", '/api/trips/admin/tariff/', admin_tariff_management),
        ("Road Segments Editor", '/api/gis/admin/road-segments/', admin_list_road_segments),
        ("Kebele Demand Heatmap", '/api/trips/admin/demand-heatmap/', admin_demand_heatmap),
        ("SOS Emergency Alerts", '/api/trips/admin/sos-alerts/', admin_sos_alerts),
    ]

    for name, url, view_func in endpoints:
        req = factory.get(url, HTTP_AUTHORIZATION=auth_header)
        req.user = admin_user
        resp = view_func(req)
        assert resp.status_code == 200, f"[FAIL] {name} ({url}) returned status {resp.status_code}: {resp.data}"
        print(f" [PASS] {name} ({url}): HTTP 200 OK")

    print("\n" + "=" * 80)
    print("🎉 ALL MUNICIPAL ADMIN API ENDPOINTS TESTED AND VERIFIED 100% SUCCESSFUL!")
    print("=" * 80)

if __name__ == '__main__':
    test_all_admin_endpoints()
