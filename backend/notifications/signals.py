"""
Signal handlers for automatic notifications on trip events.
"""

from django.db.models.signals import post_save, pre_save
from django.dispatch import receiver
from trips.models import Trip, Rating, EmergencyAlert
from .fcm_service import fcm_service
from .notification_templates import NotificationTemplates
import logging

logger = logging.getLogger(__name__)


@receiver(post_save, sender=Trip)
def notify_on_trip_status_change(sender, instance, created, **kwargs):
    """
    Send notifications when trip status changes.
    """
    trip = instance
    
    # Skip if no status change
    if not created and not hasattr(trip, '_status_changed'):
        return
    
    try:
        # 1. NEW TRIP REQUEST → Notify nearby drivers
        if trip.status == 'requested' and created:
            if trip.driver:
                # Specific driver request (not broadcast)
                notification = NotificationTemplates.new_trip_request(
                    passenger_name=trip.passenger.get_full_name() or trip.passenger.username,
                    pickup_location=trip.pickup_landmark_name,
                    fare_etb=trip.fare_estimate_etb
                )
                fcm_service.send_to_user(
                    user=trip.driver.user,
                    title=notification['title'],
                    body=notification['body'],
                    data={
                        'trip_id': str(trip.id),
                        'type': 'trip_request',
                        'pickup_lat': str(trip.pickup_latitude),
                        'pickup_lng': str(trip.pickup_longitude),
                        'fare': str(trip.fare_estimate_etb)
                    }
                )
        
        # 2. TRIP ACCEPTED → Notify passenger
        elif trip.status == 'accepted':
            if trip.driver:
                driver_profile = trip.driver
                notification = NotificationTemplates.trip_accepted(
                    driver_name=driver_profile.full_name or driver_profile.user.username,
                    vehicle_type=driver_profile.bajaj_model,
                    plate_number=driver_profile.vehicle_plate,
                    eta_minutes=int(trip.estimated_duration_minutes)
                )
                fcm_service.send_to_user(
                    user=trip.passenger,
                    title=notification['title'],
                    body=notification['body'],
                    data={
                        'trip_id': str(trip.id),
                        'type': 'trip_accepted',
                        'driver_id': str(driver_profile.user.id),
                        'driver_phone': driver_profile.phone_number,
                        'vehicle_type': driver_profile.bajaj_model,
                        'plate_number': driver_profile.vehicle_plate
                    }
                )
        
        # 3. DRIVER ARRIVED → Notify passenger
        elif trip.status == 'arrived':
            if trip.driver:
                notification = NotificationTemplates.driver_arrived(
                    driver_name=trip.driver.full_name or trip.driver.user.username
                )
                fcm_service.send_to_user(
                    user=trip.passenger,
                    title=notification['title'],
                    body=notification['body'],
                    data={
                        'trip_id': str(trip.id),
                        'type': 'driver_arrived'
                    }
                )
        
        # 4. TRIP STARTED → Notify passenger
        elif trip.status == 'started':
            notification = NotificationTemplates.trip_started(
                dropoff_location=trip.dropoff_landmark_name
            )
            fcm_service.send_to_user(
                user=trip.passenger,
                title=notification['title'],
                body=notification['body'],
                data={
                    'trip_id': str(trip.id),
                    'type': 'trip_started',
                    'dropoff_lat': str(trip.dropoff_latitude),
                    'dropoff_lng': str(trip.dropoff_longitude)
                }
            )
        
        # 5. TRIP COMPLETED → Notify both passenger and driver
        elif trip.status == 'completed':
            # Notify passenger
            notification = NotificationTemplates.trip_completed(
                fare_etb=trip.fare_amount_etb,
                payment_method=trip.payment_method
            )
            fcm_service.send_to_user(
                user=trip.passenger,
                title=notification['title'],
                body=notification['body'],
                data={
                    'trip_id': str(trip.id),
                    'type': 'trip_completed',
                    'fare': str(trip.fare_amount_etb),
                    'payment_method': trip.payment_method
                }
            )
            
        
        # 6. TRIP CANCELLED → Notify other party
        elif trip.status == 'cancelled':
            notification = NotificationTemplates.trip_cancelled(
                cancelled_by=trip.cancelled_by or 'system'
            )
            
            # Notify passenger if driver cancelled
            if trip.cancelled_by == 'driver':
                fcm_service.send_to_user(
                    user=trip.passenger,
                    title=notification['title'],
                    body=notification['body'],
                    data={
                        'trip_id': str(trip.id),
                        'type': 'trip_cancelled'
                    }
                )
            
            # Notify driver if passenger cancelled
            elif trip.cancelled_by == 'passenger' and trip.driver:
                fcm_service.send_to_user(
                    user=trip.driver.user,
                    title=notification['title'],
                    body=notification['body'],
                    data={
                        'trip_id': str(trip.id),
                        'type': 'trip_cancelled'
                    }
                )
    
    except Exception as e:
        logger.error(f"❌ Failed to send trip notification: {e}")


@receiver(pre_save, sender=Trip)
def track_status_change(sender, instance, **kwargs):
    """
    Track if status field changed (to trigger notification in post_save).
    """
    if instance.pk:
        try:
            old_instance = Trip.objects.get(pk=instance.pk)
            if old_instance.status != instance.status:
                instance._status_changed = True
            if old_instance.payment_status != instance.payment_status:
                instance._payment_status_changed = True
        except Trip.DoesNotExist:
            pass


@receiver(post_save, sender=Trip)
def notify_driver_on_payment_confirmation(sender, instance, created, **kwargs):
    if created or not hasattr(instance, '_payment_status_changed'):
        return
    if instance.payment_status != 'paid' or not instance.driver:
        return

    notification = NotificationTemplates.payment_received(
        amount_etb=instance.fare_amount_etb,
        payment_method=instance.payment_method,
    )
    fcm_service.send_to_user(
        user=instance.driver.user,
        title=notification['title'],
        body=notification['body'],
        data={
            'trip_id': str(instance.id),
            'type': 'payment_received',
            'amount': str(instance.fare_amount_etb),
        },
    )


@receiver(post_save, sender=Rating)
def notify_on_rating(sender, instance, created, **kwargs):
    """
    Notify driver when they receive a rating.
    """
    if created:
        try:
            notification = NotificationTemplates.rating_received(
                score=instance.score,
                comment=instance.comment or ''
            )
            fcm_service.send_to_user(
                user=instance.driver.user,
                title=notification['title'],
                body=notification['body'],
                data={
                    'trip_id': str(instance.trip.id),
                    'type': 'rating_received',
                    'score': str(instance.score)
                }
            )
        except Exception as e:
            logger.error(f"❌ Failed to send rating notification: {e}")


@receiver(post_save, sender=EmergencyAlert)
def notify_on_sos(sender, instance, created, **kwargs):
    """
    Send urgent notification to admin when SOS is triggered.
    """
    if created:
        try:
            location_str = f"{instance.latitude:.4f}, {instance.longitude:.4f}"
            notification = NotificationTemplates.sos_alert(
                trip_id=str(instance.trip.id),
                location=location_str
            )
            
            # Send to admin topic
            fcm_service.send_to_topic(
                topic='admin',
                title=notification['title'],
                body=notification['body'],
                data={
                    'trip_id': str(instance.trip.id),
                    'alert_id': str(instance.id),
                    'latitude': str(instance.latitude),
                    'longitude': str(instance.longitude),
                    'type': 'sos_alert',
                    'priority': 'urgent'
                }
            )
        except Exception as e:
            logger.error(f"❌ Failed to send SOS notification: {e}")
