"""
Serializers for bid validation API.
STEP 5: Bid Validation Backend
"""

from rest_framework import serializers
from .models import Trip, Tariff, Rating, CancellationLog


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

    class Meta:
        model = Trip
        fields = '__all__'

    def get_passenger_name(self, obj):
        return obj.passenger.full_name or obj.passenger.username

    def get_passenger_phone(self, obj):
        return obj.passenger.phone_number or ''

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
