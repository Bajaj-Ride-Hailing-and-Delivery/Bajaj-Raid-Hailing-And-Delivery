from rest_framework import serializers
from .models import User, DriverProfile, DriverDocument

class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ('id', 'username', 'phone_number', 'full_name', 'role', 'is_approved', 'created_at')

    def to_representation(self, instance):
        ret = super().to_representation(instance)
        request = self.context.get('request')
        # Privacy: Hide passenger/user phone_number unless owner or admin
        if request and request.user and request.user.is_authenticated:
            is_owner = (request.user == instance)
            is_admin = (getattr(request.user, 'role', None) == 'admin' or request.user.is_staff)
            if not (is_owner or is_admin):
                ret.pop('phone_number', None)
        else:
            ret.pop('phone_number', None)
        return ret


class DriverDocumentSerializer(serializers.ModelSerializer):
    class Meta:
        model = DriverDocument
        fields = ('id', 'doc_type', 'document_file', 'uploaded_at')


class DriverProfileSerializer(serializers.ModelSerializer):
    documents = DriverDocumentSerializer(many=True, read_only=True)

    class Meta:
        model = DriverProfile
        fields = (
            'id', 'user', 'full_name', 'phone_number', 'license_number',
            'kebele_id_number', 'vehicle_plate', 'bajaj_model', 'kebele',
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
                if not is_assigned_passenger:
                    ret.pop('phone_number', None)
        else:
            ret.pop('license_number', None)
            ret.pop('kebele_id_number', None)
            ret.pop('documents', None)
            ret.pop('phone_number', None)

        return ret


class DriverLocationUpdateSerializer(serializers.Serializer):
    latitude = serializers.FloatField(min_value=10.0, max_value=10.6, required=False)
    longitude = serializers.FloatField(min_value=37.5, max_value=38.0, required=False)
    is_online = serializers.BooleanField(required=True)
