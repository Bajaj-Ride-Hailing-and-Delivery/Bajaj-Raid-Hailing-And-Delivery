from datetime import timedelta
from decimal import Decimal

from django.test import TestCase
from django.utils import timezone
from unittest.mock import patch
from rest_framework.test import APITestCase

from users.models import DriverProfile, User, WalletTransaction
from .models import (
    DriverIncentiveAward,
    PromoCode,
    PromoRedemption,
    RewardSettings,
    Trip,
    TripStateLog,
)
from .rewards import apply_paid_trip_rewards, prepare_promo_code, reserve_promo_code


class RewardBookingApiTests(APITestCase):
    def setUp(self):
        self.passenger = User.objects.create_user(
            username='promo-booking-passenger',
            password='test-password',
            role='passenger',
            wallet_balance_etb=Decimal('20.00'),
        )
        self.client.force_authenticate(self.passenger)

    @patch(
        'trips.views.DijkstraRouter.calculate_route_and_fare',
        return_value={
            'distance_km': 4.0,
            'duration_minutes': 10.0,
            'fare_etb': 100.0,
            'surge_multiplier': 1.0,
        },
    )
    def test_booking_applies_promo_then_wallet_credit(self, _route):
        now = timezone.now()
        PromoCode.objects.create(
            code='SAVE10',
            discount_type='percent',
            discount_value=10,
            max_discount_etb=50,
            starts_at=now - timedelta(days=1),
            expires_at=now + timedelta(days=1),
            is_active=True,
        )

        response = self.client.post(
            '/api/trips/request/',
            {
                'trip_type': 'ride',
                'pickup_landmark_name': 'Pickup',
                'dropoff_landmark_name': 'Destination',
                'pickup_latitude': 10.3,
                'pickup_longitude': 37.7,
                'dropoff_latitude': 10.4,
                'dropoff_longitude': 37.8,
                'promo_code': 'save10',
            },
            format='json',
        )

        self.assertEqual(response.status_code, 201)
        trip = Trip.objects.get(pk=response.data['trip']['id'])
        self.assertEqual(trip.fare_amount_etb, 100)
        self.assertEqual(trip.promo_discount_applied_etb, 10)
        self.assertEqual(trip.wallet_credit_applied_etb, 20)
        self.assertEqual(trip.passenger_payable_etb, 70)
        self.passenger.refresh_from_db()
        self.assertEqual(self.passenger.wallet_balance_etb, Decimal('0.00'))
        self.assertEqual(PromoRedemption.objects.get(trip=trip).status, 'reserved')

    def test_rewards_admin_endpoint_rejects_passenger(self):
        response = self.client.get('/api/trips/admin/reward-settings/')
        self.assertEqual(response.status_code, 403)

    def test_admin_can_enable_capped_reward_programs(self):
        admin = User.objects.create_superuser(
            username='reward-admin',
            email='reward-admin@example.test',
            password='test-password',
            role='admin',
        )
        self.client.force_authenticate(admin)

        response = self.client.put(
            '/api/trips/admin/reward-settings/',
            {
                'loyalty_enabled': True,
                'loyalty_rate_percent': '2.5',
                'loyalty_max_per_trip_etb': '25',
                'loyalty_monthly_cap_etb': '200',
                'incentive_enabled': True,
                'incentive_weekly_trip_target': 10,
                'incentive_bonus_etb': '100',
                'incentive_weekly_budget_etb': '5000',
            },
            format='json',
        )

        self.assertEqual(response.status_code, 200)
        self.assertTrue(response.data['loyalty_enabled'])
        self.assertTrue(response.data['incentive_enabled'])


class RewardFlowTests(TestCase):
    def setUp(self):
        self.passenger = User.objects.create_user(
            username='reward-passenger',
            password='test-password',
            role='passenger',
        )
        self.driver_user = User.objects.create_user(
            username='reward-driver',
            password='test-password',
            role='driver',
        )
        self.driver = DriverProfile.objects.create(
            user=self.driver_user,
            full_name='Reward Driver',
            phone_number='251900000001',
            license_number='reward-license',
            kebele_id_number='reward-kebele',
            vehicle_plate='3-R-1',
        )

    def _trip(self, *, driver=None, fare=100):
        trip = Trip.objects.create(
            passenger=self.passenger,
            driver=driver,
            trip_type='ride',
            status='completed',
            payment_status='paid',
            pickup_landmark_name='Pickup',
            dropoff_landmark_name='Destination',
            pickup_latitude=10.3,
            pickup_longitude=37.7,
            dropoff_latitude=10.4,
            dropoff_longitude=37.8,
            fare_amount_etb=fare,
            passenger_payable_etb=fare,
        )
        TripStateLog.objects.create(trip=trip, status='completed')
        return trip

    def test_promo_discount_is_capped_and_reservation_consumes_limit(self):
        now = timezone.now()
        promo = PromoCode.objects.create(
            code='reward25',
            discount_type='percent',
            discount_value=25,
            max_discount_etb=15,
            starts_at=now - timedelta(minutes=1),
            expires_at=now + timedelta(days=1),
            max_redemptions=1,
            is_active=True,
        )
        trip = self._trip()

        locked_promo, discount, reserved_until = prepare_promo_code(
            self.passenger,
            ' reward25 ',
            'ride',
            Decimal('100.00'),
        )
        self.assertEqual(locked_promo, promo)
        self.assertEqual(discount, Decimal('15.00'))
        reserve_promo_code(promo, self.passenger, trip, discount, reserved_until)
        self.assertEqual(PromoRedemption.objects.filter(status='reserved').count(), 1)

        with self.assertRaisesMessage(ValueError, 'redemption limit'):
            prepare_promo_code(
                self.passenger,
                'REWARD25',
                'ride',
                Decimal('100.00'),
            )

    def test_loyalty_credit_is_idempotent_and_respects_monthly_cap(self):
        RewardSettings.objects.create(
            loyalty_enabled=True,
            loyalty_rate_percent=5,
            loyalty_max_per_trip_etb=100,
            loyalty_monthly_cap_etb=5,
        )
        first_trip = self._trip()
        first_result = apply_paid_trip_rewards(first_trip)
        retry_result = apply_paid_trip_rewards(first_trip)

        second_trip = self._trip()
        capped_result = apply_paid_trip_rewards(second_trip)

        self.assertEqual(first_result['loyalty_credit_etb'], '5.00')
        self.assertEqual(retry_result['loyalty_credit_etb'], '5.00')
        self.assertEqual(capped_result['loyalty_credit_etb'], '0.00')
        self.assertEqual(
            WalletTransaction.objects.filter(
                user=self.passenger,
                transaction_type='loyalty_credit',
            ).count(),
            1,
        )
        self.passenger.refresh_from_db()
        self.assertEqual(self.passenger.wallet_balance_etb, Decimal('5.00'))

    def test_driver_incentive_is_awarded_once_within_weekly_budget(self):
        settings = RewardSettings.objects.create(
            incentive_enabled=True,
            incentive_weekly_trip_target=1,
            incentive_bonus_etb=25,
            incentive_weekly_budget_etb=25,
        )
        trip = self._trip(driver=self.driver)

        result = apply_paid_trip_rewards(trip)
        apply_paid_trip_rewards(self._trip(driver=self.driver))

        self.driver.refresh_from_db()
        self.assertEqual(result['driver_incentive_etb'], '25.00')
        self.assertEqual(self.driver.wallet_balance_etb, 25)
        self.assertEqual(
            DriverIncentiveAward.objects.filter(settings=settings, driver=self.driver).count(),
            1,
        )

        other_user = User.objects.create_user(
            username='reward-driver-two',
            password='test-password',
            role='driver',
        )
        other_driver = DriverProfile.objects.create(
            user=other_user,
            full_name='Second Reward Driver',
            phone_number='251900000002',
            license_number='reward-license-two',
            kebele_id_number='reward-kebele-two',
            vehicle_plate='3-R-2',
        )
        budget_limited = apply_paid_trip_rewards(self._trip(driver=other_driver))

        other_driver.refresh_from_db()
        self.assertEqual(budget_limited['driver_incentive_etb'], '0.00')
        self.assertEqual(other_driver.wallet_balance_etb, 0)
        self.assertFalse(
            DriverIncentiveAward.objects.filter(
                settings=settings,
                driver=other_driver,
            ).exists(),
        )
