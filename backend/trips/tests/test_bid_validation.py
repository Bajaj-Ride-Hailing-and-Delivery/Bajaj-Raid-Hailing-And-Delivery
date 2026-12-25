"""
Test Suite for Bid Validation (STEP 5)
SRS Requirement: FR-BID-01 - Prevent price manipulation via bid validation
"""

from django.test import TestCase
from trips.models import Tariff


class BidValidationTestCase(TestCase):
    """Tests for bid validation logic"""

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

    def test_valid_bid_at_calculated_fare(self):
        """Test that bid at exact calculated fare is valid"""
        calculated_fare = 70.0
        bid_amount = 70.0
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertTrue(result['valid'])
        self.assertEqual(len(result['errors']), 0)
        self.assertEqual(result['suggested_fare'], calculated_fare)

    def test_valid_bid_in_allowed_range(self):
        """Test that bid within allowed range (min to 150%) is valid"""
        calculated_fare = 70.0
        bid_amount = 85.0  # ~21% premium, within 150% limit
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertTrue(result['valid'])
        self.assertEqual(len(result['errors']), 0)

    def test_bid_below_minimum_fare(self):
        """Test that bid below min_fare_etb is rejected"""
        calculated_fare = 70.0
        bid_amount = 25.0  # Below min_fare_etb (30 ETB)
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertFalse(result['valid'])
        self.assertGreater(len(result['errors']), 0)
        self.assertIn('Minimum fare is 30.0 ETB', result['errors'][0])

    def test_bid_above_maximum_allowed(self):
        """Test that bid above 150% of calculated fare is rejected"""
        calculated_fare = 70.0
        bid_amount = 120.0  # 171% of calculated fare (> 150% limit)
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertFalse(result['valid'])
        self.assertGreater(len(result['errors']), 0)
        self.assertIn('Maximum allowed', result['errors'][0])

    def test_bid_not_in_5_etb_increment(self):
        """Test that bid not in 5 ETB increments is rejected"""
        calculated_fare = 70.0
        bid_amount = 73.0  # Not a multiple of 5
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertFalse(result['valid'])
        self.assertGreater(len(result['errors']), 0)
        self.assertIn('5 ETB increments', result['errors'][0])

    def test_bid_in_valid_5_etb_increments(self):
        """Test that bids in 5 ETB increments are valid"""
        calculated_fare = 70.0
        
        valid_bids = [30, 35, 40, 50, 60, 70, 80, 90, 100, 105]
        
        for bid in valid_bids:
            result = self.tariff.validate_bid(bid, calculated_fare)
            self.assertTrue(result['valid'], f"Bid {bid} should be valid")

    def test_warning_for_low_bid(self):
        """Test that warning is given for bids significantly below calculated fare"""
        calculated_fare = 70.0
        bid_amount = 50.0  # ~29% below calculated fare
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertTrue(result['valid'])  # Still valid, just a warning
        self.assertGreater(len(result['warnings']), 0)
        self.assertIn('below the calculated fare', result['warnings'][0])

    def test_warning_for_high_bid(self):
        """Test that warning is given for bids above calculated fare"""
        calculated_fare = 70.0
        bid_amount = 85.0  # ~21% premium
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertTrue(result['valid'])
        self.assertGreater(len(result['warnings']), 0)
        self.assertIn('more than the calculated fare', result['warnings'][0])

    def test_max_allowed_at_150_percent(self):
        """Test that max allowed bid is exactly 150% of calculated fare"""
        calculated_fare = 70.0
        
        result = self.tariff.validate_bid(50, calculated_fare)  # Dummy bid
        
        self.assertEqual(result['max_allowed'], 70.0 * 1.5)

    def test_min_allowed_is_min_fare(self):
        """Test that min allowed is tariff's min_fare_etb"""
        calculated_fare = 70.0
        
        result = self.tariff.validate_bid(50, calculated_fare)
        
        self.assertEqual(result['min_allowed'], self.tariff.min_fare_etb)

    def test_multiple_errors(self):
        """Test that multiple errors can be returned"""
        calculated_fare = 70.0
        bid_amount = 23.0  # Below min AND not in 5 ETB increment
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertFalse(result['valid'])
        self.assertGreaterEqual(len(result['errors']), 2)

    def test_get_valid_bid_range(self):
        """Test bid range calculation"""
        calculated_fare = 70.0
        
        bid_range = self.tariff.get_valid_bid_range(calculated_fare)
        
        self.assertEqual(bid_range['min'], 30.0)  # min_fare_etb
        self.assertEqual(bid_range['max'], 105.0)  # 70 × 1.5 = 105
        self.assertEqual(bid_range['suggested'], 70.0)

    def test_bid_range_rounds_to_5_etb(self):
        """Test that bid range values are rounded to 5 ETB increments"""
        calculated_fare = 73.0  # Not a multiple of 5
        
        bid_range = self.tariff.get_valid_bid_range(calculated_fare)
        
        # Max should be rounded: 73 × 1.5 = 109.5 → rounds to 110
        self.assertEqual(bid_range['max'] % 5, 0)
        # Suggested should be rounded: 73 → rounds to 75
        self.assertEqual(bid_range['suggested'] % 5, 0)


class BidValidationEdgeCasesTestCase(TestCase):
    """Edge case tests for bid validation"""

    def setUp(self):
        self.tariff = Tariff.objects.create(
            name="Edge Case Tariff",
            base_fare_etb=20.0,
            per_km_rate_etb=10.0,
            per_minute_rate_etb=2.0,
            min_fare_etb=30.0
        )

    def test_minimum_fare_trip(self):
        """Test bid validation for minimum fare trip"""
        calculated_fare = 30.0  # Exactly min_fare
        bid_amount = 30.0
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertTrue(result['valid'])
        self.assertEqual(result['max_allowed'], 45.0)  # 30 × 1.5

    def test_very_long_trip(self):
        """Test bid validation for expensive long trip"""
        calculated_fare = 500.0
        bid_amount = 500.0
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertTrue(result['valid'])
        self.assertEqual(result['max_allowed'], 750.0)  # 500 × 1.5

    def test_zero_bid(self):
        """Test that zero bid is rejected"""
        calculated_fare = 70.0
        bid_amount = 0.0
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertFalse(result['valid'])
        self.assertIn('Minimum fare', result['errors'][0])

    def test_negative_bid(self):
        """Test that negative bid is rejected"""
        calculated_fare = 70.0
        bid_amount = -10.0
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertFalse(result['valid'])

    def test_fractional_etb(self):
        """Test that fractional ETB (e.g., 72.50) is rejected"""
        calculated_fare = 70.0
        bid_amount = 72.50
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertFalse(result['valid'])
        self.assertIn('5 ETB increments', result['errors'][0])

    def test_exact_max_allowed(self):
        """Test bid at exactly 150% of calculated fare"""
        calculated_fare = 70.0
        bid_amount = 105.0  # Exactly 70 × 1.5
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertTrue(result['valid'])

    def test_one_etb_over_max(self):
        """Test bid just 1 ETB over max allowed"""
        calculated_fare = 70.0
        bid_amount = 110.0  # 105 + 5 (next valid increment)
        
        result = self.tariff.validate_bid(bid_amount, calculated_fare)
        
        self.assertFalse(result['valid'])
        self.assertIn('Maximum allowed', result['errors'][0])


class RealWorldScenarioBidTestCase(TestCase):
    """Real-world trip scenarios in Debre Markos"""

    def setUp(self):
        self.tariff = Tariff.objects.create(
            name="Debre Markos Standard",
            base_fare_etb=20.0,
            per_km_rate_etb=10.0,
            per_minute_rate_etb=2.0,
            min_fare_etb=30.0
        )

    def test_scenario_short_city_trip(self):
        """Test: 3 km city trip, calculated fare 70 ETB"""
        calculated_fare = 70.0
        
        # Passenger bids exactly calculated fare
        result = self.tariff.validate_bid(70.0, calculated_fare)
        self.assertTrue(result['valid'])
        
        # Passenger bids below (trying to save money)
        result = self.tariff.validate_bid(50.0, calculated_fare)
        self.assertTrue(result['valid'])  # Valid but warned
        self.assertGreater(len(result['warnings']), 0)
        
        # Passenger bids too low (below min)
        result = self.tariff.validate_bid(25.0, calculated_fare)
        self.assertFalse(result['valid'])

    def test_scenario_rural_poor_road(self):
        """Test: 8 km rural trip, poor roads, calculated fare 180 ETB"""
        calculated_fare = 180.0
        
        # Driver expects premium due to poor roads
        # Passenger offers 200 ETB (~11% premium)
        result = self.tariff.validate_bid(200.0, calculated_fare)
        self.assertTrue(result['valid'])
        
        # Max allowed: 180 × 1.5 = 270 ETB
        self.assertEqual(result['max_allowed'], 270.0)

    def test_scenario_peak_hour_surge(self):
        """Test: Peak hour with 1.2x surge, calculated fare 144 ETB"""
        calculated_fare = 144.0  # Base 120 × 1.2 surge
        
        # Passenger accepts surge pricing
        result = self.tariff.validate_bid(145.0, calculated_fare)
        self.assertTrue(result['valid'])
        
        # Passenger tries to negotiate down (not allowed below surge fare)
        result = self.tariff.validate_bid(120.0, calculated_fare)
        self.assertTrue(result['valid'])  # Valid, but driver may not accept

    def test_scenario_delivery_cross_town(self):
        """Test: Parcel delivery 7 km, calculated fare 131 ETB"""
        calculated_fare = 131.0
        
        # Suggested bid (rounded to 5 ETB)
        bid_range = self.tariff.get_valid_bid_range(calculated_fare)
        self.assertEqual(bid_range['suggested'], 130.0)  # Rounded down
        
        # Passenger bids suggested amount
        result = self.tariff.validate_bid(130.0, calculated_fare)
        self.assertTrue(result['valid'])

    def test_scenario_premium_urgent_trip(self):
        """Test: Passenger in hurry, offers premium to get driver fast"""
        calculated_fare = 70.0
        
        # Passenger offers 50% premium (105 ETB)
        result = self.tariff.validate_bid(105.0, calculated_fare)
        self.assertTrue(result['valid'])
        self.assertGreater(len(result['warnings']), 0)
        self.assertIn('50%', result['warnings'][0])
        
        # Passenger tries 60% premium (110 ETB) - rejected
        result = self.tariff.validate_bid(110.0, calculated_fare)
        self.assertFalse(result['valid'])

    def test_scenario_minimum_fare_trip(self):
        """Test: Very short trip at minimum fare"""
        calculated_fare = 30.0  # Exactly min fare
        
        # Passenger can't bid below minimum
        result = self.tariff.validate_bid(25.0, calculated_fare)
        self.assertFalse(result['valid'])
        
        # Minimum bid is 30 ETB
        result = self.tariff.validate_bid(30.0, calculated_fare)
        self.assertTrue(result['valid'])
