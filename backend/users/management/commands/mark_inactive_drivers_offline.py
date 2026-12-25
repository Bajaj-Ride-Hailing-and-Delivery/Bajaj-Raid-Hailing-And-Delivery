from django.core.management.base import BaseCommand
from django.db.models import Q
from django.utils import timezone
from datetime import timedelta

from users.models import DriverProfile


class Command(BaseCommand):
    help = 'Marks approved drivers offline when their heartbeat is stale'

    def handle(self, *args, **options):
        threshold = timezone.now() - timedelta(minutes=5)
        drivers = DriverProfile.objects.filter(
            is_online=True,
        ).filter(
            Q(last_seen_at__lt=threshold) | Q(last_seen_at__isnull=True)
        )
        count = drivers.update(is_online=False)
        self.stdout.write(self.style.SUCCESS(f'Marked {count} inactive drivers offline'))
