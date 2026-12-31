import math
from datetime import timedelta
from decimal import Decimal
from unittest.mock import patch

from django.test import SimpleTestCase
from rest_framework.test import APITestCase
from rest_framework import status
from django.utils import timezone
from users.models import User, DriverProfile
from gis_routing.models import Junction, RoadSegment, RoadClass
from trips.models import (
    CancellationLog,
    ChatMessage,
    Rating,
    Tariff,
    Trip,
    TripStateLog,
)
from trips.serializers import TripSerializer
from gis_routing.routing_engine import DijkstraRouter


class TariffPrecisionTests(SimpleTestCase):

    def test_bid_validation_uses_decimal_arithmetic(self):
        tariff = Tariff(min_fare_etb=Decimal('30.00'))

        result = tariff.validate_bid(Decimal('60.00'), Decimal('40.00'))

        self.assertTrue(result['valid'])
        self.assertEqual(result['max_allowed'], 60.0)

    def test_bid_validation_rejects_nonpositive_calculated_fare(self):
        tariff = Tariff(min_fare_etb=Decimal('30.00'))

        result = tariff.validate_bid(Decimal('30.00'), Decimal('0.00'))

        self.assertFalse(result['valid'])
        self.assertIn('greater than zero', result['errors'][0])

    def test_unknown_road_condition_does_not_apply_known_road_surcharge(self):
        tariff = Tariff(
            base_fare_etb=Decimal('40.00'),
            min_fare_etb=Decimal('0.00'),
            good_road_adjustment_etb=Decimal('8.00'),
        )

        unknown_fare, _ = tariff.calculate_fare(0, road_condition='unknown')
        good_fare, _ = tariff.calculate_fare(0, road_condition='good')

        self.assertEqual(unknown_fare, Decimal('40.00'))
        self.assertEqual(good_fare, Decimal('48.00'))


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

    def test_trip_history_requires_authentication(self):
        response = self.client.get('/api/trips/history/')

        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_admin_kpi_counts_only_recent_driver_heartbeats_as_online(self):
        self.driver1_profile.is_online = True
        self.driver1_profile.last_seen_at = timezone.now()
        self.driver1_profile.save(update_fields=['is_online', 'last_seen_at'])
        self.driver2_profile.is_online = True
        self.driver2_profile.last_seen_at = timezone.now() - timedelta(minutes=6)
        self.driver2_profile.save(update_fields=['is_online', 'last_seen_at'])

        self.client.force_authenticate(user=self.admin_user)
        response = self.client.get('/api/trips/admin/kpi-overview/')

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['online_bajajs'], 1)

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
            package_note='Handle carefully', delivery_code='9876'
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
        self.assertEqual(matched_item['passenger_phone'], '')
        self.assertEqual(matched_item['package_note'], 'Handle carefully')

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
        self.assertEqual(matched_item['passenger_phone'], self.passenger_a.phone_number)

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


class TripFeatureApiTests(APITestCase):
    def setUp(self):
        self.passenger = User.objects.create_user(
            username='+251911600600',
            phone_number='+251911600600',
            password='password123',
            role='passenger',
            full_name='Trip Passenger',
        )
        self.driver_user = User.objects.create_user(
            username='+251922600600',
            phone_number='+251922600600',
            password='password123',
            role='driver',
            full_name='Trip Driver',
        )
        self.driver = DriverProfile.objects.create(
            user=self.driver_user,
            full_name='Trip Driver',
            phone_number='+251922600600',
            license_number='DL-600',
            kebele_id_number='K-600',
            vehicle_plate='3-600',
            status='approved',
        )
        Tariff.objects.create(
            name='Feature Tariff',
            base_fare_etb=20,
            per_km_rate_etb=10,
            per_minute_rate_etb=2,
            min_fare_etb=30,
            is_active=True,
        )

    def test_trip_details_is_available_to_trip_participants_only(self):
        trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='delivery',
            status='accepted',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
            recipient_name='Recipient',
            recipient_phone='+251911000000',
            delivery_code='1234',
        )
        self.client.force_authenticate(self.passenger)
        response = self.client.get(f'/api/trips/{trip.id}/')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['passenger_phone'], self.passenger.phone_number)
        self.assertEqual(response.data['driver_firebase_uid'], self.driver_user.firebase_uid)
        self.assertEqual(response.data['delivery_code'], '1234')

        unrelated = User.objects.create_user(
            username='+251911600601',
            phone_number='+251911600601',
            password='password123',
            role='passenger',
        )
        self.client.force_authenticate(unrelated)
        response = self.client.get(f'/api/trips/{trip.id}/')
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_receipt_reports_wallet_credit_and_passenger_amount_due(self):
        trip = Trip.objects.create(
            passenger=self.passenger,
            trip_type='ride',
            status='completed',
            fare_amount_etb=50,
            wallet_credit_applied_etb=10,
            passenger_payable_etb=40,
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
        )
        self.client.force_authenticate(self.passenger)
        response = self.client.get(f'/api/trips/{trip.id}/receipt/')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        breakdown = response.data['itemized_fare_breakdown']
        self.assertEqual(breakdown['total_calculated_fare_etb'], 50)
        self.assertEqual(breakdown['wallet_credit_applied_etb'], 10)
        self.assertEqual(breakdown['passenger_payable_etb'], 40)

    def test_trip_chat_is_readable_after_completion_but_cannot_send_new_messages(self):
        trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status='completed',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
        )
        self.client.force_authenticate(self.passenger)

        response = self.client.post(
            f'/api/trips/{trip.id}/chat/',
            {'message': 'New message after trip'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        response = self.client.get(f'/api/trips/{trip.id}/chat/')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data, [])

    def test_completing_a_trip_deletes_chat_history(self):
        trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status='started',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
        )
        ChatMessage.objects.create(
            trip=trip,
            sender=self.passenger,
            message='Please wait at the pickup point.',
        )
        self.client.force_authenticate(self.driver_user)
        response = self.client.post(
            f'/api/trips/{trip.id}/status/',
            {'status': 'completed'},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(ChatMessage.objects.filter(trip=trip).exists())
        self.client.force_authenticate(self.passenger)
        response = self.client.get(f'/api/trips/{trip.id}/chat/')
        self.assertEqual(response.data, [])

    @patch('trips.views.fcm_service.send_to_user')
    def test_chat_messages_notify_the_other_trip_participant(self, send_notification):
        trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status='started',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
        )
        send_notification.reset_mock()

        self.client.force_authenticate(self.passenger)
        response = self.client.post(
            f'/api/trips/{trip.id}/chat/',
            {'message': 'Passenger private message'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(send_notification.call_args.kwargs['user'], self.driver_user)
        notification_data = send_notification.call_args.kwargs['data']
        self.assertEqual(notification_data['type'], 'trip_chat_message')
        self.assertEqual(notification_data['trip_id'], str(trip.id))
        self.assertNotIn(
            'Passenger private message',
            send_notification.call_args.kwargs['body'],
        )

        self.client.force_authenticate(self.driver_user)
        response = self.client.post(
            f'/api/trips/{trip.id}/chat/',
            {'message': 'Driver private message'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(send_notification.call_count, 2)
        self.assertEqual(
            send_notification.call_args.kwargs['user'],
            self.passenger,
        )

    def test_payment_confirmation_requires_completed_owned_trip_and_selected_method(self):
        trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status='accepted',
            payment_method='cash',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
        )
        self.client.force_authenticate(self.passenger)
        url = f'/api/trips/{trip.id}/payment/'
        response = self.client.post(url, {'payment_method': 'cash'}, format='json')
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

        trip.status = 'completed'
        trip.save(update_fields=['status'])
        response = self.client.post(
            url,
            {'payment_method': 'telebirr'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        response = self.client.post(url, {'payment_method': 'cash'}, format='json')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        trip.refresh_from_db()
        self.assertEqual(trip.payment_status, 'paid')

    def test_actual_fare_change_requires_passenger_approval_before_payment(self):
        trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status='started',
            fare_estimate_etb=50,
            fare_amount_etb=50,
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
        )
        self.client.force_authenticate(self.driver_user)
        response = self.client.post(
            f'/api/trips/{trip.id}/recalculate-fare/',
            {
                'actual_distance_km': 5,
                'actual_duration_minutes': 20,
            },
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data['adjustment_pending_confirmation'])
        trip.refresh_from_db()
        self.assertEqual(trip.fare_amount_etb, 50)
        self.assertEqual(trip.fare_adjustment_status, 'pending')
        self.assertGreater(trip.proposed_fare_amount_etb, trip.fare_amount_etb)
        self.driver.process_trip_completion(trip.fare_amount_etb)
        original_wallet_balance = self.driver.wallet_balance_etb
        original_commission = self.driver.total_commission_paid_etb

        trip.status = 'completed'
        trip.save(update_fields=['status'])
        self.client.force_authenticate(self.passenger)
        response = self.client.post(
            f'/api/trips/{trip.id}/payment/',
            {'payment_method': 'cash'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        response = self.client.post(
            f'/api/trips/{trip.id}/fare-adjustment/',
            {'action': 'accept'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        trip.refresh_from_db()
        self.assertEqual(trip.fare_adjustment_status, 'accepted')
        self.assertGreater(trip.fare_amount_etb, 50)
        self.driver.refresh_from_db()
        fare_delta = trip.fare_amount_etb - 50
        commission_delta = (fare_delta * Decimal('0.10')).quantize(Decimal('0.01'))
        self.assertEqual(
            self.driver.wallet_balance_etb,
            round(original_wallet_balance + fare_delta - commission_delta, 2),
        )
        self.assertEqual(
            self.driver.total_commission_paid_etb,
            round(original_commission + commission_delta, 2),
        )

        response = self.client.post(
            f'/api/trips/{trip.id}/payment/',
            {'payment_method': 'cash'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_rejecting_actual_fare_adjustment_keeps_original_fare(self):
        trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status='started',
            fare_estimate_etb=50,
            fare_amount_etb=50,
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
        )
        self.client.force_authenticate(self.driver_user)
        response = self.client.post(
            f'/api/trips/{trip.id}/recalculate-fare/',
            {
                'actual_distance_km': 5,
                'actual_duration_minutes': 20,
            },
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        trip.status = 'completed'
        trip.save(update_fields=['status'])
        self.client.force_authenticate(self.passenger)
        response = self.client.post(
            f'/api/trips/{trip.id}/fare-adjustment/',
            {'action': 'reject'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        trip.refresh_from_db()
        self.assertEqual(trip.fare_adjustment_status, 'rejected')
        self.assertEqual(trip.fare_amount_etb, 50)

    def test_trip_request_validates_and_persists_passenger_bid(self):
        self.client.force_authenticate(self.passenger)
        self.passenger.wallet_balance_etb = Decimal('15.00')
        self.passenger.save(update_fields=['wallet_balance_etb'])
        request_data = {
            'trip_type': 'ride',
            'pickup_landmark_name': 'Piassa',
            'dropoff_landmark_name': 'DMU',
            'pickup_latitude': 10.3357,
            'pickup_longitude': 37.7285,
            'dropoff_latitude': 10.349,
            'dropoff_longitude': 37.741,
        }
        response = self.client.post(
            '/api/trips/request/',
            {**request_data, 'bid_amount_etb': 0},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

        fare = DijkstraRouter().calculate_route_and_fare(
            request_data['pickup_latitude'],
            request_data['pickup_longitude'],
            request_data['dropoff_latitude'],
            request_data['dropoff_longitude'],
            is_delivery=False,
        )['fare_etb']
        tariff = Tariff.objects.get(is_active=True)
        bid = max(
            tariff.min_fare_etb,
            math.floor(fare * Decimal('1.5') / Decimal('5')) * 5,
        )
        response = self.client.post(
            '/api/trips/request/',
            {**request_data, 'bid_amount_etb': bid},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        trip = Trip.objects.get(id=response.data['trip']['id'])
        self.assertEqual(trip.bid_amount_etb, bid)
        self.assertEqual(trip.fare_amount_etb, bid)
        self.assertEqual(trip.wallet_credit_applied_etb, 15)
        self.assertEqual(trip.passenger_payable_etb, bid - 15)
        self.passenger.refresh_from_db()
        self.assertEqual(self.passenger.wallet_balance_etb, Decimal('0.00'))
        self.assertEqual(
            self.passenger.wallet_transactions.get().amount_etb,
            Decimal('-15.00'),
        )

        response = self.client.post(
            f'/api/trips/{trip.id}/cancel/',
            {'reason': 'Passenger changed plans'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.passenger.refresh_from_db()
        trip.refresh_from_db()
        self.assertEqual(self.passenger.wallet_balance_etb, Decimal('15.00'))
        self.assertEqual(trip.wallet_credit_applied_etb, 0)
        self.assertEqual(trip.passenger_payable_etb, 0)

    def test_delivery_request_persists_package_note_for_driver(self):
        self.client.force_authenticate(self.passenger)
        response = self.client.post(
            '/api/trips/request/',
            {
                'trip_type': 'delivery',
                'pickup_landmark_name': 'Piassa',
                'dropoff_landmark_name': 'DMU',
                'pickup_latitude': 10.3357,
                'pickup_longitude': 37.7285,
                'dropoff_latitude': 10.349,
                'dropoff_longitude': 37.741,
                'package_note': 'Handle carefully',
                'recipient_phone': '+251911000000',
            },
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        trip = Trip.objects.get(id=response.data['trip']['id'])
        self.assertEqual(trip.package_note, 'Handle carefully')
        self.assertEqual(response.data['trip']['package_note'], 'Handle carefully')

    def test_filtered_history_and_chat(self):
        trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status='started',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
        )

        self.client.force_authenticate(self.passenger)
        response = self.client.get('/api/trips/history/filtered/?trip_type=ride&status=started')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['count'], 1)

        self.driver.average_rating = 3.5
        self.driver.save(update_fields=['average_rating'])
        response = self.client.get(
            '/api/trips/history/filtered/?min_driver_rating=4'
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['count'], 0)
        response = self.client.get(
            '/api/trips/history/filtered/?min_driver_rating=invalid'
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

        response = self.client.post(f'/api/trips/{trip.id}/chat/', {
            'message': "I'm outside.",
        }, format='json')
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        response = self.client.get(f'/api/trips/{trip.id}/chat/')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertTrue(response.data[0]['is_mine'])

    def test_filtered_history_rejects_invalid_ranges(self):
        self.client.force_authenticate(self.passenger)

        invalid_filters = (
            'start_date=not-a-date',
            'start_date=2026-02-02&end_date=2026-02-01',
            'min_fare=not-a-number',
            'min_fare=20&max_fare=10',
        )
        for filters in invalid_filters:
            with self.subTest(filters=filters):
                response = self.client.get(
                    f'/api/trips/history/filtered/?{filters}'
                )
                self.assertEqual(
                    response.status_code,
                    status.HTTP_400_BAD_REQUEST,
                )

    def test_scheduled_trip_creation_and_dispatch(self):
        from django.core.management import call_command
        from django.utils import timezone
        from datetime import timedelta

        self.client.force_authenticate(self.passenger)
        request_data = {
            'trip_type': 'ride',
            'pickup_landmark_name': 'Piassa',
            'dropoff_landmark_name': 'DMU',
            'pickup_latitude': 10.3357,
            'pickup_longitude': 37.7285,
            'dropoff_latitude': 10.349,
            'dropoff_longitude': 37.741,
            'scheduled_for': (timezone.now() + timedelta(minutes=10)).isoformat(),
            'payment_method': 'telebirr',
        }
        response = self.client.post(
            '/api/trips/request/',
            {**request_data, 'insurance_opted': True},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

        response = self.client.post(
            '/api/trips/request/',
            request_data,
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        trip = Trip.objects.get(id=response.data['trip']['id'])
        self.assertTrue(trip.is_scheduled)
        self.assertFalse(trip.insurance_opted)
        self.assertEqual(trip.insurance_fee_etb, 5.0)

        self.client.force_authenticate(self.driver_user)
        available_before_dispatch = self.client.get('/api/trips/available/')
        self.assertEqual(available_before_dispatch.status_code, status.HTTP_200_OK)
        self.assertNotIn(
            str(trip.id),
            [item['id'] for item in available_before_dispatch.data],
        )

        overdue_trip = Trip.objects.create(
            passenger=self.passenger,
            trip_type='ride',
            status='requested',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Missed Dispatch',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
            scheduled_for=timezone.now() - timedelta(minutes=5),
            is_scheduled=True,
        )
        later_trip = Trip.objects.create(
            passenger=self.passenger,
            trip_type='ride',
            status='requested',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='Later Ride',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
            scheduled_for=timezone.now() + timedelta(minutes=20),
            is_scheduled=True,
        )

        call_command('dispatch_scheduled_trips')
        trip.refresh_from_db()
        overdue_trip.refresh_from_db()
        later_trip.refresh_from_db()
        self.assertFalse(trip.is_scheduled)
        self.assertFalse(overdue_trip.is_scheduled)
        self.assertTrue(later_trip.is_scheduled)
        available_after_dispatch = self.client.get('/api/trips/available/')
        self.assertIn(
            str(trip.id),
            [item['id'] for item in available_after_dispatch.data],
        )

    @patch(
        'trips.management.commands.dispatch_scheduled_trips.'
        'fcm_service.send_to_user',
    )
    def test_scheduled_trip_notice_targets_nearby_drivers_once(
        self,
        send_notification,
    ):
        from django.core.management import call_command

        send_notification.return_value = {'success': 1, 'failure': 0}
        nearby_user = User.objects.create_user(
            username='+251922601001',
            phone_number='+251922601001',
            password='password123',
            role='driver',
        )
        DriverProfile.objects.create(
            user=nearby_user,
            full_name='Nearby Driver',
            phone_number=nearby_user.phone_number,
            license_number='DL-1001',
            kebele_id_number='K-1001',
            vehicle_plate='3-1001',
            status='approved',
            is_online=True,
            current_latitude=10.34,
            current_longitude=37.73,
        )
        far_user = User.objects.create_user(
            username='+251922601002',
            phone_number='+251922601002',
            password='password123',
            role='driver',
        )
        DriverProfile.objects.create(
            user=far_user,
            full_name='Far Driver',
            phone_number=far_user.phone_number,
            license_number='DL-1002',
            kebele_id_number='K-1002',
            vehicle_plate='3-1002',
            status='approved',
            is_online=True,
            current_latitude=10.7,
            current_longitude=37.73,
        )
        trip = Trip.objects.create(
            passenger=self.passenger,
            trip_type='ride',
            status='requested',
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=10.3357,
            pickup_longitude=37.7285,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
            scheduled_for=timezone.now() + timedelta(minutes=25),
            is_scheduled=True,
        )

        call_command('dispatch_scheduled_trips')
        trip.refresh_from_db()
        self.assertTrue(trip.is_scheduled)
        self.assertIsNotNone(trip.scheduled_driver_notified_at)
        self.assertEqual(send_notification.call_count, 1)
        self.assertEqual(
            send_notification.call_args.kwargs['user'],
            nearby_user,
        )

        call_command('dispatch_scheduled_trips')
        self.assertEqual(send_notification.call_count, 1)

    def test_cancellation_blocks_after_three_and_flags_admin_review_at_five(self):
        self.client.force_authenticate(self.passenger)
        response = None
        for index in range(5):
            if index >= 3:
                self.passenger.refresh_from_db()
                self.passenger.block_until = timezone.now() - timedelta(seconds=1)
                self.passenger.save(update_fields=['block_until'])
            trip = Trip.objects.create(
                passenger=self.passenger,
                trip_type='ride',
                status='requested',
                pickup_landmark_name='Piassa',
                dropoff_landmark_name=f'Destination {index}',
                pickup_latitude=10.3357,
                pickup_longitude=37.7285,
                dropoff_latitude=10.349,
                dropoff_longitude=37.741,
            )
            response = self.client.post(
                f'/api/trips/{trip.id}/cancel/',
                {'reason': 'Passenger changed plans'},
                format='json',
            )
            self.assertEqual(response.status_code, status.HTTP_200_OK)
            self.assertEqual(trip.__class__.objects.get(id=trip.id).cancelled_by, 'passenger')
            if index == 2:
                self.passenger.refresh_from_db()
                self.assertTrue(self.passenger.is_temporarily_blocked)
                self.assertGreater(
                    self.passenger.block_until,
                    timezone.now() + timedelta(minutes=59),
                )
                blocked_trip = Trip.objects.create(
                    passenger=self.passenger,
                    trip_type='ride',
                    status='requested',
                    pickup_landmark_name='Piassa',
                    dropoff_landmark_name='Blocked cancellation',
                    pickup_latitude=10.3357,
                    pickup_longitude=37.7285,
                    dropoff_latitude=10.349,
                    dropoff_longitude=37.741,
                )
                blocked_response = self.client.post(
                    f'/api/trips/{blocked_trip.id}/cancel/',
                    {'reason': 'Still within the block'},
                    format='json',
                )
                self.assertEqual(
                    blocked_response.status_code,
                    status.HTTP_403_FORBIDDEN,
                )
                blocked_trip.refresh_from_db()
                self.assertEqual(blocked_trip.status, 'requested')
        self.passenger.refresh_from_db()
        self.assertEqual(self.passenger.cancellation_count_24h, 5)
        self.assertTrue(self.passenger.is_temporarily_blocked)
        self.assertTrue(self.passenger.cancellation_review_required)
        self.assertTrue(response.data['admin_review_required'])
        self.assertIn('5 cancellations in 7 days', response.data['warning'])

    def test_admin_can_review_and_clear_cancellation_flag(self):
        self.passenger.cancellation_review_required = True
        self.passenger.save(update_fields=['cancellation_review_required'])

        self.client.force_authenticate(self.passenger)
        response = self.client.get('/api/trips/admin/cancellation-reviews/')
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

        admin = User.objects.create_user(
            username='review-admin',
            password='password123',
            role='admin',
            is_staff=True,
        )
        self.client.force_authenticate(admin)
        response = self.client.get('/api/trips/admin/cancellation-reviews/')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['count'], 1)

        response = self.client.post(
            f'/api/trips/admin/cancellation-reviews/{self.passenger.id}/resolve/',
            {'action': 'clear', 'note': 'Reviewed with the passenger.'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.passenger.refresh_from_db()
        self.assertFalse(self.passenger.cancellation_review_required)
        self.assertEqual(self.passenger.cancellation_reviewed_by, admin)
