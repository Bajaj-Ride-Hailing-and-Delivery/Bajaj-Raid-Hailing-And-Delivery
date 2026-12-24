"""
Management command to create admin superuser
Run with: python manage.py create_admin
"""
from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model

User = get_user_model()


class Command(BaseCommand):
    help = 'Creates an admin superuser if one does not exist'

    def handle(self, *args, **options):
        username = 'admin'
        email = 'admin@bajaj.com'
        password = 'BajajAdmin2024!'  # Change this after first login
        
        if User.objects.filter(username=username).exists():
            self.stdout.write(
                self.style.WARNING(f'Admin user "{username}" already exists')
            )
            return
        
        User.objects.create_superuser(
            username=username,
            email=email,
            password=password
        )
        
        self.stdout.write(
            self.style.SUCCESS(
                f'Successfully created superuser "{username}"'
            )
        )
        self.stdout.write(f'Username: {username}')
        self.stdout.write(f'Email: {email}')
        self.stdout.write(f'Password: {password}')
        self.stdout.write(
            self.style.WARNING(
                'IMPORTANT: Change this password immediately after first login!'
            )
        )
