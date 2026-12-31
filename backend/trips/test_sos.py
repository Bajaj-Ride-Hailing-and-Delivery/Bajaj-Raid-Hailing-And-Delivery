from unittest.mock import patch

from django.contrib.auth.models import Group
from rest_framework.test import APITestCase

from trips.models import ActivityAuditLog, EmergencyAlert, Trip
from users.models import DriverProfile, User


class EmergencyAlertTests(APITestCase):
    def setUp(self):
        self.passenger = User.objects.create_user(
            username='sos-passenger',
            password='test-password',
            role='passenger',
        )
        self.driver_user = User.objects.create_user(
            username='sos-driver',
            password='test-password',
            role='driver',
        )
        self.driver = DriverProfile.objects.create(
            user=self.driver_user,
            full_name='SOS Driver',
            phone_number='251900000020',
            license_number='sos-license',
            kebele_id_number='sos-kebele',
            vehicle_plate='3-R-20',
        )
        self.trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status='started',
            pickup_landmark_name='Pickup',
            dropoff_landmark_name='Destination',
            pickup_latitude=10.3,
            pickup_longitude=37.7,
            dropoff_latitude=10.4,
            dropoff_longitude=37.8,
            fare_amount_etb=100,
            passenger_payable_etb=100,
        )

    @patch('trips.views.fcm_service.send_to_user', return_value={'success': 1})
    def test_sos_notifies_trip_partner_and_admin_without_claiming_police_contacted(
        self,
        send_to_user,
    ):
        admin = User.objects.create_user(
            username='sos-admin',
            password='test-password',
            role='admin',
        )
        admin.groups.add(Group.objects.get(name='Safety Officer'))
        self.client.force_authenticate(self.passenger)

        response = self.client.post(
            f'/api/trips/{self.trip.id}/sos/',
            {'latitude': 10.31, 'longitude': 37.71},
            format='json',
        )

        self.assertEqual(response.status_code, 201)
        alert = EmergencyAlert.objects.get()
        self.assertEqual(alert.triggered_by, self.passenger)
        self.assertIn('were not contacted', response.data['message'])
        self.assertEqual(response.data['recipients_notified'], 2)
        notified_users = {
            call.kwargs['user'].id for call in send_to_user.call_args_list
        }
        self.assertEqual(notified_users, {self.driver_user.id, admin.id})
        for call in send_to_user.call_args_list:
            self.assertNotIn('latitude', call.kwargs['data'])
            self.assertNotIn('longitude', call.kwargs['data'])

    def test_sos_rejects_out_of_range_coordinates(self):
        self.client.force_authenticate(self.passenger)

        response = self.client.post(
            f'/api/trips/{self.trip.id}/sos/',
            {'latitude': 120, 'longitude': 37.71},
            format='json',
        )

        self.assertEqual(response.status_code, 400)
        self.assertFalse(EmergencyAlert.objects.exists())

    def test_safety_officer_can_resolve_alert_once(self):
        admin = User.objects.create_user(
            username='safety-admin',
            password='test-password',
            role='admin',
        )
        admin.groups.add(Group.objects.get(name='Safety Officer'))
        alert = EmergencyAlert.objects.create(
            trip=self.trip,
            triggered_by=self.passenger,
            latitude=10.3,
            longitude=37.7,
        )
        self.client.force_authenticate(admin)

        response = self.client.post(
            f'/api/trips/admin/sos-alerts/{alert.id}/resolve/',
            {'resolution_note': 'Contacted participant through the app.'},
            format='json',
        )

        self.assertEqual(response.status_code, 200)
        alert.refresh_from_db()
        self.assertEqual(alert.status, 'resolved')
        self.assertEqual(alert.resolved_by, admin)
        self.assertTrue(alert.resolved_at)
        self.assertEqual(ActivityAuditLog.objects.get().action, 'sos.resolved')

        repeated_response = self.client.post(
            f'/api/trips/admin/sos-alerts/{alert.id}/resolve/',
            {},
            format='json',
        )
        self.assertEqual(repeated_response.status_code, 409)

    def test_unprivileged_admin_cannot_resolve_sos(self):
        admin = User.objects.create_user(
            username='reports-only-admin',
            password='test-password',
            role='admin',
        )
        admin.groups.add(Group.objects.get(name='Reports Viewer'))
        alert = EmergencyAlert.objects.create(
            trip=self.trip,
            triggered_by=self.passenger,
            latitude=10.3,
            longitude=37.7,
        )
        self.client.force_authenticate(admin)

        response = self.client.post(
            f'/api/trips/admin/sos-alerts/{alert.id}/resolve/',
            {},
            format='json',
        )

        self.assertEqual(response.status_code, 403)
        alert.refresh_from_db()
        self.assertEqual(alert.status, 'active')
