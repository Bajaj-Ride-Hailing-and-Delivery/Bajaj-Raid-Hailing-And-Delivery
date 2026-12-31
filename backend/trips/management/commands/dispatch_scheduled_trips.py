from math import asin, cos, radians, sin, sqrt
from datetime import timedelta

from django.core.management.base import BaseCommand
from django.db.models import Q
from django.utils import timezone

from notifications.fcm_service import fcm_service
from trips.models import CarpoolMatch, Trip
from users.models import DriverProfile


def _distance_km(lat1, lon1, lat2, lon2):
    earth_radius_km = 6371.0
    lat_delta = radians(lat2 - lat1)
    lon_delta = radians(lon2 - lon1)
    haversine = (
        sin(lat_delta / 2) ** 2
        + cos(radians(lat1))
        * cos(radians(lat2))
        * sin(lon_delta / 2) ** 2
    )
    return 2 * earth_radius_km * asin(sqrt(haversine))


class Command(BaseCommand):
    help = 'Notifies nearby drivers 30 minutes ahead and dispatches within 15 minutes'

    def handle(self, *args, **options):
        now = timezone.now()
        CarpoolMatch.objects.filter(
            status='passenger_pending',
            created_at__lte=now - timedelta(minutes=5),
        ).update(status='expired', updated_at=now)
        notification_start = now + timedelta(minutes=15)
        notification_end = now + timedelta(minutes=30)
        nearby_drivers = list(
            DriverProfile.objects.filter(
                status='approved',
                is_online=True,
                current_latitude__isnull=False,
                current_longitude__isnull=False,
            ).select_related('user')
        )
        notices_sent = 0
        trips_to_notify = Trip.objects.filter(
            is_scheduled=True,
            status='requested',
            scheduled_driver_notified_at__isnull=True,
            scheduled_for__gt=notification_start,
            scheduled_for__lte=notification_end,
        ).exclude(
            Q(carpool_matches_a__status='passenger_pending')
            | Q(carpool_matches_b__status__in=[
                'passenger_pending',
                'driver_pending',
            ])
        ).distinct()
        for trip in trips_to_notify:
            scheduled_time = timezone.localtime(trip.scheduled_for).strftime('%H:%M')
            delivered = False
            for driver in nearby_drivers:
                distance = _distance_km(
                    trip.pickup_latitude,
                    trip.pickup_longitude,
                    driver.current_latitude,
                    driver.current_longitude,
                )
                if distance > 10:
                    continue
                result = fcm_service.send_to_user(
                    user=driver.user,
                    title='Scheduled Trip Nearby',
                    body=(
                        f'A scheduled pickup near {trip.pickup_landmark_name} '
                        f'is planned for {scheduled_time}. It will be available '
                        'to accept 15 minutes before pickup.'
                    ),
                    data={
                        'type': 'scheduled_trip_notice',
                        'trip_id': str(trip.id),
                    },
                )
                if result.get('success', 0) > 0:
                    delivered = True
                    notices_sent += 1
            if delivered:
                trip.scheduled_driver_notified_at = now
                trip.save(update_fields=['scheduled_driver_notified_at'])

        dispatch_window = now + timedelta(minutes=15)
        trips = Trip.objects.filter(
            is_scheduled=True,
            status='requested',
            scheduled_for__lte=dispatch_window,
        )
        count = trips.update(is_scheduled=False)
        self.stdout.write(self.style.SUCCESS(f'Made {count} scheduled trips available'))
        self.stdout.write(self.style.SUCCESS(
            f'Sent {notices_sent} scheduled-trip heads-up notifications'
        ))
