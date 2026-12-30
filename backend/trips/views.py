from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework import status
from django.db import transaction
from django.db.models import Sum, Count, Q, Avg
from django.shortcuts import get_object_or_404
from django.utils import timezone
from datetime import timedelta
from decimal import Decimal

from .models import (
    CancellationLog,
    ChatMessage,
    EmergencyAlert,
    Rating,
    Tariff,
    Trip,
    TripStateLog,
)
from .serializers import TariffSerializer, TripSerializer, TripCreateInputSerializer, RatingSerializer, CancellationLogSerializer
from users.models import DriverProfile, User, WalletTransaction
from users.permissions import (
    IsAdminRole,
    IsDriverRole,
    IsNotTemporarilyBlocked,
    IsPassengerRole,
)
from gis_routing.models import Landmark
from gis_routing.routing_engine import DijkstraRouter
from notifications.fcm_service import fcm_service

@api_view(['POST'])
@permission_classes([IsAuthenticated, IsPassengerRole, IsNotTemporarilyBlocked])
@transaction.atomic
def create_trip_request(request):
    """Creates a new Ride or Delivery request (Protected: Passenger Only)."""
    serializer = TripCreateInputSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    data = serializer.validated_data
    passenger = User.objects.select_for_update().get(pk=request.user.pk)

    # Calculate route distance and ETB fare using Dijkstra router
    router = DijkstraRouter()
    route_data = router.calculate_route_and_fare(
        data['pickup_latitude'], data['pickup_longitude'],
        data['dropoff_latitude'], data['dropoff_longitude'],
        is_delivery=(data['trip_type'] == 'delivery')
    )
    bid_amount = data.get('bid_amount_etb')
    if bid_amount is not None:
        tariff = Tariff.objects.filter(is_active=True).first() or Tariff()
        bid_validation = tariff.validate_bid(bid_amount, route_data['fare_etb'])
        if not bid_validation['valid']:
            return Response(
                {
                    'error': 'Bid amount is outside the allowed fare range.',
                    'details': bid_validation['errors'],
                },
                status=status.HTTP_400_BAD_REQUEST,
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
        fare_estimate_etb=route_data['fare_etb'],
        fare_amount_etb=bid_amount if bid_amount is not None else route_data['fare_etb'],
        bid_amount_etb=bid_amount,
        surge_multiplier=route_data['surge_multiplier'],
        payment_method=data['payment_method'],
        scheduled_for=data.get('scheduled_for'),
        is_scheduled=data.get('scheduled_for') is not None,
        insurance_opted=data['insurance_opted'],
        recipient_name=data.get('recipient_name'),
        recipient_phone=data.get('recipient_phone'),
        package_note=data.get('package_note', ''),
    )
    if trip.insurance_opted:
        trip.fare_estimate_etb += trip.insurance_fee_etb
        trip.fare_amount_etb += trip.insurance_fee_etb
        trip.save(update_fields=['fare_estimate_etb', 'fare_amount_etb'])

    full_fare = Decimal(str(trip.fare_amount_etb)).quantize(Decimal('0.01'))
    wallet_credit = min(passenger.wallet_balance_etb, full_fare)
    if wallet_credit > 0:
        passenger.wallet_balance_etb -= wallet_credit
        passenger.save(update_fields=['wallet_balance_etb'])
        WalletTransaction.objects.create(
            user=passenger,
            transaction_type='trip_discount',
            amount_etb=-wallet_credit,
            description=f'Wallet credit applied to trip {trip.id}',
            idempotency_key=f'trip:{trip.id}:wallet-credit',
        )
    trip.wallet_credit_applied_etb = float(wallet_credit)
    trip.passenger_payable_etb = float(full_fare - wallet_credit)
    trip.save(update_fields=[
        'wallet_credit_applied_etb',
        'passenger_payable_etb',
    ])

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

    requested_trips = Trip.objects.filter(
        status='requested',
        is_scheduled=False,
    ).select_related('passenger', 'driver', 'driver__user').order_by('-created_at')
    serializer = TripSerializer(requested_trips, many=True, context={'request': request})
    return Response(serializer.data, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_trip_details(request, trip_id):
    """Returns a trip only to its passenger, assigned driver, or an administrator."""
    trip = get_object_or_404(
        Trip.objects.select_related('passenger', 'driver', 'driver__user'),
        id=trip_id,
    )
    user = request.user
    is_passenger = trip.passenger_id == user.id
    is_driver = trip.driver_id and trip.driver.user_id == user.id
    is_admin = getattr(user, 'role', None) == 'admin' or user.is_staff
    if not (is_passenger or is_driver or is_admin):
        return Response(
            {'error': 'Unauthorized. You cannot view this trip.'},
            status=status.HTTP_403_FORBIDDEN,
        )
    return Response(
        TripSerializer(trip, context={'request': request}).data,
        status=status.HTTP_200_OK,
    )


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsPassengerRole])
@transaction.atomic
def confirm_trip_payment(request, trip_id):
    """Records passenger confirmation for a completed trip using its selected payment method."""
    try:
        trip = Trip.objects.select_for_update().get(
            id=trip_id,
            passenger=request.user,
        )
    except Trip.DoesNotExist:
        return Response({'error': 'Trip not found.'}, status=status.HTTP_404_NOT_FOUND)

    if trip.status != 'completed':
        return Response(
            {'error': 'Payment can only be confirmed after trip completion.'},
            status=status.HTTP_400_BAD_REQUEST,
        )
    if trip.fare_adjustment_status == 'pending':
        return Response(
            {'error': 'Passenger must accept or reject the fare adjustment before confirming payment.'},
            status=status.HTTP_400_BAD_REQUEST,
        )
    if trip.payment_status == 'paid':
        return Response(
            {'message': 'Payment was already confirmed.', 'payment_status': 'paid'},
            status=status.HTTP_200_OK,
        )
    if request.data.get('payment_method', trip.payment_method) != trip.payment_method:
        return Response(
            {'error': 'Payment method does not match the method selected for this trip.'},
            status=status.HTTP_400_BAD_REQUEST,
        )

    trip.payment_status = 'paid'
    trip.save(update_fields=['payment_status', 'updated_at'])
    return Response(
        {
            'message': 'Passenger payment confirmation recorded.',
            'payment_status': trip.payment_status,
            'payment_method': trip.payment_method,
            'wallet_credit_applied_etb': trip.wallet_credit_applied_etb,
            'passenger_payable_etb': trip.passenger_payable_etb,
        },
        status=status.HTTP_200_OK,
    )


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole, IsNotTemporarilyBlocked])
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
    if new_status == 'completed':
        trip.chat_messages.all().delete()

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
        trip.chat_messages.all().delete()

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
                'wallet_credit_applied_etb': trip.wallet_credit_applied_etb,
                'passenger_payable_etb': trip.passenger_payable_etb,
            },
                'payment_method': trip.get_payment_method_display(),
            'status': trip.get_status_display()
        }, status=status.HTTP_200_OK)
    except Trip.DoesNotExist:
        return Response({'error': 'Trip not found.'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsNotTemporarilyBlocked])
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

    user = User.objects.select_for_update().get(pk=request.user.pk)

    # Check authorization before reading or changing the caller's counters.
    is_passenger = trip.passenger_id == user.id
    is_assigned_driver = bool(trip.driver_id and trip.driver.user_id == user.id)
    if not (is_passenger or is_assigned_driver):
        return Response(
            {'error': 'Unauthorized. You cannot cancel this trip.'},
            status=status.HTTP_403_FORBIDDEN,
        )

    now = timezone.now()
    if user.last_cancellation_reset and now - user.last_cancellation_reset >= timedelta(hours=24):
        user.cancellation_count_24h = 0
        user.last_cancellation_reset = None

    if not trip.can_transition_to('cancelled'):
        return Response({'error': f'Cannot cancel trip in status {trip.status}.'}, status=status.HTTP_400_BAD_REQUEST)

    if trip.wallet_credit_applied_etb > 0:
        passenger = User.objects.select_for_update().get(pk=trip.passenger_id)
        wallet_credit = Decimal(str(trip.wallet_credit_applied_etb)).quantize(
            Decimal('0.01'),
        )
        passenger.wallet_balance_etb += wallet_credit
        passenger.save(update_fields=['wallet_balance_etb'])
        WalletTransaction.objects.create(
            user=passenger,
            transaction_type='trip_discount_refund',
            amount_etb=wallet_credit,
            description=f'Wallet credit refunded for cancelled trip {trip.id}',
            idempotency_key=f'trip:{trip.id}:wallet-credit-refund',
        )
        trip.wallet_credit_applied_etb = 0.0
        trip.passenger_payable_etb = 0.0

    role_str = 'passenger' if is_passenger else 'driver'
    trip.status = 'cancelled'
    trip.cancelled_by = role_str
    trip.save(update_fields=[
        'status',
        'cancelled_by',
        'wallet_credit_applied_etb',
        'passenger_payable_etb',
        'updated_at',
    ])

    # If cancelled by driver, increment cancellation count and check quality flag
    if is_assigned_driver and trip.driver:
        trip.driver.total_cancellations += 1
        trip.driver.check_quality_flag()

    if user.cancellation_count_24h == 0:
        user.last_cancellation_reset = now
    user.cancellation_count_24h += 1
    recent_cancellations = CancellationLog.objects.filter(
        timestamp__gte=now - timedelta(days=7),
    ).filter(
        Q(trip__passenger=user, cancelled_by_role='passenger')
        | Q(trip__driver__user=user, cancelled_by_role='driver')
    ).count() + 1
    warning = None
    if user.cancellation_count_24h >= 3:
        user.is_temporarily_blocked = True
        user.block_until = now + timedelta(hours=1)
        warning = 'Account temporarily blocked for 1 hour after 3 or more cancellations in 24 hours.'
    if recent_cancellations >= 5:
        if not user.cancellation_review_required:
            user.cancellation_review_triggered_at = now
            user.cancellation_review_trigger_count = recent_cancellations
        user.cancellation_review_required = True
        warning = (
            f'{warning} ' if warning else ''
        ) + 'Admin review is required after 5 cancellations in 7 days.'
    user.save(update_fields=[
        'cancellation_count_24h',
        'last_cancellation_reset',
        'is_temporarily_blocked',
        'block_until',
        'cancellation_review_required',
        'cancellation_review_triggered_at',
        'cancellation_review_trigger_count',
    ])

    cancellation = CancellationLog.objects.create(
        trip=trip,
        cancelled_by_role=role_str,
        reason=reason
    )
    TripStateLog.objects.create(trip=trip, status='cancelled', note=f'Cancelled by {role_str}: {reason}')

    return Response({
        'message': 'Trip cancelled successfully.',
        'cancellation': CancellationLogSerializer(cancellation).data,
        'trip': TripSerializer(trip, context={'request': request}).data,
        'warning': warning,
        'cancellations_today': user.cancellation_count_24h,
        'cancellations_last_7_days': recent_cancellations,
        'admin_review_required': user.cancellation_review_required,
    }, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_cancellation_reviews(request):
    now = timezone.now()
    review_users = User.objects.filter(
        cancellation_review_required=True,
    ).order_by('created_at')
    results = []
    for user in review_users:
        records = CancellationLog.objects.filter(
            timestamp__gte=(
                user.cancellation_review_triggered_at
                or now - timedelta(days=7)
            ),
        ).filter(
            Q(trip__passenger=user, cancelled_by_role='passenger')
            | Q(trip__driver__user=user, cancelled_by_role='driver')
        ).select_related('trip').order_by('-timestamp')
        results.append({
            'user_id': str(user.id),
            'full_name': user.full_name or user.username,
            'phone_number': user.phone_number or '',
            'role': user.role,
            'cancellations_at_review_trigger': user.cancellation_review_trigger_count,
            'cancellations': [{
                'trip_id': str(record.trip_id),
                'role': record.cancelled_by_role,
                'reason': record.reason,
                'timestamp': record.timestamp,
            } for record in records],
        })
    return Response({'reviews': results, 'count': len(results)})


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsAdminRole])
def resolve_cancellation_review(request, user_id):
    user = get_object_or_404(User, id=user_id, cancellation_review_required=True)
    action = request.data.get('action')
    note = str(request.data.get('note', '')).strip()
    if action not in ('clear', 'suspend'):
        return Response(
            {'error': "action must be 'clear' or 'suspend'."},
            status=status.HTTP_400_BAD_REQUEST,
        )
    if len(note) < 3:
        return Response(
            {'error': 'A review note of at least 3 characters is required.'},
            status=status.HTTP_400_BAD_REQUEST,
        )

    user.cancellation_review_required = False
    user.cancellation_reviewed_at = timezone.now()
    user.cancellation_reviewed_by = request.user
    user.cancellation_review_note = note
    update_fields = [
        'cancellation_review_required',
        'cancellation_review_triggered_at',
        'cancellation_review_trigger_count',
        'cancellation_reviewed_at',
        'cancellation_reviewed_by',
        'cancellation_review_note',
    ]
    if action == 'suspend':
        user.is_active = False
        update_fields.append('is_active')
    user.save(update_fields=update_fields)
    return Response({
        'message': (
            'Cancellation review cleared.'
            if action == 'clear'
            else 'Account suspended after cancellation review.'
        ),
        'user_id': str(user.id),
        'is_active': user.is_active,
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_demand_heatmap(request):
    """
    Kebele-by-Kebele Transport Demand Heatmap API for Municipal Transport Officers.
    Aggregates trip requests and volume across Debre Markos Kebeles.
    """
    days_param = request.query_params.get('days')
    if days_param:
        try:
            days = max(1, min(int(days_param), 365))
        except ValueError:
            return Response({'error': 'days must be an integer.'}, status=400)
        start_date = timezone.now() - timedelta(days=days)
        trips = Trip.objects.filter(created_at__gte=start_date)
        return Response({
            'pickup_hotspots': [
                {'lat': trip.pickup_latitude, 'lng': trip.pickup_longitude, 'weight': 1}
                for trip in trips
            ],
            'dropoff_hotspots': [
                {'lat': trip.dropoff_latitude, 'lng': trip.dropoff_longitude, 'weight': 1}
                for trip in trips
            ],
            'total_trips': trips.count(),
            'date_range': {'start': start_date, 'end': timezone.now()},
        })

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


# ============================================================================
# STEP 5: BID VALIDATION ENDPOINTS
# ============================================================================

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def validate_bid(request):
    """
    Validates a passenger's bid amount against fare rules.
    
    POST /api/trips/validate-bid/
    {
        "pickup_latitude": 11.0837,
        "pickup_longitude": 37.7183,
        "dropoff_latitude": 11.0920,
        "dropoff_longitude": 37.7250,
        "bid_amount_etb": 75.0,
        "is_delivery": false,
        "is_peak_hour": false
    }
    
    Returns:
    {
        "valid": true/false,
        "errors": ["list of errors"],
        "warnings": ["list of warnings"],
        "calculated_fare": 70.0,
        "bid_amount": 75.0,
        "suggested_fare": 70.0,
        "min_allowed": 30.0,
        "max_allowed": 105.0,
        "distance_km": 2.5,
        "duration_minutes": 10.0,
        "surge_multiplier": 1.0
    }
    """
    from .serializers import BidValidationRequestSerializer
    
    serializer = BidValidationRequestSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
    
    data = serializer.validated_data
    
    # Calculate route and fare using routing engine
    router = DijkstraRouter()
    route_data = router.calculate_route_and_fare(
        data['pickup_latitude'],
        data['pickup_longitude'],
        data['dropoff_latitude'],
        data['dropoff_longitude'],
        is_delivery=data.get('is_delivery', False)
    )
    
    # Get active tariff
    tariff = Tariff.objects.filter(is_active=True).first()
    if not tariff:
        return Response(
            {'error': 'No active tariff found'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    
    # Validate bid
    validation_result = tariff.validate_bid(
        bid_amount_etb=data['bid_amount_etb'],
        calculated_fare_etb=route_data['fare_etb']
    )
    
    # Combine route data with validation result
    response_data = {
        'valid': validation_result['valid'],
        'errors': validation_result['errors'],
        'warnings': validation_result['warnings'],
        'calculated_fare': route_data['fare_etb'],
        'bid_amount': data['bid_amount_etb'],
        'suggested_fare': validation_result['suggested_fare'],
        'min_allowed': validation_result['min_allowed'],
        'max_allowed': validation_result['max_allowed'],
        'distance_km': route_data['distance_km'],
        'duration_minutes': route_data['duration_minutes'],
        'surge_multiplier': route_data['surge_multiplier']
    }
    
    return Response(response_data, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def estimate_fare(request):
    """
    Estimates fare for a trip without validation.
    
    POST /api/trips/estimate-fare/
    {
        "pickup_latitude": 11.0837,
        "pickup_longitude": 37.7183,
        "dropoff_latitude": 11.0920,
        "dropoff_longitude": 37.7250,
        "is_delivery": false,
        "is_peak_hour": false
    }
    
    Returns:
    {
        "fare_etb": 70.0,
        "distance_km": 2.5,
        "duration_minutes": 10.0,
        "surge_multiplier": 1.0,
        "bid_range": {
            "min": 30.0,
            "max": 105.0,
            "suggested": 70.0
        },
        "routing_method": "dijkstra_road_network"
    }
    """
    from .serializers import FareEstimateSerializer
    
    serializer = FareEstimateSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
    
    data = serializer.validated_data
    
    # Calculate route and fare
    router = DijkstraRouter()
    route_data = router.calculate_route_and_fare(
        data['pickup_latitude'],
        data['pickup_longitude'],
        data['dropoff_latitude'],
        data['dropoff_longitude'],
        is_delivery=data.get('is_delivery', False)
    )
    
    # Get valid bid range
    tariff = Tariff.objects.filter(is_active=True).first()
    if tariff:
        bid_range = tariff.get_valid_bid_range(route_data['fare_etb'])
    else:
        bid_range = {'min': 30.0, 'max': 0, 'suggested': 0}
    
    return Response({
        'fare_etb': route_data['fare_etb'],
        'distance_km': route_data['distance_km'],
        'duration_minutes': route_data['duration_minutes'],
        'surge_multiplier': route_data['surge_multiplier'],
        'bid_range': bid_range,
        'routing_method': route_data.get('routing_method', 'unknown')
    }, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_bid_range(request):
    """
    Returns valid bid range for a calculated fare.
    
    GET /api/trips/bid-range/?calculated_fare=70.0
    
    Returns:
    {
        "calculated_fare": 70.0,
        "min_allowed": 30.0,
        "max_allowed": 105.0,
        "suggested": 70.0,
        "increment": 5.0
    }
    """
    calculated_fare = request.query_params.get('calculated_fare')
    
    if not calculated_fare:
        return Response(
            {'error': 'calculated_fare parameter is required'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    try:
        calculated_fare = float(calculated_fare)
    except ValueError:
        return Response(
            {'error': 'calculated_fare must be a valid number'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    tariff = Tariff.objects.filter(is_active=True).first()
    if not tariff:
        return Response(
            {'error': 'No active tariff found'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    
    bid_range = tariff.get_valid_bid_range(calculated_fare)
    
    return Response({
        'calculated_fare': calculated_fare,
        'min_allowed': bid_range['min'],
        'max_allowed': bid_range['max'],
        'suggested': bid_range['suggested'],
        'increment': 5.0
    }, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
@transaction.atomic
def recalculate_fare(request, trip_id):
    trip = get_object_or_404(
        Trip.objects.select_for_update().select_related('driver'),
        id=trip_id,
    )
    if trip.driver != request.user.driver_profile:
        return Response({'error': 'Unauthorized.'}, status=403)
    if trip.status not in ('started', 'completed'):
        return Response(
            {'error': 'Fare can only be recalculated during or immediately after a trip.'},
            status=status.HTTP_400_BAD_REQUEST,
        )
    if trip.payment_status == 'paid':
        return Response(
            {'error': 'A paid trip fare cannot be recalculated.'},
            status=status.HTTP_400_BAD_REQUEST,
        )
    if trip.fare_adjustment_status != 'none':
        if trip.fare_adjustment_status == 'pending':
            return Response({
                'fare_adjusted': True,
                'adjustment_pending_confirmation': True,
                'original_fare': trip.fare_amount_etb,
                'new_fare': trip.proposed_fare_amount_etb,
                'adjustment': round(
                    (trip.proposed_fare_amount_etb or trip.fare_amount_etb)
                    - trip.fare_amount_etb,
                    2,
                ),
                'reason': 'Passenger confirmation is pending.',
            })
        return Response(
            {'error': 'A fare adjustment has already been resolved for this trip.'},
            status=status.HTTP_409_CONFLICT,
        )
    if trip.actual_distance_km is not None:
        return Response({
            'fare_adjusted': False,
            'adjustment_pending_confirmation': False,
            'original_fare': trip.fare_amount_etb,
            'new_fare': trip.fare_amount_etb,
            'adjustment': 0.0,
            'reason': 'Actual fare was already calculated and did not require adjustment.',
        })
    try:
        actual_distance = float(request.data['actual_distance_km'])
        actual_duration = float(request.data['actual_duration_minutes'])
    except (KeyError, TypeError, ValueError):
        return Response({'error': 'Valid actual_distance_km and actual_duration_minutes are required.'}, status=400)
    import math
    if (
        not math.isfinite(actual_distance)
        or not math.isfinite(actual_duration)
        or not 0 < actual_distance <= 100
        or not 0 < actual_duration <= 1440
    ):
        return Response(
            {'error': 'Actual distance must be over 0 and at most 100 km; duration must be over 0 and at most 1440 minutes.'},
            status=status.HTTP_400_BAD_REQUEST,
        )

    tariff = Tariff.objects.filter(is_active=True).first() or Tariff()
    new_fare, surge = tariff.calculate_fare(
        actual_distance,
        is_delivery=trip.trip_type == 'delivery',
        duration_minutes=actual_duration,
        is_peak_hour=timezone.now().hour in range(7, 10) or timezone.now().hour in range(16, 20),
    )
    if trip.insurance_opted:
        new_fare += trip.insurance_fee_etb

    original = trip.fare_amount_etb
    difference_pct = abs(new_fare - original) / original if original else (
        1.0 if new_fare else 0.0
    )
    trip.actual_distance_km = actual_distance
    trip.actual_duration_minutes = actual_duration
    trip.surge_multiplier = surge
    if difference_pct > 0.15:
        trip.proposed_fare_amount_etb = new_fare
        trip.fare_adjustment_status = 'pending'
        trip.save(update_fields=[
            'actual_distance_km',
            'actual_duration_minutes',
            'surge_multiplier',
            'proposed_fare_amount_etb',
            'fare_adjustment_status',
            'updated_at',
        ])
        adjusted = True
    else:
        trip.save(update_fields=[
            'actual_distance_km',
            'actual_duration_minutes',
            'surge_multiplier',
            'updated_at',
        ])
        adjusted = False

    return Response({
        'fare_adjusted': adjusted,
        'adjustment_pending_confirmation': adjusted,
        'original_fare': original,
        'new_fare': new_fare,
        'adjustment': round(new_fare - original, 2) if adjusted else 0.0,
        'reason': 'Actual route differed significantly from estimate' if adjusted else 'Actual fare within acceptable range',
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsPassengerRole])
@transaction.atomic
def confirm_fare_adjustment(request, trip_id):
    trip = get_object_or_404(
        Trip.objects.select_for_update(),
        id=trip_id,
        passenger=request.user,
    )
    if trip.status != 'completed':
        return Response(
            {'error': 'Fare adjustments can only be resolved after trip completion.'},
            status=status.HTTP_400_BAD_REQUEST,
        )
    if trip.fare_adjustment_status != 'pending' or trip.proposed_fare_amount_etb is None:
        return Response(
            {'error': 'There is no pending fare adjustment for this trip.'},
            status=status.HTTP_400_BAD_REQUEST,
        )
    action = request.data.get('action')
    if action not in ('accept', 'reject'):
        return Response(
            {'error': "action must be 'accept' or 'reject'."},
            status=status.HTTP_400_BAD_REQUEST,
        )

    if action == 'accept':
        original_fare = trip.fare_amount_etb
        trip.fare_amount_etb = trip.proposed_fare_amount_etb
        trip.fare_adjustment_etb = round(
            trip.proposed_fare_amount_etb - original_fare,
            2,
        )
        trip.fare_adjustment_status = 'accepted'
        if trip.wallet_credit_applied_etb > trip.fare_amount_etb:
            passenger = User.objects.select_for_update().get(
                pk=trip.passenger_id,
            )
            refund = Decimal(str(
                trip.wallet_credit_applied_etb - trip.fare_amount_etb,
            )).quantize(Decimal('0.01'))
            passenger.wallet_balance_etb += refund
            passenger.save(update_fields=['wallet_balance_etb'])
            WalletTransaction.objects.create(
                user=passenger,
                transaction_type='trip_discount_refund',
                amount_etb=refund,
                description=f'Unused wallet credit refunded for trip {trip.id}',
                idempotency_key=f'trip:{trip.id}:wallet-credit-adjustment-refund',
            )
            trip.wallet_credit_applied_etb = trip.fare_amount_etb
        if trip.driver_id and trip.fare_adjustment_etb:
            driver = DriverProfile.objects.select_for_update().get(
                pk=trip.driver_id,
            )
            commission_delta = round(trip.fare_adjustment_etb * 0.10, 2)
            driver.wallet_balance_etb = round(
                driver.wallet_balance_etb
                + trip.fare_adjustment_etb
                - commission_delta,
                2,
            )
            driver.total_commission_paid_etb = round(
                driver.total_commission_paid_etb + commission_delta,
                2,
            )
            driver.save(update_fields=[
                'wallet_balance_etb',
                'total_commission_paid_etb',
            ])
    else:
        trip.fare_adjustment_etb = 0.0
        trip.fare_adjustment_status = 'rejected'
    trip.passenger_payable_etb = round(
        max(trip.fare_amount_etb - trip.wallet_credit_applied_etb, 0.0),
        2,
    )
    trip.save(update_fields=[
        'fare_amount_etb',
        'wallet_credit_applied_etb',
        'passenger_payable_etb',
        'fare_adjustment_etb',
        'fare_adjustment_status',
        'updated_at',
    ])
    return Response({
        'message': f'Fare adjustment {action}ed.',
        'fare_adjustment_status': trip.fare_adjustment_status,
        'fare_amount_etb': trip.fare_amount_etb,
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsDriverRole])
def enhanced_earnings(request):
    driver = request.user.driver_profile
    now = timezone.now()
    today = now.date()
    week_start = today - timedelta(days=7)
    month_start = today - timedelta(days=30)
    completed = Trip.objects.filter(driver=driver, status='completed')

    def earnings(queryset):
        return round(queryset.aggregate(total=Sum('fare_amount_etb'))['total'] or 0.0, 2)

    today_trips = completed.filter(created_at__date=today)
    week_trips = completed.filter(created_at__date__gte=week_start)
    month_trips = completed.filter(created_at__date__gte=month_start)
    peak_trips = completed.filter(surge_multiplier__gt=1.0)
    by_payment = {}
    for method, _label in Trip.PAYMENT_METHODS:
        by_payment[method] = earnings(completed.filter(payment_method=method))

    return Response({
        'summary': {
            'wallet_balance': round(driver.wallet_balance_etb, 2),
            'lifetime_earnings': earnings(completed),
            'total_trips': completed.count(),
            'average_fare': round(completed.aggregate(avg=Avg('fare_amount_etb'))['avg'] or 0.0, 2),
        },
        'today': {'trips': today_trips.count(), 'earnings': earnings(today_trips)},
        'this_week': {'trips': week_trips.count(), 'earnings': earnings(week_trips)},
        'this_month': {'trips': month_trips.count(), 'earnings': earnings(month_trips)},
        'by_payment_method': by_payment,
        'bonuses': {
            'peak_hour_earnings': earnings(peak_trips),
            'peak_hour_trips': peak_trips.count(),
        },
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def filtered_trip_history(request):
    user = request.user
    if getattr(user, 'role', None) == 'driver' and hasattr(user, 'driver_profile'):
        trips = Trip.objects.filter(driver=user.driver_profile)
    else:
        trips = Trip.objects.filter(passenger=user)

    filters = {}
    start_date = request.query_params.get('start_date')
    end_date = request.query_params.get('end_date')
    trip_type = request.query_params.get('trip_type')
    payment_method = request.query_params.get('payment_method')
    trip_status = request.query_params.get('status')
    min_driver_rating = request.query_params.get('min_driver_rating')
    min_fare = request.query_params.get('min_fare')
    max_fare = request.query_params.get('max_fare')
    if start_date:
        trips = trips.filter(created_at__date__gte=start_date)
    if end_date:
        trips = trips.filter(created_at__date__lte=end_date)
    if trip_type:
        trips = trips.filter(trip_type=trip_type)
    if payment_method:
        trips = trips.filter(payment_method=payment_method)
    if trip_status:
        trips = trips.filter(status=trip_status)
    if min_driver_rating:
        try:
            rating_threshold = float(min_driver_rating)
        except ValueError:
            return Response(
                {'error': 'min_driver_rating must be a number between 0 and 5.'},
                status=status.HTTP_400_BAD_REQUEST,
            )
        if not 0 <= rating_threshold <= 5:
            return Response(
                {'error': 'min_driver_rating must be a number between 0 and 5.'},
                status=status.HTTP_400_BAD_REQUEST,
            )
        trips = trips.filter(driver__average_rating__gte=rating_threshold)
    if min_fare:
        trips = trips.filter(fare_amount_etb__gte=float(min_fare))
    if max_fare:
        trips = trips.filter(fare_amount_etb__lte=float(max_fare))
    trips = trips.select_related('passenger', 'driver', 'driver__user').order_by('-created_at')

    filters = {
        'start_date': start_date,
        'end_date': end_date,
        'trip_type': trip_type,
        'payment_method': payment_method,
        'status': trip_status,
        'min_driver_rating': min_driver_rating,
        'min_fare': min_fare,
        'max_fare': max_fare,
    }
    return Response({
        'trips': TripSerializer(trips, many=True, context={'request': request}).data,
        'count': trips.count(),
        'filters_applied': filters,
    })


@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated])
def trip_chat(request, trip_id):
    trip = get_object_or_404(Trip, id=trip_id)
    is_passenger = trip.passenger == request.user
    is_driver = trip.driver and trip.driver.user == request.user
    is_admin = getattr(request.user, 'role', None) == 'admin' or request.user.is_staff
    if not (is_passenger or is_driver or is_admin):
        return Response({'error': 'Unauthorized.'}, status=403)

    if request.method == 'GET':
        messages = trip.chat_messages.select_related('sender')
        unread = messages.filter(read_at__isnull=True).exclude(sender=request.user)
        unread.update(read_at=timezone.now())
        return Response([{
            'id': str(message.id),
            'sender_id': str(message.sender.id),
            'sender_name': message.sender.full_name or message.sender.username,
            'is_mine': message.sender_id == request.user.id,
            'message': message.message,
            'is_quick_reply': message.is_quick_reply,
            'created_at': message.created_at,
            'read_at': message.read_at,
        } for message in messages])

    if trip.status not in ('accepted', 'arrived', 'started'):
        return Response(
            {'error': 'Messages can only be sent while a trip is active.'},
            status=status.HTTP_400_BAD_REQUEST,
        )

    message = str(request.data.get('message', '')).strip()
    if not message:
        return Response({'error': 'message is required.'}, status=400)
    chat = ChatMessage.objects.create(
        trip=trip,
        sender=request.user,
        message=message,
        is_quick_reply=bool(request.data.get('is_quick_reply', False)),
    )
    recipient = None
    if is_passenger and trip.driver_id:
        recipient = trip.driver.user
    elif is_driver:
        recipient = trip.passenger
    if recipient is not None:
        sender_name = request.user.full_name or request.user.username
        fcm_service.send_to_user(
            user=recipient,
            title='New trip message',
            body=f'{sender_name} sent you a message.',
            data={
                'type': 'trip_chat_message',
                'trip_id': str(trip.id),
            },
            priority='normal',
        )
    return Response({
        'id': str(chat.id),
        'sender_id': str(chat.sender.id),
        'message': chat.message,
        'created_at': chat.created_at,
    }, status=201)

