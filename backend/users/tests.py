from django.test import TestCase
from rest_framework.test import APITestCase
from rest_framework import status
from users.models import User, DriverProfile, DriverDocument

class UserAuthSecurityTests(APITestCase):

    def test_passenger_registration_success(self):
        """Tests successful passenger registration."""
        url = '/api/auth/register/'
        data = {
            'username': '+251911000111',
            'phone_number': '+251911000111',
            'password': 'password123',
            'full_name': 'Abebe Bikila',
            'role': 'passenger'
        }
        response = self.client.post(url, data, format='json')
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertIn('tokens', response.data)
        self.assertEqual(User.objects.filter(username='+251911000111').count(), 1)

    def test_admin_self_registration_rejected(self):
        """Tests that public self-registration as admin is blocked (400 Bad Request)."""
        url = '/api/auth/register/'
        data = {
            'username': '+251999000111',
            'phone_number': '+251999000111',
            'password': 'password123',
            'full_name': 'Hacker Admin',
            'role': 'admin'
        }
        response = self.client.post(url, data, format='json')
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_pending_driver_operational_access_blocked(self):
        """Tests that pending drivers cannot update location or turn online (403 Forbidden)."""
        # Register driver
        reg_url = '/api/auth/register/'
        d_data = {
            'username': '+251922000111',
            'phone_number': '+251922000111',
            'password': 'password123',
            'full_name': 'Pending Driver',
            'role': 'driver',
            'license_number': 'DL-DM-1122',
            'kebele_id_number': 'K-01-333',
            'vehicle_plate': '3-AM-11223',
            'bajaj_model': 'Bajaj RE 205'
        }
        reg_resp = self.client.post(reg_url, d_data, format='json')
        token = reg_resp.data['tokens']['access']

        # Attempt to update location while status is pending
        self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {token}')
        loc_url = '/api/auth/driver/update-location/'
        loc_resp = self.client.post(loc_url, {'latitude': 10.3357, 'longitude': 37.7285, 'is_online': True}, format='json')
        self.assertEqual(loc_resp.status_code, status.HTTP_403_FORBIDDEN)
