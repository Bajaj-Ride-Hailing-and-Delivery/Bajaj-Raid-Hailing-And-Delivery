"""
Serializers for notifications API endpoints.
"""

from rest_framework import serializers
from .models import FCMToken, NotificationLog


class FCMTokenSerializer(serializers.ModelSerializer):
    """
    Serializer for registering/updating FCM tokens.
    """
    class Meta:
        model = FCMToken
        fields = ['id', 'token', 'device_type', 'is_active', 'created_at', 'updated_at']
        read_only_fields = ['id', 'created_at', 'updated_at']

    def create(self, validated_data):
        """
        Create or update FCM token (upsert behavior).
        """
        token = validated_data.get('token')
        user = self.context['request'].user

        # Check if token already exists for this user
        existing_token = FCMToken.objects.filter(token=token).first()
        
        if existing_token:
            # Update existing token
            existing_token.user = user
            existing_token.device_type = validated_data.get('device_type', existing_token.device_type)
            existing_token.is_active = True
            existing_token.save()
            return existing_token
        else:
            # Create new token
            validated_data['user'] = user
            return super().create(validated_data)


class SendNotificationSerializer(serializers.Serializer):
    """
    Serializer for manually sending notifications (admin only).
    """
    user_id = serializers.UUIDField(required=True)
    title = serializers.CharField(max_length=100, required=True)
    body = serializers.CharField(required=True)
    data = serializers.JSONField(required=False, default=dict)
    priority = serializers.ChoiceField(choices=['high', 'normal'], default='high')


class NotificationLogSerializer(serializers.ModelSerializer):
    """
    Serializer for notification history.
    """
    user_username = serializers.CharField(source='user.username', read_only=True)

    class Meta:
        model = NotificationLog
        fields = [
            'id', 'user', 'user_username', 'title', 'body', 'data',
            'status', 'fcm_message_id', 'error_message', 'sent_at'
        ]
        read_only_fields = fields
