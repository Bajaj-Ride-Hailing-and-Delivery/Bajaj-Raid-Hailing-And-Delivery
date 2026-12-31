from django.contrib.auth.models import AbstractUser
from django.db import models
import uuid
from decimal import Decimal, ROUND_HALF_UP

class User(AbstractUser):
    ROLE_CHOICES = (
        ('passenger', 'Passenger'),
        ('driver', 'Driver'),
        ('admin', 'Administrator'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    phone_number = models.CharField(max_length=20, unique=True, null=True, blank=True)
    firebase_uid = models.CharField(max_length=128, unique=True, null=True, blank=True)
    role = models.CharField(max_length=20, choices=ROLE_CHOICES, default='passenger')
    full_name = models.CharField(max_length=150, blank=True)
    is_approved = models.BooleanField(default=True)
    fcm_token = models.TextField(blank=True, null=True)
    emergency_contact = models.CharField(max_length=20, blank=True, null=True)
    cancellation_count_24h = models.IntegerField(default=0)
    last_cancellation_reset = models.DateTimeField(null=True, blank=True)
    is_temporarily_blocked = models.BooleanField(default=False)
    block_until = models.DateTimeField(null=True, blank=True)
    cancellation_review_required = models.BooleanField(default=False)
    cancellation_review_triggered_at = models.DateTimeField(null=True, blank=True)
    cancellation_review_trigger_count = models.IntegerField(default=0)
    cancellation_reviewed_at = models.DateTimeField(null=True, blank=True)
    cancellation_reviewed_by = models.ForeignKey(
        'self',
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name='cancellation_reviews',
    )
    cancellation_review_note = models.TextField(blank=True)
    referral_code = models.CharField(max_length=10, unique=True, null=True, blank=True)
    referred_by = models.ForeignKey(
        'self',
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name='referrals',
    )
    referral_bonus_etb = models.DecimalField(
        max_digits=12,
        decimal_places=2,
        default=Decimal('0.00'),
    )
    wallet_balance_etb = models.DecimalField(
        max_digits=12,
        decimal_places=2,
        default=Decimal('0.00'),
    )
    created_at = models.DateTimeField(auto_now_add=True)

    def generate_referral_code(self):
        import secrets
        import string

        while True:
            code = ''.join(secrets.choice(string.ascii_uppercase + string.digits) for _ in range(6))
            if not User.objects.filter(referral_code=code).exclude(pk=self.pk).exists():
                self.referral_code = code
                self.save(update_fields=['referral_code'])
                return code

    def __str__(self):
        return f"{self.username} ({self.role})"


class WalletTransaction(models.Model):
    TRANSACTION_TYPES = (
        ('referral_credit', 'Referral Credit'),
        ('trip_discount', 'Trip Wallet Discount'),
        ('trip_discount_refund', 'Trip Wallet Discount Refund'),
        ('loyalty_credit', 'Passenger Loyalty Credit'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='wallet_transactions',
    )
    transaction_type = models.CharField(max_length=32, choices=TRANSACTION_TYPES)
    amount_etb = models.DecimalField(max_digits=12, decimal_places=2)
    description = models.CharField(max_length=255)
    idempotency_key = models.CharField(max_length=100, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']


class VehicleType(models.Model):
    code = models.SlugField(max_length=32, primary_key=True)
    name = models.CharField(max_length=50)
    is_active = models.BooleanField(default=True)
    is_supported = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['name', 'code']

    def __str__(self):
        return self.name


class DriverProfile(models.Model):
    STATUS_CHOICES = (
        ('pending', 'Pending Review'),
        ('approved', 'Approved'),
        ('suspended', 'Suspended'),
        ('rejected', 'Rejected'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='driver_profile')
    full_name = models.CharField(max_length=150)
    phone_number = models.CharField(max_length=20)
    license_number = models.CharField(max_length=50)
    kebele_id_number = models.CharField(max_length=50)
    address = models.CharField(max_length=255, blank=True)
    date_of_birth = models.DateField(null=True, blank=True)
    vehicle_plate = models.CharField(max_length=30)
    bajaj_model = models.CharField(max_length=50, default='Bajaj RE')
    vehicle_type = models.ForeignKey(
        VehicleType,
        default='bajaj',
        on_delete=models.PROTECT,
        related_name='drivers',
    )
    vehicle_color = models.CharField(max_length=32, blank=True)
    vehicle_production_year = models.PositiveSmallIntegerField(null=True, blank=True)
    profile_photo_url = models.URLField(max_length=1000, blank=True)
    vehicle_photo_url = models.URLField(max_length=1000, blank=True)
    vehicle_photo = models.FileField(upload_to='vehicle_photos/', blank=True, null=True)
    kebele = models.CharField(max_length=50, blank=True, default='Kebele 01')
    fcm_token = models.TextField(blank=True, null=True)

    # Live driver location & state
    is_online = models.BooleanField(default=False)
    current_latitude = models.FloatField(null=True, blank=True)
    current_longitude = models.FloatField(null=True, blank=True)
    last_seen_at = models.DateTimeField(null=True, blank=True)  # STEP 6: Track last activity
    last_oil_change_date = models.DateField(null=True, blank=True)
    last_oil_change_reminder_for = models.DateField(null=True, blank=True)
    vehicle_inspection_expiry = models.DateField(null=True, blank=True)
    insurance_renewal_date = models.DateField(null=True, blank=True)
    average_rating = models.FloatField(default=5.0)
    total_trips_completed = models.IntegerField(default=0)
    total_cancellations = models.IntegerField(default=0)

    # Financial Ledger (Driver Wallet & 10% Municipal Platform Commission)
    wallet_balance_etb = models.DecimalField(
        max_digits=12,
        decimal_places=2,
        default=Decimal('0.00'),
    )
    total_commission_paid_etb = models.DecimalField(
        max_digits=12,
        decimal_places=2,
        default=Decimal('0.00'),
    )

    # Document approval status & Quality flagging
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='pending')
    rejection_reason = models.TextField(blank=True, null=True)
    is_flagged_for_review = models.BooleanField(default=False)
    flag_reason = models.CharField(max_length=255, blank=True, null=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def check_quality_flag(self):
        """Auto-flags driver for municipal admin review if rating < 3.5 stars or cancellations > 3."""
        if self.average_rating < 3.5:
            self.is_flagged_for_review = True
            self.flag_reason = f'Low average rating ({self.average_rating}★)'
        elif self.total_cancellations > 3:
            self.is_flagged_for_review = True
            self.flag_reason = f'Excessive trip cancellations ({self.total_cancellations} cancelled)'
        else:
            self.is_flagged_for_review = False
            self.flag_reason = None
        self.save()

    def process_trip_completion(self, fare_amount_etb, commission_rate=Decimal('0.10')):
        """Processes 10% municipal commission and updates driver net earnings."""
        fare = Decimal(str(fare_amount_etb))
        commission = Decimal(str(commission_rate))
        commission_etb = (fare * commission).quantize(
            Decimal('0.01'),
            rounding=ROUND_HALF_UP,
        )
        net_driver_earnings = (fare - commission_etb).quantize(Decimal('0.01'))
        self.wallet_balance_etb += net_driver_earnings
        self.total_commission_paid_etb += commission_etb
        self.total_trips_completed += 1
        self.save()
        return commission_etb, net_driver_earnings

    def __str__(self):
        return f"Driver {self.full_name} - {self.vehicle_plate} ({self.status})"


class DriverDocument(models.Model):
    DOC_TYPES = (
        ('kebele_id', 'Kebele ID'),
        ('driving_license', 'Driving Licence'),
        ('vehicle_libre', 'Vehicle Libre Ownership'),
        ('selfie', 'Driver Photo'),
        ('profile_photo', 'Profile Photo'),
        ('vehicle_photo', 'Vehicle Photo'),
    )

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    driver = models.ForeignKey(DriverProfile, on_delete=models.CASCADE, related_name='documents')
    doc_type = models.CharField(max_length=30, choices=DOC_TYPES)
    document_file = models.FileField(upload_to='driver_docs/')
    document_url = models.URLField(max_length=1000, blank=True)
    document_label = models.CharField(max_length=40, blank=True)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.driver.full_name} - {self.doc_type}"


class FavoriteLocation(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='favorite_locations')
    nickname = models.CharField(max_length=50)
    landmark_name = models.CharField(max_length=150)
    latitude = models.FloatField()
    longitude = models.FloatField()
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('user', 'nickname')

    def __str__(self):
        return f"{self.nickname}: {self.landmark_name}"
