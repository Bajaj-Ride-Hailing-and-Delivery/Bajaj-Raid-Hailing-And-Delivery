from django.contrib import admin
from .models import Landmark, Junction, RoadSegment, RoadClass

@admin.register(Landmark)
class LandmarkAdmin(admin.ModelAdmin):
    list_display = ('name_en', 'name_am', 'category', 'kebele', 'latitude', 'longitude')
    list_filter = ('category', 'kebele')
    search_fields = ('name_en', 'name_am', 'kebele')

@admin.register(Junction)
class JunctionAdmin(admin.ModelAdmin):
    list_display = ('junction_id', 'name', 'latitude', 'longitude')
    search_fields = ('junction_id', 'name')

@admin.register(RoadSegment)
class RoadSegmentAdmin(admin.ModelAdmin):
    list_display = ('name', 'start_junction', 'end_junction', 'distance_meters', 'surface_type', 'condition_index', 'speed_limit_kmh')
    list_filter = ('surface_type', 'condition_index')

admin.site.register(RoadClass)
