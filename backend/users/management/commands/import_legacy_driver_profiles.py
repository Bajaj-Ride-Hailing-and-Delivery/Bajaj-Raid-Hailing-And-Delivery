import json
from pathlib import Path

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand, CommandError
from django.db import IntegrityError, transaction

from users.models import DriverProfile, VehicleType


User = get_user_model()


def _value(record, nested, *keys):
    for key in keys:
        value = record.get(key)
        if value not in (None, ''):
            return str(value).strip()
        value = nested.get(key)
        if value not in (None, ''):
            return str(value).strip()
    return ''


class Command(BaseCommand):
    help = 'Import legacy Firebase RTDB /drivers JSON. Dry-run unless --apply is given.'

    def add_arguments(self, parser):
        parser.add_argument('--file', required=True, help='Path to an RTDB JSON export.')
        parser.add_argument(
            '--apply',
            action='store_true',
            help='Write imported identities and profile fields to the configured Django database.',
        )

    def handle(self, *args, **options):
        source = Path(options['file'])
        try:
            payload = json.loads(source.read_text(encoding='utf-8'))
        except OSError as error:
            raise CommandError(f'Could not read the RTDB export: {error}') from error
        except json.JSONDecodeError as error:
            raise CommandError(f'The RTDB export is not valid JSON: {error}') from error

        records = payload.get('drivers', payload) if isinstance(payload, dict) else None
        if not isinstance(records, dict):
            raise CommandError('Expected an RTDB export object keyed by Firebase UID.')

        apply_changes = options['apply']
        created = updated = skipped = 0
        if not apply_changes:
            self.stdout.write(self.style.WARNING('DRY RUN: no database writes will be made.'))

        for index, (firebase_uid, legacy) in enumerate(records.items(), start=1):
            reason = self._validate_record(firebase_uid, legacy)
            if reason:
                skipped += 1
                self.stdout.write(f'[{index}] skipped: {reason}')
                continue

            existing_user = User.objects.filter(firebase_uid=firebase_uid).first()
            if existing_user and existing_user.role != 'driver':
                skipped += 1
                self.stdout.write(f'[{index}] skipped: Firebase identity belongs to another role.')
                continue

            phone = str(legacy.get('phone') or legacy.get('phone_number') or '').strip()
            if existing_user is None and phone:
                phone_match = User.objects.filter(phone_number=phone).first()
                if phone_match:
                    if phone_match.role != 'driver':
                        skipped += 1
                        self.stdout.write(
                            f'[{index}] skipped: phone number belongs to another role.'
                        )
                        continue
                    if phone_match.firebase_uid not in (None, firebase_uid):
                        skipped += 1
                        self.stdout.write(
                            f'[{index}] skipped: phone number is linked to another Firebase identity.'
                        )
                        continue
                    existing_user = phone_match

            username = f'firebase_{firebase_uid}'
            if existing_user is None and User.objects.filter(username=username).exists():
                skipped += 1
                self.stdout.write(f'[{index}] skipped: generated username is already assigned.')
                continue

            vehicle_type = VehicleType.objects.filter(code='bajaj').first()
            if vehicle_type is None:
                raise CommandError(
                    'The Bajaj vehicle catalog is missing. Apply the vehicle-type '
                    'schema migration to the intended database before importing.'
                )

            nested_vehicle = legacy.get('car_details')
            nested_vehicle = nested_vehicle if isinstance(nested_vehicle, dict) else {}
            name = _value(legacy, {}, 'name', 'full_name') or username
            email = str(legacy.get('email') or '').strip()
            model = _value(legacy, nested_vehicle, 'carModel', 'bajaj_model') or 'Bajaj RE'
            color = _value(legacy, nested_vehicle, 'carColor', 'vehicle_color')
            plate = _value(
                legacy,
                nested_vehicle,
                'carNumber',
                'vehicle_plate',
                'vehicle_plate_number',
            )
            blocked = str(legacy.get('blockStatus', '')).strip().lower() == 'yes'

            if not apply_changes:
                action = 'create' if existing_user is None else 'update'
                self.stdout.write(f'[{index}] would {action} driver profile for Firebase identity.')
                if existing_user is None:
                    created += 1
                else:
                    updated += 1
                continue

            try:
                with transaction.atomic():
                    user = existing_user
                    if user is None:
                        user = User(
                            username=username,
                            firebase_uid=firebase_uid,
                            phone_number=phone or None,
                            email=email,
                            full_name=name,
                            role='driver',
                            is_approved=False,
                        )
                        user.set_unusable_password()
                        user.save()
                    else:
                        user_fields = []
                        if not user.firebase_uid:
                            user.firebase_uid = firebase_uid
                            user_fields.append('firebase_uid')
                        if not user.phone_number and phone:
                            user.phone_number = phone
                            user_fields.append('phone_number')
                        if not user.email and email:
                            user.email = email
                            user_fields.append('email')
                        if not user.full_name and name:
                            user.full_name = name
                            user_fields.append('full_name')
                        if user_fields:
                            user.save(update_fields=user_fields)

                    profile = getattr(user, 'driver_profile', None)
                    if profile is None:
                        profile = DriverProfile(
                            user=user,
                            full_name=name,
                            phone_number=phone,
                            license_number='',
                            kebele_id_number='',
                            vehicle_plate=plate,
                            bajaj_model=model,
                            vehicle_color=color,
                            vehicle_type=vehicle_type,
                            status='suspended' if blocked else 'pending',
                        )
                        profile.save()
                    else:
                        profile_fields = []
                        if not profile.full_name and name:
                            profile.full_name = name
                            profile_fields.append('full_name')
                        if not profile.phone_number and phone:
                            profile.phone_number = phone
                            profile_fields.append('phone_number')
                        if not profile.vehicle_plate and plate:
                            profile.vehicle_plate = plate
                            profile_fields.append('vehicle_plate')
                        if profile.bajaj_model in ('', 'Bajaj RE') and model != 'Bajaj RE':
                            profile.bajaj_model = model
                            profile_fields.append('bajaj_model')
                        if not profile.vehicle_color and color:
                            profile.vehicle_color = color
                            profile_fields.append('vehicle_color')
                        if blocked and profile.status == 'pending':
                            profile.status = 'suspended'
                            profile_fields.append('status')
                        if profile_fields:
                            profile.save(update_fields=profile_fields)

                    if not user.referral_code:
                        user.generate_referral_code()
            except IntegrityError:
                skipped += 1
                self.stdout.write(f'[{index}] skipped: database uniqueness conflict.')
                continue

            if existing_user is None:
                created += 1
                self.stdout.write(f'[{index}] imported driver profile.')
            else:
                updated += 1
                self.stdout.write(f'[{index}] updated missing legacy profile fields.')

        mode = 'Applied' if apply_changes else 'Would process'
        self.stdout.write(
            self.style.SUCCESS(
                f'{mode}: {created} create, {updated} update, {skipped} skipped.'
            )
        )

    @staticmethod
    def _validate_record(firebase_uid, legacy):
        if not isinstance(firebase_uid, str) or not firebase_uid or len(firebase_uid) > 128:
            return 'invalid Firebase UID.'
        if not isinstance(legacy, dict):
            return 'record is not an object.'
        legacy_id = legacy.get('id')
        if legacy_id and str(legacy_id) != firebase_uid:
            return 'record ID does not match its Firebase UID.'
        name = str(legacy.get('name') or legacy.get('full_name') or '').strip()
        phone = str(legacy.get('phone') or legacy.get('phone_number') or '').strip()
        email = str(legacy.get('email') or '').strip()
        if len(name) > 150:
            return 'driver name exceeds the Django field limit.'
        if len(phone) > 20:
            return 'driver phone number exceeds the Django field limit.'
        if len(email) > 254:
            return 'driver email exceeds the Django field limit.'
        nested_vehicle = legacy.get('car_details')
        nested_vehicle = nested_vehicle if isinstance(nested_vehicle, dict) else {}
        model = _value(legacy, nested_vehicle, 'carModel', 'bajaj_model')
        color = _value(legacy, nested_vehicle, 'carColor', 'vehicle_color')
        plate = _value(
            legacy,
            nested_vehicle,
            'carNumber',
            'vehicle_plate',
            'vehicle_plate_number',
        )
        if len(model) > 50 or len(color) > 32 or len(plate) > 30:
            return 'vehicle data exceeds a Django field limit.'
        return None
