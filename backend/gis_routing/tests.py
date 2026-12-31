from io import StringIO

from rest_framework.test import APITestCase
from rest_framework import status
from django.core.management import call_command
from django.test import TestCase
from users.models import User
from gis_routing.models import Landmark, Junction, RoadSegment, RoadClass
from trips.models import Tariff


class SeedDataCommandTests(TestCase):
    def test_loads_packaged_landmarks_without_creating_or_resetting_demo_users(self):
        admin = User.objects.create_superuser(
            username='admin',
            email='admin@example.com',
            password='Existing!Admin-29',
        )

        call_command('seed_data', stdout=StringIO())

        self.assertEqual(Landmark.objects.count(), 158)
        admin.refresh_from_db()
        self.assertTrue(admin.check_password('Existing!Admin-29'))
        self.assertFalse(User.objects.filter(username__in=('passenger', 'driver')).exists())


class GISRoutingTests(APITestCase):

    def setUp(self):
        # Create test tariff
        Tariff.objects.create(
            name='Test Tariff',
            base_fare_etb=20.0,
            delivery_base_fare_etb=25.0,
            per_km_rate_etb=10.0,
            min_fare_etb=30.0,
            is_active=True
        )

        # Create road class
        rc = RoadClass.objects.create(name='primary', base_speed_kmh=40.0)

        # Create junctions & segments
        j1 = Junction.objects.create(junction_id='J1', name='Piassa', latitude=10.3357, longitude=37.7285)
        j2 = Junction.objects.create(junction_id='J2', name='Shewa Ber', latitude=10.3420, longitude=37.7310)

        RoadSegment.objects.create(
            name='Piassa -> Shewa Ber',
            road_class=rc,
            start_junction=j1,
            end_junction=j2,
            distance_meters=850.0,
            surface_type='asphalt',
            condition_index='good',
            speed_limit_kmh=35.0,
            is_bidirectional=True
        )

    def test_dijkstra_routing_fare_estimation(self):
        """Tests Dijkstra shortest path routing and fare calculation."""
        url = '/api/gis/estimate-fare/'
        data = {
            'pickup_latitude': 10.3357,
            'pickup_longitude': 37.7285,
            'dropoff_latitude': 10.3420,
            'dropoff_longitude': 37.7310,
            'is_delivery': False
        }
        response = self.client.post(url, data, format='json')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['routing_method'], 'dijkstra_road_network')
        self.assertGreaterEqual(response.data['fare_etb'], 30.0)

    def test_selected_road_condition_is_reported_and_affects_fare(self):
        request_data = {
            'pickup_latitude': 10.3357,
            'pickup_longitude': 37.7285,
            'dropoff_latitude': 10.3420,
            'dropoff_longitude': 37.7310,
            'is_delivery': False,
        }
        good_response = self.client.post(
            '/api/gis/estimate-fare/',
            request_data,
            format='json',
        )
        segment = RoadSegment.objects.get(name='Piassa -> Shewa Ber')
        segment.condition_index = 'poor'
        segment.save(update_fields=['condition_index'])

        poor_response = self.client.post(
            '/api/gis/estimate-fare/',
            request_data,
            format='json',
        )

        self.assertEqual(good_response.status_code, status.HTTP_200_OK)
        self.assertEqual(poor_response.status_code, status.HTTP_200_OK)
        self.assertEqual(poor_response.data['road_condition'], 'poor')
        self.assertGreater(poor_response.data['fare_etb'], good_response.data['fare_etb'])

    def test_ai_route_optimizer_endpoint(self):
        response = self.client.post(
            '/api/gis/optimize-route/',
            {
                'pickup_latitude': 10.3357,
                'pickup_longitude': 37.7285,
                'dropoff_latitude': 10.3420,
                'dropoff_longitude': 37.7310,
                'is_delivery': False,
                'goal': 'balanced',
            },
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['routing_method'], 'ai_optimized')
        self.assertIn('optimizer', response.data)
        self.assertIn(
            response.data['optimizer']['selected_candidate'],
            ('dijkstra', 'astar'),
        )

    def test_ai_route_optimizer_rejects_invalid_goal(self):
        response = self.client.post(
            '/api/gis/optimize-route/',
            {
                'pickup_latitude': 10.3357,
                'pickup_longitude': 37.7285,
                'dropoff_latitude': 10.3420,
                'dropoff_longitude': 37.7310,
                'is_delivery': False,
                'goal': 'unknown',
            },
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_out_of_bounds_coordinate_validation(self):
        """Tests that coordinates outside Debre Markos bounds are rejected (400 Bad Request)."""
        url = '/api/gis/estimate-fare/'
        data = {
            'pickup_latitude': 0.0,
            'pickup_longitude': 0.0,
            'dropoff_latitude': 10.3420,
            'dropoff_longitude': 37.7310,
            'is_delivery': False
        }
        response = self.client.post(url, data, format='json')
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_astar_dijkstra_comparison_endpoint(self):
        response = self.client.get(
            '/api/gis/algorithm-comparison/'
            '?pickup_lat=10.3357&pickup_lng=37.7285'
            '&dropoff_lat=10.3420&dropoff_lng=37.7310'
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn('dijkstra', response.data)
        self.assertIn('astar', response.data)
        self.assertIn('faster_algorithm', response.data['comparison'])
        self.assertEqual(
            response.data['astar']['distance_km'],
            response.data['dijkstra']['distance_km'],
        )
        self.assertEqual(
            response.data['astar']['duration_minutes'],
            response.data['dijkstra']['duration_minutes'],
        )
