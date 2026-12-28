import os

from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from django.core.management.base import BaseCommand, CommandError


User = get_user_model()


class Command(BaseCommand):
    help = 'Creates the initial administrator from explicitly configured environment variables'

    def add_arguments(self, parser):
        parser.add_argument(
            '--reset-existing-password',
            action='store_true',
            help='Explicitly replace the password of an existing superuser with the configured password.',
        )

    def handle(self, *args, **options):
        username = os.environ.get('DJANGO_ADMIN_USERNAME', '').strip()
        email = os.environ.get('DJANGO_ADMIN_EMAIL', '').strip()
        password = os.environ.get('DJANGO_ADMIN_PASSWORD', '')
        if not username or not email or not password:
            raise CommandError(
                'Set DJANGO_ADMIN_USERNAME, DJANGO_ADMIN_EMAIL, and '
                'DJANGO_ADMIN_PASSWORD to create the initial administrator.'
            )

        existing_user = User.objects.filter(username=username).first()
        if existing_user:
            if not existing_user.is_superuser:
                raise CommandError(
                    f'Username "{username}" already exists but is not a superuser; '
                    'choose a different DJANGO_ADMIN_USERNAME.'
                )
            if options['reset_existing_password']:
                validate_password(password, user=existing_user)
                existing_user.email = email
                existing_user.role = 'admin'
                existing_user.is_approved = True
                existing_user.is_active = True
                existing_user.set_password(password)
                existing_user.save(update_fields=[
                    'email', 'role', 'is_approved', 'is_active', 'password',
                ])
                self.stdout.write(self.style.SUCCESS(
                    f'Administrator "{username}" was updated with the configured credentials.'
                ))
                return
            if existing_user.role != 'admin':
                existing_user.role = 'admin'
                existing_user.save(update_fields=['role'])
            self.stdout.write(self.style.SUCCESS(
                f'Administrator "{username}" already exists; no password was changed.'
            ))
            return

        admin = User(
            username=username,
            email=email,
            role='admin',
            is_approved=True,
        )
        validate_password(password, user=admin)
        admin = User.objects.create_superuser(
            username=username,
            email=email,
            password=password,
            role='admin',
            is_approved=True,
        )
        self.stdout.write(self.style.SUCCESS(
            f'Administrator "{admin.username}" created successfully.'
        ))
