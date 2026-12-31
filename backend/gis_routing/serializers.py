from rest_framework import serializers
from .models import Landmark, Junction, RoadSegment

class LandmarkSerializer(serializers.ModelSerializer):
    class Meta:
        model = Landmark
        fields = ('id', 'name_en', 'name_am', 'category', 'kebele', 'latitude', 'longitude', 'description')


class JunctionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Junction
        fields = ('junction_id', 'name', 'latitude', 'longitude')


class RoadSegmentSerializer(serializers.ModelSerializer):
    class Meta:
        model = RoadSegment
        fields = (
            'id', 'name', 'road_class', 'start_junction', 'end_junction',
            'distance_meters', 'surface_type', 'condition_index', 'speed_limit_kmh',
            'is_bidirectional', 'estimated_speed_kmh', 'travel_time_seconds'
        )


class RouteEstimateInputSerializer(serializers.Serializer):
    pickup_latitude = serializers.FloatField(min_value=10.0, max_value=10.6)
    pickup_longitude = serializers.FloatField(min_value=37.5, max_value=38.0)
    dropoff_latitude = serializers.FloatField(min_value=10.0, max_value=10.6)
    dropoff_longitude = serializers.FloatField(min_value=37.5, max_value=38.0)
    is_delivery = serializers.BooleanField(default=False)


class AIRouteOptimizationInputSerializer(RouteEstimateInputSerializer):
    goal = serializers.ChoiceField(
        choices=('balanced', 'time', 'distance'),
        default='balanced',
    )
    departure_time = serializers.DateTimeField(required=False)
