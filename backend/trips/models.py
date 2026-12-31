from django.db import models
from django.core.exceptions import ValidationError
from users.models import User, DriverProfile
from gis_routing.models import Landmark
from django.utils import timezone
import uuid
import secrets
from decimal import Decimal, ROUND_HALF_UP

class Tariff(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    name = models.CharField(max_length=50, default='Standard Debre Markos Bajaj Tariff')
    base_fare_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('20.00'))
    delivery_base_fare_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('25.00'))
    per_km_rate_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('10.00'))
    per_minute_rate_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('2.00'))
    min_fare_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('30.00'))
    # Per-condition road adjustment rates (SRS FR-CORE-10)
    good_road_adjustment_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    rough_road_adjustment_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('5.00'))
    poor_road_adjustment_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('10.00'))
    # Kept for backward compatibility with existing receipts
    road_condition_surcharge_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('5.00'))
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def road_condition_adjustment(self, road_condition):
        if road_condition == 'unknown':
            return Decimal('0.00')
        if road_condition == 'poor':
            return self.poor_road_adjustment_etb
        if road_condition in ('rough', 'damaged'):
            return self.rough_road_adjustment_etb
        return self.good_road_adjustment_etb

    def calculate_fare(self, distance_km, is_delivery=False, road_condition='good', is_peak_hour=False, duration_minutes=0):
        """
        Calculates fare with distance, time, road condition, and peak-hour surge pricing.
        
        Formula: fare = base + (distance × per_km_rate) + (duration × per_minute_rate) + road_surcharge
        Then apply surge multiplier if peak hour.
        
        Args:
            distance_km: Trip distance in kilometers
            is_delivery: True for parcel delivery (higher base fare)
            road_condition: 'good', 'damaged', 'rough', or 'poor'
            is_peak_hour: True to apply 1.2x surge multiplier
            duration_minutes: Estimated trip duration in minutes (NEW - SRS FR-CORE-02)
        
        Returns:
            tuple: (final_fare_etb, surge_multiplier)
        """
        base = self.delivery_base_fare_etb if is_delivery else self.base_fare_etb
        dist_cost = Decimal(str(distance_km)) * self.per_km_rate_etb
        time_cost = Decimal(str(duration_minutes)) * self.per_minute_rate_etb
        surcharge = self.road_condition_adjustment(road_condition)
        subtotal = base + dist_cost + time_cost + surcharge
        surge_multiplier = Decimal('1.20') if is_peak_hour else Decimal('1.00')
        total = (subtotal * surge_multiplier).quantize(
            Decimal('0.01'),
            rounding=ROUND_HALF_UP,
        )
        return max(self.min_fare_etb, total), float(surge_multiplier)

    def __str__(self):
        return f"Tariff {self.name} - Base: {self.base_fare_etb} ETB"

    def validate_bid(self, bid_amount_etb, calculated_fare_etb):
        """
        Validates a passenger's bid amount against fare rules.
        
        STEP 5: Bid Validation Rules (SRS FR-BID-01):
        1. Bid must be >= min_fare_etb (30 ETB default)
        2. Bid must be <= calculated_fare × 1.5 (max 50% premium)
        3. Bid must be in 5 ETB increments
        
        Args:
            bid_amount_etb: Passenger's offered bid amount
            calculated_fare_etb: System-calculated fair fare
        
        Returns:
            dict: {
                'valid': bool,
                'errors': list of error messages,
                'warnings': list of warning messages,
                'suggested_fare': float
            }
        """
        bid_amount_etb = Decimal(str(bid_amount_etb))
        calculated_fare_etb = Decimal(str(calculated_fare_etb))
        errors = []
        warnings = []
        if calculated_fare_etb <= 0:
            return {
                'valid': False,
                'errors': ['Calculated fare must be greater than zero.'],
                'warnings': [],
                'suggested_fare': 0.0,
                'min_allowed': float(self.min_fare_etb),
                'max_allowed': 0.0,
            }
        
        # Rule 1: Minimum fare check
        if bid_amount_etb < self.min_fare_etb:
            errors.append(f"Bid too low. Minimum fare is {self.min_fare_etb} ETB.")
        
        # Rule 2: Maximum premium check (50% above calculated fare)
        max_allowed_bid = calculated_fare_etb * Decimal('1.5')
        if bid_amount_etb > max_allowed_bid:
            errors.append(f"Bid too high. Maximum allowed is {max_allowed_bid:.2f} ETB (150% of calculated fare).")
        
        # Rule 3: Increment check (must be multiple of 5 ETB)
        if bid_amount_etb % Decimal('5') != 0:
            errors.append(f"Bid must be in 5 ETB increments (e.g., 50, 55, 60). Your bid: {bid_amount_etb} ETB.")
            # Suggest nearest valid amount
            suggested = (
                (bid_amount_etb / Decimal('5')).quantize(
                    Decimal('1'),
                    rounding=ROUND_HALF_UP,
                ) * Decimal('5')
            )
            warnings.append(f"Suggested: {suggested} ETB")
        
        # Warning: Bid significantly below calculated fare (more than 10% below)
        if bid_amount_etb < calculated_fare_etb * Decimal('0.9'):
            warnings.append(f"Your bid ({bid_amount_etb} ETB) is {calculated_fare_etb - bid_amount_etb:.2f} ETB below the calculated fare. Drivers may not accept.")
        
        # Warning: Bid above calculated fare (overpaying)
        if bid_amount_etb > calculated_fare_etb:
            premium_pct = (
                (bid_amount_etb / calculated_fare_etb - Decimal('1'))
                * Decimal('100')
            )
            warnings.append(f"You are offering {premium_pct:.0f}% more than the calculated fare. This may attract drivers faster.")
        
        return {
            'valid': len(errors) == 0,
            'errors': errors,
            'warnings': warnings,
            'suggested_fare': float(calculated_fare_etb),
            'min_allowed': float(self.min_fare_etb),
            'max_allowed': float(max_allowed_bid)
        }

    def get_valid_bid_range(self, calculated_fare_etb):
        """
        Returns the valid bid range for a given calculated fare.
        
        Args:
            calculated_fare_etb: System-calculated fare
        
        Returns:
            dict: {'min': float, 'max': float, 'suggested': float}
        """
        return {
            'min': float(self.min_fare_etb),
            'max': float(
                (Decimal(str(calculated_fare_etb)) * Decimal('1.5') / Decimal('5'))
                .quantize(Decimal('1'), rounding=ROUND_HALF_UP)
                * Decimal('5')
            ),
            'suggested': float(
                (Decimal(str(calculated_fare_etb)) / Decimal('5'))
                .quantize(Decimal('1'), rounding=ROUND_HALF_UP)
                * Decimal('5')
            ),
        }


class Trip(models.Model):
    TRIP_TYPES = (
        ('ride', 'Passenger Ride'),
        ('delivery', 'Parcel Delivery'),
    )

    STATUS_CHOICES = (
        ('requested', 'Requested'),
        ('accepted', 'Accepted by Driver'),
        ('arrived', 'Driver Arrived at Pickup'),
        ('started', 'Trip Started'),
        ('completed', 'Trip Completed'),
        ('cancelled', 'Cancelled'),
    )

    PAYMENT_METHODS = (
        ('cash', 'Cash (ETB)'),
        ('telebirr', 'Telebirr'),
        ('cbe_birr', 'CBE Birr'),
        ('wallet', 'Driver Wallet'),
    )
    PAYMENT_STATUSES = (
        ('pending', 'Pending'),
        ('paid', 'Paid'),
    )
    ROAD_CONDITIONS = (
        ('good', 'Good'),
        ('damaged', 'Damaged'),
        ('rough', 'Rough'),
        ('poor', 'Poor'),
        ('unknown', 'Unknown'),
    )
    FARE_ADJUSTMENT_STATUSES = (
        ('none', 'No adjustment required'),
        ('pending', 'Passenger confirmation pending'),
        ('accepted', 'Accepted by passenger'),
        ('rejected', 'Rejected by passenger'),
    )

    # Allowed sequential state transitions
    VALID_TRANSITIONS = {
        'requested': ['accepted', 'cancelled'],
        'accepted': ['arrived', 'cancelled'],
        'arrived': ['started', 'cancelled'],
        'started': ['completed'],
        'completed': [],
        'cancelled': []
    }

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    passenger = models.ForeignKey(User, on_delete=models.CASCADE, related_name='passenger_trips')
    driver = models.ForeignKey(DriverProfile, on_delete=models.SET_NULL, null=True, blank=True, related_name='driver_trips')

    trip_type = models.CharField(max_length=20, choices=TRIP_TYPES, default='ride')
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='requested')

    # Locations
    pickup_landmark_name = models.CharField(max_length=150)
    dropoff_landmark_name = models.CharField(max_length=150)
    pickup_latitude = models.FloatField()
    pickup_longitude = models.FloatField()
    dropoff_latitude = models.FloatField()
    dropoff_longitude = models.FloatField()

    # Metrics & Fares
    distance_km = models.FloatField(default=0.0)
    estimated_duration_minutes = models.FloatField(default=0.0)
    road_condition = models.CharField(
        max_length=20,
        choices=ROAD_CONDITIONS,
        default='unknown',
    )
    fare_estimate_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    fare_amount_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    bid_amount_etb = models.DecimalField(max_digits=12, decimal_places=2, null=True, blank=True)
    surge_multiplier = models.FloatField(default=1.0)
    payment_method = models.CharField(max_length=20, choices=PAYMENT_METHODS, default='cash')  # STEP 4: Payment method selection
    payment_status = models.CharField(max_length=10, choices=PAYMENT_STATUSES, default='pending')
    cancelled_by = models.CharField(max_length=10, blank=True, null=True)  # 'passenger'|'driver'|'system'

    # Delivery-specific recipient security handshake (4-digit OTP) & brute force counter
    recipient_name = models.CharField(max_length=150, blank=True, null=True)
    recipient_phone = models.CharField(max_length=20, blank=True, null=True)
    package_note = models.CharField(max_length=500, blank=True, default='')
    delivery_code = models.CharField(max_length=4, blank=True, null=True)
    is_delivery_verified = models.BooleanField(default=False)
    otp_failed_attempts = models.IntegerField(default=0)

    # Actual completion values and fare adjustment
    actual_distance_km = models.FloatField(null=True, blank=True)
    actual_duration_minutes = models.FloatField(null=True, blank=True)
    fare_adjustment_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    proposed_fare_amount_etb = models.DecimalField(max_digits=12, decimal_places=2, null=True, blank=True)
    wallet_credit_applied_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    promo_code_applied = models.CharField(max_length=32, blank=True, default='')
    promo_discount_applied_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    passenger_payable_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    fare_adjustment_status = models.CharField(
        max_length=10,
        choices=FARE_ADJUSTMENT_STATUSES,
        default='none',
    )

    # Scheduling and optional passenger protection
    scheduled_for = models.DateTimeField(null=True, blank=True)
    is_scheduled = models.BooleanField(default=False)
    scheduled_driver_notified_at = models.DateTimeField(null=True, blank=True)
    carpool_opt_in = models.BooleanField(default=False)
    insurance_opted = models.BooleanField(default=False)
    insurance_fee_etb = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('5.00'))

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def can_transition_to(self, new_status):
        """Validates sequential trip state transitions."""
        allowed = self.VALID_TRANSITIONS.get(self.status, [])
        return new_status in allowed

    def generate_delivery_code(self):
        """Generates a cryptographically secure 4-digit recipient PIN code."""
        self.delivery_code = f"{secrets.randbelow(10000):04d}"
        return self.delivery_code

    def __str__(self):
        return f"Trip {self.id} [{self.trip_type.upper()}] - {self.pickup_landmark_name} -> {self.dropoff_landmark_name} ({self.status})"


class CarpoolMatch(models.Model):
    STATUSES = (
        ('passenger_pending', 'Waiting for passenger consent'),
        ('driver_pending', 'Waiting for driver acceptance'),
        ('confirmed', 'Confirmed'),
        ('declined', 'Declined'),
        ('expired', 'Expired'),
        ('cancelled', 'Cancelled'),
        ('completed', 'Completed'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    trip_a = models.ForeignKey(
        Trip,
        on_delete=models.CASCADE,
        related_name='carpool_matches_a',
    )
    trip_b = models.ForeignKey(
        Trip,
        on_delete=models.CASCADE,
        related_name='carpool_matches_b',
    )
    status = models.CharField(
        max_length=24,
        choices=STATUSES,
        default='passenger_pending',
    )
    passenger_a_accepted_at = models.DateTimeField(null=True, blank=True)
    passenger_b_accepted_at = models.DateTimeField(null=True, blank=True)
    driver_accepted_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['status', 'created_at'], name='carpool_status_created_idx'),
        ]
        constraints = [
            models.CheckConstraint(
                condition=~models.Q(trip_a=models.F('trip_b')),
                name='carpool_distinct_trips',
            ),
        ]

    def __str__(self):
        return f'Carpool match {self.id} ({self.status})'


class PromoCode(models.Model):
    DISCOUNT_TYPES = (
        ('percent', 'Percentage'),
    )
    TRIP_TYPES = (
        ('all', 'All trips'),
        ('ride', 'Passenger rides'),
        ('delivery', 'Deliveries'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    code = models.CharField(max_length=32, unique=True)
    discount_type = models.CharField(max_length=10, choices=DISCOUNT_TYPES)
    discount_value = models.DecimalField(max_digits=7, decimal_places=2)
    max_discount_etb = models.DecimalField(
        max_digits=8,
        decimal_places=2,
        null=True,
        blank=True,
    )
    trip_type = models.CharField(max_length=10, choices=TRIP_TYPES, default='all')
    starts_at = models.DateTimeField(default=timezone.now)
    expires_at = models.DateTimeField()
    max_redemptions = models.PositiveIntegerField(default=100)
    max_per_passenger = models.PositiveSmallIntegerField(default=1)
    is_active = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']

    def clean(self):
        errors = {}
        if self.discount_type == 'percent':
            if not Decimal('0') < self.discount_value <= Decimal('50'):
                errors['discount_value'] = 'Percentage discounts must be above 0 and at most 50%.'
            if not self.max_discount_etb or not Decimal('0') < self.max_discount_etb <= Decimal('500'):
                errors['max_discount_etb'] = 'A percentage discount needs a cap from 0.01 to 500 ETB.'
        if self.expires_at and self.starts_at and self.expires_at <= self.starts_at:
            errors['expires_at'] = 'Expiry must be later than the start time.'
        if not 1 <= self.max_redemptions <= 10000:
            errors['max_redemptions'] = 'Redemption limits must be between 1 and 10,000.'
        if not 1 <= self.max_per_passenger <= 10:
            errors['max_per_passenger'] = 'Per-passenger limits must be between 1 and 10.'
        if errors:
            raise ValidationError(errors)

    def save(self, *args, **kwargs):
        self.code = self.code.strip().upper()
        self.full_clean()
        super().save(*args, **kwargs)

    def __str__(self):
        return self.code


class PromoRedemption(models.Model):
    STATUS_CHOICES = (
        ('reserved', 'Reserved for trip'),
        ('redeemed', 'Redeemed'),
        ('released', 'Released'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    promo_code = models.ForeignKey(
        PromoCode,
        on_delete=models.PROTECT,
        related_name='redemptions',
    )
    passenger = models.ForeignKey(User, on_delete=models.PROTECT)
    trip = models.OneToOneField(
        Trip,
        on_delete=models.PROTECT,
        related_name='promo_redemption',
    )
    discount_etb = models.DecimalField(max_digits=8, decimal_places=2)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='reserved')
    reserved_until = models.DateTimeField()
    created_at = models.DateTimeField(auto_now_add=True)
    redeemed_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ['-created_at']


class RewardSettings(models.Model):
    id = models.CharField(primary_key=True, max_length=20, default='default', editable=False)
    loyalty_enabled = models.BooleanField(default=False)
    loyalty_rate_percent = models.DecimalField(max_digits=4, decimal_places=2, default=Decimal('0'))
    loyalty_max_per_trip_etb = models.DecimalField(max_digits=8, decimal_places=2, default=Decimal('0'))
    loyalty_monthly_cap_etb = models.DecimalField(max_digits=8, decimal_places=2, default=Decimal('0'))
    incentive_enabled = models.BooleanField(default=False)
    incentive_weekly_trip_target = models.PositiveSmallIntegerField(default=0)
    incentive_bonus_etb = models.DecimalField(max_digits=8, decimal_places=2, default=Decimal('0'))
    incentive_weekly_budget_etb = models.DecimalField(max_digits=10, decimal_places=2, default=Decimal('0'))
    updated_at = models.DateTimeField(auto_now=True)

    def clean(self):
        errors = {}
        if not Decimal('0') <= self.loyalty_rate_percent <= Decimal('5'):
            errors['loyalty_rate_percent'] = 'Loyalty rate cannot exceed 5%.'
        if not Decimal('0') <= self.loyalty_max_per_trip_etb <= Decimal('100'):
            errors['loyalty_max_per_trip_etb'] = 'Per-trip loyalty credit cannot exceed 100 ETB.'
        if not Decimal('0') <= self.loyalty_monthly_cap_etb <= Decimal('500'):
            errors['loyalty_monthly_cap_etb'] = 'Monthly loyalty credit cannot exceed 500 ETB.'
        if not 0 <= self.incentive_weekly_trip_target <= 100:
            errors['incentive_weekly_trip_target'] = 'Weekly trip target must be from 0 to 100.'
        if not Decimal('0') <= self.incentive_bonus_etb <= Decimal('1000'):
            errors['incentive_bonus_etb'] = 'Per-driver weekly bonus cannot exceed 1,000 ETB.'
        if not Decimal('0') <= self.incentive_weekly_budget_etb <= Decimal('100000'):
            errors['incentive_weekly_budget_etb'] = 'Weekly incentive budget cannot exceed 100,000 ETB.'
        if self.loyalty_enabled and (
            self.loyalty_rate_percent <= 0
            or self.loyalty_max_per_trip_etb <= 0
            or self.loyalty_monthly_cap_etb <= 0
        ):
            errors['loyalty_enabled'] = 'Configure positive loyalty rate and caps before enabling.'
        if self.incentive_enabled and (
            self.incentive_weekly_trip_target <= 0
            or self.incentive_bonus_etb <= 0
            or self.incentive_weekly_budget_etb <= 0
        ):
            errors['incentive_enabled'] = 'Configure a target, bonus, and weekly budget before enabling.'
        if errors:
            raise ValidationError(errors)

    def save(self, *args, **kwargs):
        self.full_clean()
        super().save(*args, **kwargs)


class DriverIncentiveAward(models.Model):
    settings = models.ForeignKey(RewardSettings, on_delete=models.PROTECT)
    driver = models.ForeignKey(DriverProfile, on_delete=models.PROTECT, related_name='incentive_awards')
    week_start = models.DateField()
    qualifying_trip_count = models.PositiveSmallIntegerField()
    amount_etb = models.DecimalField(max_digits=8, decimal_places=2)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-week_start', '-created_at']
        constraints = [
            models.UniqueConstraint(
                fields=['settings', 'driver', 'week_start'],
                name='unique_driver_weekly_incentive_award',
            ),
        ]


class TripStateLog(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    trip = models.ForeignKey(Trip, on_delete=models.CASCADE, related_name='state_logs')
    from_status = models.CharField(max_length=20, blank=True, null=True)
    status = models.CharField(max_length=20)
    timestamp = models.DateTimeField(auto_now_add=True)
    note = models.CharField(max_length=255, blank=True, null=True)

    def __str__(self):
        return f"{self.trip.id} transitioned to {self.status} at {self.timestamp}"


class ActivityAuditLog(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    actor = models.ForeignKey(
        User,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name='activity_audit_logs',
    )
    actor_role = models.CharField(max_length=20, blank=True)
    action = models.CharField(max_length=64)
    object_type = models.CharField(max_length=64)
    object_id = models.CharField(max_length=64, blank=True)
    metadata = models.JSONField(default=dict, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['action', 'created_at'], name='audit_action_created_idx'),
            models.Index(fields=['object_type', 'created_at'], name='audit_object_created_idx'),
        ]
        permissions = [
            ('view_reports', 'Can view operational and financial reports'),
            ('view_operational_data', 'Can view trip and dispatch operations'),
            ('manage_driver_fleet', 'Can review and manage driver fleet'),
            ('manage_financial_settings', 'Can manage tariffs, promos, and reward budgets'),
            ('manage_safety_cases', 'Can manage SOS and cancellation safety cases'),
            ('view_audit_log', 'Can view activity audit log'),
            ('view_routing_data', 'Can view road network data'),
            ('manage_routing_data', 'Can manage road network data'),
        ]

    def __str__(self):
        return f'{self.action} {self.object_type} at {self.created_at}'


class EmergencyAlert(models.Model):
    """SOS Panic Button Log for Passenger & Driver Safety."""
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    trip = models.ForeignKey(Trip, on_delete=models.CASCADE, related_name='emergency_alerts')
    triggered_by = models.ForeignKey(User, on_delete=models.CASCADE)
    resolved_by = models.ForeignKey(
        User,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name='resolved_emergency_alerts',
    )
    latitude = models.FloatField()
    longitude = models.FloatField()
    status = models.CharField(max_length=20, default='active')  # 'active', 'resolved'
    resolution_note = models.CharField(max_length=500, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    resolved_at = models.DateTimeField(null=True, blank=True)

    def __str__(self):
        return f"SOS Alert on Trip {self.trip.id} by {self.triggered_by.username} at {self.created_at}"


class LostAndFoundReport(models.Model):
    CATEGORIES = (
        ('phone', 'Phone'),
        ('bag', 'Bag'),
        ('document', 'Document'),
        ('other', 'Other'),
    )
    STATUSES = (
        ('open', 'Open'),
        ('in_progress', 'In progress'),
        ('resolved', 'Resolved'),
        ('closed', 'Closed'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    trip = models.ForeignKey(
        Trip,
        on_delete=models.CASCADE,
        related_name='lost_and_found_reports',
    )
    reported_by = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='lost_and_found_reports',
    )
    category = models.CharField(max_length=20, choices=CATEGORIES)
    description = models.CharField(max_length=500)
    status = models.CharField(max_length=20, choices=STATUSES, default='open')
    staff_note = models.CharField(max_length=1000, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['status', 'created_at'], name='lost_found_status_created_idx'),
        ]

    def __str__(self):
        return f'{self.category} report for trip {self.trip_id}'


class Rating(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    trip = models.OneToOneField(Trip, on_delete=models.CASCADE, related_name='rating')
    passenger = models.ForeignKey(User, on_delete=models.CASCADE)
    driver = models.ForeignKey(DriverProfile, on_delete=models.CASCADE)
    score = models.IntegerField(default=5)  # 1 to 5 stars
    comment = models.TextField(blank=True, null=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Rating {self.score}★ for Driver {self.driver.full_name}"


class CancellationLog(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    trip = models.ForeignKey(Trip, on_delete=models.CASCADE)
    cancelled_by_role = models.CharField(max_length=20)  # 'passenger' or 'driver'
    reason = models.TextField()
    timestamp = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Cancellation for {self.trip.id} by {self.cancelled_by_role}"


class ChatMessage(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    trip = models.ForeignKey(Trip, on_delete=models.CASCADE, related_name='chat_messages')
    sender = models.ForeignKey(User, on_delete=models.CASCADE, related_name='sent_chat_messages')
    message = models.TextField()
    is_quick_reply = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    read_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ['created_at']

    def __str__(self):
        return f"{self.sender.username}: {self.message[:40]}"
