import os
from io import StringIO
from django.test import TestCase
from django.core.management import call_command, CommandError
from rest_framework.test import APITestCase
from rest_framework import status
from unittest.mock import patch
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


class FeatureUserApiTests(APITestCase):
    def setUp(self):
        self.passenger = User.objects.create_user(
            username='+251911700700',
            phone_number='+251911700700',
            password='password123',
            role='passenger',
            full_name='Feature Passenger',
        )
        self.passenger.generate_referral_code()
        self.client.force_authenticate(self.passenger)

    def test_login_accepts_registered_email(self):
        admin = User.objects.create_user(
            username='municipal-admin',
            email='admin@debremarkos.gov.et',
            password='secure-admin-password',
            role='admin',
        )
        response = self.client.post('/api/auth/login/', {
            'username': admin.email,
            'password': 'secure-admin-password',
        }, format='json')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['user']['role'], 'admin')

    def test_favorite_location_crud(self):
        response = self.client.post('/api/auth/favorites/', {
            'nickname': 'Home',
            'landmark_name': 'Piassa',
            'latitude': 10.3357,
            'longitude': 37.7285,
        }, format='json')
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        favorite_id = response.data['id']

        response = self.client.get('/api/auth/favorites/')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)

        response = self.client.delete(f'/api/auth/favorites/?id={favorite_id}')
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_referral_status_and_application(self):
        referrer = User.objects.create_user(
            username='+251911700701',
            phone_number='+251911700701',
            password='password123',
            role='passenger',
            full_name='Referrer',
        )
        referrer.generate_referral_code()

        response = self.client.post('/api/auth/referral/apply/', {
            'referral_code': referrer.referral_code,
        }, format='json')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['bonus_received'], 10.0)

    def test_driver_heartbeat_requires_approved_profile(self):
        driver_user = User.objects.create_user(
            username='+251922700700',
            phone_number='+251922700700',
            password='password123',
            role='driver',
        )
        DriverProfile.objects.create(
            user=driver_user,
            full_name='Feature Driver',
            phone_number='+251922700700',
            license_number='DL-700',
            kebele_id_number='K-700',
            vehicle_plate='3-700',
            status='approved',
        )
        self.client.force_authenticate(driver_user)
        response = self.client.post('/api/auth/heartbeat/', {
            'latitude': 10.3357,
            'longitude': 37.7285,
            'is_online': True,
        }, format='json')
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_pending_driver_can_update_registration_profile(self):
        driver_user = User.objects.create_user(
            username='+251922700701',
            phone_number='+251922700701',
            password='password123',
            role='driver',
        )
        profile = DriverProfile.objects.create(
            user=driver_user,
            full_name='Pending Driver',
            phone_number='+251922700701',
            license_number='',
            kebele_id_number='',
            vehicle_plate='',
            status='pending',
        )
        self.client.force_authenticate(driver_user)

        response = self.client.patch('/api/auth/profile/', {
            'driver_profile': {
                'full_name': 'Updated Driver',
                'license_number': 'DL-701',
                'kebele_id_number': 'K-701',
                'vehicle_plate': '3-701',
                'vehicle_model': 'Bajaj RE',
            },
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        profile.refresh_from_db()
        self.assertEqual(profile.full_name, 'Updated Driver')
        self.assertEqual(profile.license_number, 'DL-701')
        self.assertEqual(profile.kebele_id_number, 'K-701')

    @patch('users.views.firebase_auth.verify_id_token')
    def test_firebase_identity_exchange_issues_jwt(self, verify_id_token):
        verify_id_token.return_value = {
            'uid': 'firebase-passenger-123',
            'phone_number': '+251911700702',
            'name': 'Firebase Passenger',
        }
        response = self.client.post('/api/auth/firebase/exchange/', {
            'id_token': 'verified-firebase-token',
            'role': 'passenger',
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn('access', response.data['tokens'])
        self.assertIn('refresh', response.data['tokens'])
        self.assertEqual(
            User.objects.get(firebase_uid='firebase-passenger-123').role,
            'passenger',
        )

    @patch('users.views.firebase_auth.verify_id_token')
    def test_firebase_exchange_cannot_change_existing_role(self, verify_id_token):
        verify_id_token.return_value = {
            'uid': 'firebase-passenger-456',
            'phone_number': '+251911700703',
        }
        self.client.post('/api/auth/firebase/exchange/', {
            'id_token': 'verified-firebase-token',
            'role': 'passenger',
        }, format='json')

        response = self.client.post('/api/auth/firebase/exchange/', {
            'id_token': 'verified-firebase-token',
            'role': 'driver',
        }, format='json')
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)


class InitialAdminCommandTests(TestCase):
    def test_requires_explicit_credentials_and_never_uses_default_password(self):
        with patch.dict(os.environ, {}, clear=True):
            with self.assertRaises(CommandError):
                call_command('create_admin')

    def test_creates_admin_role_and_does_not_print_password(self):
        password = 'T0ugh-Secret!zP52-Delta'
        output = StringIO()
        with patch.dict(os.environ, {
            'DJANGO_ADMIN_USERNAME': 'municipal-admin',
            'DJANGO_ADMIN_EMAIL': 'admin@debremarkos.gov.et',
            'DJANGO_ADMIN_PASSWORD': password,
        }, clear=True):
            call_command('create_admin', stdout=output)

        admin = User.objects.get(username='municipal-admin')
        self.assertTrue(admin.is_superuser)
        self.assertEqual(admin.role, 'admin')
        self.assertTrue(admin.check_password(password))
        self.assertNotIn(password, output.getvalue())

    def test_existing_admin_password_is_not_reset(self):
        admin = User.objects.create_superuser(
            username='municipal-admin',
            email='admin@debremarkos.gov.et',
            password='Old!Secret-29-Delta',
            role='passenger',
        )
        with patch.dict(os.environ, {
            'DJANGO_ADMIN_USERNAME': 'municipal-admin',
            'DJANGO_ADMIN_EMAIL': 'admin@debremarkos.gov.et',
            'DJANGO_ADMIN_PASSWORD': 'New!Secret-73-Omega',
        }, clear=True):
            call_command('create_admin', stdout=StringIO())

        admin.refresh_from_db()
        self.assertEqual(admin.role, 'admin')
        self.assertTrue(admin.check_password('Old!Secret-29-Delta'))


class InactiveDriverCommandTests(TestCase):
    def test_marks_online_driver_without_heartbeat_offline(self):
        driver_user = User.objects.create_user(
            username='driver-with-no-heartbeat',
            password='password123',
            role='driver',
        )
        profile = DriverProfile.objects.create(
            user=driver_user,
            full_name='Driver',
            phone_number='',
            license_number='',
            kebele_id_number='',
            vehicle_plate='',
            is_online=True,
            last_seen_at=None,
        )

        call_command('mark_inactive_drivers_offline', stdout=StringIO())

        profile.refresh_from_db()
        self.assertFalse(profile.is_online)
