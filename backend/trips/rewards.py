from datetime import datetime, time, timedelta
from decimal import Decimal, ROUND_DOWN

from django.db import transaction
from django.db.models import Q, Sum
from django.utils import timezone

from users.models import User, WalletTransaction

from .models import (
    DriverIncentiveAward,
    DriverProfile,
    PromoCode,
    PromoRedemption,
    RewardSettings,
    Trip,
    TripStateLog,
)


CENT = Decimal('0.01')
ACTIVE_REDEMPTION_STATUSES = ('reserved', 'redeemed')


def _money(value):
    return Decimal(str(value)).quantize(CENT, rounding=ROUND_DOWN)


def prepare_promo_code(passenger, code, trip_type, fare_etb, scheduled_for=None):
    """Lock and validate a code before a trip is created inside its transaction."""
    normalized_code = str(code or '').strip().upper()
    if not normalized_code:
        return None, Decimal('0.00'), None

    now = timezone.now()
    promo = PromoCode.objects.select_for_update().filter(code=normalized_code).first()
    if promo is None:
        raise ValueError('Promo code was not found.')
    if not promo.is_active:
        raise ValueError('Promo code is not active.')
    if now < promo.starts_at or now >= promo.expires_at:
        raise ValueError('Promo code is outside its valid dates.')
    if promo.trip_type not in ('all', trip_type):
        raise ValueError('Promo code is not valid for this trip type.')

    promo.redemptions.filter(
        status='reserved',
        reserved_until__lte=now,
    ).update(status='released')
    usable = Q(status='redeemed') | Q(status='reserved', reserved_until__gt=now)
    if promo.redemptions.filter(usable).count() >= promo.max_redemptions:
        raise ValueError('Promo code has reached its redemption limit.')
    if promo.redemptions.filter(usable, passenger=passenger).count() >= promo.max_per_passenger:
        raise ValueError('You have already used this promo code the maximum number of times.')

    fare = _money(fare_etb)
    discount = _money(fare * promo.discount_value / Decimal('100'))
    discount = min(discount, _money(promo.max_discount_etb))
    if discount <= 0:
        raise ValueError('Promo code does not apply to this fare.')

    reservation_end = scheduled_for + timedelta(hours=2) if scheduled_for else now + timedelta(hours=2)
    return promo, discount, reservation_end


def reserve_promo_code(promo, passenger, trip, discount, reserved_until):
    if promo is None:
        return
    PromoRedemption.objects.create(
        promo_code=promo,
        passenger=passenger,
        trip=trip,
        discount_etb=discount,
        reserved_until=reserved_until,
    )


def release_promo_for_trip(trip):
    PromoRedemption.objects.select_for_update().filter(
        trip=trip,
        status='reserved',
    ).update(status='released')


def _week_range(date_value):
    week_start = date_value - timedelta(days=date_value.weekday())
    return week_start, week_start + timedelta(days=7)


def get_driver_incentive_progress(driver, now=None):
    now = now or timezone.now()
    today = timezone.localtime(now).date()
    week_start, week_end = _week_range(today)
    week_start_dt = timezone.make_aware(datetime.combine(week_start, time.min))
    week_end_dt = timezone.make_aware(datetime.combine(week_end, time.min))
    settings = RewardSettings.objects.filter(pk='default').first()
    eligible_trip_ids = TripStateLog.objects.filter(
        trip__driver=driver,
        trip__status='completed',
        trip__payment_status='paid',
        status='completed',
        timestamp__gte=week_start_dt,
        timestamp__lt=week_end_dt,
    ).values('trip_id').distinct()
    trip_count = eligible_trip_ids.count()
    award = None
    if settings:
        award = DriverIncentiveAward.objects.filter(
            settings=settings,
            driver=driver,
            week_start=week_start,
        ).first()
    enabled = bool(settings and settings.incentive_enabled)
    target = settings.incentive_weekly_trip_target if enabled else 0
    bonus = settings.incentive_bonus_etb if enabled else Decimal('0')
    return {
        'enabled': enabled,
        'week_start': week_start.isoformat(),
        'completed_paid_trips': trip_count,
        'weekly_trip_target': target,
        'bonus_etb': str(bonus),
        'earned': award is not None,
        'earned_etb': str(award.amount_etb if award else Decimal('0')),
    }


def _award_driver_incentive(trip, driver):
    settings = RewardSettings.objects.select_for_update().filter(pk='default').first()
    if not settings or not settings.incentive_enabled:
        return None

    completed_at = TripStateLog.objects.filter(
        trip=trip,
        status='completed',
    ).order_by('timestamp').values_list('timestamp', flat=True).first() or trip.updated_at
    completion_date = timezone.localtime(completed_at).date()
    week_start, week_end = _week_range(completion_date)
    existing = DriverIncentiveAward.objects.filter(
        settings=settings,
        driver=driver,
        week_start=week_start,
    ).first()
    if existing:
        return existing.amount_etb

    start = timezone.make_aware(datetime.combine(week_start, time.min))
    end = timezone.make_aware(datetime.combine(week_end, time.min))
    qualified_count = TripStateLog.objects.filter(
        trip__driver=driver,
        trip__status='completed',
        trip__payment_status='paid',
        status='completed',
        timestamp__gte=start,
        timestamp__lt=end,
    ).values('trip_id').distinct().count()
    if qualified_count < settings.incentive_weekly_trip_target:
        return None

    paid_so_far = DriverIncentiveAward.objects.filter(
        settings=settings,
        week_start=week_start,
    ).aggregate(total=Sum('amount_etb'))['total'] or Decimal('0.00')
    bonus = _money(settings.incentive_bonus_etb)
    if bonus <= 0 or paid_so_far + bonus > settings.incentive_weekly_budget_etb:
        return None

    award = DriverIncentiveAward.objects.create(
        settings=settings,
        driver=driver,
        week_start=week_start,
        qualifying_trip_count=qualified_count,
        amount_etb=bonus,
    )
    driver = DriverProfile.objects.select_for_update().get(pk=driver.pk)
    driver.wallet_balance_etb = _money(driver.wallet_balance_etb) + bonus
    driver.save(update_fields=['wallet_balance_etb'])
    return award.amount_etb


@transaction.atomic
def apply_paid_trip_rewards(trip):
    """Finalize promo usage and credit configured passenger/driver rewards once."""
    trip = Trip.objects.select_for_update().select_related(
        'passenger',
        'driver',
    ).get(pk=trip.pk)
    if trip.status != 'completed' or trip.payment_status != 'paid':
        return {'loyalty_credit_etb': '0.00', 'driver_incentive_etb': '0.00'}

    redemption = PromoRedemption.objects.select_for_update().filter(
        trip=trip,
        status='reserved',
    ).first()
    if redemption:
        redemption.status = 'redeemed'
        redemption.redeemed_at = timezone.now()
        redemption.save(update_fields=['status', 'redeemed_at'])

    loyalty_credit = Decimal('0.00')
    settings = RewardSettings.objects.select_for_update().filter(pk='default').first()
    if settings and settings.loyalty_enabled:
        passenger = User.objects.select_for_update().get(pk=trip.passenger_id)
        transaction_key = f'loyalty:trip:{trip.id}'
        existing_credit = WalletTransaction.objects.filter(
            idempotency_key=transaction_key,
        ).first()
        if existing_credit:
            loyalty_credit = existing_credit.amount_etb
        else:
            month_start = timezone.localdate().replace(day=1)
            earned_this_month = WalletTransaction.objects.filter(
                user=passenger,
                transaction_type='loyalty_credit',
                created_at__date__gte=month_start,
            ).aggregate(total=Sum('amount_etb'))['total'] or Decimal('0.00')
            eligible_spend = max(
                Decimal('0.00'),
                _money(trip.passenger_payable_etb),
            )
            calculated = _money(
                eligible_spend * settings.loyalty_rate_percent / Decimal('100'),
            )
            month_remaining = max(
                Decimal('0.00'),
                settings.loyalty_monthly_cap_etb - earned_this_month,
            )
            loyalty_credit = min(
                calculated,
                settings.loyalty_max_per_trip_etb,
                month_remaining,
            )
            if loyalty_credit > 0:
                passenger.wallet_balance_etb += loyalty_credit
                passenger.save(update_fields=['wallet_balance_etb'])
                WalletTransaction.objects.create(
                    user=passenger,
                    transaction_type='loyalty_credit',
                    amount_etb=loyalty_credit,
                    description=f'Loyalty reward for completed trip {trip.id}',
                    idempotency_key=transaction_key,
                )

    incentive_credit = Decimal('0.00')
    if trip.driver_id:
        incentive_credit = _award_driver_incentive(trip, trip.driver) or Decimal('0.00')
    return {
        'loyalty_credit_etb': str(loyalty_credit),
        'driver_incentive_etb': str(incentive_credit),
    }
