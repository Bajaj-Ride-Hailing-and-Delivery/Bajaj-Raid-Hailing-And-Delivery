from django.core.management.base import BaseCommand
from django.db import transaction

from users.models import DriverProfile, User


class Command(BaseCommand):
    help = 'Deactivate the seeded demo accounts and take their driver profile offline.'

    def add_arguments(self, parser):
        parser.add_argument(
            '--keep-username',
            help='Keep this username active, for example the administrator just secured with create_admin.',
        )

    @transaction.atomic
    def handle(self, *args, **options):
        demo_users = User.objects.filter(username__in=('admin', 'passenger', 'driver'))
        if options['keep_username']:
            demo_users = demo_users.exclude(username=options['keep_username'])

        driver_ids = list(
            DriverProfile.objects.filter(user__in=demo_users).values_list('id', flat=True)
        )
        DriverProfile.objects.filter(id__in=driver_ids).update(is_online=False)
        count = demo_users.update(is_active=False)
        self.stdout.write(self.style.SUCCESS(
            f'Deactivated {count} demo account(s); their driver profiles are offline.'
        ))
