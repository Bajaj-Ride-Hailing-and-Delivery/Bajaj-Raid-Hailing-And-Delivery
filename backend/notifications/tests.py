from unittest.mock import patch

from django.contrib.auth import get_user_model
from rest_framework import status
from rest_framework.test import APITestCase

from notifications.models import FCMToken


class FCMTokenRegistrationTests(APITestCase):
    @patch('notifications.views.fcm_service.subscribe_to_topic')
    def test_registration_stores_token_and_subscribes_by_user_role(
        self,
        subscribe_to_topic,
    ):
        user_model = get_user_model()
        for role, expected_topic in (
            ('passenger', 'passengers'),
            ('driver', 'drivers'),
        ):
            with self.subTest(role=role):
                user = user_model.objects.create_user(
                    username=f'{role}-fcm-user',
                    password='password123',
                    role=role,
                )
                self.client.force_authenticate(user)
                token_value = f'{role}-device-token'
                response = self.client.post(
                    '/api/notifications/tokens/register/',
                    {'token': token_value, 'device_type': 'android'},
                    format='json',
                )

                self.assertEqual(response.status_code, status.HTTP_201_CREATED)
                token = FCMToken.objects.get(token=token_value)
                self.assertEqual(token.user, user)
                self.assertTrue(token.is_active)
                subscribe_to_topic.assert_called_with(
                    [token_value],
                    expected_topic,
                )
