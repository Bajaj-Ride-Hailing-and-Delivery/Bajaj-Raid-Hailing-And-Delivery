from rest_framework import serializers
from django.urls import reverse
from .models import User, DriverProfile, DriverDocument, VehicleType


class VehicleTypeSerializer(serializers.ModelSerializer):
    class Meta:
        model = VehicleType
        fields = ('code', 'name', 'is_active', 'is_supported', 'created_at')
        read_only_fields = ('is_supported', 'created_at')

class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = (
            'id',
            'username',
            'phone_number',
            'email',
            'full_name',
            'role',
            'is_approved',
            'is_active',
            'is_temporarily_blocked',
            'created_at',
        )

    def to_representation(self, instance):
        ret = super().to_representation(instance)
        request = self.context.get('request')
        # Privacy: Hide passenger/user phone_number unless owner or admin
        if request and request.user and request.user.is_authenticated:
            is_owner = (request.user == instance)
            is_admin = (getattr(request.user, 'role', None) == 'admin' or request.user.is_staff)
            if not (is_owner or is_admin):
                for field in (
                    'phone_number',
                    'email',
                    'is_active',
                    'is_temporarily_blocked',
                ):
                    ret.pop(field, None)
        else:
            for field in (
                'phone_number',
                'email',
                'is_active',
                'is_temporarily_blocked',
            ):
                ret.pop(field, None)
        return ret


class DriverDocumentSerializer(serializers.ModelSerializer):
    document_file = serializers.SerializerMethodField()

    class Meta:
        model = DriverDocument
        fields = (
            'id',
            'doc_type',
            'document_file',
            'document_url',
            'document_label',
            'uploaded_at',
        )

    def get_document_file(self, instance):
        if not instance.document_file:
            return None
        url = reverse(
            'driver_document_file',
            kwargs={'document_id': instance.pk},
        )
        request = self.context.get('request')
        return request.build_absolute_uri(url) if request else url


class DriverProfileSerializer(serializers.ModelSerializer):
    documents = DriverDocumentSerializer(many=True, read_only=True)
    vehicle_type = VehicleTypeSerializer(read_only=True)

    class Meta:
        model = DriverProfile
        fields = (
            'id', 'user', 'full_name', 'phone_number', 'license_number',
            'kebele_id_number', 'address', 'date_of_birth', 'vehicle_plate',
            'bajaj_model', 'vehicle_type', 'vehicle_color',
            'vehicle_production_year', 'profile_photo_url', 'vehicle_photo_url',
            'kebele',
            'is_online', 'current_latitude', 'current_longitude',
            'last_seen_at',
            'last_oil_change_date', 'vehicle_inspection_expiry',
            'insurance_renewal_date',
            'average_rating', 'total_trips_completed', 'total_cancellations',
            'status', 'rejection_reason', 'is_flagged_for_review', 'flag_reason',
            'documents', 'created_at'
        )

    def to_representation(self, instance):
        ret = super().to_representation(instance)
        request = self.context.get('request')
        trip = self.context.get('trip')

        # Privacy Policy for Driver PII (license & kebele_id): Only visible to owner driver or admin
        if request and request.user and request.user.is_authenticated:
            is_owner = (instance.user == request.user)
            is_admin = (getattr(request.user, 'role', None) == 'admin' or request.user.is_staff)

            # Check if request is from the passenger of an assigned active trip
            is_assigned_passenger = False
            if trip:
                is_assigned_passenger = (trip.passenger == request.user and trip.status in ['accepted', 'arrived', 'started', 'completed'])

            if not (is_owner or is_admin):
                ret.pop('license_number', None)
                ret.pop('kebele_id_number', None)
                ret.pop('documents', None)
                ret.pop('address', None)
                ret.pop('date_of_birth', None)
                ret.pop('profile_photo_url', None)
                ret.pop('vehicle_photo_url', None)
                if not is_assigned_passenger:
                    ret.pop('phone_number', None)
        else:
            ret.pop('license_number', None)
            ret.pop('kebele_id_number', None)
            ret.pop('documents', None)
            ret.pop('phone_number', None)
            ret.pop('address', None)
            ret.pop('date_of_birth', None)
            ret.pop('profile_photo_url', None)
            ret.pop('vehicle_photo_url', None)

        return ret


class DriverLocationUpdateSerializer(serializers.Serializer):
    latitude = serializers.FloatField(min_value=10.0, max_value=10.6, required=False)
    longitude = serializers.FloatField(min_value=37.5, max_value=38.0, required=False)
    is_online = serializers.BooleanField(required=True)
