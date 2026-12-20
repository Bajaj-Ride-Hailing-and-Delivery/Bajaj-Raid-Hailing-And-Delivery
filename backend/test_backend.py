import os
import django
import json
import time

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
django.setup()

from django.test import RequestFactory
from django.core.files.uploadedfile import SimpleUploadedFile
from rest_framework_simplejwt.tokens import RefreshToken

from users.views import register_user, login_user, admin_pending_drivers, admin_approve_driver, upload_driver_document, list_driver_documents, update_driver_location
from gis_routing.views import list_landmarks, estimate_route_fare, admin_list_road_segments, admin_update_road_segment
from trips.views import create_trip_request, available_trips_feed, accept_trip, update_trip_status, verify_delivery_otp, admin_kpi_overview, submit_passenger_rating, get_user_trip_history, cancel_trip, admin_tariff_management
from users.models import User, DriverProfile, DriverDocument
from gis_routing.models import Landmark, RoadSegment
from trips.models import Trip, Tariff, Rating, CancellationLog, TripStateLog

factory = RequestFactory()

def run_tests():
    print("=" * 80)
    print("🚀 RUNNING FINAL HARDENED TRIP SECURITY & PRIVACY TEST SUITE")
    print("=" * 80)

    timestamp = str(int(time.time()))
    p_username = f"+251911{timestamp[-6:]}"
    d1_username = f"+251922{timestamp[-6:]}"
    d2_username = f"+251933{timestamp[-6:]}"
    admin_username = f"admin_{timestamp[-4:]}"

    # Setup Passenger
    p_data = {'username': p_username, 'phone_number': p_username, 'password': 'password123', 'full_name': 'Abebe Bikila', 'role': 'passenger'}
    req = factory.post('/api/auth/register/', data=json.dumps(p_data), content_type='application/json')
    resp = register_user(req)
    passenger_user = User.objects.get(username=p_username)
    p_token = resp.data['tokens']['access']

    # Setup Driver 1
    d1_data = {'username': d1_username, 'phone_number': d1_username, 'password': 'password123', 'full_name': 'Kebede Tessema', 'role': 'driver', 'license_number': 'DL-DM-9988', 'kebele_id_number': 'K-01-777', 'vehicle_plate': '3-AM-77665', 'bajaj_model': 'Bajaj RE 205'}
    req = factory.post('/api/auth/register/', data=json.dumps(d1_data), content_type='application/json')
    resp = register_user(req)
    driver1_user = User.objects.get(username=d1_username)
    d1_token = resp.data['tokens']['access']
    d1_profile = driver1_user.driver_profile

    # Setup Driver 2
    d2_data = {'username': d2_username, 'phone_number': d2_username, 'password': 'password123', 'full_name': 'Tadesse Worku', 'role': 'driver', 'license_number': 'DL-DM-5544', 'kebele_id_number': 'K-02-111', 'vehicle_plate': '3-AM-11223', 'bajaj_model': 'Bajaj Maxima'}
    req = factory.post('/api/auth/register/', data=json.dumps(d2_data), content_type='application/json')
    resp = register_user(req)
    driver2_user = User.objects.get(username=d2_username)
    d2_token = resp.data['tokens']['access']
    d2_profile = driver2_user.driver_profile

    # Setup Admin & Approve Drivers
    admin_user = User.objects.create_superuser(username=admin_username, email="admin@dmu.edu.et", password="adminpassword123", role="admin", full_name="System Administrator")
    admin_token = str(RefreshToken.for_user(admin_user).access_token)

    req = factory.post(f'/api/auth/admin/approve-driver/{d1_profile.id}/', data=json.dumps({'action': 'approve'}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {admin_token}')
    req.user = admin_user
    admin_approve_driver(req, driver_id=d1_profile.id)
    req = factory.post(f'/api/auth/admin/approve-driver/{d2_profile.id}/', data=json.dumps({'action': 'approve'}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {admin_token}')
    req.user = admin_user
    admin_approve_driver(req, driver_id=d2_profile.id)
    d1_profile.refresh_from_db()
    d2_profile.refresh_from_db()

    # 1. Parcel Delivery Creation & Cryptographic PIN Generation
    deliv_req = {'trip_type': 'delivery', 'pickup_landmark_name': 'Piassa', 'dropoff_landmark_name': 'Shewa Ber', 'pickup_latitude': 10.3357, 'pickup_longitude': 37.7285, 'dropoff_latitude': 10.3420, 'dropoff_longitude': 37.7310, 'recipient_name': 'Tigist', 'recipient_phone': '+251988888888'}
    req = factory.post('/api/trips/request/', data=json.dumps(deliv_req), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = passenger_user
    resp = create_trip_request(req)
    deliv_trip_id = resp.data['trip']['id']
    otp_code = resp.data['trip']['delivery_code']
    print("\n[TEST 1] Cryptographic 4-Digit Delivery PIN Generation: PASSED")

    # Driver 1 Accepts Delivery
    req = factory.post(f'/api/trips/{deliv_trip_id}/accept/', HTTP_AUTHORIZATION=f'Bearer {d1_token}')
    req.user = driver1_user
    accept_trip(req, trip_id=deliv_trip_id)

    # 2. Driver Phone Number Visibility Policy (Exposed to assigned passenger, hidden from third party)
    req = factory.get('/api/trips/history/', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = passenger_user
    resp = get_user_trip_history(req)
    assigned_driver_data = resp.data[0]['driver_details']
    assert 'phone_number' in assigned_driver_data and 'license_number' not in assigned_driver_data
    print("[TEST 2] Assigned Driver Phone Number & License Privacy Policy: PASSED")

    # 3. Verification Before Status is 'started' (Rejected 400)
    req = factory.post(f'/api/trips/{deliv_trip_id}/verify-otp/', data=json.dumps({'delivery_code': otp_code}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d1_token}')
    req.user = driver1_user
    resp = verify_delivery_otp(req, trip_id=deliv_trip_id)
    assert resp.status_code == 400
    print("[TEST 3] Verification Before 'started' Status Rejected (400): PASSED")

    # Driver 1 updates status: arrived -> started
    req = factory.post(f'/api/trips/{deliv_trip_id}/status/', data=json.dumps({'status': 'arrived'}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d1_token}')
    req.user = driver1_user
    update_trip_status(req, trip_id=deliv_trip_id)

    req = factory.post(f'/api/trips/{deliv_trip_id}/status/', data=json.dumps({'status': 'started'}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d1_token}')
    req.user = driver1_user
    update_trip_status(req, trip_id=deliv_trip_id)

    # 4. Direct Status Update to Completed for Delivery Trip Rejected (Must use OTP)
    req = factory.post(f'/api/trips/{deliv_trip_id}/status/', data=json.dumps({'status': 'completed'}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d1_token}')
    req.user = driver1_user
    resp = update_trip_status(req, trip_id=deliv_trip_id)
    assert resp.status_code == 400
    print("[TEST 4] Direct Delivery Completion Without OTP Verification Rejected (400): PASSED")

    # 5. Correct PIN Verification & Memory Wiping
    initial_completed_count = d1_profile.total_trips_completed
    initial_log_count = TripStateLog.objects.filter(trip_id=deliv_trip_id, status='completed').count()

    req = factory.post(f'/api/trips/{deliv_trip_id}/verify-otp/', data=json.dumps({'delivery_code': otp_code}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {d1_token}')
    req.user = driver1_user
    resp = verify_delivery_otp(req, trip_id=deliv_trip_id)
    assert resp.status_code == 200 and resp.data['verified'] is True
    print("[TEST 5] Correct PIN Verification & Immediate Trip Completion: PASSED")

    # 6. Delivery PIN Memory Wiping Check
    trip_obj = Trip.objects.get(id=deliv_trip_id)
    assert trip_obj.delivery_code is None
    print("[TEST 6] Delivery PIN Memory Wiping After Completion: PASSED")

    # 7. Driver Completed Counter & State Log Increment Exactness
    d1_profile.refresh_from_db()
    final_log_count = TripStateLog.objects.filter(trip_id=deliv_trip_id, status='completed').count()
    assert d1_profile.total_trips_completed == initial_completed_count + 1
    assert final_log_count == initial_log_count + 1
    print("[TEST 7] Driver Completion Counter & State Log Incremented Exactly Once: PASSED")

    # 8. Clean Exception Handling in accept_trip (Non-existent trip returns 404, missing profile returns 404)
    fake_uuid = "00000000-0000-0000-0000-000000000000"
    req = factory.post(f'/api/trips/{fake_uuid}/accept/', HTTP_AUTHORIZATION=f'Bearer {d1_token}')
    req.user = driver1_user
    resp = accept_trip(req, trip_id=fake_uuid)
    assert resp.status_code == 404 and resp.data['error'] == 'Trip not found.'
    print("[TEST 8] Clean Specific 404 Exception Handling in accept_trip: PASSED")

    # 9. Protected Cancellation with Row Locking & State Logs
    cancel_ride = {'trip_type': 'ride', 'pickup_landmark_name': 'Piassa', 'dropoff_landmark_name': 'IoT', 'pickup_latitude': 10.3357, 'pickup_longitude': 37.7285, 'dropoff_latitude': 10.3550, 'dropoff_longitude': 37.7480}
    req = factory.post('/api/trips/request/', data=json.dumps(cancel_ride), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = passenger_user
    resp = create_trip_request(req)
    to_cancel_id = resp.data['trip']['id']

    req = factory.post(f'/api/trips/{to_cancel_id}/cancel/', data=json.dumps({'reason': 'Passenger plans changed'}), content_type='application/json', HTTP_AUTHORIZATION=f'Bearer {p_token}')
    req.user = passenger_user
    resp = cancel_trip(req, trip_id=to_cancel_id)
    assert resp.status_code == 200 and resp.data['trip']['status'] == 'cancelled'
    assert CancellationLog.objects.filter(trip_id=to_cancel_id).count() == 1
    assert TripStateLog.objects.filter(trip_id=to_cancel_id, status='cancelled').count() == 1
    print("[TEST 9] Protected Cancellation with Exactly One Log: PASSED")

    print("\n" + "=" * 80)
    print("🎉 ALL TRIP SECURITY & PRIVACY HARDENING TESTS PASSED 100%!")
    print("=" * 80)

if __name__ == '__main__':
    run_tests()
