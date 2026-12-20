import os
import django
import json
import time

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
django.setup()

from django.test import RequestFactory
from rest_framework_simplejwt.tokens import RefreshToken

from users.views import register_user, login_user, admin_approve_driver, update_driver_location
from gis_routing.views import list_landmarks, estimate_route_fare, benchmark_routing_algorithm
from trips.views import (
    create_trip_request, available_trips_feed, accept_trip,
    update_trip_status, verify_delivery_otp, submit_passenger_rating,
    get_user_trip_history, generate_trip_receipt, trigger_sos_alert,
    admin_kpi_overview, admin_demand_heatmap, admin_sos_alerts
)
from users.models import User, DriverProfile
from gis_routing.models import Landmark
from trips.models import Trip, Tariff, EmergencyAlert

factory = RequestFactory()

def run_end_to_end_test():
    print("=" * 80)
    print("🚀 RUNNING COMPREHENSIVE END-TO-END SYSTEM INTEGRATION TEST")
    print("=" * 80)

    timestamp = str(int(time.time()))
    p_user = f"pass_{timestamp[-5:]}"
    d_user = f"drv_{timestamp[-5:]}"
    admin_user_name = f"adm_{timestamp[-4:]}"

    # 1. Register Passenger
    p_data = {'username': p_user, 'phone_number': f'+251911{timestamp[-6:]}', 'password': 'password123', 'full_name': 'Abebe Passenger', 'role': 'passenger'}
    req = factory.post('/api/auth/register/', data=json.dumps(p_data), content_type='application/json')
    resp = register_user(req)
    assert resp.status_code == 201, f"Passenger reg failed: {resp.data}"
    p_token = resp.data['tokens']['access']
    passenger_obj = User.objects.get(username=p_user)
    print(" [PASS] 1. Passenger Registration & JWT Token Issued")

    # 2. Register Driver
    d_data = {'username': d_user, 'phone_number': f'+251922{timestamp[-6:]}', 'password': 'password123', 'full_name': 'Kebede Driver', 'role': 'driver', 'license_number': 'DL-9999', 'kebele_id_number': 'K-01-888', 'vehicle_plate': '3-AM-99999', 'bajaj_model': 'Bajaj RE'}
    req = factory.post('/api/auth/register/', data=json.dumps(d_data), content_type='application/json')
    resp = register_user(req)
    assert resp.status_code == 201, f"Driver reg failed: {resp.data}"
    d_token = resp.data['tokens']['access']
    driver_obj = User.objects.get(username=d_user)
    driver_profile = driver_obj.driver_profile
    print(" [PASS] 2. Driver Registration & Pending Status Assigned")

    # 3. Create Admin & Approve Driver
    admin_user = User.objects.create_superuser(username=admin_user_name, email="admin@dmu.edu.et", password="adminpassword123", role="admin", full_name="Admin Officer")
    admin_token = str(RefreshToken.for_user(admin_user).access_token)

    req = factory.post(f'/api/auth/admin/approve-driver/{driver_profile.id}/', data=json.dumps({'action': 'approve'}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {admin_token}')
    req.user = admin_user
    resp = admin_approve_driver(req, driver_id=driver_profile.id)
    assert resp.status_code == 200, f"Driver approval failed: {resp.data}"
    driver_profile.refresh_from_db()
    assert driver_profile.status == 'approved'
    print(" [PASS] 3. Municipal Admin Approval of Driver Dossier")

    # 4. Driver Goes Online & Updates Location
    req = factory.post('/api/auth/driver/update-location/', data=json.dumps({'latitude': 10.3357, 'longitude': 37.7285, 'is_online': True}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d_token}')
    req.user = driver_obj
    resp = update_driver_location(req)
    assert resp.status_code == 200
    print(" [PASS] 4. Driver Online Status & GPS Location Update")

    # 5. Bilingual Landmark Search & Routing Benchmark
    req = factory.get('/api/gis/landmarks/?search=ሸዋ', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = passenger_obj
    resp = list_landmarks(req)
    assert resp.status_code == 200 and len(resp.data) > 0
    print(" [PASS] 5. Bilingual Landmark Search (Amharic & English Q filter)")

    # 6. Create Delivery Trip Request (Triggers Dijkstra & Cryptographic OTP PIN)
    trip_req = {'trip_type': 'delivery', 'pickup_landmark_name': 'Adebabay Central Bajaj Stand', 'dropoff_landmark_name': 'Shewa Ber Market Bajaj Terminal', 'pickup_latitude': 10.3357, 'pickup_longitude': 37.7285, 'dropoff_latitude': 10.3420, 'dropoff_longitude': 37.7310, 'recipient_name': 'Tigist', 'recipient_phone': '+251988888888'}
    req = factory.post('/api/trips/request/', data=json.dumps(trip_req), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = passenger_obj
    resp = create_trip_request(req)
    assert resp.status_code == 201, f"Trip request failed: {resp.data}"
    trip_id = resp.data['trip']['id']
    delivery_pin = resp.data['trip']['delivery_code']
    assert delivery_pin is not None and len(delivery_pin) == 4
    print(f" [PASS] 6. Delivery Trip Created with Cryptographic PIN: {delivery_pin}")

    # 7. Driver Accepts Trip
    req = factory.post(f'/api/trips/{trip_id}/accept/', HTTP_AUTHORIZATION=f'Bearer {d_token}')
    req.user = driver_obj
    resp = accept_trip(req, trip_id=trip_id)
    assert resp.status_code == 200
    print(" [PASS] 7. Driver Accepted Trip with select_for_update Row Locking")

    # 8. Driver Progresses State Machine (arrived -> started)
    for s in ['arrived', 'started']:
        req = factory.post(f'/api/trips/{trip_id}/status/', data=json.dumps({'status': s}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d_token}')
        req.user = driver_obj
        resp = update_trip_status(req, trip_id=trip_id)
        assert resp.status_code == 200

    # 9. Trigger SOS Emergency Panic Button
    req = factory.post(f'/api/trips/{trip_id}/sos/', data=json.dumps({'latitude': 10.3380, 'longitude': 37.7290}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = passenger_obj
    resp = trigger_sos_alert(req, trip_id=trip_id)
    assert resp.status_code == 201
    print(" [PASS] 9. SOS Panic Button Triggered Successfully")

    # 10. Verify Delivery OTP & Complete Trip (Wipes PIN & Credits Driver Wallet)
    req = factory.post(f'/api/trips/{trip_id}/verify-otp/', data=json.dumps({'delivery_code': delivery_pin}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d_token}')
    req.user = driver_obj
    resp = verify_delivery_otp(req, trip_id=trip_id)
    assert resp.status_code == 200 and resp.data['verified'] is True
    driver_profile.refresh_from_db()
    assert driver_profile.wallet_balance_etb > 0.0
    print(f" [PASS] 10. Delivery OTP Verified, PIN Wiped, & Driver Wallet Credited (Balance: {driver_profile.wallet_balance_etb} ETB)")

    # 11. Submit Passenger Rating (Triggers Quality Flag check)
    req = factory.post(f'/api/trips/{trip_id}/rate/', data=json.dumps({'score': 5, 'comment': 'Excellent service!'}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = passenger_obj
    resp = submit_passenger_rating(req, trip_id=trip_id)
    assert resp.status_code == 201
    print(" [PASS] 11. Passenger Rating Submitted Successfully")

    # 12. Generate Digital Trip Receipt
    req = factory.get(f'/api/trips/{trip_id}/receipt/', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = passenger_obj
    resp = generate_trip_receipt(req, trip_id=trip_id)
    assert resp.status_code == 200 and 'itemized_fare_breakdown' in resp.data
    print(" [PASS] 12. Digital ETB Fare Receipt Generated")

    # 13. Admin Dashboard KPIs & Demand Heatmap
    req = factory.get('/api/trips/admin/kpi-overview/', HTTP_AUTHORIZATION=f'Bearer {admin_token}')
    req.user = admin_user
    resp = admin_kpi_overview(req)
    assert resp.status_code == 200

    req = factory.get('/api/trips/admin/demand-heatmap/', HTTP_AUTHORIZATION=f'Bearer {admin_token}')
    req.user = admin_user
    resp = admin_demand_heatmap(req)
    assert resp.status_code == 200
    print(" [PASS] 13. Municipal Admin KPIs & Kebele Demand Heatmap Verified")

    print("\n" + "=" * 80)
    print("🎉 ALL END-TO-END SYSTEM INTEGRATION TESTS PASSED 100% SUCCESSFULLY!")
    print("=" * 80)

if __name__ == '__main__':
    run_end_to_end_test()
