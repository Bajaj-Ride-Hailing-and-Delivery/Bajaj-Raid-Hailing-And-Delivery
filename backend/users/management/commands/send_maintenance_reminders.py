from django.core.management.base import BaseCommand
from django.db.models import F, Q
from django.utils import timezone
from datetime import timedelta

from notifications.fcm_service import fcm_service
from users.models import DriverProfile


class Command(BaseCommand):
    help = 'Sends vehicle oil-change, inspection, and insurance reminders'

    def handle(self, *args, **options):
        today = timezone.localdate()
        target_date = today + timedelta(days=7)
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
        oil_change_cutoff = today - timedelta(days=90)
        oil_change_due = DriverProfile.objects.filter(
            last_oil_change_date__lte=oil_change_cutoff,
        ).filter(
            Q(last_oil_change_reminder_for__isnull=True) |
            Q(last_oil_change_reminder_for__lt=F('last_oil_change_date'))
        )
        for driver in oil_change_due:
            result = fcm_service.send_to_user(
                user=driver.user,
                title='Oil Change Reminder',
                body=(
                    'It has been at least 90 days since your last recorded oil '
                    'change. Check your vehicle manual for the recommended service interval.'
                ),
                data={'type': 'oil_change_reminder'},
            )
            if result.get('success', 0) > 0:
                driver.last_oil_change_reminder_for = driver.last_oil_change_date
                driver.save(update_fields=['last_oil_change_reminder_for'])
                sent += 1
        self.stdout.write(self.style.SUCCESS(f'Sent {sent} maintenance reminders'))
