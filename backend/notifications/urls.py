"""
URL routes for notifications API.
"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import (
    FCMTokenViewSet,
    NotificationLogViewSet,
    send_notification_view,
    send_topic_notification_view,
    notification_stats_view
)

router = DefaultRouter()
router.register(r'tokens', FCMTokenViewSet, basename='fcm-token')
router.register(r'logs', NotificationLogViewSet, basename='notification-log')

urlpatterns = [
    path('', include(router.urls)),
    path('send/', send_notification_view, name='send-notification'),
    path('send-topic/', send_topic_notification_view, name='send-topic-notification'),
    path('stats/', notification_stats_view, name='notification-stats'),
]
