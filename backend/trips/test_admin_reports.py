import csv
import io
from datetime import timedelta
from decimal import Decimal

from django.contrib.auth.models import Group, Permission
from django.utils import timezone
from rest_framework.test import APITestCase

from users.models import DriverProfile, User
from trips.models import ActivityAuditLog, Trip


class AdminReportExportTests(APITestCase):
    def setUp(self):
        self.admin = User.objects.create_superuser(
            username='reports-admin',
            email='reports@example.test',
            password='test-password',
            role='admin',
        )
        self.passenger = User.objects.create_user(
            username='=2+2',
            full_name='=2+2',
            password='test-password',
            role='passenger',
        )
        self.driver_user = User.objects.create_user(
            username='reports-driver',
            password='test-password',
            role='driver',
        )
        self.driver = DriverProfile.objects.create(
            user=self.driver_user,
            full_name='Report Driver',
            phone_number='251900000010',
            license_number='report-license',
            kebele_id_number='report-kebele',
            vehicle_plate='3-R-10',
        )
        self.client.force_authenticate(self.admin)

    def _trip(self, *, status='completed', payment_status='paid', fare=100):
        return Trip.objects.create(
            passenger=self.passenger,
            driver=self.driver,
            trip_type='ride',
            status=status,
            payment_status=payment_status,
            pickup_landmark_name='Pickup',
            dropoff_landmark_name='Destination',
            pickup_latitude=10.3,
            pickup_longitude=37.7,
            dropoff_latitude=10.4,
            dropoff_longitude=37.8,
            fare_amount_etb=fare,
            passenger_payable_etb=fare,
        )

    def _rows(self, response):
        content = b''.join(response.streaming_content).decode('utf-8')
        return list(csv.reader(io.StringIO(content)))

    def test_trips_report_exports_rows_and_safes_spreadsheet_formulas(self):
        self._trip()

        response = self.client.get('/api/trips/admin/reports/export/?type=trips')

        self.assertEqual(response.status_code, 200)
        self.assertIn('text/csv', response['Content-Type'])
        self.assertIn('attachment;', response['Content-Disposition'])
        rows = self._rows(response)
        self.assertEqual(rows[0][0], 'trip_id')
        self.assertEqual(rows[1][4], "'=2+2")

    def test_earnings_report_aggregates_completed_trip_net_and_commission(self):
        self._trip(fare=100)
        self._trip(status='cancelled', payment_status='pending', fare=50)

        response = self.client.get('/api/trips/admin/reports/export/?type=earnings')

        self.assertEqual(response.status_code, 200)
        rows = self._rows(response)
        self.assertEqual(rows[1][3], '1')
        self.assertEqual(rows[1][4:7], ['100.00', '10.00', '90.00'])

    def test_revenue_report_includes_only_completed_paid_trips_in_date_range(self):
        paid_trip = self._trip(fare=100)
        self._trip(payment_status='pending', fare=40)
        paid_trip.created_at = timezone.now() - timedelta(days=3)
        paid_trip.save(update_fields=['created_at'])

        response = self.client.get(
            '/api/trips/admin/reports/export/'
            f'?type=revenue&start_date={timezone.localdate().isoformat()}'
        )

        self.assertEqual(response.status_code, 200)
        rows = self._rows(response)
        self.assertEqual(len(rows), 1)

        response = self.client.get(
            '/api/trips/admin/reports/export/'
            f'?type=revenue&start_date={(timezone.localdate() - timedelta(days=7)).isoformat()}'
        )
        rows = self._rows(response)
        self.assertEqual(len(rows), 2)
        self.assertEqual(rows[1][14], '10.00')

    def test_export_rejects_bad_filters_and_non_admins(self):
        invalid_type = self.client.get('/api/trips/admin/reports/export/?type=users')
        invalid_date = self.client.get(
            '/api/trips/admin/reports/export/?type=trips&start_date=not-a-date'
        )
        self.assertEqual(invalid_type.status_code, 400)
        self.assertEqual(invalid_date.status_code, 400)

        self.client.force_authenticate(self.passenger)
        forbidden = self.client.get('/api/trips/admin/reports/export/?type=trips')
        self.assertEqual(forbidden.status_code, 403)

    def test_report_export_is_recorded_and_audit_feed_is_admin_only(self):
        response = self.client.get('/api/trips/admin/reports/export/?type=trips')
        self.assertEqual(response.status_code, 200)
        event = ActivityAuditLog.objects.get(action='report.exported')
        self.assertEqual(event.actor_id, self.admin.id)
        self.assertEqual(event.object_id, 'trips')

        audit_response = self.client.get('/api/trips/admin/audit-logs/')
        self.assertEqual(audit_response.status_code, 200)
        self.assertEqual(audit_response.data['results'][0]['action'], 'report.exported')

        self.client.force_authenticate(self.passenger)
        forbidden = self.client.get('/api/trips/admin/audit-logs/')
        self.assertEqual(forbidden.status_code, 403)

    def test_rbac_limits_admin_accounts_to_assigned_permissions(self):
        limited_admin = User.objects.create_user(
            username='reports-viewer',
            password='test-password',
            role='admin',
        )
        reports_group = Group.objects.get(name='Reports Viewer')
        limited_admin.groups.add(reports_group)
        self.client.force_authenticate(limited_admin)

        report_response = self.client.get(
            '/api/trips/admin/reports/export/?type=trips'
        )
        audit_response = self.client.get('/api/trips/admin/audit-logs/')

        self.assertEqual(report_response.status_code, 200)
        self.assertEqual(audit_response.status_code, 403)

    def test_non_admin_role_cannot_gain_admin_access_from_group_permission(self):
        self.passenger.groups.add(Group.objects.get(name='Full Admin'))
        self.client.force_authenticate(self.passenger)

        response = self.client.get('/api/trips/admin/reports/export/?type=trips')

        self.assertEqual(response.status_code, 403)

    def test_admin_role_can_access_reports_after_data_migration_assignment(self):
        existing_admin = User.objects.create_user(
            username='migrated-admin',
            password='test-password',
            role='admin',
        )
        full_admin = Group.objects.get(name='Full Admin')
        permission = Permission.objects.get(
            content_type__app_label='trips',
            content_type__model='activityauditlog',
            codename='view_reports',
        )
        full_admin.permissions.add(permission)
        existing_admin.groups.add(full_admin)
        self.client.force_authenticate(existing_admin)

        response = self.client.get('/api/trips/admin/reports/export/?type=trips')

        self.assertEqual(response.status_code, 200)
