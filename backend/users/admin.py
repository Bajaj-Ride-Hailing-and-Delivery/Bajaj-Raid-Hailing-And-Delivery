from django.contrib import admin
from .models import User, DriverProfile, DriverDocument, VehicleType


@admin.register(VehicleType)
class VehicleTypeAdmin(admin.ModelAdmin):
    list_display = ('name', 'code', 'is_active', 'is_supported')
    list_filter = ('is_active', 'is_supported')
    search_fields = ('name', 'code')
    readonly_fields = ('is_supported',)

@admin.register(User)
class UserAdmin(admin.ModelAdmin):
    list_display = ('username', 'full_name', 'role', 'is_approved', 'created_at')
    list_filter = ('role', 'is_approved')
    search_fields = ('username', 'full_name', 'phone_number')

@admin.register(DriverProfile)
class DriverProfileAdmin(admin.ModelAdmin):
    list_display = ('full_name', 'vehicle_plate', 'status', 'is_online', 'average_rating', 'total_trips_completed')
    list_filter = ('status', 'is_online', 'kebele')
    search_fields = ('full_name', 'vehicle_plate', 'license_number', 'phone_number')

@admin.register(DriverDocument)
class DriverDocumentAdmin(admin.ModelAdmin):
    list_display = ('driver', 'doc_type', 'uploaded_at')
    list_filter = ('doc_type',)
