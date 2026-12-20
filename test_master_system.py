import os
import sys
import json
import time

# Ensure backend directory is in sys.path
backend_path = os.path.join(os.path.dirname(__file__), 'backend')
sys.path.insert(0, backend_path)

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
import django
django.setup()

from django.test import RequestFactory
from rest_framework_simplejwt.tokens import RefreshToken

from users.views import register_user, admin_approve_driver, update_driver_location
from gis_routing.views import list_landmarks, estimate_route_fare, benchmark_routing_algorithm, get_nearest_landmarks, get_landmarks_by_kebele
from trips.views import (
    create_trip_request, available_trips_feed, accept_trip,
    update_trip_status, verify_delivery_otp, submit_passenger_rating,
    generate_trip_receipt, trigger_sos_alert, admin_kpi_overview,
    admin_demand_heatmap, admin_sos_alerts
)
from users.models import User, DriverProfile
from gis_routing.models import Landmark
from trips.models import Trip, Tariff

factory = RequestFactory()

def run_master_workspace_test():
    print("=" * 80)
    print("🚀 MASTER WORKSPACE END-TO-END TEST")
    print(f" Root Project Workspace: {os.path.dirname(__file__)}")
    print("=" * 80)

    timestamp = str(int(time.time()))
    p_name = f"pass_m_{timestamp[-4:]}"
    d_name = f"drv_m_{timestamp[-4:]}"

    # 1. Test Passenger Registration & JWT
    p_data = {'username': p_name, 'phone_number': f'+251911{timestamp[-6:]}', 'password': 'password123', 'full_name': 'Passenger Master', 'role': 'passenger'}
    req = factory.post('/api/auth/register/', data=json.dumps(p_data), content_type='application/json')
    resp = register_user(req)
    assert resp.status_code == 201
    p_token = resp.data['tokens']['access']
    p_user = User.objects.get(username=p_name)
    print(" [PASS] 1. Passenger Authentication & JWT Bearer Token")

    # 2. Test Driver Registration & Admin Approval
    d_data = {'username': d_name, 'phone_number': f'+251922{timestamp[-6:]}', 'password': 'password123', 'full_name': 'Driver Master', 'role': 'driver', 'license_number': 'DL-M-11', 'kebele_id_number': 'K-01-M', 'vehicle_plate': '3-AM-M1111', 'bajaj_model': 'Bajaj RE'}
    req = factory.post('/api/auth/register/', data=json.dumps(d_data), content_type='application/json')
    resp = register_user(req)
    assert resp.status_code == 201
    d_token = resp.data['tokens']['access']
    d_user = User.objects.get(username=d_name)
    d_profile = d_user.driver_profile

    admin_user = User.objects.create_superuser(username=f"adm_m_{timestamp[-4:]}", email="adm@dmu.edu.et", password="adminpassword123", role="admin", full_name="Master Admin")
    admin_token = str(RefreshToken.for_user(admin_user).access_token)

    req = factory.post(f'/api/auth/admin/approve-driver/{d_profile.id}/', data=json.dumps({'action': 'approve'}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {admin_token}')
    req.user = admin_user
    resp = admin_approve_driver(req, driver_id=d_profile.id)
    assert resp.status_code == 200
    print(" [PASS] 2. Driver Dossier Verification & Municipal Admin Approval")

    # 3. Test GIS Nearest Landmark Finder
    req = factory.get('/api/gis/landmarks/nearest/?lat=10.3357&lng=37.7285')
    resp = get_nearest_landmarks(req)
    assert resp.status_code == 200 and len(resp.data['nearest_landmarks']) > 0
    print(" [PASS] 3. GIS Nearest Landmark Finder (Adebabay Central Stand)")

    # 4. Test Dijkstra Route & Fare Calculation
    req = factory.post('/api/gis/estimate-fare/', data=json.dumps({'pickup_latitude': 10.3357, 'pickup_longitude': 37.7285, 'dropoff_latitude': 10.3420, 'dropoff_longitude': 37.7310, 'is_delivery': True}), content_type='application/json')
    resp = estimate_route_fare(req)
    assert resp.status_code == 200 and resp.data['fare_etb'] >= 30.0
    print(f" [PASS] 4. Dijkstra Pathfinder & Fare Engine (Distance: {resp.data['distance_km']} km, Fare: {resp.data['fare_etb']} ETB)")

    # 5. Test Delivery Request & Sequential State Machine Transitions
    trip_req = {'trip_type': 'delivery', 'pickup_landmark_name': 'Adebabay Central Bajaj Stand', 'dropoff_landmark_name': 'Shewa Ber Market Bajaj Terminal', 'pickup_latitude': 10.3357, 'pickup_longitude': 37.7285, 'dropoff_latitude': 10.3420, 'dropoff_longitude': 37.7310, 'recipient_name': 'Tigist', 'recipient_phone': '+251988888888'}
    req = factory.post('/api/trips/request/', data=json.dumps(trip_req), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = p_user
    resp = create_trip_request(req)
    assert resp.status_code == 201
    trip_id = resp.data['trip']['id']
    pin = resp.data['trip']['delivery_code']

    # Driver Accepts Trip (status: requested -> accepted)
    req = factory.post(f'/api/trips/{trip_id}/accept/', HTTP_AUTHORIZATION=f'Bearer {d_token}')
    req.user = d_user
    accept_trip(req, trip_id=trip_id)

    # Driver Updates Status Sequentially: accepted -> arrived -> started
    for target_status in ['arrived', 'started']:
        req = factory.post(f'/api/trips/{trip_id}/status/', data=json.dumps({'status': target_status}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d_token}')
        req.user = d_user
        resp = update_trip_status(req, trip_id=trip_id)
        assert resp.status_code == 200, f"Failed transition to {target_status}: {resp.data}"

    # Verify 4-Digit Delivery OTP PIN
    req = factory.post(f'/api/trips/{trip_id}/verify-otp/', data=json.dumps({'delivery_code': pin}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d_token}')
    req.user = d_user
    resp = verify_delivery_otp(req, trip_id=trip_id)
    assert resp.status_code == 200 and resp.data['verified'] is True
    print(f" [PASS] 5. Sequential State Transitions (accepted -> arrived -> started -> completed via OTP PIN)")

    # 6. Test Receipt & Admin Demand Heatmap
    req = factory.get(f'/api/trips/{trip_id}/receipt/', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = p_user
    resp = generate_trip_receipt(req, trip_id=trip_id)
    assert resp.status_code == 200 and 'itemized_fare_breakdown' in resp.data

    req = factory.get('/api/trips/admin/demand-heatmap/', HTTP_AUTHORIZATION=f'Bearer {admin_token}')
    req.user = admin_user
    resp = admin_demand_heatmap(req)
    assert resp.status_code == 200
    print(" [PASS] 6. Digital ETB Receipt & Municipal Kebele Demand Heatmap")

    print("\n" + "=" * 80)
    print("🎉 MASTER WORKSPACE END-TO-END SYSTEM TEST PASSED 100%!")
    print("=" * 80)

if __name__ == '__main__':
    run_master_workspace_test()
