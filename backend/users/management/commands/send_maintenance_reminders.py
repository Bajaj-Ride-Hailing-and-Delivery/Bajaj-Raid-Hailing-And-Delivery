from django.core.management.base import BaseCommand
from django.db.models import Q
from django.utils import timezone
from datetime import timedelta

from notifications.fcm_service import fcm_service
from users.models import DriverProfile


class Command(BaseCommand):
    help = 'Sends vehicle inspection and insurance reminders'

    def handle(self, *args, **options):
        target_date = timezone.now().date() + timedelta(days=7)
        drivers = DriverProfile.objects.filter(
            Q(vehicle_inspection_expiry=target_date) |
            Q(insurance_renewal_date=target_date)
        )
        sent = 0
        for driver in drivers:
            if driver.vehicle_inspection_expiry == target_date:
                fcm_service.send_to_user(
                    user=driver.user,
                    title='Vehicle Inspection Reminder',
                    body=f'Your vehicle inspection expires in 7 days ({target_date}).',
                    data={'type': 'maintenance_reminder'},
                )
                sent += 1
            if driver.insurance_renewal_date == target_date:
                fcm_service.send_to_user(
                    user=driver.user,
                    title='Insurance Renewal Reminder',
                    body=f'Your insurance expires in 7 days ({target_date}).',
                    data={'type': 'insurance_reminder'},
                )
                sent += 1
        self.stdout.write(self.style.SUCCESS(f'Sent {sent} maintenance reminders'))
