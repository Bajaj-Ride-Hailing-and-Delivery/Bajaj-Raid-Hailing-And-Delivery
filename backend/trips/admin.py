from django.contrib import admin
from .models import (
    ActivityAuditLog,
    CancellationLog,
    DriverIncentiveAward,
    PromoCode,
    PromoRedemption,
    Rating,
    RewardSettings,
    Tariff,
    Trip,
    TripStateLog,
)

@admin.register(ActivityAuditLog)
class ActivityAuditLogAdmin(admin.ModelAdmin):
    list_display = ('created_at', 'actor', 'actor_role', 'action', 'object_type', 'object_id')
    list_filter = ('actor_role', 'action', 'object_type')
    search_fields = ('object_id', 'actor__username')
    readonly_fields = (
        'actor',
        'actor_role',
        'action',
        'object_type',
        'object_id',
        'metadata',
        'created_at',
    )

    def has_add_permission(self, request):
        return False

    def has_change_permission(self, request, obj=None):
        return False


@admin.register(PromoCode)
class PromoCodeAdmin(admin.ModelAdmin):
    list_display = (
        'code',
        'discount_type',
        'discount_value',
        'is_active',
        'starts_at',
        'expires_at',
        'max_redemptions',
        'max_per_passenger',
    )
    list_filter = ('is_active', 'discount_type', 'trip_type')
    search_fields = ('code',)


@admin.register(PromoRedemption)
class PromoRedemptionAdmin(admin.ModelAdmin):
    list_display = ('promo_code', 'passenger', 'trip', 'discount_etb', 'status', 'created_at')
    list_filter = ('status', 'promo_code')
    search_fields = ('promo_code__code', 'passenger__username', 'trip__id')
    readonly_fields = ('promo_code', 'passenger', 'trip', 'discount_etb', 'created_at', 'redeemed_at')


@admin.register(RewardSettings)
class RewardSettingsAdmin(admin.ModelAdmin):
    list_display = (
        'loyalty_enabled',
        'loyalty_rate_percent',
        'incentive_enabled',
        'incentive_weekly_trip_target',
        'incentive_bonus_etb',
        'incentive_weekly_budget_etb',
        'updated_at',
    )


@admin.register(DriverIncentiveAward)
class DriverIncentiveAwardAdmin(admin.ModelAdmin):
    list_display = ('driver', 'week_start', 'qualifying_trip_count', 'amount_etb', 'created_at')
    list_filter = ('week_start',)
    search_fields = ('driver__full_name', 'driver__vehicle_plate')
    readonly_fields = ('settings', 'driver', 'week_start', 'qualifying_trip_count', 'amount_etb', 'created_at')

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
