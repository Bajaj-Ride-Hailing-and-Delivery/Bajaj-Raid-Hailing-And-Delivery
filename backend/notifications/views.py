"""
API views for FCM notification management.
"""

from rest_framework import status, viewsets
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated, IsAdminUser
from django.shortcuts import get_object_or_404
from .models import FCMToken, NotificationLog
from .serializers import FCMTokenSerializer, SendNotificationSerializer, NotificationLogSerializer
from .fcm_service import fcm_service
from users.models import User
import logging

logger = logging.getLogger(__name__)


class FCMTokenViewSet(viewsets.ModelViewSet):
    """
    ViewSet for managing FCM device tokens.
    """
    serializer_class = FCMTokenSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        """
        Users can only see their own tokens.
        Admins can see all tokens.
        """
        if self.request.user.is_staff:
            return FCMToken.objects.all()
        return FCMToken.objects.filter(user=self.request.user)

    @action(detail=False, methods=['post'])
    def register(self, request):
        """
        Register or update FCM token for current user.
        
        POST /api/notifications/tokens/register/
        {
            "token": "fcm_device_token_string",
            "device_type": "android"  // or "ios", "web"
        }
        """
        serializer = self.get_serializer(data=request.data, context={'request': request})
        
        if serializer.is_valid():
            token_instance = serializer.save()
            
            # Subscribe to role-specific topic
            role = 'drivers' if hasattr(request.user, 'driver_profile') else 'passengers'
            fcm_service.subscribe_to_topic([token_instance.token], role)
            
            logger.info(f"✅ FCM token registered for {request.user.username} ({role})")
            
            return Response({
                'message': 'Token registered successfully',
                'token_id': token_instance.id,
                'subscribed_to': role
            }, status=status.HTTP_201_CREATED)
        
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=['post'])
    def deactivate(self, request, pk=None):
        """
        Deactivate an FCM token (e.g., when user logs out).
        
        POST /api/notifications/tokens/{id}/deactivate/
        """
        token = self.get_object()
        
        if token.user != request.user and not request.user.is_staff:
            return Response(
                {'error': 'You can only deactivate your own tokens'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        token.is_active = False
        token.save()
        
        return Response({'message': 'Token deactivated successfully'})


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsAdminUser])
def send_notification_view(request):
    """
    Manually send notification to a user (Admin only).
    
    POST /api/notifications/send/
    {
        "user_id": "uuid",
        "title": "Notification Title",
        "body": "Notification body text",
        "data": {"key": "value"},  // optional
        "priority": "high"  // optional, default: "high"
    }
    """
    serializer = SendNotificationSerializer(data=request.data)
    
    if not serializer.is_valid():
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
    
    user_id = serializer.validated_data['user_id']
    title = serializer.validated_data['title']
    body = serializer.validated_data['body']
    data = serializer.validated_data.get('data', {})
    priority = serializer.validated_data.get('priority', 'high')
    
    user = get_object_or_404(User, id=user_id)
    
    result = fcm_service.send_to_user(
        user=user,
        title=title,
        body=body,
        data=data,
        priority=priority
    )
    
    if result['success'] > 0:
        return Response({
            'message': 'Notification sent successfully',
            'success_count': result['success'],
            'failure_count': result['failure']
        }, status=status.HTTP_200_OK)
    else:
        return Response({
            'error': 'Failed to send notification',
            'details': result.get('error', 'No active tokens found')
        }, status=status.HTTP_400_BAD_REQUEST)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsAdminUser])
def send_topic_notification_view(request):
    """
    Send notification to a topic (Admin only).
    
    POST /api/notifications/send-topic/
    {
        "topic": "drivers",  // or "passengers"
        "title": "Announcement",
        "body": "Message to all users",
        "data": {}  // optional
    }
    """
    topic = request.data.get('topic')
    title = request.data.get('title')
    body = request.data.get('body')
    data = request.data.get('data', {})
    
    if not all([topic, title, body]):
        return Response(
            {'error': 'topic, title, and body are required'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    success = fcm_service.send_to_topic(
        topic=topic,
        title=title,
        body=body,
        data=data
    )
    
    if success:
        return Response({'message': f'Notification sent to topic "{topic}"'})
    else:
        return Response(
            {'error': 'Failed to send topic notification'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


class NotificationLogViewSet(viewsets.ReadOnlyModelViewSet):
    """
    Read-only view for notification history.
    """
    serializer_class = NotificationLogSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        """
        Users see their own notifications.
        Admins see all notifications.
        """
        if self.request.user.is_staff:
            return NotificationLog.objects.all()
        return NotificationLog.objects.filter(user=self.request.user)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def notification_stats_view(request):
    """
    Get notification statistics for current user.
    
    GET /api/notifications/stats/
    """
    user = request.user
    
    stats = {
        'active_tokens': FCMToken.objects.filter(user=user, is_active=True).count(),
        'total_sent': NotificationLog.objects.filter(user=user, status='sent').count(),
        'total_failed': NotificationLog.objects.filter(user=user, status='failed').count(),
        'recent_notifications': NotificationLogSerializer(
            NotificationLog.objects.filter(user=user).order_by('-sent_at')[:5],
            many=True
        ).data
    }
    
    return Response(stats)
