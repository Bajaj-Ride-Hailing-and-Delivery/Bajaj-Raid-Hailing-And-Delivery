from django.contrib.auth.models import Group
from rest_framework.test import APITestCase

from trips.models import Rating, Trip
from users.models import DriverProfile, User


class DriverPerformanceTests(APITestCase):
    def setUp(self):
        self.admin = User.objects.create_user(
            username='fleet-admin',
            password='test-password',
            role='admin',
        )
        self.admin.groups.add(Group.objects.get(name='Fleet Manager'))
        self.passenger = User.objects.create_user(
            username='performance-passenger',
            password='test-password',
            role='passenger',
        )
        self.driver_user = User.objects.create_user(
            username='performance-driver',
            password='test-password',
            role='driver',
        )
        self.driver = DriverProfile.objects.create(
            user=self.driver_user,
            full_name='Performance Driver',
            phone_number='251900000030',
            license_number='performance-license',
            kebele_id_number='performance-kebele',
            vehicle_plate='3-R-30',
            status='approved',
            wallet_balance_etb=180,
            total_commission_paid_etb=20,
        )

    def create_trip(self, status):
        return Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status=status,
            pickup_landmark_name='Pickup',
            dropoff_landmark_name='Destination',
            pickup_latitude=10.3,
            pickup_longitude=37.7,
            dropoff_latitude=10.4,
            dropoff_longitude=37.8,
            fare_amount_etb=100,
            passenger_payable_etb=100,
        )

    def test_fleet_manager_can_view_computed_driver_performance_metrics(self):
        first_trip = self.create_trip('completed')
        second_trip = self.create_trip('completed')
        self.create_trip('cancelled')
        Rating.objects.create(
            trip=first_trip,
            passenger=self.passenger,
            driver=self.driver,
            score=5,
        )
        Rating.objects.create(
            trip=second_trip,
            passenger=self.passenger,
            driver=self.driver,
            score=4,
        )
        self.client.force_authenticate(self.admin)

        response = self.client.get('/api/trips/admin/driver-performance/')

        self.assertEqual(response.status_code, 200)
        performance = response.data['drivers'][0]
        self.assertEqual(performance['assigned_trips'], 3)
        self.assertEqual(performance['completed_trips'], 2)
        self.assertEqual(performance['cancelled_trips'], 1)
        self.assertEqual(performance['completion_rate_percent'], 66.7)
        self.assertEqual(performance['average_rating'], 4.5)
        self.assertEqual(performance['wallet_balance_etb'], 180)

    def test_reports_viewer_cannot_view_driver_fleet_performance(self):
        reports_admin = User.objects.create_user(
            username='performance-reports-viewer',
            password='test-password',
            role='admin',
        )
        reports_admin.groups.add(Group.objects.get(name='Reports Viewer'))
        self.client.force_authenticate(reports_admin)

        response = self.client.get('/api/trips/admin/driver-performance/')

        self.assertEqual(response.status_code, 403)
