"""
Serializers for bid validation API.
STEP 5: Bid Validation Backend
"""

from django.core.exceptions import ValidationError
from django.db.models import Q
from rest_framework import serializers
from .models import (
    CarpoolMatch,
    CancellationLog,
    PromoCode,
    Rating,
    RewardSettings,
    Tariff,
    Trip,
)


class TariffSerializer(serializers.ModelSerializer):
    class Meta:
        model = Tariff
        fields = '__all__'


class TripSerializer(serializers.ModelSerializer):
    passenger_name = serializers.SerializerMethodField()
    passenger_phone = serializers.SerializerMethodField()
    driver_name = serializers.SerializerMethodField()
    driver_phone = serializers.SerializerMethodField()
    driver_vehicle = serializers.SerializerMethodField()
    driver_plate = serializers.SerializerMethodField()
    driver_firebase_uid = serializers.SerializerMethodField()
    driver_latitude = serializers.SerializerMethodField()
    driver_longitude = serializers.SerializerMethodField()
    carpool_match = serializers.SerializerMethodField()

    class Meta:
        model = Trip
        fields = '__all__'

    def get_passenger_name(self, obj):
        return obj.passenger.full_name or obj.passenger.username

    def get_passenger_phone(self, obj):
        request = self.context.get('request')
        user = getattr(request, 'user', None)
        if not user or not user.is_authenticated:
            return ''
        is_participant = (
            obj.passenger_id == user.pk
            or (obj.driver_id and obj.driver.user_id == user.pk)
        )
        is_admin = getattr(user, 'is_staff', False) or getattr(user, 'role', None) == 'admin'
        if is_participant or is_admin:
            return obj.passenger.phone_number or ''
        return ''

    def get_driver_name(self, obj):
        return obj.driver.full_name if obj.driver else None

    def get_driver_phone(self, obj):
        return obj.driver.phone_number if obj.driver else ''

    def get_driver_vehicle(self, obj):
        return obj.driver.bajaj_model if obj.driver else ''

    def get_driver_plate(self, obj):
        return obj.driver.vehicle_plate if obj.driver else ''

    def get_driver_firebase_uid(self, obj):
        if not obj.driver:
            return None
        return obj.driver.user.firebase_uid

    def get_driver_latitude(self, obj):
        return obj.driver.current_latitude if obj.driver else None

    def get_driver_longitude(self, obj):
        return obj.driver.current_longitude if obj.driver else None

    def get_carpool_match(self, obj):
        match = (
            CarpoolMatch.objects.filter(Q(trip_a=obj) | Q(trip_b=obj))
            .select_related(
                'trip_a',
                'trip_a__passenger',
                'trip_b',
                'trip_b__passenger',
            )
            .order_by('-created_at')
            .first()
        )
        if match is None:
            return None
        if match.trip_a_id == obj.id:
            partner_trip = match.trip_b
            passenger_accepted = match.passenger_a_accepted_at is not None
        else:
            partner_trip = match.trip_a
            passenger_accepted = match.passenger_b_accepted_at is not None

        if match.status not in (
            'passenger_pending',
            'driver_pending',
            'confirmed',
        ):
            return {
                'match_id': str(match.id),
                'status': match.status,
                'current_passenger_accepted': passenger_accepted,
                'partner_trip': None,
            }

        request = self.context.get('request')
        user = getattr(request, 'user', None)
        is_assigned_driver = bool(
            user
            and obj.driver_id
            and obj.driver.user_id == user.id
        )
        partner = {
            'trip_id': str(partner_trip.id),
            'pickup_landmark_name': partner_trip.pickup_landmark_name,
            'dropoff_landmark_name': partner_trip.dropoff_landmark_name,
            'scheduled_for': partner_trip.scheduled_for,
            'fare_amount_etb': partner_trip.fare_amount_etb,
        }
        if is_assigned_driver and match.status == 'confirmed':
            partner['passenger_name'] = (
                partner_trip.passenger.full_name
                or partner_trip.passenger.username
            )
            partner['passenger_phone'] = partner_trip.passenger.phone_number or ''

        return {
            'match_id': str(match.id),
            'status': match.status,
            'current_passenger_accepted': passenger_accepted,
            'partner_trip': partner,
        }

    def to_representation(self, instance):
        data = super().to_representation(instance)
        request = self.context.get('request')
        user = getattr(request, 'user', None)

        if instance.status == 'completed':
            data.pop('delivery_code', None)

        if not instance.trip_type == 'delivery':
            data.pop('recipient_name', None)
            data.pop('recipient_phone', None)
            data.pop('delivery_code', None)
            return data

        is_admin = bool(user and (getattr(user, 'role', None) == 'admin' or user.is_staff))
        is_owner = bool(user and instance.passenger == user)
        is_driver = bool(
            user
            and instance.driver
            and instance.driver.user == user
        )

        if instance.status == 'completed':
            data.pop('delivery_code', None)

        if is_owner:
            return data

        if is_admin:
            data.pop('delivery_code', None)
            return data

        if is_driver:
            data.pop('recipient_name', None)
            data.pop('recipient_phone', None)
            data.pop('delivery_code', None)
            return data

        data.pop('recipient_name', None)
        data.pop('recipient_phone', None)
        data.pop('delivery_code', None)
        return data


class TripCreateInputSerializer(serializers.Serializer):
    trip_type = serializers.ChoiceField(choices=('ride', 'delivery'))
    pickup_landmark_name = serializers.CharField(max_length=150)
    dropoff_landmark_name = serializers.CharField(max_length=150)
    pickup_latitude = serializers.FloatField(min_value=10.0, max_value=10.6)
    pickup_longitude = serializers.FloatField(min_value=37.5, max_value=38.0)
    dropoff_latitude = serializers.FloatField(min_value=10.0, max_value=10.6)
    dropoff_longitude = serializers.FloatField(min_value=37.5, max_value=38.0)
    package_note = serializers.CharField(
        required=False,
        allow_blank=True,
        max_length=500,
    )
    recipient_name = serializers.CharField(required=False, allow_blank=True)
    recipient_phone = serializers.CharField(required=False, allow_blank=True)
    payment_method = serializers.ChoiceField(
        choices=('cash', 'telebirr', 'cbe_birr', 'wallet'),
        required=False,
        default='cash',
    )
    scheduled_for = serializers.DateTimeField(required=False, allow_null=True)
    insurance_opted = serializers.BooleanField(required=False, default=False)
    bid_amount_etb = serializers.FloatField(
        required=False,
        allow_null=True,
        min_value=0,
    )
    promo_code = serializers.CharField(required=False, allow_blank=True, max_length=32)
    carpool_opt_in = serializers.BooleanField(required=False, default=False)

    def validate(self, attrs):
        if attrs['carpool_opt_in'] and attrs['trip_type'] != 'ride':
            raise serializers.ValidationError({
                'carpool_opt_in': 'Carpooling is available for passenger rides only.',
            })
        return attrs

    def validate_bid_amount_etb(self, value):
        if value is not None and value <= 0:
            raise serializers.ValidationError('Bid must be greater than zero ETB.')
        return value

    def validate_insurance_opted(self, value):
        if value:
            raise serializers.ValidationError(
                'Trip protection is unavailable until coverage terms are approved.'
            )
        return value

    def validate_scheduled_for(self, value):
        if value is None:
            return value
        from django.utils import timezone
        from datetime import timedelta

        now = timezone.now()
        if value <= now:
            raise serializers.ValidationError('Scheduled time must be in the future.')
        if value > now + timedelta(days=7):
            raise serializers.ValidationError('Trips can only be scheduled up to 7 days ahead.')
        return value


class RatingSerializer(serializers.ModelSerializer):
    class Meta:
        model = Rating
        fields = '__all__'


class CancellationLogSerializer(serializers.ModelSerializer):
    class Meta:
        model = CancellationLog
        fields = '__all__'


class BidValidationRequestSerializer(serializers.Serializer):
    """
    Request serializer for bid validation endpoint.
    """
    pickup_latitude = serializers.FloatField(required=True, min_value=-90, max_value=90)
    pickup_longitude = serializers.FloatField(required=True, min_value=-180, max_value=180)
    dropoff_latitude = serializers.FloatField(required=True, min_value=-90, max_value=90)
    dropoff_longitude = serializers.FloatField(required=True, min_value=-180, max_value=180)
    bid_amount_etb = serializers.FloatField(required=True, min_value=0)
    is_delivery = serializers.BooleanField(required=False, default=False)
    is_peak_hour = serializers.BooleanField(required=False, default=False)


class PromoCodeSerializer(serializers.ModelSerializer):
    class Meta:
        model = PromoCode
        fields = (
            'id',
            'code',
            'discount_type',
            'discount_value',
            'max_discount_etb',
            'trip_type',
            'starts_at',
            'expires_at',
            'max_redemptions',
            'max_per_passenger',
            'is_active',
            'created_at',
        )
        read_only_fields = ('id', 'created_at')

    def validate_code(self, value):
        normalized = value.strip().upper()
        if not normalized or not normalized.replace('-', '').isalnum():
            raise serializers.ValidationError('Use only letters, numbers, and hyphens.')
        return normalized

    def validate(self, attrs):
        instance = self.instance or PromoCode()
        for field, value in attrs.items():
            setattr(instance, field, value)
        try:
            instance.full_clean()
        except ValidationError as error:
            raise serializers.ValidationError(error.message_dict) from error
        return attrs


class RewardSettingsSerializer(serializers.ModelSerializer):
    class Meta:
        model = RewardSettings
        fields = (
            'loyalty_enabled',
            'loyalty_rate_percent',
            'loyalty_max_per_trip_etb',
            'loyalty_monthly_cap_etb',
            'incentive_enabled',
            'incentive_weekly_trip_target',
            'incentive_bonus_etb',
            'incentive_weekly_budget_etb',
            'updated_at',
        )
        read_only_fields = ('updated_at',)

    def validate(self, attrs):
        instance = self.instance or RewardSettings()
        for field, value in attrs.items():
            setattr(instance, field, value)
        try:
            instance.full_clean()
        except ValidationError as error:
            raise serializers.ValidationError(error.message_dict) from error
        return attrs

    def validate_bid_amount_etb(self, value):
        """
        Ensure bid amount is positive.
        """
        if value <= 0:
            raise serializers.ValidationError("Bid amount must be greater than 0 ETB")
        return value


class BidValidationResponseSerializer(serializers.Serializer):
    """
    Response serializer for bid validation.
    """
    valid = serializers.BooleanField()
    errors = serializers.ListField(child=serializers.CharField())
    warnings = serializers.ListField(child=serializers.CharField())
    calculated_fare = serializers.FloatField()
    bid_amount = serializers.FloatField()
    suggested_fare = serializers.FloatField()
    min_allowed = serializers.FloatField()
    max_allowed = serializers.FloatField()
    distance_km = serializers.FloatField()
    duration_minutes = serializers.FloatField()
    surge_multiplier = serializers.FloatField()


class FareEstimateSerializer(serializers.Serializer):
    """
    Serializer for fare estimation endpoint.
    """
    pickup_latitude = serializers.FloatField(required=True)
    pickup_longitude = serializers.FloatField(required=True)
    dropoff_latitude = serializers.FloatField(required=True)
    dropoff_longitude = serializers.FloatField(required=True)
    is_delivery = serializers.BooleanField(required=False, default=False)
    is_peak_hour = serializers.BooleanField(required=False, default=False)
