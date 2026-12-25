"""
Firebase Cloud Messaging (FCM) Service
Handles sending push notifications to mobile apps via Firebase Admin SDK.
"""

import firebase_admin
from firebase_admin import credentials, messaging
from django.conf import settings
import logging
from typing import List, Dict, Optional
from .models import FCMToken, NotificationLog
from users.models import User

logger = logging.getLogger(__name__)


class FCMService:
    """
    Singleton service for Firebase Cloud Messaging operations.
    """
    _instance = None
    _initialized = False

    def __new__(cls):
        if cls._instance is None:
            cls._instance = super(FCMService, cls).__new__(cls)
        return cls._instance

    def __init__(self):
        if not FCMService._initialized:
            self.initialize_firebase()
            FCMService._initialized = True

    def initialize_firebase(self):
        """
        Initialize Firebase Admin SDK with service account credentials.
        """
        try:
            # Check if Firebase is already initialized
            if not firebase_admin._apps:
                cred_path = getattr(settings, 'FIREBASE_SERVICE_ACCOUNT_KEY', None)
                
                if cred_path:
                    cred = credentials.Certificate(cred_path)
                    firebase_admin.initialize_app(cred)
                    logger.info("✅ Firebase Admin SDK initialized successfully")
                else:
                    logger.warning("⚠️ FIREBASE_SERVICE_ACCOUNT_KEY not set in settings. FCM disabled.")
        except Exception as e:
            logger.error(f"❌ Failed to initialize Firebase Admin SDK: {e}")

    def send_to_user(
        self,
        user: User,
        title: str,
        body: str,
        data: Optional[Dict] = None,
        priority: str = 'high'
    ) -> Dict[str, int]:
        """
        Send notification to all active devices of a user.

        Args:
            user: User object to send notification to
            title: Notification title
            body: Notification body text
            data: Optional custom data payload
            priority: 'high' or 'normal' (default: 'high')

        Returns:
            Dict with 'success' and 'failure' counts
        """
        if data is None:
            data = {}

        # Get all active FCM tokens for this user
        tokens = FCMToken.objects.filter(user=user, is_active=True).values_list('token', flat=True)
        
        if not tokens:
            logger.warning(f"⚠️ No active FCM tokens for user {user.username}")
            return {'success': 0, 'failure': 0}

        # Send to all tokens
        result = self.send_multicast(
            tokens=list(tokens),
            title=title,
            body=body,
            data=data,
            priority=priority
        )

        # Log notification
        status = 'sent' if result['success'] > 0 else 'failed'
        NotificationLog.objects.create(
            user=user,
            title=title,
            body=body,
            data=data,
            status=status,
            error_message=result.get('error', None)
        )

        return result

    def send_multicast(
        self,
        tokens: List[str],
        title: str,
        body: str,
        data: Optional[Dict] = None,
        priority: str = 'high'
    ) -> Dict[str, int]:
        """
        Send notification to multiple device tokens.

        Args:
            tokens: List of FCM device tokens
            title: Notification title
            body: Notification body
            data: Optional custom data
            priority: 'high' or 'normal'

        Returns:
            Dict with 'success' and 'failure' counts
        """
        if not tokens:
            return {'success': 0, 'failure': 0}

        if data is None:
            data = {}

        # Convert all data values to strings (FCM requirement)
        data = {k: str(v) for k, v in data.items()}

        try:
            message = messaging.MulticastMessage(
                notification=messaging.Notification(
                    title=title,
                    body=body
                ),
                data=data,
                android=messaging.AndroidConfig(
                    priority=priority,
                    notification=messaging.AndroidNotification(
                        sound='default',
                        channel_id='trip_notifications'
                    )
                ),
                apns=messaging.APNSConfig(
                    payload=messaging.APNSPayload(
                        aps=messaging.Aps(
                            sound='default',
                            badge=1
                        )
                    )
                ),
                tokens=tokens
            )

            response = messaging.send_multicast(message)
            
            # Mark failed tokens as inactive
            if response.failure_count > 0:
                for idx, result in enumerate(response.responses):
                    if not result.success:
                        token = tokens[idx]
                        error_code = result.exception.code if result.exception else 'unknown'
                        
                        # Deactivate token if unregistered or invalid
                        if error_code in ['NOT_FOUND', 'INVALID_ARGUMENT', 'UNREGISTERED']:
                            FCMToken.objects.filter(token=token).update(is_active=False)
                            logger.warning(f"⚠️ Deactivated invalid token: {token[:20]}...")

            logger.info(f"✅ FCM sent: {response.success_count} success, {response.failure_count} failed")
            
            return {
                'success': response.success_count,
                'failure': response.failure_count
            }

        except Exception as e:
            logger.error(f"❌ FCM send failed: {e}")
            return {
                'success': 0,
                'failure': len(tokens),
                'error': str(e)
            }

    def send_to_topic(
        self,
        topic: str,
        title: str,
        body: str,
        data: Optional[Dict] = None
    ) -> bool:
        """
        Send notification to a topic (e.g., all drivers, all passengers).

        Args:
            topic: FCM topic name (e.g., 'drivers', 'passengers')
            title: Notification title
            body: Notification body
            data: Optional custom data

        Returns:
            bool: True if sent successfully
        """
        if data is None:
            data = {}

        # Convert all data values to strings
        data = {k: str(v) for k, v in data.items()}

        try:
            message = messaging.Message(
                notification=messaging.Notification(
                    title=title,
                    body=body
                ),
                data=data,
                topic=topic
            )

            message_id = messaging.send(message)
            logger.info(f"✅ Topic notification sent to '{topic}': {message_id}")
            return True

        except Exception as e:
            logger.error(f"❌ Topic notification failed for '{topic}': {e}")
            return False

    def subscribe_to_topic(self, tokens: List[str], topic: str) -> Dict[str, int]:
        """
        Subscribe device tokens to a topic.

        Args:
            tokens: List of FCM tokens
            topic: Topic name (e.g., 'drivers', 'passengers')

        Returns:
            Dict with 'success' and 'failure' counts
        """
        try:
            response = messaging.subscribe_to_topic(tokens, topic)
            logger.info(f"✅ Subscribed {response.success_count} devices to topic '{topic}'")
            return {
                'success': response.success_count,
                'failure': response.failure_count
            }
        except Exception as e:
            logger.error(f"❌ Topic subscription failed: {e}")
            return {'success': 0, 'failure': len(tokens)}

    def unsubscribe_from_topic(self, tokens: List[str], topic: str) -> Dict[str, int]:
        """
        Unsubscribe device tokens from a topic.

        Args:
            tokens: List of FCM tokens
            topic: Topic name

        Returns:
            Dict with 'success' and 'failure' counts
        """
        try:
            response = messaging.unsubscribe_from_topic(tokens, topic)
            logger.info(f"✅ Unsubscribed {response.success_count} devices from topic '{topic}'")
            return {
                'success': response.success_count,
                'failure': response.failure_count
            }
        except Exception as e:
            logger.error(f"❌ Topic unsubscription failed: {e}")
            return {'success': 0, 'failure': len(tokens)}


# Singleton instance
fcm_service = FCMService()
