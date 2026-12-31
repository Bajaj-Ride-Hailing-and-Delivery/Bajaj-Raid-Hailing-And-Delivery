from datetime import timedelta

from django.utils import timezone
from rest_framework import status
from rest_framework.test import APITestCase

from trips.models import CarpoolMatch, Trip
from trips.views import _create_carpool_match, _expire_pending_carpool_matches
from users.models import DriverProfile, User


class CarpoolMatchingTests(APITestCase):
    def setUp(self):
        self.passenger_a = User.objects.create_user(
            username='carpool-passenger-a',
            password='test-password',
            role='passenger',
            full_name='Passenger A',
        )
        self.passenger_b = User.objects.create_user(
            username='carpool-passenger-b',
            password='test-password',
            role='passenger',
            full_name='Passenger B',
        )
        self.driver_user = User.objects.create_user(
            username='carpool-driver',
            password='test-password',
            role='driver',
            full_name='Carpool Driver',
        )
        self.driver = DriverProfile.objects.create(
            user=self.driver_user,
            full_name='Carpool Driver',
            phone_number='',
            license_number='CARPOOL-DL',
            kebele_id_number='CARPOOL-ID',
            vehicle_plate='3-A-99999',
            status='approved',
        )

    def _trip(self, passenger, *, pickup_latitude=10.3357, scheduled_for=None):
        return Trip.objects.create(
            passenger=passenger,
            trip_type='ride',
            status='requested',
            carpool_opt_in=True,
            pickup_landmark_name='Pickup',
            dropoff_landmark_name='Dropoff',
            pickup_latitude=pickup_latitude,
            pickup_longitude=37.7285,
            dropoff_latitude=10.3420,
            dropoff_longitude=37.7310,
            scheduled_for=scheduled_for,
            is_scheduled=scheduled_for is not None,
            fare_amount_etb=100,
        )

    def _match(self, pickup_latitude=10.3407, scheduled_offset=0):
        scheduled_for = (
            timezone.now() + timedelta(minutes=scheduled_offset)
            if scheduled_offset
            else None
        )
        first = self._trip(self.passenger_a, scheduled_for=scheduled_for)
        second = self._trip(
            self.passenger_b,
            pickup_latitude=pickup_latitude,
            scheduled_for=scheduled_for,
        )
        with self.subTest(match='create'):
            match = _create_carpool_match(second)
        return first, second, match

    def test_matches_nearby_opted_in_rides(self):
        first, second, match = self._match()

        self.assertIsNotNone(match)
        self.assertEqual(match.status, 'passenger_pending')
        self.assertEqual({match.trip_a_id, match.trip_b_id}, {first.id, second.id})

    def test_does_not_match_pickups_more_than_one_kilometer_apart(self):
        _, _, match = self._match(pickup_latitude=10.3450)

        self.assertIsNone(match)

    def test_does_not_match_scheduled_pickups_more_than_fifteen_minutes_apart(self):
        first = self._trip(
            self.passenger_a,
            scheduled_for=timezone.now() + timedelta(minutes=20),
        )
        second = self._trip(
            self.passenger_b,
            scheduled_for=timezone.now() + timedelta(minutes=35, seconds=1),
        )
        with self.subTest(match='create'):
            match = _create_carpool_match(second)

        self.assertIsNone(match)
        first.refresh_from_db()
        self.assertIsNone(first.driver_id)

    def test_both_passengers_must_accept_before_driver_can_see_shared_request(self):
        _, _, match = self._match()
        self.assertIsNotNone(match)
        self.client.force_authenticate(self.passenger_a)

        first_response = self.client.post(
            f'/api/trips/carpool/{match.id}/response/',
            {'accept': True},
            format='json',
        )
        self.assertEqual(first_response.status_code, status.HTTP_200_OK)
        self.assertEqual(first_response.data['status'], 'passenger_pending')

        self.client.force_authenticate(self.passenger_b)
        second_response = self.client.post(
            f'/api/trips/carpool/{match.id}/response/',
            {'accept': True},
            format='json',
        )
        self.assertEqual(second_response.status_code, status.HTTP_200_OK)
        self.assertEqual(second_response.data['status'], 'driver_pending')

        self.client.force_authenticate(self.driver_user)
        partner_accept = self.client.post(
            f'/api/trips/{match.trip_b_id}/accept/',
            {},
            format='json',
        )
        self.assertEqual(partner_accept.status_code, status.HTTP_409_CONFLICT)
        feed = self.client.get('/api/trips/available/')
        self.assertEqual(feed.status_code, status.HTTP_200_OK)
        feed_ids = {item['id'] for item in feed.data}
        self.assertIn(str(match.trip_a_id), feed_ids)
        self.assertNotIn(str(match.trip_b_id), feed_ids)

    def test_driver_acceptance_and_trip_status_are_synchronized(self):
        first, second, match = self._match()
        now = timezone.now()
        match.passenger_a_accepted_at = now
        match.passenger_b_accepted_at = now
        match.status = 'driver_pending'
        match.save()
        self.client.force_authenticate(self.driver_user)

        accepted = self.client.post(
            f'/api/trips/{match.trip_a_id}/accept/',
            {},
            format='json',
        )
        self.assertEqual(accepted.status_code, status.HTTP_200_OK)
        first.refresh_from_db()
        second.refresh_from_db()
        self.assertEqual(first.driver_id, self.driver.id)
        self.assertEqual(second.driver_id, self.driver.id)

        for new_status in ('arrived', 'started', 'completed'):
            updated = self.client.post(
                f'/api/trips/{match.trip_a_id}/status/',
                {'status': new_status},
                format='json',
            )
            self.assertEqual(updated.status_code, status.HTTP_200_OK)
            first.refresh_from_db()
            second.refresh_from_db()
            self.assertEqual(first.status, new_status)
            self.assertEqual(second.status, new_status)

        self.driver.refresh_from_db()
        self.assertEqual(self.driver.total_trips_completed, 2)

    def test_declined_match_does_not_share_partner_route(self):
        first, _, match = self._match()
        self.client.force_authenticate(self.passenger_a)
        response = self.client.post(
            f'/api/trips/carpool/{match.id}/response/',
            {'accept': False},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['status'], 'declined')
        self.assertNotIn('partner_trip', response.data)
        trip_details = self.client.get(f'/api/trips/{first.id}/')
        self.assertEqual(trip_details.status_code, status.HTTP_200_OK)
        self.assertIsNone(trip_details.data['carpool_match']['partner_trip'])

    def test_unanswered_consent_expires_after_five_minutes(self):
        _, _, match = self._match()
        CarpoolMatch.objects.filter(id=match.id).update(
            created_at=timezone.now() - timedelta(minutes=6),
        )

        self.assertEqual(_expire_pending_carpool_matches(), 1)
        match.refresh_from_db()
        self.assertEqual(match.status, 'expired')

    def test_scheduled_dispatch_expires_stale_carpool_proposals(self):
        from django.core.management import call_command

        _, _, match = self._match(scheduled_offset=20)
        CarpoolMatch.objects.filter(id=match.id).update(
            created_at=timezone.now() - timedelta(minutes=6),
        )

        call_command('dispatch_scheduled_trips')

        match.refresh_from_db()
        self.assertEqual(match.status, 'expired')

    def test_cancelling_confirmed_match_releases_the_other_trip(self):
        first, second, match = self._match()
        now = timezone.now()
        match.passenger_a_accepted_at = now
        match.passenger_b_accepted_at = now
        match.status = 'driver_pending'
        match.save()
        self.client.force_authenticate(self.driver_user)
        accepted = self.client.post(
            f'/api/trips/{match.trip_a_id}/accept/',
            {},
            format='json',
        )
        self.assertEqual(accepted.status_code, status.HTTP_200_OK)

        cancelled_trip = match.trip_a
        self.client.force_authenticate(cancelled_trip.passenger)
        response = self.client.post(
            f'/api/trips/{cancelled_trip.id}/cancel/',
            {'reason': 'Passenger changed plans'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        cancelled_trip.refresh_from_db()
        remaining_trip = second if cancelled_trip.id == first.id else first
        remaining_trip.refresh_from_db()
        match.refresh_from_db()
        self.assertEqual(cancelled_trip.status, 'cancelled')
        self.assertEqual(remaining_trip.status, 'requested')
        self.assertIsNone(remaining_trip.driver_id)
        self.assertEqual(match.status, 'cancelled')
