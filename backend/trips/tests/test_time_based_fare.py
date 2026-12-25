"""
Test Suite for Time-Based Fare Component (STEP 2)
SRS Requirement: FR-CORE-02 - Dynamic fare calculation should include duration component
"""

from django.test import TestCase
from trips.models import Tariff


class TimeBasedFareTestCase(TestCase):
    """Tests for time-based fare calculation"""

    def setUp(self):
        self.tariff = Tariff.objects.create(
            name="Test Tariff",
            base_fare_etb=20.0,
            per_km_rate_etb=10.0,
            per_minute_rate_etb=2.0,
            min_fare_etb=30.0,
            good_road_adjustment_etb=0.0,
            rough_road_adjustment_etb=5.0,
            poor_road_adjustment_etb=10.0
        )

    def test_time_component_added_to_fare(self):
        """Test that duration is correctly factored into fare calculation"""
        distance_km = 10.0
        duration_minutes = 20.0  # 20 minutes

        fare, surge = self.tariff.calculate_fare(
            distance_km=distance_km,
            is_delivery=False,
            road_condition='good',
            is_peak_hour=False,
            duration_minutes=duration_minutes
        )

        # Expected calculation:
        # base = 20 ETB
        # distance = 10 km × 10 ETB/km = 100 ETB
        # time = 20 min × 2 ETB/min = 40 ETB
        # road = 0 ETB (good road)
        # Total = 20 + 100 + 40 + 0 = 160 ETB

        self.assertEqual(fare, 160.0)
        self.assertEqual(surge, 1.0)

    def test_longer_duration_costs_more(self):
        """Test that same distance with longer duration costs more"""
        distance_km = 10.0

        # Trip A: 15 minutes (fast route)
        fare_fast, _ = self.tariff.calculate_fare(
            distance_km=distance_km,
            duration_minutes=15.0,
            road_condition='good'
        )

        # Trip B: 35 minutes (slow route, poor roads)
        fare_slow, _ = self.tariff.calculate_fare(
            distance_km=distance_km,
            duration_minutes=35.0,
            road_condition='poor'
        )

        # Trip B should cost more due to:
        # 1. Extra 20 minutes × 2 ETB/min = +40 ETB
        # 2. Poor road surcharge = +10 ETB
        # Difference should be 50 ETB

        self.assertGreater(fare_slow, fare_fast)
        self.assertEqual(fare_slow - fare_fast, 50.0)

    def test_zero_duration_still_works(self):
        """Test that zero duration doesn't break the calculation"""
        fare, _ = self.tariff.calculate_fare(
            distance_km=5.0,
            duration_minutes=0,
            road_condition='good'
        )

        # Expected: base + (5 × 10) + (0 × 2) + 0 = 70 ETB
        self.assertEqual(fare, 70.0)

    def test_poor_road_with_time_component(self):
        """Test that poor roads add both surcharge AND time cost"""
        distance_km = 10.0
        duration_minutes = 30.0  # Slower due to poor roads

        fare, _ = self.tariff.calculate_fare(
            distance_km=distance_km,
            duration_minutes=duration_minutes,
            road_condition='poor'
        )

        # Expected:
        # base = 20 ETB
        # distance = 10 × 10 = 100 ETB
        # time = 30 × 2 = 60 ETB
        # road = 10 ETB (poor)
        # Total = 190 ETB

        self.assertEqual(fare, 190.0)

    def test_peak_hour_surge_with_time(self):
        """Test that surge pricing applies to total including time cost"""
        fare, surge = self.tariff.calculate_fare(
            distance_km=10.0,
            duration_minutes=20.0,
            is_peak_hour=True
        )

        # Subtotal = 20 + 100 + 40 = 160 ETB
        # With surge: 160 × 1.2 = 192 ETB

        self.assertEqual(fare, 192.0)
        self.assertEqual(surge, 1.2)

    def test_minimum_fare_still_enforced(self):
        """Test that minimum fare is enforced even with time component"""
        fare, _ = self.tariff.calculate_fare(
            distance_km=0.5,  # Very short distance
            duration_minutes=1.0,  # Very short time
            road_condition='good'
        )

        # Calculated fare would be:
        # 20 + (0.5 × 10) + (1 × 2) + 0 = 27 ETB
        # But min_fare_etb = 30 ETB

        self.assertEqual(fare, 30.0)  # Should be minimum fare

    def test_delivery_base_fare_with_time(self):
        """Test that delivery uses higher base fare"""
        fare, _ = self.tariff.calculate_fare(
            distance_km=5.0,
            duration_minutes=10.0,
            is_delivery=True
        )

        # Expected:
        # base = 25 ETB (delivery)
        # distance = 5 × 10 = 50 ETB
        # time = 10 × 2 = 20 ETB
        # Total = 95 ETB

        self.assertEqual(fare, 95.0)

    def test_backward_compatibility(self):
        """Test that old code without duration_minutes still works (default=0)"""
        # This should not raise an error even if duration_minutes is not passed
        fare, _ = self.tariff.calculate_fare(
            distance_km=10.0,
            is_delivery=False,
            road_condition='good'
        )

        # Should calculate with duration_minutes=0
        # base + (10 × 10) + 0 + 0 = 120 ETB
        self.assertEqual(fare, 120.0)

    def test_fractional_minutes(self):
        """Test that fractional minutes are handled correctly"""
        fare, _ = self.tariff.calculate_fare(
            distance_km=5.0,
            duration_minutes=12.5,  # 12.5 minutes
            road_condition='good'
        )

        # Expected:
        # base = 20 ETB
        # distance = 5 × 10 = 50 ETB
        # time = 12.5 × 2 = 25 ETB
        # Total = 95 ETB

        self.assertEqual(fare, 95.0)


class RealWorldScenarioTests(TestCase):
    """Real-world trip scenarios in Debre Markos"""

    def setUp(self):
        self.tariff = Tariff.objects.create(
            name="Debre Markos Standard",
            base_fare_etb=20.0,
            per_km_rate_etb=10.0,
            per_minute_rate_etb=2.0,
            min_fare_etb=30.0,
            good_road_adjustment_etb=0.0,
            rough_road_adjustment_etb=5.0,
            poor_road_adjustment_etb=10.0
        )

    def test_scenario_abay_bank_to_market(self):
        """Test: Abay Bank to Debre Markos Market (good asphalt road)"""
        # 3 km, 10 minutes via main road
        fare, _ = self.tariff.calculate_fare(
            distance_km=3.0,
            duration_minutes=10.0,
            road_condition='good'
        )

        # Expected: 20 + (3 × 10) + (10 × 2) + 0 = 70 ETB
        self.assertEqual(fare, 70.0)

    def test_scenario_rural_route_poor_road(self):
        """Test: Debre Markos to rural village (poor gravel road)"""
        # 8 km, 35 minutes due to poor road conditions
        fare, _ = self.tariff.calculate_fare(
            distance_km=8.0,
            duration_minutes=35.0,
            road_condition='poor'
        )

        # Expected: 20 + (8 × 10) + (35 × 2) + 10 = 180 ETB
        self.assertEqual(fare, 180.0)

    def test_scenario_peak_hour_city_center(self):
        """Test: Peak hour trip through congested city center"""
        # 5 km, 25 minutes (traffic congestion), peak hour
        fare, surge = self.tariff.calculate_fare(
            distance_km=5.0,
            duration_minutes=25.0,
            is_peak_hour=True
        )

        # Subtotal: 20 + (5 × 10) + (25 × 2) + 0 = 120 ETB
        # With surge: 120 × 1.2 = 144 ETB

        self.assertEqual(fare, 144.0)
        self.assertEqual(surge, 1.2)

    def test_scenario_delivery_across_town(self):
        """Test: Parcel delivery across town"""
        # 7 km, 18 minutes, delivery type
        fare, _ = self.tariff.calculate_fare(
            distance_km=7.0,
            duration_minutes=18.0,
            is_delivery=True
        )

        # Expected: 25 + (7 × 10) + (18 × 2) + 0 = 131 ETB
        self.assertEqual(fare, 131.0)
