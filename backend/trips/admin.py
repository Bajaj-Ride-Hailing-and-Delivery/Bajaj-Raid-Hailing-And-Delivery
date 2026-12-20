from django.contrib import admin
from .models import Tariff, Trip, TripStateLog, Rating, CancellationLog

@admin.register(Tariff)
class TariffAdmin(admin.ModelAdmin):
    list_display = ('name', 'base_fare_etb', 'delivery_base_fare_etb', 'per_km_rate_etb', 'min_fare_etb', 'is_active')

@admin.register(Trip)
class TripAdmin(admin.ModelAdmin):
    list_display = ('id', 'trip_type', 'status', 'pickup_landmark_name', 'dropoff_landmark_name', 'fare_amount_etb', 'created_at')
    list_filter = ('trip_type', 'status')
    search_fields = ('pickup_landmark_name', 'dropoff_landmark_name', 'delivery_code')

admin.site.register(TripStateLog)
admin.site.register(Rating)
admin.site.register(CancellationLog)
