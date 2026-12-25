from django.apps import AppConfig


class NotificationsConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'notifications'
    verbose_name = 'Push Notifications (FCM)'

    def ready(self):
        """
        Import signal handlers when app is ready.
        """
        import notifications.signals  # noqa
