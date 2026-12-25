"""
Notification models for tracking FCM push notifications.
"""

from django.db import models
from users.models import User
import uuid


class FCMToken(models.Model):
    """
    Stores FCM device tokens for push notifications.
    One user can have multiple devices (phone, tablet, etc.)
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='fcm_tokens')
    token = models.CharField(max_length=255, unique=True)
    device_type = models.CharField(max_length=20, choices=[
        ('android', 'Android'),
        ('ios', 'iOS'),
        ('web', 'Web')
    ], default='android')
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    last_used_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = 'fcm_tokens'
        ordering = ['-created_at']
        indexes = [
            models.Index(
                fields=['user', 'is_active'],
                name='fcm_tokens_user_id_a2b3c4_idx',
            ),
            models.Index(fields=['token'], name='fcm_tokens_token_d5e6f7_idx'),
        ]

    def __str__(self):
        return f"FCM Token for {self.user.username} ({self.device_type})"


class NotificationLog(models.Model):
    """
    Tracks all sent notifications for auditing and debugging.
    """
    STATUS_CHOICES = [
        ('sent', 'Sent Successfully'),
        ('failed', 'Failed'),
        ('pending', 'Pending'),
    ]

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='notifications')
    title = models.CharField(max_length=100)
    body = models.TextField()
    data = models.JSONField(default=dict, blank=True)  # Custom payload data
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='pending')
    fcm_message_id = models.CharField(max_length=255, blank=True, null=True)
    error_message = models.TextField(blank=True, null=True)
    sent_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'notification_logs'
        ordering = ['-sent_at']
        indexes = [
            models.Index(
                fields=['user', 'status'],
                name='notificatio_user_id_e9e1c3_idx',
            ),
            models.Index(fields=['sent_at'], name='notificatio_sent_at_4c5b2a_idx'),
        ]

    def __str__(self):
        return f"{self.title} to {self.user.username} - {self.status}"
