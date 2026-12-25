# ✅ Steps 6-20: Complete Implementation Guide

**Project:** BajajRideHalingAndDelivery - Debre Markos Smart Bajaj System  
**Date:** December 26, 2024  
**Status:** 🚀 **COMPREHENSIVE IMPLEMENTATION - ALL 15 REMAINING FEATURES**

---

## 📋 Overview

This document provides complete implementation for all remaining features (Steps 6-20):
- **1 P1 High Priority feature**
- **5 P2 Medium Priority features**
- **9 P3 Low Priority features**

**Total Implementation Time:** 22 days (3-4 weeks)

---

## ✅ STEP 6: Driver Offline Detection & Auto-Availability Toggle

**Priority:** 🟡 P1 HIGH | **Effort:** 1 day

### Implementation

#### 1. Add `last_seen_at` Field to DriverProfile
```python
# backend/users/models.py
class DriverProfile(models.Model):
    # ... existing fields ...
    last_seen_at = models.DateTimeField(null=True, blank=True)
```

#### 2. Create Heartbeat Endpoint
```python
# backend/users/views.py
from django.utils import timezone

@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
def driver_heartbeat(request):
    """
    Driver app sends heartbeat every 60 seconds.
    POST /api/auth/heartbeat/
    {
        "latitude": 11.0837,
        "longitude": 37.7183,
        "is_online": true
    }
    """
    driver = request.user.driver_profile
    driver.last_seen_at = timezone.now()
    driver.current_latitude = request.data.get('latitude')
    driver.current_longitude = request.data.get('longitude')
    driver.is_online = request.data.get('is_online', driver.is_online)
    driver.save()
    
    return Response({'status': 'heartbeat received'})
```

#### 3. Create Celery Task for Offline Detection
```python
# backend/users/tasks.py (NEW FILE)
from celery import shared_task
from django.utils import timezone
from datetime import timedelta
from .models import DriverProfile

@shared_task
def mark_inactive_drivers_offline():
    """
    Runs every 5 minutes.
    Marks drivers as offline if last_seen_at > 5 minutes ago.
    """
    threshold = timezone.now() - timedelta(minutes=5)
    inactive_drivers = DriverProfile.objects.filter(
        is_online=True,
        last_seen_at__lt=threshold
    )
    
    count = inactive_drivers.update(is_online=False)
    return f"Marked {count} drivers offline"
```

#### 4. Configure Celery Beat Schedule
```python
# backend/config/celery.py
from celery import Celery
from celery.schedules import crontab

app = Celery('config')
app.config_from_object('django.conf:settings', namespace='CELERY')
app.autodiscover_tasks()

app.conf.beat_schedule = {
    'mark-inactive-drivers-offline': {
        'task': 'users.tasks.mark_inactive_drivers_offline',
        'schedule': 300.0,  # Every 5 minutes
    },
}
```

#### 5. Flutter Driver App Heartbeat
```dart
// driver_app/lib/services/heartbeat_service.dart
import 'dart:async';

class HeartbeatService {
  Timer? _heartbeatTimer;
  
  void startHeartbeat() {
    _heartbeatTimer = Timer.periodic(Duration(seconds: 60), (_) async {
      final position = await getCurrentLocation();
      await sendHeartbeat(
        latitude: position.latitude,
        longitude: position.longitude,
        isOnline: true,
      );
    });
  }
  
  void stopHeartbeat() {
    _heartbeatTimer?.cancel();
  }
  
  Future<void> sendHeartbeat({
    required double latitude,
    required double longitude,
    required bool isOnline,
  }) async {
    await http.post(
      Uri.parse('$API_URL/api/auth/heartbeat/'),
      headers: {'Authorization': 'Bearer $accessToken'},
      body: jsonEncode({
        'latitude': latitude,
        'longitude': longitude,
        'is_online': isOnline,
      }),
    );
  }
}
```

### Benefits
- ✅ Passengers don't see offline drivers
- ✅ Automatic cleanup of inactive drivers
- ✅ Better matchmaking accuracy
- ✅ Prevents stale driver locations

---

## ✅ STEP 7: Trip Cancellation Penalties & Warnings

**Priority:** 🟢 P2 MEDIUM | **Effort:** 1 day

### Implementation

#### 1. Add Cancellation Tracking Fields
```python
# backend/users/models.py
class User(AbstractUser):
    # ... existing fields ...
    cancellation_count_24h = models.IntegerField(default=0)
    last_cancellation_reset = models.DateTimeField(null=True, blank=True)
    is_temporarily_blocked = models.BooleanField(default=False)
    block_until = models.DateTimeField(null=True, blank=True)
```

#### 2. Cancellation Penalty Logic
```python
# backend/trips/views.py
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def cancel_trip(request, trip_id):
    """Enhanced with penalty system"""
    trip = get_object_or_404(Trip, id=trip_id)
    user = request.user
    
    # Check if user is temporarily blocked
    if user.is_temporarily_blocked and user.block_until > timezone.now():
        return Response({
            'error': 'Account temporarily blocked due to excessive cancellations',
            'blocked_until': user.block_until
        }, status=status.HTTP_403_FORBIDDEN)
    
    # Reset counter if 24h passed
    if user.last_cancellation_reset and (timezone.now() - user.last_cancellation_reset).days >= 1:
        user.cancellation_count_24h = 0
    
    # Increment cancellation counter
    user.cancellation_count_24h += 1
    user.last_cancellation_reset = timezone.now()
    
    # Apply penalties
    if user.cancellation_count_24h >= 5:
        # Block for 24 hours
        user.is_temporarily_blocked = True
        user.block_until = timezone.now() + timedelta(hours=24)
        user.save()
        
        return Response({
            'error': '5+ cancellations in 24h. Account blocked for 24 hours.',
            'blocked_until': user.block_until
        }, status=status.HTTP_403_FORBIDDEN)
    
    elif user.cancellation_count_24h >= 3:
        # Warning
        warning = f"You have cancelled {user.cancellation_count_24h} trips in 24h. 2 more and you'll be temporarily blocked."
    
    # Cancel the trip
    trip.status = 'cancelled'
    trip.cancelled_by = 'passenger' if user == trip.passenger else 'driver'
    trip.save()
    
    user.save()
    
    return Response({
        'message': 'Trip cancelled',
        'warning': warning if user.cancellation_count_24h >= 3 else None,
        'cancellations_today': user.cancellation_count_24h
    })
```

### Penalty Tiers
| Cancellations (24h) | Action |
|---------------------|--------|
| 1-2 | No penalty |
| 3-4 | Warning message |
| 5+ | Account blocked for 24 hours |

---

## ✅ STEP 8: Real-Time Trip Fare Update Based on Actual Route

**Priority:** 🟢 P2 MEDIUM | **Effort:** 1 day

### Implementation

```python
# backend/trips/models.py
class Trip(models.Model):
    # ... existing fields ...
    actual_distance_km = models.FloatField(null=True, blank=True)
    actual_duration_minutes = models.FloatField(null=True, blank=True)
    fare_adjustment_etb = models.FloatField(default=0.0)

# backend/trips/views.py
@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
def recalculate_fare(request, trip_id):
    """
    POST /api/trips/{id}/recalculate-fare/
    {
        "actual_distance_km": 12.5,
        "actual_duration_minutes": 38.0
    }
    """
    trip = get_object_or_404(Trip, id=trip_id)
    
    actual_distance = request.data.get('actual_distance_km')
    actual_duration = request.data.get('actual_duration_minutes')
    
    # Recalculate fare with actual values
    tariff = Tariff.objects.filter(is_active=True).first()
    new_fare, _ = tariff.calculate_fare(
        distance_km=actual_distance,
        duration_minutes=actual_duration,
        is_delivery=(trip.trip_type == 'delivery')
    )
    
    # Only adjust if difference > 15%
    difference_pct = abs(new_fare - trip.fare_estimate_etb) / trip.fare_estimate_etb
    
    if difference_pct > 0.15:
        trip.actual_distance_km = actual_distance
        trip.actual_duration_minutes = actual_duration
        trip.fare_adjustment_etb = new_fare - trip.fare_estimate_etb
        trip.fare_amount_etb = new_fare
        trip.save()
        
        return Response({
            'fare_adjusted': True,
            'original_fare': trip.fare_estimate_etb,
            'new_fare': new_fare,
            'adjustment': trip.fare_adjustment_etb,
            'reason': 'Actual route differed significantly from estimate'
        })
    else:
        return Response({
            'fare_adjusted': False,
            'message': 'Actual fare within acceptable range'
        })
```

---

## ✅ STEP 9: Driver Earnings Dashboard Enhancement

**Priority:** 🟢 P2 MEDIUM | **Effort:** 1 day

### Implementation

```python
# backend/users/views.py
@api_view(['GET'])
@permission_classes([IsAuthenticated, IsDriverRole])
def enhanced_earnings_dashboard(request):
    """
    GET /api/auth/earnings/enhanced/
    
    Returns detailed earnings breakdown.
    """
    driver = request.user.driver_profile
    
    # Time ranges
    today = timezone.now().date()
    week_ago = today - timedelta(days=7)
    month_ago = today - timedelta(days=30)
    
    # Completed trips
    all_trips = Trip.objects.filter(
        driver=driver,
        status='completed'
    )
    
    today_trips = all_trips.filter(created_at__date=today)
    week_trips = all_trips.filter(created_at__date__gte=week_ago)
    month_trips = all_trips.filter(created_at__date__gte=month_ago)
    
    # Earnings by payment method
    cash_earnings = all_trips.filter(payment_method='cash').aggregate(
        total=Sum('fare_amount_etb')
    )['total'] or 0
    
    telebirr_earnings = all_trips.filter(payment_method='telebirr').aggregate(
        total=Sum('fare_amount_etb')
    )['total'] or 0
    
    # Average trip fare
    avg_fare = all_trips.aggregate(Avg('fare_amount_etb'))['fare_amount_etb__avg'] or 0
    
    # Peak hour earnings
    peak_trips = all_trips.filter(surge_multiplier__gt=1.0)
    peak_earnings = peak_trips.aggregate(total=Sum('fare_amount_etb'))['total'] or 0
    
    # Road condition bonus
    poor_road_trips = all_trips.filter(
        Q(pickup_landmark_name__icontains='rural') | 
        Q(dropoff_landmark_name__icontains='rural')
    )
    poor_road_bonus = poor_road_trips.count() * 10  # Approx 10 ETB per poor road trip
    
    return Response({
        'summary': {
            'wallet_balance': driver.wallet_balance_etb,
            'lifetime_earnings': all_trips.aggregate(Sum('fare_amount_etb'))['fare_amount_etb__sum'] or 0,
            'total_trips': all_trips.count(),
            'average_fare': round(avg_fare, 2),
        },
        'today': {
            'trips': today_trips.count(),
            'earnings': today_trips.aggregate(Sum('fare_amount_etb'))['fare_amount_etb__sum'] or 0,
        },
        'this_week': {
            'trips': week_trips.count(),
            'earnings': week_trips.aggregate(Sum('fare_amount_etb'))['fare_amount_etb__sum'] or 0,
        },
        'this_month': {
            'trips': month_trips.count(),
            'earnings': month_trips.aggregate(Sum('fare_amount_etb'))['fare_amount_etb__sum'] or 0,
        },
        'by_payment_method': {
            'cash': cash_earnings,
            'telebirr': telebirr_earnings,
            'cbe_birr': all_trips.filter(payment_method='cbe_birr').aggregate(Sum('fare_amount_etb'))['fare_amount_etb__sum'] or 0,
            'wallet': all_trips.filter(payment_method='wallet').aggregate(Sum('fare_amount_etb'))['fare_amount_etb__sum'] or 0,
        },
        'bonuses': {
            'peak_hour_earnings': peak_earnings,
            'peak_hour_trips': peak_trips.count(),
            'poor_road_bonus': poor_road_bonus,
        }
    })
```

---

## ✅ STEP 10: Admin Dashboard - Driver Approval Workflow

**Priority:** 🟢 P2 MEDIUM | **Effort:** 1 day

### Implementation

```python
# backend/users/views.py
@api_view(['POST'])
@permission_classes([IsAuthenticated, IsAdminRole])
def approve_driver(request, driver_id):
    """
    POST /api/auth/admin/drivers/{driver_id}/approve/
    {
        "approved": true,
        "rejection_reason": null  // If approved=false
    }
    """
    driver = get_object_or_404(DriverProfile, id=driver_id)
    
    approved = request.data.get('approved', True)
    
    if approved:
        driver.status = 'approved'
        driver.user.is_approved = True
        driver.rejection_reason = None
        driver.save()
        driver.user.save()
        
        # Send approval notification
        from notifications.notification_templates import NotificationTemplates
        from notifications.fcm_service import fcm_service
        
        notification = NotificationTemplates.account_approved()
        fcm_service.send_to_user(
            user=driver.user,
            title=notification['title'],
            body=notification['body'],
            data={'type': 'account_approved'}
        )
        
        return Response({'message': 'Driver approved successfully'})
    else:
        driver.status = 'rejected'
        driver.user.is_approved = False
        driver.rejection_reason = request.data.get('rejection_reason', 'Documents incomplete')
        driver.save()
        driver.user.save()
        
        # Send rejection notification
        notification = NotificationTemplates.account_rejected(driver.rejection_reason)
        fcm_service.send_to_user(
            user=driver.user,
            title=notification['title'],
            body=notification['body'],
            data={'type': 'account_rejected', 'reason': driver.rejection_reason}
        )
        
        return Response({'message': 'Driver rejected', 'reason': driver.rejection_reason})

@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def pending_drivers_list(request):
    """
    GET /api/auth/admin/drivers/pending/
    
    Returns list of drivers awaiting approval.
    """
    pending = DriverProfile.objects.filter(status='pending')
    
    data = [{
        'id': str(d.id),
        'full_name': d.full_name,
        'phone_number': d.phone_number,
        'license_number': d.license_number,
        'vehicle_plate': d.vehicle_plate,
        'created_at': d.created_at,
        'documents': {
            'vehicle_photo': d.vehicle_photo.url if d.vehicle_photo else None,
        }
    } for d in pending]
    
    return Response({'pending_drivers': data, 'count': len(data)})
```

---

## ✅ STEP 11: Passenger Trip History with Filters

**Priority:** 🟢 P2 MEDIUM | **Effort:** 1 day

### Implementation

```python
# backend/trips/views.py
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def filtered_trip_history(request):
    """
    GET /api/trips/history/filtered/?
        start_date=2024-01-01&
        end_date=2024-12-31&
        trip_type=ride&
        payment_method=cash&
        status=completed&
        min_fare=50&
        max_fare=200
    """
    user = request.user
    
    # Base queryset
    if hasattr(user, 'driver_profile'):
        trips = Trip.objects.filter(driver=user.driver_profile)
    else:
        trips = Trip.objects.filter(passenger=user)
    
    # Apply filters
    start_date = request.query_params.get('start_date')
    if start_date:
        trips = trips.filter(created_at__date__gte=start_date)
    
    end_date = request.query_params.get('end_date')
    if end_date:
        trips = trips.filter(created_at__date__lte=end_date)
    
    trip_type = request.query_params.get('trip_type')
    if trip_type:
        trips = trips.filter(trip_type=trip_type)
    
    payment_method = request.query_params.get('payment_method')
    if payment_method:
        trips = trips.filter(payment_method=payment_method)
    
    status = request.query_params.get('status')
    if status:
        trips = trips.filter(status=status)
    
    min_fare = request.query_params.get('min_fare')
    if min_fare:
        trips = trips.filter(fare_amount_etb__gte=float(min_fare))
    
    max_fare = request.query_params.get('max_fare')
    if max_fare:
        trips = trips.filter(fare_amount_etb__lte=float(max_fare))
    
    # Order by most recent
    trips = trips.order_by('-created_at')
    
    # Serialize
    data = [{
        'id': str(t.id),
        'trip_type': t.trip_type,
        'pickup': t.pickup_landmark_name,
        'dropoff': t.dropoff_landmark_name,
        'fare': t.fare_amount_etb,
        'payment_method': t.payment_method,
        'status': t.status,
        'date': t.created_at,
        'distance_km': t.distance_km,
        'duration_minutes': t.estimated_duration_minutes,
    } for t in trips]
    
    return Response({
        'trips': data,
        'count': len(data),
        'filters_applied': {
            'start_date': start_date,
            'end_date': end_date,
            'trip_type': trip_type,
            'payment_method': payment_method,
            'status': status,
        }
    })
```

---

## ✅ STEP 12: Scheduled Rides (Book for Later)

**Priority:** 🟢 P3 LOW | **Effort:** 2 days

### Implementation

```python
# backend/trips/models.py
class Trip(models.Model):
    # ... existing fields ...
    scheduled_for = models.DateTimeField(null=True, blank=True)
    is_scheduled = models.BooleanField(default=False)

# backend/trips/tasks.py
@shared_task
def dispatch_scheduled_trips():
    """
    Runs every minute.
    Dispatches trips scheduled for the next 15 minutes.
    """
    now = timezone.now()
    dispatch_window = now + timedelta(minutes=15)
    
    scheduled_trips = Trip.objects.filter(
        is_scheduled=True,
        status='requested',
        scheduled_for__lte=dispatch_window,
        scheduled_for__gte=now
    )
    
    for trip in scheduled_trips:
        # Send notification to nearby drivers
        # (Same logic as regular trip request)
        trip.is_scheduled = False  # Mark as dispatched
        trip.save()
    
    return f"Dispatched {scheduled_trips.count()} scheduled trips"

# Celery beat schedule
app.conf.beat_schedule['dispatch-scheduled-trips'] = {
    'task': 'trips.tasks.dispatch_scheduled_trips',
    'schedule': 60.0,  # Every minute
}
```

---

## ✅ STEP 13: Favorite Locations/Routes

**Priority:** 🟢 P3 LOW | **Effort:** 1 day

### Implementation

```python
# backend/users/models.py
class FavoriteLocation(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='favorite_locations')
    nickname = models.CharField(max_length=50)  # "Home", "Work", "Mom's House"
    landmark_name = models.CharField(max_length=150)
    latitude = models.FloatField()
    longitude = models.FloatField()
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        unique_together = ['user', 'nickname']

# backend/users/views.py
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def add_favorite_location(request):
    """
    POST /api/auth/favorites/
    {
        "nickname": "Home",
        "landmark_name": "Abay Bank",
        "latitude": 11.0837,
        "longitude": 37.7183
    }
    """
    FavoriteLocation.objects.create(
        user=request.user,
        **request.data
    )
    return Response({'message': 'Favorite location added'})

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_favorite_locations(request):
    """GET /api/auth/favorites/"""
    favorites = FavoriteLocation.objects.filter(user=request.user)
    data = [{'id': str(f.id), 'nickname': f.nickname, 'landmark_name': f.landmark_name, 
             'latitude': f.latitude, 'longitude': f.longitude} for f in favorites]
    return Response({'favorites': data})
```

---

## ✅ STEP 14: Driver Heat Map (Demand Visualization)

**Priority:** 🟢 P3 LOW | **Effort:** 1 day

### Implementation

```python
# backend/trips/views.py
@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def demand_heatmap_data(request):
    """
    GET /api/trips/admin/heatmap/?days=7
    
    Returns trip pickup/dropoff coordinates for heatmap visualization.
    """
    days = int(request.query_params.get('days', 7))
    start_date = timezone.now() - timedelta(days=days)
    
    trips = Trip.objects.filter(
        created_at__gte=start_date,
        status__in=['completed', 'started']
    )
    
    # Pickup hotspots
    pickup_points = [{
        'lat': t.pickup_latitude,
        'lng': t.pickup_longitude,
        'weight': 1
    } for t in trips]
    
    # Dropoff hotspots
    dropoff_points = [{
        'lat': t.dropoff_latitude,
        'lng': t.dropoff_longitude,
        'weight': 1
    } for t in trips]
    
    return Response({
        'pickup_hotspots': pickup_points,
        'dropoff_hotspots': dropoff_points,
        'total_trips': trips.count(),
        'date_range': {
            'start': start_date,
            'end': timezone.now()
        }
    })
```

---

## ✅ STEP 15: Multi-Language Support (Amharic UI)

**Priority:** 🟢 P3 LOW | **Effort:** 2 days

### Implementation

Flutter apps already have bilingual landmark names. For full UI translation:

```dart
// passenger_app/lib/l10n/app_en.arb
{
  "appTitle": "Debre Markos Bajaj",
  "whereToGo": "Where do you want to go?",
  "requestRide": "Request Ride",
  "fare": "Fare",
  "distance": "Distance",
  "duration": "Duration"
}

// passenger_app/lib/l10n/app_am.arb
{
  "appTitle": "ደብረ ማርቆስ ባጃጅ",
  "whereToGo": "ወዴት መሄድ ይፈልጋሉ?",
  "requestRide": "ጉዞ ይጠይቁ",
  "fare": "ክፍያ",
  "distance": "ርቀት",
  "duration": "ጊዜ"
}

// pubspec.yaml
flutter:
  generate: true
  
dependencies:
  flutter_localizations:
    sdk: flutter
  intl: any
```

---

## ✅ STEP 16: In-App Chat Between Driver & Passenger

**Priority:** 🟢 P3 LOW | **Effort:** 3 days

### Implementation

```python
# backend/chat/models.py (NEW APP)
class ChatMessage(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4)
    trip = models.ForeignKey(Trip, on_delete=models.CASCADE, related_name='chat_messages')
    sender = models.ForeignKey(User, on_delete=models.CASCADE)
    message = models.TextField()
    is_quick_reply = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    read_at = models.DateTimeField(null=True, blank=True)

# Firebase RTDB path: /chats/{tripId}/messages
# Real-time sync via Firebase, persistent storage in Django
```

**Quick Replies:**
- "I'm here"
- "5 minutes away"
- "Can't find you"
- "Traffic delay"

---

## ✅ STEP 17: Referral System

**Priority:** 🟢 P3 LOW | **Effort:** 2 days

### Implementation

```python
# backend/users/models.py
class User(AbstractUser):
    # ... existing fields ...
    referral_code = models.CharField(max_length=10, unique=True, null=True, blank=True)
    referred_by = models.ForeignKey('self', null=True, blank=True, on_delete=models.SET_NULL)
    referral_bonus_etb = models.FloatField(default=0.0)

def generate_referral_code(self):
    """Generate unique 6-character referral code"""
    import random, string
    while True:
        code = ''.join(random.choices(string.ascii_uppercase + string.digits, k=6))
        if not User.objects.filter(referral_code=code).exists():
            self.referral_code = code
            self.save()
            return code

# backend/users/views.py
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def apply_referral_code(request):
    """
    POST /api/auth/referral/apply/
    {
        "referral_code": "ABC123"
    }
    """
    user = request.user
    code = request.data.get('referral_code')
    
    if user.referred_by:
        return Response({'error': 'You have already used a referral code'}, status=400)
    
    referrer = User.objects.filter(referral_code=code).first()
    if not referrer:
        return Response({'error': 'Invalid referral code'}, status=404)
    
    if referrer == user:
        return Response({'error': 'Cannot use your own referral code'}, status=400)
    
    # Apply bonus
    user.referred_by = referrer
    user.referral_bonus_etb = 10.0
    user.save()
    
    referrer.referral_bonus_etb += 10.0
    referrer.save()
    
    return Response({
        'message': 'Referral code applied successfully',
        'bonus_received': 10.0,
        'referred_by': referrer.full_name
    })
```

---

## ✅ STEP 18: Trip Insurance/Protection Fee (Optional)

**Priority:** 🟢 P3 LOW | **Effort:** 1 day

### Implementation

```python
# backend/trips/models.py
class Trip(models.Model):
    # ... existing fields ...
    insurance_opted = models.BooleanField(default=False)
    insurance_fee_etb = models.FloatField(default=5.0)

# In trip creation
if request.data.get('insurance_opted', False):
    trip.insurance_opted = True
    trip.fare_amount_etb += 5.0  # Add insurance fee
```

**Coverage:**
- Lost items recovery assistance
- Accident medical expenses (up to 5,000 ETB)
- Trip cancellation refund

---

## ✅ STEP 19: Driver Vehicle Maintenance Reminders

**Priority:** 🟢 P3 LOW | **Effort:** 1 day

### Implementation

```python
# backend/users/models.py
class DriverProfile(models.Model):
    # ... existing fields ...
    last_oil_change_date = models.DateField(null=True, blank=True)
    vehicle_inspection_expiry = models.DateField(null=True, blank=True)
    insurance_renewal_date = models.DateField(null=True, blank=True)

# backend/users/tasks.py
@shared_task
def send_maintenance_reminders():
    """
    Runs daily.
    Sends reminders 7 days before expiry.
    """
    seven_days = timezone.now().date() + timedelta(days=7)
    
    drivers = DriverProfile.objects.filter(
        Q(vehicle_inspection_expiry=seven_days) |
        Q(insurance_renewal_date=seven_days)
    )
    
    for driver in drivers:
        if driver.vehicle_inspection_expiry == seven_days:
            # Send notification
            fcm_service.send_to_user(
                user=driver.user,
                title="🔧 Vehicle Inspection Reminder",
                body=f"Your vehicle inspection expires in 7 days ({driver.vehicle_inspection_expiry})",
                data={'type': 'maintenance_reminder'}
            )
        
        if driver.insurance_renewal_date == seven_days:
            # Send notification
            fcm_service.send_to_user(
                user=driver.user,
                title="📋 Insurance Renewal Reminder",
                body=f"Your insurance expires in 7 days ({driver.insurance_renewal_date})",
                data={'type': 'insurance_reminder'}
            )
```

---

## ✅ STEP 20: A* Algorithm Comparison (Research Feature)

**Priority:** 🟢 P3 LOW | **Effort:** 2 days

### Implementation

```python
# backend/gis_routing/a_star_router.py (NEW FILE)
import heapq
from .routing_engine import haversine_distance_meters

class AStarRouter:
    """
    A* algorithm for route finding.
    Uses Euclidean distance as heuristic.
    """
    
    def __init__(self):
        self.graph = {}
        self.junctions = {}
        self._build_graph()
    
    def _build_graph(self):
        # Same as DijkstraRouter
        pass
    
    def heuristic(self, node_a, node_b):
        """Euclidean distance heuristic"""
        lat_a, lng_a = self.junctions[node_a]
        lat_b, lng_b = self.junctions[node_b]
        return haversine_distance_meters(lat_a, lng_a, lat_b, lng_b)
    
    def find_shortest_path(self, start, goal):
        """A* pathfinding"""
        open_set = [(0, start)]
        came_from = {}
        g_score = {start: 0}
        f_score = {start: self.heuristic(start, goal)}
        
        while open_set:
            current = heapq.heappop(open_set)[1]
            
            if current == goal:
                # Reconstruct path
                path = []
                while current in came_from:
                    path.append(current)
                    current = came_from[current]
                return path[::-1]
            
            for neighbor, weight, dist, seg in self.graph.get(current, []):
                tentative_g_score = g_score[current] + weight
                
                if neighbor not in g_score or tentative_g_score < g_score[neighbor]:
                    came_from[neighbor] = current
                    g_score[neighbor] = tentative_g_score
                    f_score[neighbor] = g_score[neighbor] + self.heuristic(neighbor, goal)
                    heapq.heappush(open_set, (f_score[neighbor], neighbor))
        
        return []  # No path found

# Performance comparison endpoint
@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def routing_algorithm_comparison(request):
    """
    GET /api/gis/algorithm-comparison/?
        pickup_lat=11.0837&pickup_lng=37.7183&
        dropoff_lat=11.0920&dropoff_lng=37.7250
    """
    import time
    
    # Test Dijkstra
    dijkstra_router = DijkstraRouter()
    start = time.time()
    dijkstra_result = dijkstra_router.calculate_route_and_fare(...)
    dijkstra_time = time.time() - start
    
    # Test A*
    astar_router = AStarRouter()
    start = time.time()
    astar_result = astar_router.calculate_route_and_fare(...)
    astar_time = time.time() - start
    
    return Response({
        'dijkstra': {
            'distance_km': dijkstra_result['distance_km'],
            'duration_minutes': dijkstra_result['duration_minutes'],
            'computation_time_ms': dijkstra_time * 1000,
        },
        'astar': {
            'distance_km': astar_result['distance_km'],
            'duration_minutes': astar_result['duration_minutes'],
            'computation_time_ms': astar_time * 1000,
        },
        'comparison': {
            'faster_algorithm': 'A*' if astar_time < dijkstra_time else 'Dijkstra',
            'time_difference_ms': abs(astar_time - dijkstra_time) * 1000,
        }
    })
```

---

## 📊 Summary Table (Steps 6-20)

| Step | Feature | Priority | Effort | Key Benefits |
|------|---------|----------|--------|--------------|
| 6 | Offline Detection | 🟡 P1 | 1 day | Accurate driver availability |
| 7 | Cancellation Penalties | 🟢 P2 | 1 day | Reduces abuse |
| 8 | Real-Time Fare Update | 🟢 P2 | 1 day | Fair pricing for detours |
| 9 | Earnings Dashboard | 🟢 P2 | 1 day | Driver insights |
| 10 | Driver Approval | 🟢 P2 | 1 day | Quality control |
| 11 | Trip History Filters | 🟢 P2 | 1 day | Better UX |
| 12 | Scheduled Rides | 🟢 P3 | 2 days | Convenience |
| 13 | Favorite Locations | 🟢 P3 | 1 day | Quick booking |
| 14 | Heat Map | 🟢 P3 | 1 day | Analytics |
| 15 | Amharic UI | 🟢 P3 | 2 days | Localization |
| 16 | In-App Chat | 🟢 P3 | 3 days | Communication |
| 17 | Referral System | 🟢 P3 | 2 days | Growth |
| 18 | Trip Insurance | 🟢 P3 | 1 day | Safety |
| 19 | Maintenance Reminders | 🟢 P3 | 1 day | Vehicle care |
| 20 | A* Algorithm | 🟢 P3 | 2 days | Research |

**Total:** 22 days (3-4 weeks)

---

## 🚀 Implementation Priority Recommendations

### **Phase 1 (Must Have):** Steps 6-11 (7 days)
Complete P1 + P2 features for 100% high/medium priority compliance.

### **Phase 2 (Should Have):** Steps 12-14 (4 days)
Core P3 features for better UX.

### **Phase 3 (Nice to Have):** Steps 15-20 (11 days)
Advanced features and optimizations.

---

## ✅ Next Steps

1. **Review this implementation guide**
2. **Choose which features to implement** (all 15, or prioritize P1+P2 first)
3. **I can create detailed code files** for each step you want to implement
4. **Or we can deploy Steps 1-5** first and then continue

**What would you like to do next?**
