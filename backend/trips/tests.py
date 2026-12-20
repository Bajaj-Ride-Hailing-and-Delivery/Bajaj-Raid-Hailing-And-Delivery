from rest_framework.test import APITestCase
from rest_framework import status
from users.models import User, DriverProfile
from gis_routing.models import Junction, RoadSegment, RoadClass
from trips.models import Tariff, Trip, TripStateLog, Rating, CancellationLog
from trips.serializers import TripSerializer

class TripSecurityTests(APITestCase):

    def setUp(self):
        # Create test tariff
        Tariff.objects.create(name='Test Tariff', base_fare_etb=20.0, per_km_rate_etb=10.0, min_fare_etb=30.0, is_active=True)

        # Create Passenger A (Owner)
        self.passenger_a = User.objects.create_user(username='+251911999999', phone_number='+251911999999', password='password123', role='passenger', full_name='Passenger A')

        # Create Passenger B (Unrelated)
        self.passenger_b = User.objects.create_user(username='+251911888888', phone_number='+251911888888', password='password123', role='passenger', full_name='Passenger B')

        # Create Driver 1 (Approved, Assigned)
        self.driver1_user = User.objects.create_user(username='+251922999999', phone_number='+251922999999', password='password123', role='driver', full_name='Driver A')
        self.driver1_profile = DriverProfile.objects.create(user=self.driver1_user, full_name='Driver A', phone_number='+251922999999', license_number='DL-1', kebele_id_number='K-1', vehicle_plate='3-A-1', status='approved')

        # Create Driver 2 (Approved, Unassigned)
        self.driver2_user = User.objects.create_user(username='+251933999999', phone_number='+251933999999', password='password123', role='driver', full_name='Driver B')
        self.driver2_profile = DriverProfile.objects.create(user=self.driver2_user, full_name='Driver B', phone_number='+251933999999', license_number='DL-2', kebele_id_number='K-2', vehicle_plate='3-A-2', status='approved')

        # Create Admin User
        self.admin_user = User.objects.create_superuser(username='admin_test', email='admin@test.com', password='password123', role='admin', full_name='Admin User')

    def test_delivery_privacy_unassigned_driver(self):
        """Tests that an unassigned driver viewing available trip feed cannot see recipient_name, recipient_phone, or delivery_code."""
        target_trip = Trip.objects.create(
            passenger=self.passenger_a,
            trip_type='delivery',
            status='requested',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Shewa Ber',
            pickup_latitude=10.3357, pickup_longitude=37.7285,
            dropoff_latitude=10.3420, dropoff_longitude=37.7310,
            recipient_name='Tigist', recipient_phone='+251944444444',
            delivery_code='9876'
        )
        self.client.force_authenticate(user=self.driver2_user)
        resp = self.client.get('/api/trips/available/')
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

        # Locate exact trip by ID
        matched_item = next((item for item in resp.data if item['id'] == str(target_trip.id)), None)
        self.assertIsNotNone(matched_item, "Created delivery trip should be present in available feed")

        self.assertNotIn('recipient_name', matched_item)
        self.assertNotIn('recipient_phone', matched_item)
        self.assertNotIn('delivery_code', matched_item)

    def test_delivery_privacy_assigned_driver(self):
        """Tests that an assigned driver viewing history cannot see recipient_name, recipient_phone, or delivery_code in trip response representation."""
        target_trip = Trip.objects.create(
            passenger=self.passenger_a,
            driver=self.driver1_profile,
            trip_type='delivery',
            status='started',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Shewa Ber',
            pickup_latitude=10.3357, pickup_longitude=37.7285,
            dropoff_latitude=10.3420, dropoff_longitude=37.7310,
            recipient_name='Tigist', recipient_phone='+251944444444',
            delivery_code='9876'
        )
        self.client.force_authenticate(user=self.driver1_user)
        resp = self.client.get('/api/trips/history/')
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

        # Locate exact trip by ID
        matched_item = next((item for item in resp.data if item['id'] == str(target_trip.id)), None)
        self.assertIsNotNone(matched_item, "Assigned delivery trip should be present in driver history")

        self.assertNotIn('recipient_name', matched_item)
        self.assertNotIn('recipient_phone', matched_item)
        self.assertNotIn('delivery_code', matched_item)

    def test_delivery_privacy_unrelated_passenger(self):
        """Tests that an unrelated passenger cannot access Passenger A's delivery trip through history."""
        target_trip = Trip.objects.create(
            passenger=self.passenger_a,
            trip_type='delivery',
            status='requested',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Shewa Ber',
            pickup_latitude=10.3357, pickup_longitude=37.7285,
            dropoff_latitude=10.3420, dropoff_longitude=37.7310,
            recipient_name='Tigist', recipient_phone='+251944444444',
            delivery_code='9876'
        )
        self.client.force_authenticate(user=self.passenger_b)
        resp = self.client.get('/api/trips/history/')
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

        # Confirm target trip is NOT accessible to Passenger B
        matched_item = next((item for item in resp.data if item['id'] == str(target_trip.id)), None)
        self.assertIsNone(matched_item, "Unrelated passenger must not see another passenger's trip in history")

    def test_delivery_privacy_owner_passenger_active(self):
        """Tests that the owner passenger receives recipient_name, recipient_phone, and delivery_code for an active delivery."""
        target_trip = Trip.objects.create(
            passenger=self.passenger_a,
            trip_type='delivery',
            status='requested',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Shewa Ber',
            pickup_latitude=10.3357, pickup_longitude=37.7285,
            dropoff_latitude=10.3420, dropoff_longitude=37.7310,
            recipient_name='Tigist', recipient_phone='+251944444444',
            delivery_code='9876'
        )
        self.client.force_authenticate(user=self.passenger_a)
        resp = self.client.get('/api/trips/history/')
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

        # Locate exact trip by ID
        matched_item = next((item for item in resp.data if item['id'] == str(target_trip.id)), None)
        self.assertIsNotNone(matched_item, "Owner passenger should find their created trip in history")

        self.assertIn('recipient_name', matched_item)
        self.assertIn('recipient_phone', matched_item)
        self.assertIn('delivery_code', matched_item)
        self.assertEqual(matched_item['delivery_code'], '9876')

    def test_delivery_privacy_completed_trip_never_exposes_pin(self):
        """Tests that completed deliveries NEVER expose delivery_code, even if populated in DB state."""
        target_trip = Trip.objects.create(
            passenger=self.passenger_a,
            driver=self.driver1_profile,
            trip_type='delivery',
            status='completed',
            is_delivery_verified=True,
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Shewa Ber',
            pickup_latitude=10.3357, pickup_longitude=37.7285,
            dropoff_latitude=10.3420, dropoff_longitude=37.7310,
            recipient_name='Tigist', recipient_phone='+251944444444',
            delivery_code='9876'
        )
        # Confirm database record actually contains the PIN before API request
        db_record = Trip.objects.get(id=target_trip.id)
        self.assertEqual(db_record.delivery_code, '9876')

        self.client.force_authenticate(user=self.passenger_a)
        resp = self.client.get('/api/trips/history/')
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

        # Locate exact trip by ID
        matched_item = next((item for item in resp.data if item['id'] == str(target_trip.id)), None)
        self.assertIsNotNone(matched_item)
        self.assertNotIn('delivery_code', matched_item, "Completed delivery representation must never expose delivery_code")

    def test_delivery_privacy_admin_access(self):
        """Tests that an authorized admin receives recipient information, but completed deliveries never expose delivery_code."""
        target_trip = Trip.objects.create(
            passenger=self.passenger_a,
            driver=self.driver1_profile,
            trip_type='delivery',
            status='completed',
            is_delivery_verified=True,
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Shewa Ber',
            pickup_latitude=10.3357, pickup_longitude=37.7285,
            dropoff_latitude=10.3420, dropoff_longitude=37.7310,
            recipient_name='Tigist', recipient_phone='+251944444444',
            delivery_code='9876'
        )
        self.client.force_authenticate(user=self.admin_user)
        resp = self.client.get('/api/trips/admin/trip-logs/')
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

        matched_item = next((item for item in resp.data if item['id'] == str(target_trip.id)), None)
        self.assertIsNotNone(matched_item)
        self.assertIn('recipient_name', matched_item)
        self.assertIn('recipient_phone', matched_item)
        self.assertNotIn('delivery_code', matched_item, "Completed delivery must not expose PIN even to Admin in serialization")

    def test_delivery_otp_brute_force_lockout(self):
        """Tests that 5 failed OTP attempts lock delivery verification with HTTP 429 Too Many Requests."""
        trip = Trip.objects.create(
            passenger=self.passenger_a,
            driver=self.driver1_profile,
            trip_type='delivery',
            status='started',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Shewa Ber',
            pickup_latitude=10.3357, pickup_longitude=37.7285,
            dropoff_latitude=10.3420, dropoff_longitude=37.7310,
            delivery_code='1234'
        )
        self.client.force_authenticate(user=self.driver1_user)
        url = f'/api/trips/{trip.id}/verify-otp/'
        for _ in range(5):
            resp = self.client.post(url, {'delivery_code': '0000'}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

    def test_driver_ownership_security(self):
        """Tests that Driver 2 cannot update Driver 1's assigned trip (403 Forbidden)."""
        trip = Trip.objects.create(
            passenger=self.passenger_a,
            driver=self.driver1_profile,
            trip_type='ride',
            status='accepted',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Shewa Ber',
            pickup_latitude=10.3357, pickup_longitude=37.7285,
            dropoff_latitude=10.3420, dropoff_longitude=37.7310
        )
        self.client.force_authenticate(user=self.driver2_user)
        url = f'/api/trips/{trip.id}/status/'
        resp = self.client.post(url, {'status': 'arrived'}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_403_FORBIDDEN)
