from rest_framework import serializers
from .models import Tariff, Trip, TripStateLog, Rating, CancellationLog
from users.serializers import UserSerializer, DriverProfileSerializer

class TariffSerializer(serializers.ModelSerializer):
    class Meta:
        model = Tariff
        fields = (
            'id', 'name', 'base_fare_etb', 'delivery_base_fare_etb',
            'per_km_rate_etb', 'min_fare_etb', 'road_condition_surcharge_etb',
            'is_active', 'created_at'
        )


class TripSerializer(serializers.ModelSerializer):
    passenger_details = serializers.SerializerMethodField()
    driver_details = serializers.SerializerMethodField()

    class Meta:
        model = Trip
        fields = (
            'id', 'passenger', 'passenger_details', 'driver', 'driver_details',
            'trip_type', 'status', 'pickup_landmark_name', 'dropoff_landmark_name',
            'pickup_latitude', 'pickup_longitude', 'dropoff_latitude', 'dropoff_longitude',
            'distance_km', 'estimated_duration_minutes', 'fare_amount_etb', 'payment_method',
            'recipient_name', 'recipient_phone', 'delivery_code', 'is_delivery_verified',
            'created_at', 'updated_at'
        )

    def get_passenger_details(self, obj):
        return UserSerializer(obj.passenger, context=self.context).data

    def get_driver_details(self, obj):
        if obj.driver:
            # Pass trip=obj in context so DriverProfileSerializer can evaluate passenger assignment policy
            ctx = dict(self.context)
            ctx['trip'] = obj
            return DriverProfileSerializer(obj.driver, context=ctx).data
        return None

    def to_representation(self, instance):
        ret = super().to_representation(instance)
        request = self.context.get('request')

        # Strict Privacy Rules:
        if request and request.user and request.user.is_authenticated:
            is_owner_passenger = (instance.passenger == request.user)
            is_admin = (getattr(request.user, 'role', None) == 'admin' or request.user.is_staff)

            # Rule 1 & 2: Recipient Name & Phone are visible ONLY to the passenger who created the delivery and Admin
            if not (is_owner_passenger or is_admin):
                ret.pop('recipient_name', None)
                ret.pop('recipient_phone', None)

            # Rule 3 & 4: Delivery PIN is visible ONLY to owner passenger or Admin on active deliveries (never on completed deliveries)
            if not (is_owner_passenger or is_admin) or instance.status == 'completed' or instance.is_delivery_verified:
                ret.pop('delivery_code', None)
        else:
            ret.pop('recipient_name', None)
            ret.pop('recipient_phone', None)
            ret.pop('delivery_code', None)

        return ret


class TripCreateInputSerializer(serializers.Serializer):
    trip_type = serializers.ChoiceField(choices=['ride', 'delivery'], default='ride')
    pickup_landmark_name = serializers.CharField(max_length=150)
    dropoff_landmark_name = serializers.CharField(max_length=150)
    pickup_latitude = serializers.FloatField(min_value=10.0, max_value=10.6)
    pickup_longitude = serializers.FloatField(min_value=37.5, max_value=38.0)
    dropoff_latitude = serializers.FloatField(min_value=10.0, max_value=10.6)
    dropoff_longitude = serializers.FloatField(min_value=37.5, max_value=38.0)
    recipient_name = serializers.CharField(max_length=150, required=False, allow_blank=True)
    recipient_phone = serializers.CharField(max_length=20, required=False, allow_blank=True)


class RatingSerializer(serializers.ModelSerializer):
    class Meta:
        model = Rating
        fields = ('id', 'trip', 'passenger', 'driver', 'score', 'comment', 'created_at')


class CancellationLogSerializer(serializers.ModelSerializer):
    class Meta:
        model = CancellationLog
        fields = ('id', 'trip', 'cancelled_by_role', 'reason', 'timestamp')
