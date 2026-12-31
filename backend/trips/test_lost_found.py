from django.contrib.auth.models import Group
from rest_framework.test import APITestCase

from trips.models import ActivityAuditLog, LostAndFoundReport, Trip
from users.models import DriverProfile, User


class LostAndFoundTests(APITestCase):
    def setUp(self):
        self.passenger = User.objects.create_user(
            username='lost-passenger',
            password='test-password',
            role='passenger',
        )
        self.other_passenger = User.objects.create_user(
            username='other-passenger',
            password='test-password',
            role='passenger',
        )
        self.driver_user = User.objects.create_user(
            username='lost-driver',
            password='test-password',
            role='driver',
        )
        self.driver = DriverProfile.objects.create(
            user=self.driver_user,
            full_name='Lost Item Driver',
            phone_number='251900000040',
            license_number='lost-license',
            kebele_id_number='lost-kebele',
            vehicle_plate='3-R-40',
        )
        self.trip = Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status='completed',
            pickup_landmark_name='Pickup',
            dropoff_landmark_name='Destination',
            pickup_latitude=10.3,
            pickup_longitude=37.7,
            dropoff_latitude=10.4,
            dropoff_longitude=37.8,
            fare_amount_etb=100,
            passenger_payable_etb=100,
        )

    def test_report_is_linked_to_participant_trip_and_private_from_other_users(self):
        self.client.force_authenticate(self.passenger)

        response = self.client.post(
            '/api/trips/lost-and-found/',
            {
                'trip_id': str(self.trip.id),
                'category': 'phone',
                'description': 'A black phone was left in the vehicle.',
            },
            format='json',
        )

        self.assertEqual(response.status_code, 201)
        report = LostAndFoundReport.objects.get()
        self.assertEqual(report.trip, self.trip)
        self.assertEqual(report.reported_by, self.passenger)
        self.assertNotIn('staff_note', response.data)

        self.client.force_authenticate(self.other_passenger)
        private_list = self.client.get('/api/trips/lost-and-found/')
        self.assertEqual(private_list.status_code, 200)
        self.assertEqual(private_list.data, [])

    def test_non_participant_and_active_trip_cannot_create_report(self):
        self.client.force_authenticate(self.other_passenger)
        not_participant = self.client.post(
            '/api/trips/lost-and-found/',
            {
                'trip_id': str(self.trip.id),
                'category': 'bag',
                'description': 'A bag was left behind.',
            },
            format='json',
        )
        self.assertEqual(not_participant.status_code, 403)

        self.trip.status = 'started'
        self.trip.save(update_fields=['status'])
        self.client.force_authenticate(self.passenger)
        active_trip = self.client.post(
            '/api/trips/lost-and-found/',
            {
                'trip_id': str(self.trip.id),
                'category': 'bag',
                'description': 'A bag was left behind.',
            },
            format='json',
        )
        self.assertEqual(active_trip.status_code, 400)
        self.assertFalse(LostAndFoundReport.objects.exists())

    def test_safety_officer_can_triage_report_and_audit_change(self):
        report = LostAndFoundReport.objects.create(
            trip=self.trip,
            reported_by=self.passenger,
            category='document',
            description='A document folder.',
        )
        admin = User.objects.create_user(
            username='lost-found-safety',
            password='test-password',
            role='admin',
        )
        admin.groups.add(Group.objects.get(name='Safety Officer'))
        self.client.force_authenticate(admin)

        queue = self.client.get('/api/trips/admin/lost-and-found/?status=open')
        self.assertEqual(queue.status_code, 200)
        self.assertEqual(queue.data[0]['report_id'], str(report.id))

        update = self.client.patch(
            f'/api/trips/admin/lost-and-found/{report.id}/',
            {
                'status': 'in_progress',
                'staff_note': 'Support is coordinating a return.',
            },
            format='json',
        )
        self.assertEqual(update.status_code, 200)
        report.refresh_from_db()
        self.assertEqual(report.status, 'in_progress')
        self.assertEqual(report.staff_note, 'Support is coordinating a return.')
        self.assertEqual(ActivityAuditLog.objects.get().action, 'lost_found.updated')

    def test_invalid_trip_identifier_is_a_client_error(self):
        self.client.force_authenticate(self.passenger)

        response = self.client.post(
            '/api/trips/lost-and-found/',
            {
                'trip_id': 'not-a-uuid',
                'category': 'other',
                'description': 'Something was lost.',
            },
            format='json',
        )

        self.assertEqual(response.status_code, 400)
