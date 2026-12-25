from datetime import timedelta

from django.core.management.base import BaseCommand
from django.utils import timezone

from trips.models import Trip


class Command(BaseCommand):
    help = 'Makes scheduled trips available to drivers within the next 15 minutes'

    def handle(self, *args, **options):
        now = timezone.now()
        dispatch_window = now + timedelta(minutes=15)
        trips = Trip.objects.filter(
            is_scheduled=True,
            status='requested',
            scheduled_for__lte=dispatch_window,
        )
        count = trips.update(is_scheduled=False)
        self.stdout.write(self.style.SUCCESS(f'Made {count} scheduled trips available'))
