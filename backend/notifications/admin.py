"""
Django admin interface for notifications.
"""

from django.contrib import admin
from .models import FCMToken, NotificationLog


@admin.register(FCMToken)
class FCMTokenAdmin(admin.ModelAdmin):
    list_display = ['id', 'user', 'device_type', 'is_active', 'created_at', 'last_used_at']
    list_filter = ['device_type', 'is_active', 'created_at']
    search_fields = ['user__username', 'user__email', 'token']
    readonly_fields = ['id', 'created_at', 'updated_at']
    date_hierarchy = 'created_at'

    fieldsets = (
        ('Token Information', {
            'fields': ('id', 'user', 'token', 'device_type')
        }),
        ('Status', {
            'fields': ('is_active', 'last_used_at')
        }),
        ('Timestamps', {
            'fields': ('created_at', 'updated_at'),
            'classes': ('collapse',)
        }),
    )

    def get_queryset(self, request):
        qs = super().get_queryset(request)
        return qs.select_related('user')


@admin.register(NotificationLog)
class NotificationLogAdmin(admin.ModelAdmin):
    list_display = ['id', 'user', 'title', 'status', 'sent_at']
    list_filter = ['status', 'sent_at']
    search_fields = ['user__username', 'title', 'body']
    readonly_fields = ['id', 'user', 'title', 'body', 'data', 'status', 'fcm_message_id', 'error_message', 'sent_at']
    date_hierarchy = 'sent_at'

    fieldsets = (
        ('Recipient', {
            'fields': ('id', 'user')
        }),
        ('Message', {
            'fields': ('title', 'body', 'data')
        }),
        ('Delivery Status', {
            'fields': ('status', 'fcm_message_id', 'error_message', 'sent_at')
        }),
    )

    def has_add_permission(self, request):
        # Logs are created automatically, not manually
        return False

    def has_change_permission(self, request, obj=None):
        # Logs are read-only
        return False

    def get_queryset(self, request):
        qs = super().get_queryset(request)
        return qs.select_related('user')
