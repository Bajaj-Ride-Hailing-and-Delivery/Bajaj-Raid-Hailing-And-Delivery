from django.db import models
from django.core.exceptions import ValidationError
import uuid

class RoadClass(models.Model):
    CLASS_CHOICES = (
        ('primary', 'Primary Road (Main Arterial)'),
        ('secondary', 'Secondary Road (Connecting Connector)'),
        ('local', 'Local Road (Neighborhood Street)'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    name = models.CharField(max_length=50, choices=CLASS_CHOICES, unique=True, default='secondary')
    base_speed_kmh = models.FloatField(default=30.0)
    description = models.CharField(max_length=150, blank=True)

    def __str__(self):
        return f"{self.get_name_display()} ({self.base_speed_kmh} km/h)"


class Landmark(models.Model):
    CATEGORY_CHOICES = (
        ('DM-R', 'Religious Sites'),
        ('DM-E', 'Education'),
        ('DM-G', 'Government Offices'),
        ('DM-M', 'Markets & Commercial'),
        ('DM-T', 'Transport Hubs'),
        ('DM-L', 'Landmarks & Parks'),
        ('DM-W', 'Water & Environment'),
        ('DM-N', 'Neighborhoods'),
        ('DM-H', 'Health Facilities'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    name_en = models.CharField(max_length=150)
    name_am = models.CharField(max_length=150)
    category = models.CharField(max_length=50, choices=CATEGORY_CHOICES, default='DM-L')
    kebele = models.CharField(max_length=50, default='Kebele 01')
    latitude = models.FloatField()
    longitude = models.FloatField()
    description = models.TextField(blank=True, null=True)
    nearest_junction = models.ForeignKey(
        'Junction',
        on_delete=models.SET_NULL,
        null=True, blank=True,
        related_name='snapped_landmarks',
        help_text='Nearest road junction for routing snap (FR-CORE-05)'
    )

    class Meta:
        indexes = [
            models.Index(fields=['name_en']),
            models.Index(fields=['name_am']),
            models.Index(fields=['category']),
            models.Index(fields=['kebele']),
        ]

    def clean(self):
        # Coordinate validation for Debre Markos region (Approx Lat 10.0-10.6, Lng 37.5-38.0)
        if not (10.0 <= self.latitude <= 10.6):
            raise ValidationError({'latitude': 'Latitude must be within Debre Markos area (10.0 to 10.6).'})
        if not (37.5 <= self.longitude <= 38.0):
            raise ValidationError({'longitude': 'Longitude must be within Debre Markos area (37.5 to 38.0).'})

    def __str__(self):
        return f"{self.name_en} / {self.name_am} ({self.kebele})"


class Junction(models.Model):
    junction_id = models.CharField(max_length=50, primary_key=True)
    name = models.CharField(max_length=100, blank=True, null=True)
    latitude = models.FloatField()
    longitude = models.FloatField()

    class Meta:
        indexes = [
            models.Index(fields=['latitude', 'longitude']),
        ]

    def clean(self):
        if not (10.0 <= self.latitude <= 10.6):
            raise ValidationError({'latitude': 'Latitude must be within Debre Markos region (10.0 to 10.6).'})
        if not (37.5 <= self.longitude <= 38.0):
            raise ValidationError({'longitude': 'Longitude must be within Debre Markos region (37.5 to 38.0).'})

    def __str__(self):
        return f"Junction {self.junction_id} ({self.latitude}, {self.longitude})"


class RoadSegment(models.Model):
    SURFACE_CHOICES = (
        ('asphalt', 'Asphalt'),
        ('cobblestone', 'Cobblestone'),
        ('gravel', 'Gravel'),
    )
    CONDITION_CHOICES = (
        ('good', 'Good'),
        ('damaged', 'Damaged'),
        ('rough', 'Rough'),
        ('poor', 'Poor'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    name = models.CharField(max_length=150, blank=True, default='Unnamed Road Segment')
    road_class = models.ForeignKey(RoadClass, on_delete=models.SET_NULL, null=True, blank=True, related_name='segments')
    start_junction = models.ForeignKey(Junction, on_delete=models.CASCADE, related_name='outgoing_segments')
    end_junction = models.ForeignKey(Junction, on_delete=models.CASCADE, related_name='incoming_segments')
    distance_meters = models.FloatField()
    surface_type = models.CharField(max_length=20, choices=SURFACE_CHOICES, default='asphalt')
    condition_index = models.CharField(max_length=20, choices=CONDITION_CHOICES, default='good')
    speed_limit_kmh = models.FloatField(default=30.0)
    is_bidirectional = models.BooleanField(default=True)

    def clean(self):
        if self.distance_meters <= 0:
            raise ValidationError({'distance_meters': 'Distance must be positive.'})
        if self.speed_limit_kmh <= 0 or self.speed_limit_kmh > 100:
            raise ValidationError({'speed_limit_kmh': 'Speed limit must be between 5 and 100 km/h.'})
        if self.start_junction == self.end_junction:
            raise ValidationError({'end_junction': 'Start and End junctions must be different.'})

    @property
    def estimated_speed_kmh(self):
        """Calculates estimated effective speed based on surface type and condition index."""
        base = self.speed_limit_kmh
        if self.road_class:
            base = self.road_class.base_speed_kmh

        # Surface multipliers
        surface_mult = 1.0 if self.surface_type == 'asphalt' else (0.75 if self.surface_type == 'cobblestone' else 0.55)
        # Agreed Condition multipliers: Good (1.0), Damaged (0.8), Rough (0.6), Poor (0.4)
        cond_mult = 1.0 if self.condition_index == 'good' else (0.8 if self.condition_index == 'damaged' else (0.6 if self.condition_index == 'rough' else 0.4))

        return max(5.0, base * surface_mult * cond_mult)

    @property
    def travel_time_seconds(self):
        """Calculates travel time along this segment in seconds."""
        speed_m_per_s = (self.estimated_speed_kmh * 1000.0) / 3600.0
        return self.distance_meters / speed_m_per_s

    def __str__(self):
        return f"Segment {self.start_junction.junction_id} -> {self.end_junction.junction_id} ({self.distance_meters}m, {self.surface_type}, {self.condition_index})"
