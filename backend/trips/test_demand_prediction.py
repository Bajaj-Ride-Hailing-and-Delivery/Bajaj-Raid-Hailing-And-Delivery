from datetime import datetime, timedelta
from unittest.mock import patch

from django.utils import timezone
from rest_framework.test import APITestCase

from trips.models import Trip
from users.models import User


class DemandPredictionTests(APITestCase):
    def setUp(self):
        self.admin = User.objects.create_superuser(
            username='demand-admin',
            email='demand@example.test',
            password='test-password',
            role='admin',
        )
        self.passenger = User.objects.create_user(
            username='demand-passenger',
            password='test-password',
            role='passenger',
        )
        self.client.force_authenticate(self.admin)

    def _create_trip(
        self,
        created_at,
        latitude=10.3357,
        longitude=37.7285,
        status='requested',
    ):
        trip = Trip.objects.create(
            passenger=self.passenger,
            trip_type='ride',
            status=status,
            pickup_landmark_name='Piassa',
            dropoff_landmark_name='DMU',
            pickup_latitude=latitude,
            pickup_longitude=longitude,
            dropoff_latitude=10.349,
            dropoff_longitude=37.741,
        )
        trip.created_at = created_at
        trip.save(update_fields=['created_at'])

    def test_forecast_averages_matching_weekday_hour_and_spatial_cells(self):
        now = timezone.make_aware(datetime(2026, 12, 31, 15, 30))
        forecast_start = now.replace(minute=0) + timedelta(hours=1)
        for weeks_ago in range(1, 5):
            sample_start = forecast_start - timedelta(weeks=weeks_ago)
            self._create_trip(sample_start + timedelta(minutes=5))
            self._create_trip(
                sample_start + timedelta(minutes=20),
                status='cancelled',
            )

        self._create_trip(forecast_start - timedelta(weeks=5))
        self._create_trip(forecast_start - timedelta(weeks=1) + timedelta(hours=1))

        with patch('trips.views.timezone.now', return_value=now):
            response = self.client.get('/api/trips/admin/demand-prediction/')

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data['method'], 'same_weekday_hour_historical_average')
        self.assertEqual(response.data['history_weeks'], 4)
        self.assertEqual(response.data['history_periods_available'], 4)
        self.assertEqual(response.data['history_periods_with_requests'], 4)
        self.assertEqual(response.data['historical_requests'], 8)
        self.assertEqual(response.data['predicted_total_requests'], 2.0)
        self.assertEqual(len(response.data['hotspots']), 1)
        self.assertEqual(response.data['hotspots'][0]['predicted_requests'], 2.0)

    def test_forecast_returns_empty_hotspots_when_no_history_exists(self):
        now = timezone.make_aware(datetime(2026, 12, 31, 15, 30))

        with patch('trips.views.timezone.now', return_value=now):
            response = self.client.get('/api/trips/admin/demand-prediction/')

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data['predicted_total_requests'], 0.0)
        self.assertEqual(response.data['hotspots'], [])
        self.assertEqual(response.data['history_periods_available'], 0)
        self.assertEqual(response.data['history_periods_with_requests'], 0)
