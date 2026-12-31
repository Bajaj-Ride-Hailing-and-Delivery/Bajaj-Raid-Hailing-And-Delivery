import os
import json
import tempfile
from io import BytesIO, StringIO
from datetime import timedelta
from decimal import Decimal
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase, override_settings
from django.core.management import call_command, CommandError
from django.utils import timezone
from PIL import Image
from rest_framework.test import APITestCase
from rest_framework import status
from unittest.mock import patch
from users.models import (
    DriverDocument,
    DriverProfile,
    User,
    VehicleType,
    WalletTransaction,
)


DRIVER_IMAGE_FIELDS = (
    'profile_photo',
    'kebele_id_front',
    'kebele_id_back',
    'selfie_with_kebele_id',
    'driving_license_front',
    'driving_license_back',
    'vehicle_photo',
    'vehicle_libre_front',
    'vehicle_libre_back',
)


def driver_image_uploads():
    uploads = {}
    for field in DRIVER_IMAGE_FIELDS:
        image_buffer = BytesIO()
        Image.new('RGB', (1, 1), color='blue').save(image_buffer, format='PNG')
        uploads[field] = SimpleUploadedFile(
            f'{field}.png',
            image_buffer.getvalue(),
            content_type='image/png',
        )
    return uploads


class UserAuthSecurityTests(APITestCase):
    def setUp(self):
        self.media_directory = tempfile.TemporaryDirectory()
        self.media_settings = override_settings(MEDIA_ROOT=self.media_directory.name)
        self.media_settings.enable()
        self.addCleanup(self.media_settings.disable)
        self.addCleanup(self.media_directory.cleanup)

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

    def test_jwt_obtain_endpoint_remains_public(self):
        User.objects.create_user(username='token-user', password='password123')

        response = self.client.post(
            '/api/auth/token/obtain/',
            {'username': 'token-user', 'password': 'password123'},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn('access', response.data)

    def test_initial_admin_bootstrap_endpoint_is_not_registered(self):
        response = self.client.post('/api/auth/admin/create-initial/', {}, format='json')

        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)
        self.assertFalse(User.objects.filter(is_superuser=True).exists())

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
        d_data.update(driver_image_uploads())
        reg_resp = self.client.post(reg_url, d_data, format='multipart')
        token = reg_resp.data['tokens']['access']

        # Attempt to update location while status is pending
        self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {token}')
        loc_url = '/api/auth/driver/update-location/'
        loc_resp = self.client.post(loc_url, {'latitude': 10.3357, 'longitude': 37.7285, 'is_online': True}, format='json')
        self.assertEqual(loc_resp.status_code, status.HTTP_403_FORBIDDEN)

    def test_driver_registration_rejects_unsupported_vehicle(self):
        response = self.client.post('/api/auth/register/', {
            'username': 'future-car-driver',
            'phone_number': '+251922000222',
            'password': 'password123',
            'full_name': 'Future Vehicle Driver',
            'role': 'driver',
            'vehicle_type': 'car',
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(
            response.data['code'],
            'vehicle_type_future_unavailable',
        )
        self.assertFalse(User.objects.filter(username='future-car-driver').exists())

    def test_driver_registration_saves_supported_bajaj_type(self):
        response = self.client.post('/api/auth/register/', {
            'username': 'bajaj-driver',
            'phone_number': '+251922000223',
            'password': 'password123',
            'full_name': 'Bajaj Driver',
            'role': 'driver',
            'vehicle_type': 'bajaj',
            'bajaj_model': 'Bajaj RE 4-Stroke',
            'vehicle_color': 'Blue',
            'vehicle_production_year': 2024,
            **driver_image_uploads(),
        }, format='multipart')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(
            response.data['user']['driver_profile']['vehicle_type']['code'],
            'bajaj',
        )
        profile = DriverProfile.objects.get(user__username='bajaj-driver')
        self.assertEqual(profile.bajaj_model, 'Bajaj RE 4-Stroke')
        self.assertEqual(profile.vehicle_color, 'Blue')
        self.assertEqual(profile.vehicle_production_year, 2024)
        self.assertEqual(profile.documents.count(), len(DRIVER_IMAGE_FIELDS))
        self.assertIn('/file/', profile.profile_photo_url)
        self.assertIn('/file/', profile.vehicle_photo_url)

    def test_mobile_driver_registration_can_upload_documents_after_account_creation(self):
        response = self.client.post('/api/auth/register/', {
            'username': 'driver-without-documents',
            'phone_number': '+251922000225',
            'password': 'password123',
            'full_name': 'Driver Without Documents',
            'role': 'driver',
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(User.objects.filter(username='driver-without-documents').exists())
        self.assertEqual(
            DriverProfile.objects.get(user__username='driver-without-documents').documents.count(),
            0,
        )

    def test_web_driver_registration_rejects_partial_document_set(self):
        image_buffer = BytesIO()
        Image.new('RGB', (1, 1), color='blue').save(image_buffer, format='PNG')
        response = self.client.post('/api/auth/register/', {
            'username': 'driver-with-partial-documents',
            'phone_number': '+251922000227',
            'password': 'password123',
            'full_name': 'Driver With Partial Documents',
            'role': 'driver',
            'profile_photo': SimpleUploadedFile(
                'profile.png',
                image_buffer.getvalue(),
                content_type='image/png',
            ),
        }, format='multipart')

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('kebele_id_front', response.data['missing_fields'])
        self.assertFalse(User.objects.filter(username='driver-with-partial-documents').exists())

    def test_web_driver_registration_requires_documents(self):
        response = self.client.post('/api/auth/register/', {
            'username': 'web-driver-without-documents',
            'phone_number': '+251922000228',
            'password': 'password123',
            'full_name': 'Web Driver Without Documents',
            'role': 'driver',
        }, format='multipart')

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('profile_photo', response.data['missing_fields'])
        self.assertFalse(User.objects.filter(username='web-driver-without-documents').exists())

    def test_driver_document_files_require_owner_or_fleet_admin(self):
        registration = {
            'username': 'private-document-driver',
            'phone_number': '+251922000226',
            'password': 'password123',
            'full_name': 'Private Document Driver',
            'role': 'driver',
            **driver_image_uploads(),
        }
        response = self.client.post(
            '/api/auth/register/',
            registration,
            format='multipart',
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        driver = User.objects.get(username='private-document-driver')
        document = DriverDocument.objects.get(
            driver=driver.driver_profile,
            doc_type='kebele_id',
            document_label='front',
        )
        file_url = f'/api/auth/driver/documents/{document.pk}/file/'

        self.client.force_authenticate(user=None)
        self.assertEqual(self.client.get(file_url).status_code, status.HTTP_401_UNAUTHORIZED)

        self.client.force_authenticate(user=driver)
        download = self.client.get(file_url)
        self.assertEqual(download.status_code, status.HTTP_200_OK)
        self.assertEqual(download['Content-Type'], 'image/png')
        self.assertEqual(b''.join(download.streaming_content)[:8], b'\x89PNG\r\n\x1a\n')

        passenger = User.objects.create_user(
            username='unrelated-document-reader',
            password='password123',
            role='passenger',
        )
        self.client.force_authenticate(user=passenger)
        self.assertEqual(self.client.get(file_url).status_code, status.HTTP_403_FORBIDDEN)

    def test_driver_can_register_owned_firebase_document_url(self):
        driver = User.objects.create_user(
            username='firebase-document-driver',
            password='password123',
            phone_number='+251922000224',
            role='driver',
            firebase_uid='firebase-document-owner',
        )
        DriverProfile.objects.create(
            user=driver,
            full_name='Firebase Document Driver',
            phone_number=driver.phone_number,
            license_number='DL-224',
            kebele_id_number='K-224',
            vehicle_plate='3-224',
        )
        self.client.force_authenticate(driver)

        response = self.client.post('/api/auth/driver/documents/upload/', {
            'doc_type': 'kebele_id',
            'document_label': 'front',
            'document_url': (
                'https://firebasestorage.googleapis.com/v0/b/example/o/'
                'firebase-document-owner%2Fdocuments%2Fkebele-front'
                '?alt=media&token=token123'
            ),
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        document = DriverDocument.objects.get(driver=driver.driver_profile)
        self.assertEqual(document.document_label, 'front')
        self.assertEqual(document.document_url, response.data['document_url'])
        self.assertFalse(document.document_file)

    def test_admin_can_add_and_deactivate_future_vehicle_type(self):
        admin = User.objects.create_superuser(
            username='fleet-admin',
            password='password123',
            email='fleet-admin@example.com',
        )
        self.client.force_authenticate(admin)

        created = self.client.post('/api/auth/admin/vehicle-types/', {
            'code': 'van',
            'name': 'Van',
            'is_active': True,
            'is_supported': True,
        }, format='json')

        self.assertEqual(created.status_code, status.HTTP_201_CREATED)
        self.assertFalse(created.data['is_supported'])
        self.assertEqual(
            VehicleType.objects.get(code='van').is_supported,
            False,
        )

        deactivated = self.client.delete(
            '/api/auth/admin/vehicle-types/van/',
        )

        self.assertEqual(deactivated.status_code, status.HTTP_200_OK)
        self.assertFalse(VehicleType.objects.get(code='van').is_active)
        self.assertNotIn(
            'van',
            [item['code'] for item in self.client.get('/api/auth/vehicle-types/').data],
        )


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
        self.passenger.refresh_from_db()
        referrer.refresh_from_db()
        self.assertEqual(self.passenger.wallet_balance_etb, Decimal('10.00'))
        self.assertEqual(referrer.wallet_balance_etb, Decimal('10.00'))
        self.assertEqual(WalletTransaction.objects.count(), 2)

        response = self.client.get('/api/auth/referral/status/')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['wallet_balance_etb'], Decimal('10.00'))
        self.assertEqual(len(response.data['wallet_transactions']), 1)

        response = self.client.post('/api/auth/referral/apply/', {
            'referral_code': referrer.referral_code,
        }, format='json')
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(WalletTransaction.objects.count(), 2)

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

    def test_nearby_drivers_only_returns_approved_recent_online_locations(self):
        passenger = User.objects.create_user(
            username='nearby-passenger',
            password='password123',
            role='passenger',
        )
        recent_driver = User.objects.create_user(
            username='nearby-driver',
            password='password123',
            role='driver',
            full_name='Nearby Driver',
        )
        recent_profile = DriverProfile.objects.create(
            user=recent_driver,
            full_name='Nearby Driver',
            phone_number='+251922700701',
            license_number='DL-701',
            kebele_id_number='K-701',
            vehicle_plate='3-701',
            status='approved',
            is_online=True,
            current_latitude=10.3357,
            current_longitude=37.7285,
            last_seen_at=timezone.now(),
        )
        stale_driver = User.objects.create_user(
            username='stale-nearby-driver',
            password='password123',
            role='driver',
        )
        DriverProfile.objects.create(
            user=stale_driver,
            full_name='Stale Driver',
            phone_number='+251922700703',
            license_number='DL-703',
            kebele_id_number='K-703',
            vehicle_plate='3-703',
            status='approved',
            is_online=True,
            current_latitude=10.3358,
            current_longitude=37.7286,
            last_seen_at=timezone.now() - timedelta(minutes=6),
        )

        self.client.force_authenticate(passenger)
        response = self.client.get('/api/auth/nearby-drivers/')

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]['id'], str(recent_profile.id))
        self.assertEqual(response.data[0]['name'], 'Nearby Driver')
        self.assertNotIn('phone_number', response.data[0])

    def test_approved_driver_can_update_only_maintenance_dates(self):
        driver_user = User.objects.create_user(
            username='+251922700702',
            phone_number='+251922700702',
            password='password123',
            role='driver',
        )
        profile = DriverProfile.objects.create(
            user=driver_user,
            full_name='Maintenance Driver',
            phone_number='+251922700702',
            license_number='DL-702',
            kebele_id_number='K-702',
            vehicle_plate='3-702',
            status='approved',
        )
        self.client.force_authenticate(driver_user)

        response = self.client.patch('/api/auth/profile/', {
            'driver_profile': {'last_oil_change_date': '2025-01-15'},
        }, format='json')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        profile.refresh_from_db()
        self.assertEqual(str(profile.last_oil_change_date), '2025-01-15')

        response = self.client.patch('/api/auth/profile/', {
            'driver_profile': {'vehicle_plate': '3-999'},
        }, format='json')
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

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
            'email': 'updated.driver@example.com',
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
        driver_user.refresh_from_db()
        self.assertEqual(driver_user.email, 'updated.driver@example.com')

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

    def test_explicit_reset_secures_an_existing_seeded_admin(self):
        admin = User.objects.create_superuser(
            username='admin',
            email='demo@example.com',
            password='adminpassword123',
            role='admin',
        )
        admin.is_active = False
        admin.save(update_fields=['is_active'])
        password = 'New!Secret-73-Omega'
        with patch.dict(os.environ, {
            'DJANGO_ADMIN_USERNAME': 'admin',
            'DJANGO_ADMIN_EMAIL': 'admin@debremarkos.gov.et',
            'DJANGO_ADMIN_PASSWORD': password,
        }, clear=True):
            call_command('create_admin', '--reset-existing-password', stdout=StringIO())

        admin.refresh_from_db()
        self.assertTrue(admin.is_active)
        self.assertEqual(admin.email, 'admin@debremarkos.gov.et')
        self.assertTrue(admin.check_password(password))

    def test_retire_demo_accounts_keeps_selected_admin_and_takes_driver_offline(self):
        admin = User.objects.create_superuser(
            username='admin',
            email='admin@example.com',
            password='Strong!Admin-29',
        )
        passenger = User.objects.create_user(
            username='passenger', password='password123', role='passenger',
        )
        driver_user = User.objects.create_user(
            username='driver', password='password123', role='driver',
        )
        profile = DriverProfile.objects.create(
            user=driver_user,
            full_name='Demo Driver',
            phone_number='',
            license_number='',
            kebele_id_number='',
            vehicle_plate='',
            is_online=True,
        )

        call_command(
            'retire_demo_accounts',
            '--keep-username', 'admin',
            stdout=StringIO(),
        )

        admin.refresh_from_db()
        passenger.refresh_from_db()
        driver_user.refresh_from_db()
        profile.refresh_from_db()
        self.assertTrue(admin.is_active)
        self.assertFalse(passenger.is_active)
        self.assertFalse(driver_user.is_active)
        self.assertFalse(profile.is_online)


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


class MaintenanceReminderTests(TestCase):
    @patch('users.management.commands.send_maintenance_reminders.fcm_service.send_to_user')
    def test_oil_change_reminder_is_sent_once_per_recorded_change(self, send):
        send.return_value = {'success': 1, 'failure': 0}
        user = User.objects.create_user(
            username='+251922800801',
            phone_number='+251922800801',
            password='password123',
            role='driver',
        )
        last_change = timezone.localdate() - timedelta(days=90)
        profile = DriverProfile.objects.create(
            user=user,
            full_name='Maintenance Driver',
            phone_number=user.phone_number,
            license_number='DL-OIL-1',
            kebele_id_number='K-OIL-1',
            vehicle_plate='3-AM-OIL1',
            last_oil_change_date=last_change,
        )

        call_command('send_maintenance_reminders')
        profile.refresh_from_db()
        self.assertEqual(profile.last_oil_change_reminder_for, last_change)
        self.assertEqual(send.call_count, 1)

        call_command('send_maintenance_reminders')
        self.assertEqual(send.call_count, 1)

        profile.last_oil_change_date = timezone.localdate() - timedelta(days=1)
        profile.save(update_fields=['last_oil_change_date'])
        profile.refresh_from_db()
        self.assertEqual(profile.last_oil_change_reminder_for, last_change)


class LegacyDriverProfileImportTests(TestCase):
    def _write_export(self, payload):
        temporary_file = tempfile.NamedTemporaryFile(
            mode='w',
            encoding='utf-8',
            suffix='.json',
            delete=False,
        )
        with temporary_file:
            json.dump(payload, temporary_file)
        self.addCleanup(os.unlink, temporary_file.name)
        return temporary_file.name

    def test_import_command_defaults_to_a_non_mutating_dry_run(self):
        source = self._write_export({
            'drivers': {
                'legacy-firebase-uid': {
                    'id': 'legacy-firebase-uid',
                    'name': 'Legacy Driver',
                    'phone': '+251922800901',
                    'email': 'legacy-driver@example.com',
                    'car_details': {
                        'carModel': 'Bajaj RE 4-Stroke',
                        'carColor': 'Blue',
                        'carNumber': '3-AM-0901',
                    },
                },
            },
        })
        output = StringIO()

        call_command('import_legacy_driver_profiles', file=source, stdout=output)

        self.assertIn('DRY RUN', output.getvalue())
        self.assertFalse(User.objects.filter(firebase_uid='legacy-firebase-uid').exists())

    def test_apply_import_is_idempotent_and_preserves_approval_defaults(self):
        source = self._write_export({
            'drivers': {
                'legacy-firebase-uid': {
                    'id': 'legacy-firebase-uid',
                    'name': 'Legacy Driver',
                    'phone': '+251922800902',
                    'email': 'legacy-driver@example.com',
                    'blockStatus': 'no',
                    'car_details': {
                        'carModel': 'Bajaj RE 4-Stroke',
                        'carColor': 'Blue',
                        'carNumber': '3-AM-0902',
                    },
                },
            },
        })

        call_command('import_legacy_driver_profiles', file=source, apply=True, stdout=StringIO())
        call_command('import_legacy_driver_profiles', file=source, apply=True, stdout=StringIO())

        user = User.objects.get(firebase_uid='legacy-firebase-uid')
        profile = user.driver_profile
        self.assertEqual(User.objects.filter(firebase_uid='legacy-firebase-uid').count(), 1)
        self.assertEqual(user.role, 'driver')
        self.assertFalse(user.has_usable_password())
        self.assertFalse(user.is_approved)
        self.assertEqual(profile.vehicle_plate, '3-AM-0902')
        self.assertEqual(profile.bajaj_model, 'Bajaj RE 4-Stroke')
        self.assertEqual(profile.vehicle_color, 'Blue')
        self.assertEqual(profile.status, 'pending')

    def test_import_links_an_existing_driver_by_phone_without_overwriting_data(self):
        existing_user = User.objects.create_user(
            username='existing-phone-driver',
            phone_number='+251922800903',
            password='password123',
            role='driver',
            full_name='Existing Django Name',
        )
        DriverProfile.objects.create(
            user=existing_user,
            full_name='Existing Profile Name',
            phone_number=existing_user.phone_number,
            license_number='DL-EXISTING',
            kebele_id_number='K-EXISTING',
            vehicle_plate='3-AM-EXISTING',
            bajaj_model='Existing Bajaj',
        )
        source = self._write_export({
            'drivers': {
                'legacy-firebase-uid': {
                    'id': 'legacy-firebase-uid',
                    'name': 'Legacy Driver',
                    'phone': existing_user.phone_number,
                    'car_details': {
                        'carModel': 'Legacy Bajaj',
                        'carColor': 'Blue',
                        'carNumber': '3-AM-0903',
                    },
                },
            },
        })

        call_command('import_legacy_driver_profiles', file=source, apply=True, stdout=StringIO())

        existing_user.refresh_from_db()
        existing_user.driver_profile.refresh_from_db()
        self.assertEqual(existing_user.firebase_uid, 'legacy-firebase-uid')
        self.assertEqual(existing_user.full_name, 'Existing Django Name')
        self.assertEqual(existing_user.driver_profile.full_name, 'Existing Profile Name')
        self.assertEqual(existing_user.driver_profile.vehicle_plate, '3-AM-EXISTING')
        self.assertEqual(existing_user.driver_profile.bajaj_model, 'Existing Bajaj')
        self.assertEqual(existing_user.driver_profile.vehicle_color, 'Blue')
