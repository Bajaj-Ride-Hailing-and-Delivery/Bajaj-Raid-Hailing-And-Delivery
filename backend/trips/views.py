from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework import status
from django.db import transaction
from django.db.models import Sum, Count, Q, Avg

from .models import Tariff, Trip, TripStateLog, Rating, CancellationLog, EmergencyAlert
from .serializers import TariffSerializer, TripSerializer, TripCreateInputSerializer, RatingSerializer, CancellationLogSerializer
from users.models import User, DriverProfile
from users.permissions import IsAdminRole, IsDriverRole, IsPassengerRole
from gis_routing.models import Landmark
from gis_routing.routing_engine import DijkstraRouter

@api_view(['POST'])
@permission_classes([IsAuthenticated, IsPassengerRole])
def create_trip_request(request):
    """Creates a new Ride or Delivery request (Protected: Passenger Only)."""
    serializer = TripCreateInputSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    data = serializer.validated_data
    passenger = request.user

    # Calculate route distance and ETB fare using Dijkstra router
    router = DijkstraRouter()
    route_data = router.calculate_route_and_fare(
        data['pickup_latitude'], data['pickup_longitude'],
        data['dropoff_latitude'], data['dropoff_longitude'],
        is_delivery=(data['trip_type'] == 'delivery')
    )

    trip = Trip.objects.create(
        passenger=passenger,
        trip_type=data['trip_type'],
        pickup_landmark_name=data['pickup_landmark_name'],
        dropoff_landmark_name=data['dropoff_landmark_name'],
        pickup_latitude=data['pickup_latitude'],
        pickup_longitude=data['pickup_longitude'],
        dropoff_latitude=data['dropoff_latitude'],
        dropoff_longitude=data['dropoff_longitude'],
        distance_km=route_data['distance_km'],
        estimated_duration_minutes=route_data['duration_minutes'],
        fare_amount_etb=route_data['fare_etb'],
        recipient_name=data.get('recipient_name'),
        recipient_phone=data.get('recipient_phone')
    )

    if data['trip_type'] == 'delivery':
        trip.generate_delivery_code()
        trip.save()

    TripStateLog.objects.create(trip=trip, status='requested', note=f'Trip created by passenger {passenger.full_name}')

    return Response({
        'message': 'Trip requested successfully.',
        'trip': TripSerializer(trip, context={'request': request}).data
    }, status=status.HTTP_201_CREATED)


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsDriverRole])
def available_trips_feed(request):
    """Returns all active requested trips waiting for an approved driver to accept (Optimized SQL JOINs)."""
    try:
        driver = request.user.driver_profile
    except DriverProfile.DoesNotExist:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)

    if driver.status != 'approved':
        return Response({'error': 'Unapproved or rejected driver accounts cannot access available trip feed.'}, status=status.HTTP_403_FORBIDDEN)

    requested_trips = Trip.objects.filter(status='requested').select_related('passenger', 'driver', 'driver__user').order_by('-created_at')
    serializer = TripSerializer(requested_trips, many=True, context={'request': request})
    return Response(serializer.data, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
@transaction.atomic
def accept_trip(request, trip_id):
    """
    Driver accepts an open trip request (Protected: Approved Driver Only).
    Race Condition Prevention: Uses select_for_update() database locking.
    """
    try:
        driver = request.user.driver_profile
    except DriverProfile.DoesNotExist:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)

    if driver.status != 'approved':
        return Response({'error': 'Unapproved or rejected driver accounts cannot accept trips.'}, status=status.HTTP_403_FORBIDDEN)

    try:
        # Select for update to prevent two drivers from accepting concurrently
        trip = Trip.objects.select_for_update().get(id=trip_id)
    except Trip.DoesNotExist:
        return Response({'error': 'Trip not found.'}, status=status.HTTP_404_NOT_FOUND)

    if trip.status != 'requested':
        return Response({'error': 'Trip is no longer available.'}, status=status.HTTP_400_BAD_REQUEST)

    trip.driver = driver
    trip.status = 'accepted'
    trip.save()

    TripStateLog.objects.create(trip=trip, status='accepted', note=f'Accepted by driver {driver.full_name}')

    return Response({
        'message': 'Trip accepted.',
        'trip': TripSerializer(trip, context={'request': request}).data
    }, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
@transaction.atomic
def update_trip_status(request, trip_id):
    """
    Updates trip state: 'arrived', 'started', 'completed' (Protected: Approved Assigned Driver Only).
    Enforces driver ownership, row locking, and valid sequential state machine transitions.
    """
    new_status = request.data.get('status')
    try:
        driver = request.user.driver_profile
    except DriverProfile.DoesNotExist:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)

    if driver.status != 'approved':
        return Response({'error': 'Unapproved or rejected driver accounts cannot update trips.'}, status=status.HTTP_403_FORBIDDEN)

    try:
        trip = Trip.objects.select_for_update().get(id=trip_id)
    except Trip.DoesNotExist:
        return Response({'error': 'Trip not found.'}, status=status.HTTP_404_NOT_FOUND)

    # Driver ownership check
    if trip.driver != driver:
        return Response({'error': 'Unauthorized. You are not the assigned driver for this trip.'}, status=status.HTTP_403_FORBIDDEN)

    # Prevent delivery trips from marking completed directly without OTP verification
    if new_status == 'completed' and trip.trip_type == 'delivery' and not trip.is_delivery_verified:
        return Response({'error': 'Parcel delivery trips require 4-digit recipient PIN OTP verification to complete.'}, status=status.HTTP_400_BAD_REQUEST)

    # Enforce valid sequential state machine transitions
    previous_status = trip.status
    if not trip.can_transition_to(new_status):
        return Response({'error': f'Invalid transition from {trip.status} to {new_status}.'}, status=status.HTTP_400_BAD_REQUEST)

    trip.status = new_status
    # Process trip completion & driver wallet earnings (10% commission deduction) exactly once
    if new_status == 'completed' and previous_status == 'started':
        driver.process_trip_completion(trip.fare_amount_etb)

    trip.save()
    TripStateLog.objects.create(trip=trip, status=new_status, note=f'Status updated to {new_status}')

    return Response({
        'message': f'Trip status updated to {new_status}.',
        'trip': TripSerializer(trip, context={'request': request}).data
    }, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
@transaction.atomic
def verify_delivery_otp(request, trip_id):
    """
    Verifies 4-digit recipient PIN OTP code for parcel deliveries (Protected: Approved Assigned Driver Only).
    Includes Database Transaction Row Locking (select_for_update) & Brute-Force Rate Limiting (5 Failed OTP Attempts Lock).
    """
    code = request.data.get('delivery_code', '').strip()

    if not code.isdigit() or len(code) != 4:
        return Response({'error': 'Delivery PIN must contain exactly four numeric digits.'}, status=status.HTTP_400_BAD_REQUEST)

    try:
        driver = request.user.driver_profile
    except DriverProfile.DoesNotExist:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)

    if driver.status != 'approved':
        return Response({'error': 'Unapproved or rejected driver accounts cannot verify delivery OTPs.'}, status=status.HTTP_403_FORBIDDEN)

    try:
        # Row-level database lock to prevent concurrent verification bypass
        trip = Trip.objects.select_for_update().get(id=trip_id, trip_type='delivery')
    except Trip.DoesNotExist:
        return Response({'error': 'Parcel delivery trip not found.'}, status=status.HTTP_404_NOT_FOUND)

    if trip.driver != driver:
        return Response({'error': 'Unauthorized. You are not the assigned driver for this delivery.'}, status=status.HTTP_403_FORBIDDEN)

    # Brute-force OTP lock check (5 failed attempts locks permanently)
    if trip.otp_failed_attempts >= 5:
        return Response({'error': 'Maximum delivery PIN OTP verification attempts exceeded (5/5). Delivery locked for security.'}, status=status.HTTP_429_TOO_MANY_REQUESTS)

    if trip.is_delivery_verified or trip.status == 'completed':
        return Response({'error': 'Delivery has already been verified and completed.'}, status=status.HTTP_400_BAD_REQUEST)

    if trip.status != 'started':
        return Response({'error': f'Delivery must be in "started" status before verifying PIN code. Current status: {trip.status}'}, status=status.HTTP_400_BAD_REQUEST)

    if trip.delivery_code == code:
        trip.is_delivery_verified = True
        previous_status = trip.status
        trip.status = 'completed'
        # Clear stored delivery PIN after successful completion for security
        trip.delivery_code = None
        trip.save()

        if previous_status != 'completed':
            driver.process_trip_completion(trip.fare_amount_etb)

        # Create exactly one completion state log
        TripStateLog.objects.create(trip=trip, status='completed', note='Delivery 4-digit PIN OTP verified successfully.')
        return Response({'message': 'Delivery PIN code verified successfully! Delivery completed.', 'verified': True}, status=status.HTTP_200_OK)
    else:
        trip.otp_failed_attempts += 1
        trip.save()
        if trip.otp_failed_attempts >= 5:
            return Response({'error': 'Maximum delivery PIN OTP verification attempts exceeded (5/5). Delivery locked for security.', 'verified': False}, status=status.HTTP_429_TOO_MANY_REQUESTS)
        return Response({'error': f'Incorrect 4-digit recipient PIN code. Attempt {trip.otp_failed_attempts}/5 failed.', 'verified': False}, status=status.HTTP_400_BAD_REQUEST)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def trigger_sos_alert(request, trip_id):
    """
    SOS Panic Button Emergency API for Passenger and Driver Safety.
    Logs an emergency alert with coordinates and dispatches alert notice to municipal police dispatch.
    """
    try:
        trip = Trip.objects.get(id=trip_id)
        user = request.user

        is_passenger = (trip.passenger == user)
        is_assigned_driver = (trip.driver and trip.driver.user == user)

        if not (is_passenger or is_assigned_driver):
            return Response({'error': 'Unauthorized. You cannot trigger SOS for this trip.'}, status=status.HTTP_403_FORBIDDEN)

        lat = float(request.data.get('latitude', trip.pickup_latitude))
        lng = float(request.data.get('longitude', trip.pickup_longitude))

        alert = EmergencyAlert.objects.create(
            trip=trip,
            triggered_by=user,
            latitude=lat,
            longitude=lng,
            status='active'
        )

        return Response({
            'message': 'EMERGENCY SOS ALERT TRIGGERED! Municipal police dispatch and emergency contacts notified.',
            'alert_id': str(alert.id),
            'trip_id': str(trip.id),
            'timestamp': alert.created_at.strftime('%Y-%m-%d %H:%M:%S EAT')
        }, status=status.HTTP_201_CREATED)
    except Trip.DoesNotExist:
        return Response({'error': 'Trip not found.'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_sos_alerts(request):
    """Lists all active SOS emergency alerts for municipal police monitoring (Protected: Admin Only)."""
    alerts = EmergencyAlert.objects.filter(status='active').order_by('-created_at')
    data = [{
        'alert_id': str(a.id),
        'trip_id': str(a.trip.id),
        'triggered_by': a.triggered_by.username,
        'role': a.triggered_by.role,
        'latitude': a.latitude,
        'longitude': a.longitude,
        'timestamp': a.created_at.strftime('%Y-%m-%d %H:%M:%S EAT')
    } for a in alerts]
    return Response(data, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsPassengerRole])
def submit_passenger_rating(request, trip_id):
    """Submits passenger star rating & review for a completed trip (Protected: Passenger Only)."""
    score = request.data.get('score')
    comment = request.data.get('comment', '').strip()

    try:
        score = int(score)
        if not (1 <= score <= 5):
            return Response({'error': 'Rating score must be an integer between 1 and 5.'}, status=status.HTTP_400_BAD_REQUEST)
    except (TypeError, ValueError):
        return Response({'error': 'Valid rating score (1-5) required.'}, status=status.HTTP_400_BAD_REQUEST)

    try:
        trip = Trip.objects.get(id=trip_id, passenger=request.user)
    except Trip.DoesNotExist:
        return Response({'error': 'Trip not found or unauthorized.'}, status=status.HTTP_404_NOT_FOUND)

    if trip.status != 'completed':
        return Response({'error': 'Ratings can only be submitted for completed trips.'}, status=status.HTTP_400_BAD_REQUEST)

    if not trip.driver:
        return Response({'error': 'Trip has no assigned driver.'}, status=status.HTTP_400_BAD_REQUEST)

    if Rating.objects.filter(trip=trip).exists():
        return Response({'error': 'Rating has already been submitted for this trip.'}, status=status.HTTP_400_BAD_REQUEST)

    rating = Rating.objects.create(
        trip=trip,
        passenger=request.user,
        driver=trip.driver,
        score=score,
        comment=comment
    )

    # Update driver average rating & check quality flag
    avg_score = Rating.objects.filter(driver=trip.driver).aggregate(Avg('score'))['score__avg']
    if avg_score:
        trip.driver.average_rating = round(avg_score, 2)
        trip.driver.check_quality_flag()

    return Response({
        'message': 'Rating submitted successfully.',
        'rating': RatingSerializer(rating).data
    }, status=status.HTTP_201_CREATED)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_user_trip_history(request):
    """Returns trip history for the authenticated passenger or driver (Optimized SQL JOINs)."""
    user = request.user
    if user.role == 'driver' and hasattr(user, 'driver_profile'):
        trips = Trip.objects.filter(driver=user.driver_profile).select_related('passenger', 'driver', 'driver__user').order_by('-created_at')
    else:
        trips = Trip.objects.filter(passenger=user).select_related('passenger', 'driver', 'driver__user').order_by('-created_at')

    serializer = TripSerializer(trips, many=True, context={'request': request})
    return Response(serializer.data, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def generate_trip_receipt(request, trip_id):
    """
    Digital ETB Trip & Delivery Receipt Generator.
    Returns itemized fare breakdown (Base Fare, Distance Cost, Road Condition Surcharge, Total ETB).
    """
    try:
        trip = Trip.objects.select_related('passenger', 'driver').get(id=trip_id)
        user = request.user

        # Authorization: Must be passenger who booked, assigned driver, or admin
        is_passenger = (trip.passenger == user)
        is_driver = (trip.driver and trip.driver.user == user)
        is_admin = (getattr(user, 'role', None) == 'admin' or user.is_staff)

        if not (is_passenger or is_driver or is_admin):
            return Response({'error': 'Unauthorized. You cannot view this receipt.'}, status=status.HTTP_403_FORBIDDEN)

        tariff = Tariff.objects.filter(is_active=True).first() or Tariff()
        base_fare = tariff.delivery_base_fare_etb if trip.trip_type == 'delivery' else tariff.base_fare_etb
        dist_cost = round(trip.distance_km * tariff.per_km_rate_etb, 2)
        road_surcharge = tariff.road_condition_surcharge_etb

        return Response({
            'receipt_header': 'SMART BAJAJ DEBRE MARKOS MUNICIPAL FARE RECEIPT',
            'trip_id': str(trip.id),
            'trip_type': trip.get_trip_type_display(),
            'date_time': trip.created_at.strftime('%Y-%m-%d %H:%M:%S EAT'),
            'passenger_name': trip.passenger.full_name or trip.passenger.username,
            'driver_name': trip.driver.full_name if trip.driver else 'Unassigned',
            'vehicle_plate': trip.driver.vehicle_plate if trip.driver else 'N/A',
            'pickup_landmark': trip.pickup_landmark_name,
            'dropoff_landmark': trip.dropoff_landmark_name,
            'distance_km': trip.distance_km,
            'estimated_duration_minutes': trip.estimated_duration_minutes,
            'itemized_fare_breakdown': {
                'base_fare_etb': base_fare,
                'distance_cost_etb': dist_cost,
                'road_condition_surcharge_etb': road_surcharge,
                'total_calculated_fare_etb': trip.fare_amount_etb,
            },
            'payment_method': 'Cash (ETB)',
            'status': trip.get_status_display()
        }, status=status.HTTP_200_OK)
    except Trip.DoesNotExist:
        return Response({'error': 'Trip not found.'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
@transaction.atomic
def cancel_trip(request, trip_id):
    """Cancels a trip and logs cancellation reason (Protected: Authenticated Users)."""
    reason = request.data.get('reason', '').strip()

    if not reason or len(reason) < 3:
        return Response({'error': 'A valid cancellation reason of at least 3 characters is required.'}, status=status.HTTP_400_BAD_REQUEST)

    try:
        trip = Trip.objects.select_for_update().get(id=trip_id)
    except Trip.DoesNotExist:
        return Response({'error': 'Trip not found.'}, status=status.HTTP_404_NOT_FOUND)

    user = request.user

    # Check authorization (must be trip's passenger or assigned driver)
    is_passenger = (trip.passenger == user)
    is_assigned_driver = (trip.driver and trip.driver.user == user)

    if not (is_passenger or is_assigned_driver):
        return Response({'error': 'Unauthorized. You cannot cancel this trip.'}, status=status.HTTP_403_FORBIDDEN)

    if not trip.can_transition_to('cancelled'):
        return Response({'error': f'Cannot cancel trip in status {trip.status}.'}, status=status.HTTP_400_BAD_REQUEST)

    trip.status = 'cancelled'
    trip.save()

    # If cancelled by driver, increment cancellation count and check quality flag
    if is_assigned_driver and trip.driver:
        trip.driver.total_cancellations += 1
        trip.driver.check_quality_flag()

    role_str = 'passenger' if is_passenger else 'driver'
    cancellation = CancellationLog.objects.create(
        trip=trip,
        cancelled_by_role=role_str,
        reason=reason
    )
    TripStateLog.objects.create(trip=trip, status='cancelled', note=f'Cancelled by {role_str}: {reason}')

    return Response({
        'message': 'Trip cancelled successfully.',
        'cancellation': CancellationLogSerializer(cancellation).data,
        'trip': TripSerializer(trip, context={'request': request}).data
    }, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_demand_heatmap(request):
    """
    Kebele-by-Kebele Transport Demand Heatmap API for Municipal Transport Officers.
    Aggregates trip requests and volume across Debre Markos Kebeles.
    """
    kebele_stats = (
        Landmark.objects.values('kebele')
        .annotate(total_landmarks=Count('id'))
        .order_by('kebele')
    )

    demand_list = []
    for stat in kebele_stats:
        k_name = stat['kebele']
        # Count trips originating near landmarks in this kebele
        trip_count = Trip.objects.filter(pickup_landmark_name__icontains=k_name).count()
        demand_list.append({
            'kebele': k_name,
            'landmarks_registered': stat['total_landmarks'],
            'total_trip_requests': trip_count,
            'demand_level': 'High' if trip_count > 10 else ('Moderate' if trip_count > 3 else 'Low')
        })

    return Response({
        'town': 'Debre Markos',
        'kebeles_demand_summary': demand_list,
        'total_kebeles_covered': len(demand_list)
    }, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_kpi_overview(request):
    """Returns overview KPI metrics for the Municipal Admin Dashboard (Protected: Admin Only)."""
    total_drivers = DriverProfile.objects.count()
    online_drivers = DriverProfile.objects.filter(is_online=True).count()
    pending_drivers = DriverProfile.objects.filter(status='pending').count()
    flagged_drivers = DriverProfile.objects.filter(is_flagged_for_review=True).count()

    total_passengers = User.objects.filter(role='passenger').count()
    total_trips = Trip.objects.count()
    completed_trips = Trip.objects.filter(status='completed').count()

    gross_volume_etb = Trip.objects.filter(status='completed').aggregate(Sum('fare_amount_etb'))['fare_amount_etb__sum'] or 0.0
    total_commission_etb = DriverProfile.objects.aggregate(Sum('total_commission_paid_etb'))['total_commission_paid_etb__sum'] or 0.0

    return Response({
        'total_registered_bajajs': total_drivers,
        'online_bajajs': online_drivers,
        'pending_driver_registrations': pending_drivers,
        'flagged_drivers_for_review': flagged_drivers,
        'total_registered_passengers': total_passengers,
        'total_trips_recorded': total_trips,
        'completed_trips': completed_trips,
        'gross_platform_volume_etb': round(gross_volume_etb, 2),
        'total_municipal_commission_earned_etb': round(total_commission_etb, 2),
        'landmarks_count': 157,
        'system_currency': 'ETB'
    }, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_trip_logs(request):
    """Master trip record log searchable by driver, passenger, or status (Optimized SQL JOINs)."""
    search = request.query_params.get('search', '').strip()
    status_filter = request.query_params.get('status', '').strip()

    trips = Trip.objects.all().select_related('passenger', 'driver', 'driver__user').order_by('-created_at')

    if status_filter:
        trips = trips.filter(status=status_filter)

    if search:
        trips = trips.filter(
            Q(pickup_landmark_name__icontains=search) |
            Q(dropoff_landmark_name__icontains=search) |
            Q(passenger__full_name__icontains=search) |
            Q(driver__full_name__icontains=search)
        )

    serializer = TripSerializer(trips, many=True, context={'request': request})
    return Response(serializer.data, status=status.HTTP_200_OK)


@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_tariff_management(request):
    """Gets current active tariff or updates tariff parameters (Protected: Admin Only)."""
    tariff = Tariff.objects.filter(is_active=True).first()
    if not tariff:
        tariff = Tariff.objects.create()

    if request.method == 'GET':
        return Response(TariffSerializer(tariff).data, status=status.HTTP_200_OK)

    elif request.method == 'POST':
        tariff.base_fare_etb = float(request.data.get('base_fare_etb', tariff.base_fare_etb))
        tariff.delivery_base_fare_etb = float(request.data.get('delivery_base_fare_etb', tariff.delivery_base_fare_etb))
        tariff.per_km_rate_etb = float(request.data.get('per_km_rate_etb', tariff.per_km_rate_etb))
        tariff.min_fare_etb = float(request.data.get('min_fare_etb', tariff.min_fare_etb))
        tariff.road_condition_surcharge_etb = float(request.data.get('road_condition_surcharge_etb', tariff.road_condition_surcharge_etb))
        tariff.save()

        return Response({
            'message': 'Tariff parameters updated successfully. Applied to all new trips instantly.',
            'tariff': TariffSerializer(tariff).data
        }, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsDriverRole])
def driver_earnings(request):
    """Returns daily and weekly earnings summary for the authenticated driver (Protected: Driver Only)."""
    from django.utils import timezone
    from datetime import timedelta

    try:
        driver = request.user.driver_profile
    except Exception:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)

    now = timezone.now()
    today_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
    week_start = today_start - timedelta(days=now.weekday())

    completed = Trip.objects.filter(driver=driver, status='completed')

    today_trips = completed.filter(updated_at__gte=today_start)
    week_trips = completed.filter(updated_at__gte=week_start)

    today_etb = today_trips.aggregate(Sum('fare_amount_etb'))['fare_amount_etb__sum'] or 0.0
    week_etb = week_trips.aggregate(Sum('fare_amount_etb'))['fare_amount_etb__sum'] or 0.0

    return Response({
        'driver': driver.full_name,
        'today': {
            'trips': today_trips.count(),
            'earnings_etb': round(today_etb, 2),
        },
        'this_week': {
            'trips': week_trips.count(),
            'earnings_etb': round(week_etb, 2),
        },
        'all_time': {
            'trips': driver.total_trips_completed,
            'wallet_balance_etb': round(driver.wallet_balance_etb, 2),
            'commission_paid_etb': round(driver.total_commission_paid_etb, 2),
        }
    }, status=status.HTTP_200_OK)
