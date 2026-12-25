"""
Notification templates for different trip events.
Supports bilingual notifications (English & Amharic).
"""

from typing import Dict


class NotificationTemplates:
    """
    Centralized notification message templates.
    """

    @staticmethod
    def new_trip_request(passenger_name: str, pickup_location: str, fare_etb: float, language: str = 'en') -> Dict[str, str]:
        """
        Notification to driver when new trip is requested.
        """
        if language == 'am':  # Amharic
            return {
                'title': '🚕 አዲስ ጉዞ ጥያቄ',
                'body': f'{passenger_name} ከ {pickup_location} ጉዞ ይፈልጋሉ። ግምታዊ ክፍያ: {fare_etb} ብር'
            }
        else:  # English
            return {
                'title': '🚕 New Trip Request',
                'body': f'{passenger_name} wants a ride from {pickup_location}. Estimated fare: {fare_etb} ETB'
            }

    @staticmethod
    def trip_accepted(driver_name: str, vehicle_type: str, plate_number: str, eta_minutes: int, language: str = 'en') -> Dict[str, str]:
        """
        Notification to passenger when driver accepts trip.
        """
        if language == 'am':
            return {
                'title': '✅ ጉዞዎ ተቀባይነት አግኝቷል',
                'body': f'{driver_name} ({vehicle_type} - {plate_number}) እየመጣ ነው። ግምታዊ ጊዜ: {eta_minutes} ደቂቃ'
            }
        else:
            return {
                'title': '✅ Trip Accepted',
                'body': f'{driver_name} ({vehicle_type} - {plate_number}) is coming. ETA: {eta_minutes} min'
            }

    @staticmethod
    def driver_arrived(driver_name: str, language: str = 'en') -> Dict[str, str]:
        """
        Notification to passenger when driver arrives at pickup location.
        """
        if language == 'am':
            return {
                'title': '📍 ሹፌሩ ደርሷል',
                'body': f'{driver_name} በመውሰጃ ቦታ ደርሷል። እባክዎን ይውጡ።'
            }
        else:
            return {
                'title': '📍 Driver Arrived',
                'body': f'{driver_name} has arrived at pickup location. Please come out.'
            }

    @staticmethod
    def trip_started(dropoff_location: str, language: str = 'en') -> Dict[str, str]:
        """
        Notification to passenger when trip starts.
        """
        if language == 'am':
            return {
                'title': '🚗 ጉዞዎ ተጀምሯል',
                'body': f'ወደ {dropoff_location} እየተጓዙ ነው። ደህንነትዎ ተጠብቋል።'
            }
        else:
            return {
                'title': '🚗 Trip Started',
                'body': f'You are now heading to {dropoff_location}. Have a safe trip!'
            }

    @staticmethod
    def trip_completed(fare_etb: float, payment_method: str, language: str = 'en') -> Dict[str, str]:
        """
        Notification to passenger when trip is completed.
        """
        payment_display = {
            'cash': 'ጥሬ ገንዘብ' if language == 'am' else 'Cash',
            'telebirr': 'ቴሌብር',
            'cbe_birr': 'ሲቢኢ ብር' if language == 'am' else 'CBE Birr',
            'wallet': 'ዋሌት' if language == 'am' else 'Wallet'
        }.get(payment_method, payment_method)

        if language == 'am':
            return {
                'title': '✅ ጉዞዎ ተጠናቋል',
                'body': f'ጠቅላላ ክፍያ: {fare_etb} ብር ({payment_display}). እባክዎን ሹፌሩን ይገምግሙ።'
            }
        else:
            return {
                'title': '✅ Trip Completed',
                'body': f'Total fare: {fare_etb} ETB ({payment_display}). Please rate your driver.'
            }

    @staticmethod
    def trip_cancelled(cancelled_by: str, language: str = 'en') -> Dict[str, str]:
        """
        Notification when trip is cancelled.
        """
        if language == 'am':
            actor = 'ተሳፋሪው' if cancelled_by == 'passenger' else 'ሹፌሩ'
            return {
                'title': '❌ ጉዞ ተሰርዟል',
                'body': f'ጉዞዎ በ{actor} ተሰርዟል።'
            }
        else:
            actor = 'passenger' if cancelled_by == 'passenger' else 'driver'
            return {
                'title': '❌ Trip Cancelled',
                'body': f'Your trip was cancelled by {actor}.'
            }

    @staticmethod
    def delivery_otp_code(code: str, recipient_name: str, language: str = 'en') -> Dict[str, str]:
        """
        Notification to sender with delivery OTP code.
        """
        if language == 'am':
            return {
                'title': '📦 የማድረሻ ኮድ',
                'body': f'የእርስዎ የማድረሻ ኮድ: {code}. ለ{recipient_name} ያካፍሉ።'
            }
        else:
            return {
                'title': '📦 Delivery Code',
                'body': f'Your delivery code is: {code}. Share it with {recipient_name}.'
            }

    @staticmethod
    def payment_received(amount_etb: float, payment_method: str, language: str = 'en') -> Dict[str, str]:
        """
        Notification to driver when payment is confirmed.
        """
        if language == 'am':
            return {
                'title': '💰 ክፍያ ተቀብለዋል',
                'body': f'{amount_etb} ብር በ{payment_method} ተቀብለዋል።'
            }
        else:
            return {
                'title': '💰 Payment Received',
                'body': f'{amount_etb} ETB received via {payment_method}.'
            }

    @staticmethod
    def sos_alert(trip_id: str, location: str, language: str = 'en') -> Dict[str, str]:
        """
        Emergency SOS notification to admin.
        """
        if language == 'am':
            return {
                'title': '🚨 የአደጋ ማንቂያ',
                'body': f'SOS በጉዞ {trip_id[:8]} በ{location}. ወዲያውኑ ይመልከቱ!'
            }
        else:
            return {
                'title': '🚨 Emergency Alert',
                'body': f'SOS triggered on trip {trip_id[:8]} at {location}. Check immediately!'
            }

    @staticmethod
    def rating_received(score: int, comment: str, language: str = 'en') -> Dict[str, str]:
        """
        Notification to driver when passenger rates them.
        """
        stars = '⭐' * score
        if language == 'am':
            return {
                'title': f'⭐ አዲስ ደረጃ: {stars}',
                'body': comment if comment else f'{score} ኮከቦች ተቀብለዋል'
            }
        else:
            return {
                'title': f'⭐ New Rating: {stars}',
                'body': comment if comment else f'You received {score} stars'
            }

    @staticmethod
    def account_approved(language: str = 'en') -> Dict[str, str]:
        """
        Notification to driver when account is approved by admin.
        """
        if language == 'am':
            return {
                'title': '✅ መለያዎ ጸድቋል',
                'body': 'እንኳን ደስ አለዎ! የሹፌር መለያዎ ጸድቋል። አሁን ጉዞዎችን መቀበል ይችላሉ።'
            }
        else:
            return {
                'title': '✅ Account Approved',
                'body': 'Congratulations! Your driver account has been approved. You can now accept trips.'
            }

    @staticmethod
    def account_rejected(reason: str, language: str = 'en') -> Dict[str, str]:
        """
        Notification to driver when account is rejected by admin.
        """
        if language == 'am':
            return {
                'title': '❌ መለያ ውድቅ ሆኗል',
                'body': f'ምክንያት: {reason}. ድጋፍ ለማግኘት ያነጋግሩን።'
            }
        else:
            return {
                'title': '❌ Account Rejected',
                'body': f'Reason: {reason}. Please contact support for assistance.'
            }

    @staticmethod
    def wallet_credited(amount_etb: float, balance_etb: float, language: str = 'en') -> Dict[str, str]:
        """
        Notification when wallet is credited.
        """
        if language == 'am':
            return {
                'title': '💵 ዋሌት ተሞልቷል',
                'body': f'{amount_etb} ብር ተጨምሯል। አዲስ ቀሪ: {balance_etb} ብር'
            }
        else:
            return {
                'title': '💵 Wallet Credited',
                'body': f'{amount_etb} ETB added. New balance: {balance_etb} ETB'
            }

    @staticmethod
    def surge_pricing_alert(multiplier: float, language: str = 'en') -> Dict[str, str]:
        """
        Notification about surge pricing.
        """
        if language == 'am':
            return {
                'title': '📈 ከፍተኛ ፍላጎት',
                'body': f'የአሁኑ ታሪፍ {multiplier}x ነው። አሁን ማወጅ ይችላሉ።'
            }
        else:
            return {
                'title': '📈 High Demand',
                'body': f'Current fare is {multiplier}x. You can go online now.'
            }
